## Plays the short sound effects of a fight. It only listens to Events and owns
## no game rules.
##
## The effects are synthesized once in _ready() by SfxSynth. A small pool of
## players limits how many sound at once, and the same effect is never started
## twice in one frame (five enemies hit by one punch give one hit sound).
##
## The voices keep sounding while the tree is paused: an effect that has started
## plays to its end. Nothing new starts on pause.
##
## With the Dummy audio driver (headless runs, a machine with no sound device)
## nothing is mixed, so a started voice would never be released. There the
## director starts no voice at all and only keeps its own books: which slot is
## busy and until when. Every rule above works the same either way.
##
## Task 11 (rules §13): the recorded sounds (SfxPlayer, game/audio/sfx) play
## on the events of §13.8; the buses (AudioBuses) carry psychosis. The 8-bit
## synth above is off (`audio/synth` 0, §13.9): its sounds keep their books -
## counted, a voice taken - but are not heard; 1 brings them back.
class_name AudioDirector
extends Node

const BUS := &"SFX"
const SILENT_DRIVER := "Dummy"
const MAX_VOICES := 10
## Random pitch offset per play, so repeated hits do not sound stamped.
const PITCH_SPREAD := 0.06
## These carry a melody: their pitch is never varied.
const FIXED_PITCH: Array[StringName] = [&"room_cleared", &"elite", &"drum_ready", &"drum_module"]

## The one place where the defaults of the audio Tuning keys live. `audio/<sound>`
## is a level: 0 is silent, 1 is full.
const TUNING_DEFAULTS: Dictionary[StringName, float] = {
	&"audio/master": 0.8,
	&"audio/swing": 0.45,
	&"audio/melee_hit": 0.9,
	&"audio/dash": 0.5,
	&"audio/player_hit": 1.0,
	&"audio/enemy_death": 0.7,
	&"audio/player_death": 1.0,
	&"audio/room_cleared": 0.7,
	&"audio/finisher_hit": 1.0,
	&"audio/grab": 0.7,
	&"audio/throw": 0.7,
	&"audio/throw_hit": 1.0,
	&"audio/grab_refused": 0.7,
	&"audio/shaft_fall": 0.9,
	&"audio/elite": 0.8,
	&"audio/stun": 0.8,
	&"audio/drum_module": 0.9,
	&"audio/drum_misfire": 0.7,
	&"audio/drum_glitch": 1.0,
	&"audio/drum_skip": 0.5,
	&"audio/drum_ready": 0.6,
	&"audio/drum_denied": 0.5,
	&"audio/drum_spin": 0.7,
	&"audio/hiss": 0.6,
	# Task 29: the freight lift (FreightLift) - its motor's hum, the cage's clang, the joint's thud.
	&"audio/lift_hum": 0.45,
	&"audio/lift_clang": 0.55,
	&"audio/lift_thud": 0.6,
	&"audio/boss_cook": 0.7,
	&"audio/boss_cleaner": 0.8,
	&"audio/boss_whistle": 0.7,
	## Rules §13.9: 0 - the synth is not heard (an event with no file is silent); 1 - it is.
	&"audio/synth": 0.0,
}

var _streams: Dictionary[StringName, AudioStreamWAV] = {}
## The physics frame of the last Q step of the drum: its hold is no stun to hear.
var _step_frame: int = -1
var _voices: Array[AudioStreamPlayer] = []
## Order in which each voice was started; the oldest is reused when all are busy.
var _voice_order: Array[int] = []
var _next_order: int = 0
## True when the audio driver mixes nothing; decided once in _ready().
var _silent: bool = false
## Silent driver only: seconds of game time, and when each slot's effect would have ended.
var _clock: float = 0.0
var _voice_ends_at: Array[float] = []
var _last_frame: Dictionary[StringName, int] = {}
var _play_counts: Dictionary[StringName, int] = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Per voice of the synth: kept in the books only, not heard (the synth off).
var _booked: Array[bool] = []
## Task 11: the recorded sounds.
var files: SfxPlayer
var _strike: Strike
var _drum: DrumController
var _effects: ModuleEffects

const HERO_WORLD := preload("res://audio/hero_world_sounds.gd")
## Task 47.7: the hero hit by a blow of these tags - its own sound (the cleaner's charge).
const HIT_SOUNDS: Dictionary[StringName, StringName] = {Boss.CHARGE_TAG: &"cleaner_charge_hit"}
## Task 47.7 (QA's list): the enemies whose body rings as metal under a blow.
const METAL_ROLES: Array[StringName] = [&"loader", &"welder", &"inspector", &"fixer", &"brigade_worker", &"house_core", &"antenna"]
## Task 47.7 (§13.8, the lead): the strong strike's targets of this blow whose armour
## held - their steel rang; the strike's own sound for the rest only.
var _strike_on_armour: int = 0

## Rules §8яб.8 (task 23): the chambers' own shots (module -> sound of SfxPlayer).
const SHOT_SOUNDS: Dictionary[StringName, StringName] = {
	&"lunge": &"lunge_shot", &"stun": &"jam_shot", &"chain": &"bolt_shot", &"casing": &"casing_shot",
	&"arson": &"canister_shot",
	# §8яу.32 (task 50): the long-range chambers' own; the hook's pull - harpoon_pull (drum/reach_casts.gd).
	&"rail": &"rail_shot", &"harpoon": &"harpoon_shot",
}


func _ready() -> void:
	# Register every key now so the debug HUD lists them from the first frame.
	for key in TUNING_DEFAULTS:
		_tuned(key)
	_silent = AudioServer.get_driver_name() == SILENT_DRIVER
	_update_processing()
	_ensure_bus()
	files = SfxPlayer.new()
	# Internal: the synth's voices stay the director's only children.
	add_child(files, false, Node.INTERNAL_MODE_BACK)
	files.kept_played.connect(_on_kept_played)
	# Task 47.7b: the hero's, the world's and the interface's sounds, the steps, the ambience.
	var more := HERO_WORLD.new()
	more.files = files
	add_child(more, false, Node.INTERNAL_MODE_BACK)
	_streams = SfxSynth.make_all()
	for i in MAX_VOICES:
		var voice := AudioStreamPlayer.new()
		voice.name = "Voice%d" % i
		voice.bus = BUS
		# A sound that has started is heard to its end, pause or not.
		voice.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(voice)
		_voices.append(voice)
		_voice_order.append(0)
		_voice_ends_at.append(0.0)
		_booked.append(false)

	Events.player_swung.connect(play.bind(&"swing"))
	Events.player_dashed.connect(play.bind(&"dash"))
	Events.enemy_hit.connect(_on_enemy_hit)
	Events.enemy_died.connect(_on_enemy_died)
	Events.player_hit.connect(_on_player_hit)
	Events.player_died.connect(_on_player_died)
	Events.room_cleared.connect(play.bind(&"room_cleared"))
	Events.grab_started.connect(play.bind(&"grab").unbind(1))
	Events.enemy_thrown.connect(play.bind(&"throw").unbind(1))
	# Task 47.7b (Nos. 15, 21): the grab's, the throw's, the drum's «not ready» files.
	Events.grab_started.connect(_play_file.bind(&"grab").unbind(1))
	Events.enemy_thrown.connect(_play_file.bind(&"throw").unbind(1))
	Events.grab_refused.connect(_play_file.bind(&"grab_refused").unbind(1))
	Events.drum_denied.connect(_play_file.bind(&"drum_denied"))
	Events.throw_hit.connect(play.bind(&"throw_hit").unbind(2))
	Events.grab_refused.connect(play.bind(&"grab_refused").unbind(1))
	Events.enemy_fell.connect(play.bind(&"shaft_fall").unbind(2))
	# A knock at the way in an enemy comes by (rules §8): a stand-in sound for now.
	Events.entry_announced.connect(play.bind(&"throw_hit").unbind(2))
	Events.elite_spawned.connect(play.bind(&"elite").unbind(1))
	Events.brute_charge_windup.connect(play.bind(&"hiss").unbind(1))
	Events.brute_piston_windup.connect(play.bind(&"hiss").unbind(1))
	Events.player_stunned.connect(_on_player_stunned)
	Events.drum_fired.connect(_on_drum_fired)
	Events.drum_ready.connect(play.bind(&"drum_ready"))
	# Task 29: the freight lift's stand-ins till its sounds come (SfxSynth).
	Events.lift_warned.connect(play.bind(&"lift_hum").unbind(2))
	Events.lift_passed.connect(play.bind(&"lift_clang").unbind(2))
	Events.lift_clanged.connect(play.bind(&"lift_thud").unbind(1))
	Events.drum_denied.connect(play.bind(&"drum_denied"))
	Events.drum_spun.connect(_on_drum_spun)
	# Task 11 (§13.8): the recorded sounds.
	Events.player_swung.connect(_play_file.bind(&"fist_swing"))
	Events.player_dash_struck.connect(_on_dash_struck)
	Events.player_dashed.connect(_play_file.bind(&"dash"))
	Events.player_dash_ended.connect(_play_file.bind(&"dash_appear"))
	Events.player_hit.connect(_play_file.bind(&"hurt").unbind(1))
	Events.drum_ready.connect(_play_file.bind(&"drum_ready"))
	Events.enemy_spawning.connect(_on_enemy_spawning)
	Events.shooter_burst.connect(_on_shooter_burst)
	# Rules §8ял.2 (task 31.1): the hero in a welder's beam sizzles where he stands.
	Events.welder_burned.connect(_on_welder_burned)
	Events.kamikaze_blasted.connect(_on_kamikaze_blasted)
	Events.bottle_broke.connect(_on_bottle_broke)
	Events.guard_broken.connect(_on_guard_broken)
	# Rules §8яд (task 25, section 6): the rest's drain - a sigh (silent till its file, §13.9).
	Events.psychosis_drained.connect(_play_file.bind(&"rest_sigh").unbind(2))
	# Rules §8яд (task 25): a press refused in the pause - the dry click (the
	# misfire's); a windup broken off - its own sound (silent till its file, §13.9).
	Events.strike_refused.connect(_play_file.bind(&"misfire").unbind(1))
	Events.strike_broken.connect(_play_file.bind(&"strike_broken").unbind(1))
	_listen_enemies()


## The clock of the books; psychosis on the buses (task 11).
func _process(delta: float) -> void:
	_clock += delta
	_bind_hero_and_drum()
	# §13.4 (the author's mix): the ambience's loops under a fight.
	files.set_fight(is_instance_valid(_drum) and _drum.combat_active)
	var total := _drum.psychosis_total() if is_instance_valid(_drum) and _drum.psychosis_shown() else 0.0
	AudioBuses.apply_psychosis(total, PsychosisLoop.breaking(get_tree()), files.clock())


func _exit_tree() -> void:
	# A voice still sounding when the scene goes away would be left to the audio server.
	for voice in _voices:
		voice.stop()


## Starts an effect. False when it is unknown, muted, or already started this frame.
func play(sound: StringName) -> bool:
	if not _streams.has(sound):
		push_warning("AudioDirector: unknown sound `%s`" % sound)
		return false
	var frame := Engine.get_process_frames()
	if _last_frame.get(sound, -1) == frame:
		return false
	var gain := volume_of(sound)
	if gain <= 0.001:
		return false
	_last_frame[sound] = frame
	_play_counts[sound] = play_count(sound) + 1

	var index := _pick_voice()
	var voice := _voices[index]
	_next_order += 1
	_voice_order[index] = _next_order
	voice.stream = _streams[sound]
	voice.volume_linear = gain
	voice.pitch_scale = 1.0
	if not FIXED_PITCH.has(sound):
		voice.pitch_scale = 1.0 + _rng.randf_range(-PITCH_SPREAD, PITCH_SPREAD)
	# Rules §13.9: the synth off - its books kept, nothing heard.
	_booked[index] = _silent or not synth_on()
	if _booked[index]:
		voice.stop()
		_voice_ends_at[index] = _clock + _streams[sound].get_length() / voice.pitch_scale
	else:
		voice.play()
	return true


## Rules §13.9: the 8-bit synth is heard (`audio/synth` 1).
func synth_on() -> bool:
	return _tuned(&"audio/synth") >= 0.5


## Linear gain of an effect: its own level times the master level squared, so the
## master slider changes loudness evenly along its travel.
func volume_of(sound: StringName) -> float:
	var key := StringName("audio/%s" % sound)
	if not TUNING_DEFAULTS.has(key):
		return 0.0
	var master := clampf(_tuned(&"audio/master"), 0.0, 1.0)
	return clampf(_tuned(key), 0.0, 1.0) * master * master


func get_stream(sound: StringName) -> AudioStreamWAV:
	return _streams.get(sound)


## How many times an effect was started since this director was created.
func play_count(sound: StringName) -> int:
	return _play_counts.get(sound, 0)


## Voices that are sounding now (with the silent driver: that would be sounding).
func playing_voices() -> int:
	var count := 0
	for index in _voices.size():
		if _is_busy(index):
			count += 1
	return count


## True when the audio driver mixes nothing and no AudioStreamPlayer is ever started.
func is_silent_driver() -> bool:
	return _silent


func _is_busy(index: int) -> bool:
	if _silent or _booked[index]:
		return _clock < _voice_ends_at[index]
	return _voices[index].playing


func _tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING_DEFAULTS[key])


func _update_processing() -> void:
	set_process(true)


## The bus lives in the AudioServer, so it survives scene reloads: add it once.
## The synth's bus, the game's buses (AudioBuses) and the music (rules §13.11, 47.8:
## one director for the game's whole run).
func _ensure_bus() -> void:
	if AudioServer.get_bus_index(BUS) == -1:
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, BUS)
		AudioServer.set_bus_send(index, &"Master")
	AudioBuses.ensure()
	MusicDirector.ensure(get_tree())


## Task 49.P1: the music dips under the hero's hurt (SfxPlayer.kept_played).
func _on_kept_played(_id: StringName, seconds: float) -> void:
	if is_inside_tree():
		MusicDirector.ensure(get_tree()).duck(seconds)


## A silent voice if there is one, otherwise the one that has played the longest.
func _pick_voice() -> int:
	var oldest := 0
	for i in _voices.size():
		if not _is_busy(i):
			return i
		if _voice_order[i] < _voice_order[oldest]:
			oldest = i
	return oldest


func _on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	if hit.kind == HitInfo.KIND_MELEE:
		play(&"finisher_hit" if hit.tag == Fists.FINISHER_TAG or hit.tag == Strike.TAG else &"melee_hit")
		# Task 11, 47.7 (§13.8): a fist on armour that holds - the strong strike's
		# too - rings the steel and nothing else; the strong strike's other targets
		# are its own sound (_on_struck).
		var armour := (enemy as Enemy).guard_of(BruteArmor) as BruteArmor if is_instance_valid(enemy) and enemy is Enemy else null
		var held := armour != null and armour.is_intact()
		if held:
			files.play(&"brute_armor_hit", enemy.global_position)
		if hit.tag == Strike.TAG:
			_strike_on_armour += 1 if held else 0
			return
		if not held:
			# Task 47.7b (No. 6): the series' finishing blow its own, the fist's till its file.
			if hit.tag != Fists.FINISHER_TAG or not files.play(&"finisher_hit"):
				files.play(&"fist_hit")
			# Task 47.7: a machine's body rings under it (its own knock over the fist's).
			if is_instance_valid(enemy) and METAL_ROLES.has(_role_of(enemy)):
				files.play(&"metal_knock", enemy.global_position)
	# §8яд.7: a drum's shot on a Brigade worker that can't be stunned now - the
	# steel's dull clang (the shot stuns nothing there).
	elif hit.kind == HitInfo.KIND_DRUM and is_instance_valid(enemy) and enemy is BrigadeWorker and (enemy as BrigadeWorker).clanged:
		files.play(&"brute_armor_hit", enemy.global_position)


func _on_enemy_died(enemy: Node3D, _hit: HitInfo) -> void:
	play(&"enemy_death")
	if not is_instance_valid(enemy):
		return
	# Task 11, 47.7 (§13.8): each role its own death (the shock worker's the
	# creep's); a phantom's its own, the creep's till its file comes.
	var death: StringName = &"phantom_death" if Phantom.is_phantom(enemy) else SfxPlayer.ENEMY.DEATHS_BY_ROLE.get(_role_of(enemy), &"")
	if death != &"":
		files.play(death, enemy.global_position)
	# Its loops (an aura, a beam) end with it.
	files.stop_loop(&"", enemy)


func _play_file(id: StringName) -> void:
	files.play(id)


## The strike out of a dash is a swing too (§13.8).
func _on_dash_struck(_hits: int) -> void:
	files.play(&"fist_swing")


## Game-developer's Strike at its blow (§13.8): uncharged (or after a
## misfire) its own sound; charged the fist's hit with the shot's; a module
## that carries the hero has its own.
func _on_struck(hits: int, _kills: int, charged: bool, carried: bool) -> void:
	var on_armour := _strike_on_armour
	_strike_on_armour = 0
	if carried:
		return
	# Task 47.7 (§13.8, the lead): only the steel when every target's armour held.
	if not charged:
		if hits == 0 or on_armour < hits:
			files.play(&"strike_uncharged")
	elif hits > on_armour:
		files.play(&"fist_hit")


## The drum spun (R, Q). Task 64.3 (§8яу.12): Q's spin lands on the chamber that fired, flashes, then the
## hammer's click on to the next one - the ratchet's click (SfxSynth drum_skip: no
## file of a hammer's click in SfxPlayer) as the drum clicks on.
func _on_drum_spun() -> void:
	play(&"drum_spin")
	var drum := _drum if is_instance_valid(_drum) else (get_tree().get_first_node_in_group(DrumController.GROUP) as DrumController if is_inside_tree() else null)
	if drum == null or drum.last_spin.get("via", &"") != DrumController.VIA_Q:
		return
	get_tree().create_timer(DrumTurn.Q_SPIN_SEC + DrumTurn.Q_HOLD_SEC, false).timeout.connect(play.bind(&"drum_skip"))


## Task 66.10а: the wheel clicked on by itself or by Q - the ratchet's click, as Q's hammer
## has it (a settling off a passive chamber is silent).
func _on_wheel_clicked(click: Dictionary) -> void:
	if not click.get("settled", false):
		play(&"drum_skip")


func _on_charged(_seconds: float) -> void:
	files.play(&"charge_tick")


func _on_enemy_spawning(enemy: Node3D, _seconds: float) -> void:
	if is_instance_valid(enemy):
		files.play(&"spawn_mark", enemy.global_position)


func _on_shooter_burst(shooter: Node3D) -> void:
	if is_instance_valid(shooter):
		files.play(&"shooter_burst", shooter.global_position)


func _on_welder_burned(at: Vector3) -> void:
	files.play(&"welder_sizzle", at)


## Task 33.12a (rules §8ян.11): a kamikaze's blast where it blew.
func _on_kamikaze_blasted(at: Vector3) -> void:
	files.play(&"kamikaze_blast", at)


## Task 35.6 (rules §8яп.5): a shooter's bottle broke where it landed.
func _on_bottle_broke(at: Vector3) -> void:
	files.play(&"bottle_break", at)


func _on_guard_broken(enemy: Node3D, guard: StringName, _cause: StringName) -> void:
	if not is_instance_valid(enemy):
		return
	if guard == Guards.ARMOR:
		files.play(&"brute_armor_break", enemy.global_position)
	# Task 47.7: an elite's shield breaks aloud (the armour's break till its own file).
	elif guard == Guards.SHIELD:
		files.play(&"elite_shield_break", enemy.global_position)


## Task 47.7 (QA's list docs/tasks/47_sounds.md): the enemies' sounds by id and
## their loops; the signals that had no file's sound.
func _listen_enemies() -> void:
	Events.sfx.connect(_on_sfx)
	Events.sfx_loop.connect(_on_sfx_loop)
	Events.wall_slammed.connect(_on_wall_slammed)
	Events.throw_hit.connect(_on_throw_hit)
	Events.enemy_fell.connect(_on_enemy_fell)
	Events.entry_announced.connect(_on_entry_announced)
	Events.elite_spawned.connect(_at_node.bind(&"elite_spawn"))
	Events.brute_charge_windup.connect(_at_node.bind(&"brute_charge_windup"))
	Events.brute_piston_windup.connect(_at_node.bind(&"brute_piston_windup"))
	Events.module_echoed.connect(_on_module_echoed)


## Task 47.7: `enemy`'s role (&"" for a thing with none: a test's stand-in).
static func _role_of(enemy: Node) -> StringName:
	var role: Variant = enemy.get(&"role")
	return role if role is StringName else &""


## Task 47.7b (No. 41): a module repeated - its own shot again.
func _on_module_echoed(module: StringName) -> void:
	files.play(shot_sound(module))


## Task 47.7: an enemy's sound `id` where it sounds (silent till its file).
func _on_sfx(id: StringName, at: Vector3) -> void:
	files.play(id, at)


## Task 47.7: a loop on its owner on or off (`id` &"" off: all of the owner's).
func _on_sfx_loop(id: StringName, owner: Node3D, on: bool) -> void:
	if on:
		files.start_loop(id, owner)
	else:
		files.stop_loop(id, owner)


## Task 47.7: `id` where `node` is (a signal that names the enemy).
func _at_node(node: Node3D, id: StringName) -> void:
	if is_instance_valid(node):
		files.play(id, node.global_position)


## Task 47.7 (No. 6): an enemy thrown into a wall. §8яш.1 (task 64.10): one flown into
## another - bodies colliding, once (the flier's blow; the one it hit is silent).
func _on_wall_slammed(enemy: Node3D, hit: HitInfo) -> void:
	if hit != null and hit.tag == Enemy.FLIGHT.BUMPED_TAG:
		return
	_at_node(enemy, &"bodies_collide" if hit != null and hit.tag == Enemy.FLIGHT.BUMP_TAG else &"wall_slam")


## No. 8: a thrown enemy hit another.
func _on_throw_hit(victim: Node3D, _thrown: Node3D) -> void:
	_at_node(victim, &"bodies_collide")


## No. 7: down a shaft, a hatch, an edge.
func _on_enemy_fell(_enemy: Node3D, at: Vector3) -> void:
	files.play(&"enemy_fall", at)


## No. 9: the knock at the way in an enemy comes by.
func _on_entry_announced(at: Vector3, _kind: StringName) -> void:
	files.play(&"entry_knock", at)


## The hero's Strike and the drum's controller, found once they are there.
func _bind_hero_and_drum() -> void:
	if not is_inside_tree():
		return
	if not is_instance_valid(_strike):
		var hero := get_tree().get_first_node_in_group(&"player")
		_strike = hero.get_node_or_null(^"WeaponMount/Strike") as Strike if hero != null else null
		if _strike != null and not _strike.struck.is_connected(_on_struck):
			_strike.struck.connect(_on_struck)
	if not is_instance_valid(_drum):
		_drum = get_tree().get_first_node_in_group(DrumController.GROUP) as DrumController
		if _drum != null and not _drum.charged.is_connected(_on_charged):
			_drum.charged.connect(_on_charged)
			_drum.wheel_clicked.connect(_on_wheel_clicked)
	if not is_instance_valid(_effects):
		_effects = get_tree().get_first_node_in_group(ModuleEffects.GROUP) as ModuleEffects
		if _effects != null and not _effects.core_blasted.is_connected(_on_core_blasted):
			_effects.core_blasted.connect(_on_core_blasted)
			_effects.throw_landed.connect(_on_throw_landed)
			# Rules §8яб.3 (§8яу.18-19): a screen's discharge - the cursed shot's sound, as it was.
			_effects.screen_discharged.connect(files.play.bind(&"cursed_shot", Vector3.INF))


## Rules §8яб.8 (task 23): the sound of module `module`'s shot - its own in the
## presets' drum and the loop («Импульс» and the passives the wave's), the
## wave's for every one in the old drum (§4).
func shot_sound(module: StringName) -> StringName:
	if is_instance_valid(_drum) and _drum.is_legacy():
		return &"shot_wave"
	# Task 47.7b (Nos. 22-29): the chambers' own casts once their files are there.
	var cast: StringName = HERO_WORLD.MORE.CASTS.get(module, &"")
	if cast != &"" and not files.streams_of(cast).is_empty():
		return cast
	return SHOT_SOUNDS.get(module, &"shot_wave")


## Task 47.7 (the author's pick): «Синтез»'s core landed - its pull, 1.5 s long, ends
## in the blast (its shot the wave's).
func _on_throw_landed(kind: StringName, _at: Vector3) -> void:
	if kind == ModuleEffects.THROW_CORE:
		files.play(&"synth_shot")


## Rules §8яб.8: «Синтез»'s core blasts, 1.5 s after it landed.
func _on_core_blasted(_at: Vector3) -> void:
	files.play(&"synth_blast")


func _on_player_hit(hit: HitInfo) -> void:
	play(&"player_hit")
	# Task 47.7 (No. 103): a blow known by its tag, where its maker stands.
	if hit != null and HIT_SOUNDS.has(hit.tag) and is_instance_valid(hit.source) and hit.source is Node3D and (hit.source as Node3D).is_inside_tree():
		files.play(HIT_SOUNDS[hit.tag], (hit.source as Node3D).global_position)


func _on_player_died(_hit: HitInfo) -> void:
	play(&"player_death")
	files.play(&"hero_death")  # Task 47.7b, No. 7.


## Four outcomes of a shot of the drum, four sounds.
## The hero stunned: the stun's sound, but not for the drum's own hold after Q
## (rules §3а.3), which has the click.
func _on_player_stunned(_seconds: float) -> void:
	if Engine.get_physics_frames() == _step_frame:
		return
	play(&"stun")
	files.play(&"hero_stun")  # Task 47.7b, No. 11.


func _on_drum_fired(result: Dictionary) -> void:
	if result.get("outcome", &"") == &"step":
		_step_frame = Engine.get_physics_frames()
	# §8яу.12 (task 50): Q spins the drum before its shot - Q's sound with the shot's.
	if result.get("via", &"") == DrumController.VIA_Q:
		files.play(&"q_spin")
	match result.get("outcome", &""):
		&"module":
			play(&"drum_module")
			# §8яу.19: «Белый шум»'s discharge sounds by itself (screen_discharged: the cursed shot's).
			if result.get("module", ModuleDb.NONE) != &"white_noise":
				files.play(shot_sound(result.get("module", ModuleDb.NONE)))
		&"misfire":
			play(&"drum_misfire")
			files.play(&"misfire")
		&"skip", &"step":
			play(&"drum_skip")
			files.play(&"q_spin")
