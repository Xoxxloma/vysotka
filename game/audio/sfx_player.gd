## The recorded sounds of game/audio/sfx on the events of §13.8 (AudioDirector): variants (§13.3), limits and voice
## groups by priority (§13.4), position (§13.7), the dip under the drum's shot (§13.5), looped sounds on their owners,
## the room's ambience; each sound's level by its class (SfxLevels). With the Dummy driver only the books are kept.
class_name SfxPlayer
extends Node

## A KEPT sound (the hero's hurt) started - the music dips under it (AudioDirector -> MusicDirector.duck).
signal kept_played(id: StringName)

const DIR := "res://audio/sfx"
## id -> [group folder, bus, positional, level (linear, the `sfx/<id>` knob's default)];
## its files whatever of <id>_01.wav to _06 lie there (the numbers may have gaps).
const SOUNDS: Dictionary[StringName, Array] = {
	&"fist_swing": ["hero", AudioBuses.HERO, false, 0.5],
	&"fist_hit": ["hero", AudioBuses.HERO, false, 1.0],
	&"strike_uncharged": ["hero", AudioBuses.HERO, false, 0.9],
	&"dash": ["hero", AudioBuses.HERO, false, 0.55],
	# §8г.14: the click of his appearance at the dash's end.
	&"dash_appear": ["hero", AudioBuses.HERO, false, 0.55],
	&"hurt": ["hero", AudioBuses.HERO, false, 0.9],
	# Quieter than the rest (§13.8).
	&"charge_tick": ["drum", AudioBuses.HERO, false, 0.3],
	&"drum_ready": ["drum", AudioBuses.HERO, false, 0.6],
	&"shot_wave": ["drum", AudioBuses.HERO, false, 1.0],
	&"misfire": ["drum", AudioBuses.HERO, false, 0.8],
	&"q_spin": ["drum", AudioBuses.HERO, false, 0.7],
	&"cursed_next": ["drum", AudioBuses.HERO, false, 0.18],
	&"cursed_shot": ["drum", AudioBuses.HERO, false, 1.0],
	# §8яб.8: each active chamber's own shot (tools/sfx/p23_recipe.json).
	&"lunge_shot": ["drum", AudioBuses.HERO, false, 0.9],
	&"jam_shot": ["drum", AudioBuses.HERO, false, 0.8],
	&"bolt_shot": ["drum", AudioBuses.HERO, false, 0.9],
	&"casing_shot": ["drum", AudioBuses.HERO, false, 0.9],
	&"synth_shot": ["drum", AudioBuses.HERO, false, 0.9],
	&"synth_blast": ["drum", AudioBuses.HERO, false, 1.0],
	&"canister_shot": ["drum", AudioBuses.HERO, false, 0.9],
	&"ram_shot": ["drum", AudioBuses.HERO, false, 1.0],
	&"coupling_shot": ["drum", AudioBuses.HERO, false, 0.9],
	# §8яу.32: the rail's beam; the harpoon's shot, and its cable taut and reeled in as the hook pulls
	# (drum/reach_casts.gd).
	&"rail_shot": ["drum", AudioBuses.HERO, false, 0.9],
	&"harpoon_shot": ["drum", AudioBuses.HERO, false, 0.9],
	&"harpoon_pull": ["drum", AudioBuses.HERO, false, 0.9],
	&"spawn_mark": ["enemies", AudioBuses.WORLD, true, 0.55],
	&"creep_death": ["enemies", AudioBuses.ENEMIES, true, 0.8],
	&"shooter_burst": ["enemies", AudioBuses.ENEMIES, true, 0.7],
	&"brute_armor_hit": ["enemies", AudioBuses.ENEMIES, true, 0.9],
	&"brute_armor_break": ["enemies", AudioBuses.ENEMIES, true, 1.0],
	# §8ял.2: the hero in a welder's beam sizzles (tools/sfx/p31_recipe.json).
	&"welder_sizzle": ["enemies", AudioBuses.ENEMIES, true, 0.6],
	# §8ян.11: the kamikaze's blast, its own - not the synthesis core's (tools/sfx/p33_recipe.json).
	&"kamikaze_blast": ["enemies", AudioBuses.ENEMIES, true, 1.0],
	# §8яп.5: the shooter's bottle - its glass, its fire's whoosh (tools/sfx/p35_recipe.json).
	&"bottle_break": ["enemies", AudioBuses.ENEMIES, true, 0.85],
}
## §13.4: at once no more than this many of a sound (the enemies' frequent ones too).
const LIMITS: Dictionary[StringName, int] = {
	&"creep_death": 4, &"fist_hit": 3, &"shooter_burst": 2, &"welder_sizzle": 2,
	&"creep_windup": 2, &"creep_lunge": 2, &"creep_hit": 3, &"enemy_rise": 3, &"metal_knock": 2,
	&"brute_step": 2, &"rivet_hit": 3, &"chain_lash": 2, &"wet_steps": 1, &"knife_hit": 3,
	&"entry_knock": 2, &"phantom_appear": 2, &"enemy_stun": 3, &"copy_hit": 3,
	&"corps_windup": 2, &"corps_lunge": 2, &"corps_hit": 3, &"corps_death": 4, &"department_death": 4, &"violin_hit": 3, &"piano_step": 2,
}
## The enemies' sounds waiting for their files (EnemySfx).
const ENEMY := preload("res://audio/enemy_sfx.gd")
## The hero's, the drum's, the world's, the interface's, the psychosis'
## and the ambience's (MoreSfx).
const MORE := preload("res://audio/more_sfx.gd")
## §13.4: a room's ambience comes in and goes out over this long.
const AMBIENCE_FADE := 1.0
## §13.4: the positional voices by group - the spawns'
## marks, the enemies' blows, the deaths, the bosses' voices - each at most this
## many at once; short of voices the lowest priority gives way (_pick_voice).
const GROUPS: Dictionary[StringName, int] = {&"marks": 2, &"blows": 5, &"deaths": 4, &"things": 3, &"bosses": 6}
## The enemies and the things together, a boss apart: so many voices of them at once, the least important gives way.
const CROWD_VOICES := 6
const CROWD := &"crowd"
## The positional sounds of SOUNDS by group (ENEMY's name their own).
const GROUP_OF: Dictionary[StringName, StringName] = {
	&"spawn_mark": &"marks", &"creep_death": &"deaths", &"brute_armor_break": &"deaths", &"kamikaze_blast": &"deaths",
	&"shooter_burst": &"blows", &"brute_armor_hit": &"blows", &"welder_sizzle": &"blows", &"bottle_break": &"blows",
}
## Looped sounds at once in all, and of one id.
const LOOP_VOICES := 8
const LOOP_LIMIT := 2
## An enemy's sound is looked for in this many files at most.
const VARIANTS_MAX := 6
## The drum's shots: the others dip under them (§13.5).
const SHOTS: Array[StringName] = [
	&"shot_wave", &"cursed_shot", &"lunge_shot", &"jam_shot", &"bolt_shot", &"casing_shot",
	&"synth_throw", &"synth_shot", &"synth_blast", &"canister_shot", &"canister_burst", &"ram_shot", &"coupling_shot",
	&"rail_shot", &"harpoon_shot", &"harpoon_pull", &"harpoon_tug",
]
const FLAT_VOICES := 12
## GROUPS' voices in all.
const SPACE_VOICES := 20
## Positional voices: at their level within UNIT_SIZE metres of the hero (a boss's - his hall is wide - within
## BOSS_UNIT_SIZE), quieter farther, gone past MAX_DISTANCE.
const UNIT_SIZE := 5.0
const BOSS_UNIT_SIZE := 9.0
const MAX_DISTANCE := 45.0
const TUNING: Dictionary[StringName, float] = {
	&"audio/variant_pitch": 0.05,
	&"audio/variant_db": 1.5,
	&"audio/drum_duck_sec": 0.15,
	&"audio/drum_duck_db": -9.0,
	&"audio/merge_sec": 0.08,
	&"audio/far_m": 12.0,
	## The rooms' ambience under a fight and out of one.
	&"audio/amb_fight_db": -25.0,
	&"audio/amb_calm_db": -17.0,
	## A step's pitch within ±6 % (the others' audio/variant_pitch).
	&"steps/pitch": 0.06,
	## The fight's sounds this much under their level (fight_db()).
	&"audio/fight_db": -4.0,
	## An enemy's or a thing's sound again within `repeat_sec`: so much quieter each time, `repeat_max_db` at most.
	&"audio/repeat_sec": 0.5,
	&"audio/repeat_db": -3.0,
	&"audio/repeat_max_db": -9.0,
}
## Each sound's default level by its class (written by tools/audio/levels.py).
const LEVEL_TABLE := preload("res://audio/sfx_levels.gd")
## The sounds no shot dips and whose voice no later sound takes: the hero's hurt must always be heard.
const KEPT: Array[StringName] = [&"hurt"]

var _streams: Dictionary[StringName, Array] = {}
var _last_variant: Dictionary[StringName, int] = {}
var _flat: Array[AudioStreamPlayer] = []
var _space: Array[AudioStreamPlayer3D] = []
## Per voice (flat first, then the positional ones): the sound, its own volume
## (dB, before a dip), when it ends (silent books) and when it was started.
var _sound_of: Array[StringName] = []
var _base_db: Array[float] = []
var _ends_at: Array[float] = []
var _order: Array[int] = []
var _next_order: int = 0
var _listener: AudioListener3D
var _silent: bool = false
## Unscaled seconds (a hit-stop slows the game's time, not the sound's).
var _clock: float = 0.0
var _duck_left: float = 0.0
var _rng := RandomNumberGenerator.new()
var _counts: Dictionary[StringName, int] = {}
## The frame a flat sound last started: one punch over five enemies is one sound.
var _last_frame: Dictionary[StringName, int] = {}
## The last sound started: {id, variant, pitch, db, voice, positional}.
var _last: Dictionary = {}
## The looped sounds on: {id, owner (weakref), player (weakref)}.
var _loops: Array[Dictionary] = []
## Per voice: its sound's priority and voice group (§13.4, the positional ones').
var _priority: Array[int] = []
var _group_of: Array[StringName] = []
## When an id last started (unscaled seconds): an enemy's at once merge (_merges), one soon after is quieter.
var _last_at: Dictionary[StringName, float] = {}
## How many times in a row it came within `audio/repeat_sec`.
var _repeats: Dictionary[StringName, int] = {}
## A fight on (AudioDirector's, the drum's combat): the ambience's loops under it.
var _fight: bool = false
## The ambience's loops: id -> {player, fade (0..1), out (fading away)}.
var _ambience: Dictionary[StringName, Dictionary] = {}
## The seconds the loops going now go out over.
var _ambience_out: float = AMBIENCE_FADE
## The hero the listener rides: the group read once and again on a change (§11.2).
var _heroes: GroupList


func _ready() -> void:
	name = "SfxPlayer"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_heroes = GroupList.new(get_tree(), Groups.PLAYER)
	for key: StringName in TUNING:
		tune(key)
	for id: StringName in SOUNDS:
		level(id)
	_silent = AudioServer.get_driver_name() == AudioBuses.SILENT_DRIVER
	AudioBuses.ensure()
	_rng.randomize()
	for id: StringName in SOUNDS:
		_streams[id] = files_of(id)
	# The enemies' sounds there are now; their knobs come with their files.
	for table: Dictionary in [ENEMY.SOUNDS, MORE.SOUNDS]:
		for id: StringName in table:
			_streams[id] = files_of(id)
			if not _streams[id].is_empty():
				level(id)
	for i: int in FLAT_VOICES:
		var voice := AudioStreamPlayer.new()
		voice.name = "Flat%d" % i
		add_child(voice)
		_flat.append(voice)
	for i: int in SPACE_VOICES:
		var voice := AudioStreamPlayer3D.new()
		voice.name = "Space%d" % i
		_place_voice(voice)
		add_child(voice)
		_space.append(voice)
	for i in FLAT_VOICES + SPACE_VOICES:
		_sound_of.append(&"")
		_base_db.append(0.0)
		_ends_at.append(0.0)
		_order.append(0)
		_priority.append(0)
		_group_of.append(&"")
	_listener = AudioListener3D.new()
	_listener.name = "Listener"
	add_child(_listener)
	_listener.make_current()


func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.0001)
	_clock += real
	if _duck_left > 0.0:
		_duck_left = maxf(_duck_left - real, 0.0)
		if _duck_left <= 0.0:
			_apply_duck(false)
	_follow_hero()
	_duck_ambience(real)


func _exit_tree() -> void:
	for voice: AudioStreamPlayer in _flat:
		voice.stop()
	for voice: AudioStreamPlayer3D in _space:
		voice.stop()
	for loop: Dictionary in _loops:
		var player := (loop["player"] as WeakRef).get_ref() as Node
		if player != null:
			player.queue_free()
	_loops.clear()


func tune(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The level of a sound, 0-1 (`sfx/<id>`).
func level(id: StringName) -> float:
	return level_of(id)


## The same for a sound that plays past this player (a scene of the story).
static func level_of(id: StringName) -> float:
	return Tuning.f(StringName("sfx/%s" % id), float(LEVEL_TABLE.LEVELS.get(id, entry(id)[4])))


## `id`'s step under its level (dB) - `audio/fight_db` for a fight's
## sound (LEVEL_TABLE.FIGHT), none for the rest and for KEPT.
func fight_db(id: StringName) -> float:
	return tune(&"audio/fight_db") if LEVEL_TABLE.FIGHT.has(id) and not KEPT.has(id) else 0.0


## `id` as it plays (dB), before its variant's spread and a dip: its level and its
## fight_db().
func heard_db(id: StringName) -> float:
	return linear_to_db(maxf(level(id), 0.0001)) + fight_db(id)


## A sound's row: [group folder, variants, bus, positional, level, voice group,
## the id of its files] - SOUNDS' or ENEMY's (an enemy's: VARIANTS_MAX files
## looked for, or the files of the sound it borrows - the hero's or another enemy's); [] for none.
static func entry(id: StringName) -> Array:
	if SOUNDS.has(id):
		var own: Array = SOUNDS[id]
		return [own[0], VARIANTS_MAX, own[1], own[2], own[3], GROUP_OF.get(id, &""), id]
	if MORE.SOUNDS.has(id):
		var more: Array = MORE.SOUNDS[id]
		return [more[0], VARIANTS_MAX, more[1], more[2], more[3], more[4], id]
	if not ENEMY.SOUNDS.has(id):
		return []
	var row: Array = ENEMY.SOUNDS[id]
	var files := StringName(row[4]) if not String(row[4]).is_empty() else id
	# §13.4: a windup's or a step's level its blow's, WINDUP_DB under it.
	var gain: float = row[2]
	if ENEMY.WINDUP_OF.has(id) and not entry(ENEMY.WINDUP_OF[id]).is_empty():
		gain = float(entry(ENEMY.WINDUP_OF[id])[4]) * db_to_linear(ENEMY.WINDUP_DB)
	if SOUNDS.has(files):
		return [SOUNDS[files][0], VARIANTS_MAX, row[1], true, gain, row[3], files]
	return ["enemies", VARIANTS_MAX, row[1], true, gain, row[3], files if ENEMY.SOUNDS.has(files) else id]


## The files a sound looks for: res://audio/sfx/<group>/<id>_01.wav to _06
## (VARIANTS_MAX); those that lie there are its variants.
static func paths_of(id: StringName) -> PackedStringArray:
	var out := PackedStringArray()
	var row := entry(id)
	if row.is_empty():
		return out
	for n in int(row[1]):
		out.append("%s/%s/%s_%02d.wav" % [DIR, row[0], row[6], n + 1])
	return out


## The streams of a sound that are there (a clone with no LFS has none).
func streams_of(id: StringName) -> Array:
	return _streams.get(id, [])


## How many times `id` was played since this player came.
func play_count(id: StringName) -> int:
	return _counts.get(id, 0)


## Voices of `id` sounding now (with the silent driver: that would be sounding).
func playing(id: StringName) -> int:
	var count := 0
	for index: int in _sound_of.size():
		if _sound_of[index] == id and _busy(index):
			count += 1
	return count


## Unscaled seconds since it came (the reverb's float runs on it).
func clock() -> float:
	return _clock


## True while the others dip under a shot of the drum.
func is_ducking() -> bool:
	return _duck_left > 0.0


## Plays `id`: a variant of it, at `at` for a positional one (where it is
## heard from); the others dip under a shot of the drum. False when it has no
## file, is muted or is at its limit.
func play(id: StringName, at: Vector3 = Vector3.INF) -> bool:
	var streams := streams_of(id)
	if streams.is_empty():
		return false
	var row := entry(id)
	var placed: bool = row[3]
	var group: StringName = row[5]
	var bus: StringName = row[2]
	var gain := level(id)
	if gain <= 0.001 or not _may_start(id, placed, at):
		return false
	var positional := placed and at != Vector3.INF
	var priority := ENEMY.priority_of(id, group)
	var index := _pick_voice(positional, group, priority)
	if index < 0:
		return false
	_last_frame[id] = Engine.get_process_frames()
	var again := _repeat_db(id, group, priority)
	_last_at[id] = _clock
	var variant := _pick_variant(id, streams.size())
	var stream: AudioStream = streams[variant]
	var spread := tune(&"audio/variant_db")
	var db := linear_to_db(gain) + fight_db(id) + again + _rng.randf_range(-spread, spread)
	var pitch := 1.0 + _rng.randf_range(-1.0, 1.0) * tune(&"steps/pitch" if String(id).begins_with("step_") else &"audio/variant_pitch")
	_take_voice(index, id, priority, group, db)
	var ducked := SHOTS.has(id)
	if ducked:
		_duck_left = tune(&"audio/drum_duck_sec")
	var dip := tune(&"audio/drum_duck_db") if _duck_left > 0.0 and not ducked and not KEPT.has(id) else 0.0
	_counts[id] = play_count(id) + 1
	if positional:
		_start_space(index, stream, bus, db + dip, pitch, at)
	else:
		_start_flat(index, stream, bus, db + dip, pitch)
	_ends_at[index] = _clock + stream.get_length() / pitch
	_last = {"id": id, "variant": variant, "pitch": pitch, "db": db, "voice": index, "positional": positional}
	if ducked:
		_apply_duck(true)
	if KEPT.has(id):
		kept_played.emit(id)
	return true


## A positional voice's falling off with the distance; its sound as bright however quiet it is (the engine's
## filter takes the highs off by the voice's gain, a near quiet sound's too).
func _place_voice(voice: AudioStreamPlayer3D) -> void:
	voice.unit_size = UNIT_SIZE
	voice.max_distance = MAX_DISTANCE
	voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	voice.attenuation_filter_db = 0.0


## A positional voice at `db`, no louder near: the engine lifts a sound nearer than unit_size by the same law it
## dims a farther one by (13 dB at 2 m of 9), up to max_db.
func _set_space_db(voice: AudioStreamPlayer3D, db: float) -> void:
	voice.volume_db = db
	voice.max_db = db


## The same enemy's, boss's or thing's sound again within `audio/repeat_sec`: `audio/repeat_db` for each in a row.
## None for a warning and a hit on the hero: each of them is heard.
func _repeat_db(id: StringName, group: StringName, priority: int) -> float:
	if group == &"" or priority == ENEMY.TOLD or ENEMY.is_warning(id):
		return 0.0
	var since: float = _clock - _last_at.get(id, -INF)
	_repeats[id] = _repeats.get(id, 0) + 1 if since < tune(&"audio/repeat_sec") else 0
	return maxf(tune(&"audio/repeat_db") * _repeats[id], tune(&"audio/repeat_max_db"))


## False when `id` may not start now: at its LIMITS, already started this frame (a flat one),
## merged into the same enemy sound just before, or a windup too far from the hero.
func _may_start(id: StringName, placed: bool, at: Vector3) -> bool:
	if LIMITS.has(id) and playing(id) >= LIMITS[id]:
		return false
	if not placed and _last_frame.get(id, -1) == Engine.get_process_frames():
		return false
	# §13.4: an enemy's id at once merges into one; a windup or a
	# step far from the hero is not heard.
	if _merges(id) and _clock - _last_at.get(id, -INF) < tune(&"audio/merge_sec"):
		return false
	if ENEMY.WINDUP_OF.has(id) and at != Vector3.INF and at.distance_to(_listener.global_position) > tune(&"audio/far_m"):
		return false
	return true


## True for an enemy's sound (§13.4): the same one at once is heard as one.
func _merges(id: StringName) -> bool:
	return ENEMY.SOUNDS.has(id) or MORE.SOUNDS.has(id)


## Voice `index` is `id`'s now: the newest, of its priority, group and own level.
func _take_voice(index: int, id: StringName, priority: int, group: StringName, db: float) -> void:
	_next_order += 1
	_order[index] = _next_order
	_sound_of[index] = id
	_priority[index] = priority
	_group_of[index] = group if GROUPS.has(group) else &"blows"
	_base_db[index] = db


func _start_flat(index: int, stream: AudioStream, bus: StringName, db: float, pitch: float) -> void:
	var voice := _flat[index]
	voice.stream = stream
	voice.bus = bus
	voice.volume_db = db
	voice.pitch_scale = pitch
	if not _silent:
		voice.play()


func _start_space(index: int, stream: AudioStream, bus: StringName, db: float, pitch: float, at: Vector3) -> void:
	var voice := _space[index - FLAT_VOICES]
	voice.stream = stream
	voice.bus = bus
	voice.unit_size = BOSS_UNIT_SIZE if _group_of[index] == ENEMY.BOSSES else UNIT_SIZE
	_set_space_db(voice, db)
	voice.pitch_scale = pitch
	voice.global_position = at
	if not _silent:
		voice.play()


## The last sound started: {id, variant, pitch, db (its own, before a dip),
## voice, positional}; empty before the first.
func last_played() -> Dictionary:
	return _last.duplicate()


## The player of voice `index` (flat ones first, then the positional ones).
func voice(index: int) -> Node:
	return _flat[index] if index < FLAT_VOICES else _space[index - FLAT_VOICES]


func listener() -> AudioListener3D:
	return _listener


func _pick_variant(id: StringName, count: int) -> int:
	if count <= 1:
		return 0
	var last: int = _last_variant.get(id, -1)
	var pick := _rng.randi_range(0, count - 2)
	if pick >= last and last >= 0:
		pick += 1
	_last_variant[id] = pick
	return pick


## A voice for a sound: a flat one - a free one, else the one started longest ago.
## A positional one of `group` (the blows' by default) at `priority` (§13.4): its
## group at its GROUPS' many takes its own group's lowest and oldest, if no higher; the crowd at CROWD_VOICES its;
## else a free voice; else the lowest and oldest of all, if no higher; -1: none,
## the sound gives way.
func _pick_voice(positional: bool, group: StringName = &"", priority: int = 3) -> int:
	if positional:
		var own: StringName = group if GROUPS.has(group) else &"blows"
		var held := 0
		var crowd := 0
		for index: int in range(FLAT_VOICES, FLAT_VOICES + SPACE_VOICES):
			if _busy(index):
				held += int(_group_of[index] == own)
				crowd += int(_group_of[index] != ENEMY.BOSSES)
		if held >= GROUPS[own]:
			return _lowest(priority, own)
		if own != ENEMY.BOSSES and crowd >= CROWD_VOICES:
			return _lowest(priority, CROWD)
		for index: int in range(FLAT_VOICES, FLAT_VOICES + SPACE_VOICES):
			if not _busy(index):
				return index
		return _lowest(priority, &"")
	# A flat one: a free voice, else the oldest - not a KEPT one's while another is there.
	var oldest := -1
	var oldest_of_all := 0
	for index: int in FLAT_VOICES:
		if not _busy(index):
			return index
		if _order[index] < _order[oldest_of_all]:
			oldest_of_all = index
		if not KEPT.has(_sound_of[index]) and (oldest == -1 or _order[index] < _order[oldest]):
			oldest = index
	return oldest if oldest != -1 else oldest_of_all


## The busy positional voice (of `group`; CROWD: any but a boss's; &"" any) of the lowest priority and the
## oldest among those - if its priority is no higher than `priority`; else -1.
func _lowest(priority: int, group: StringName) -> int:
	var found := -1
	for index: int in range(FLAT_VOICES, FLAT_VOICES + SPACE_VOICES):
		var own := _group_of[index]
		var asked := own != ENEMY.BOSSES if group == CROWD else group == &"" or own == group
		if not _busy(index) or not asked:
			continue
		if found < 0 or _priority[index] < _priority[found] or (_priority[index] == _priority[found] and _order[index] < _order[found]):
			found = index
	return found if found >= 0 and _priority[found] <= priority else -1


## §13.4: a fight on or off (AudioDirector): the ambience's loops under it.
func set_fight(on: bool) -> void:
	_fight = on


## The room's ambience - `ids` loop (a variant at random each
## time), the others go; each comes in over AMBIENCE_FADE and goes out over `out_sec`. An id with no
## file is left out.
func set_ambience(ids: Array[StringName], out_sec: float = AMBIENCE_FADE) -> void:
	_ambience_out = maxf(out_sec, 0.01)
	for id in _ambience:
		_ambience[id]["out"] = not ids.has(id)
	for id: StringName in ids:
		var streams := streams_of(id)
		if _ambience.has(id) or streams.is_empty():
			continue
		var player := AudioStreamPlayer.new()
		player.name = "Ambience_%s" % id
		player.bus = entry(id)[2]
		player.stream = looped(streams[_rng.randi_range(0, streams.size() - 1)])
		player.volume_db = -80.0
		add_child(player)
		if not _silent:
			player.play()
		_ambience[id] = {"player": player, "fade": 0.0, "out": false}
		_counts[id] = play_count(id) + 1
	_duck_ambience(0.0)


## The ambience's loops on now (fading out ones not).
func ambience() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in _ambience:
		if not _ambience[id]["out"]:
			out.append(id)
	return out


## The ambience's loops at their level, `audio/amb_fight_db` or `audio/amb_calm_db`
## under it, faded in (AMBIENCE_FADE) or out (set_ambience's `out_sec`); one faded out goes.
func _duck_ambience(delta: float = 0.0) -> void:
	var dip := tune(&"audio/amb_fight_db") if _fight else tune(&"audio/amb_calm_db")
	for id: StringName in _ambience.keys():
		var one: Dictionary = _ambience[id]
		var step := -delta / _ambience_out if one["out"] else delta / AMBIENCE_FADE
		one["fade"] = clampf(float(one["fade"]) + step, 0.0, 1.0)
		var player := one["player"] as AudioStreamPlayer
		if one["out"] and float(one["fade"]) <= 0.0:
			player.queue_free()
			_ambience.erase(id)
			continue
		player.volume_db = linear_to_db(maxf(level(id), 0.0001)) + dip + linear_to_db(maxf(float(one["fade"]), 0.0001))


func _busy(index: int) -> bool:
	if _silent:
		return _clock < _ends_at[index]
	if index < FLAT_VOICES:
		return _flat[index].playing
	return _space[index - FLAT_VOICES].playing


## The voices sounding that are no shot dip (or come back).
func _apply_duck(on: bool) -> void:
	var dip := tune(&"audio/drum_duck_db") if on else 0.0
	for index: int in _sound_of.size():
		if SHOTS.has(_sound_of[index]) or KEPT.has(_sound_of[index]) or not _busy(index):
			continue
		if index < FLAT_VOICES:
			_flat[index].volume_db = _base_db[index] + dip
		else:
			_set_space_db(_space[index - FLAT_VOICES], _base_db[index] + dip)


## The listener on the hero, turned as the camera looks: left and right as on screen.
func _follow_hero() -> void:
	if not is_inside_tree():
		return
	var hero := _heroes.first() as Node3D
	var camera := get_viewport().get_camera_3d() if get_viewport() != null else null
	if hero == null:
		return
	var basis := camera.global_basis if camera != null else Basis.IDENTITY
	_listener.global_transform = Transform3D(basis, hero.global_position)


## The recordings of `id` that are there.
static func files_of(id: StringName) -> Array[AudioStream]:
	var out: Array[AudioStream] = []
	for path in paths_of(id):
		if ResourceLoader.exists(path):
			var stream := load(path) as AudioStream
			if stream != null:
				out.append(stream)
	return out


## Plays `id` looped on `owner` - it follows it and goes with it; the
## same id on the same owner once. False with no file, muted, LOOP_LIMIT of it on
## or LOOP_VOICES in all.
func start_loop(id: StringName, owner: Node3D) -> bool:
	_drop_ended_loops()
	var streams := streams_of(id)
	if streams.is_empty() or not is_instance_valid(owner) or not owner.is_inside_tree() or looping_on(id, owner):
		return false
	var gain := level(id)
	if gain <= 0.001 or looping(id) >= LOOP_LIMIT or _loops.size() >= LOOP_VOICES:
		return false
	var player := AudioStreamPlayer3D.new()
	player.name = "Loop_%s" % id
	player.stream = looped(streams[0])
	player.bus = entry(id)[2]
	_place_voice(player)
	_set_space_db(player, linear_to_db(gain) + fight_db(id))
	owner.add_child(player)
	if not _silent:
		player.play()
	_loops.append({"id": id, "owner": weakref(owner), "player": weakref(player)})
	_counts[id] = play_count(id) + 1
	return true


## Stops the loop `id` on `owner` (&"" every one of its).
func stop_loop(id: StringName, owner: Node3D) -> void:
	for loop: Dictionary in _loops:
		if (loop["owner"] as WeakRef).get_ref() == owner and (id == &"" or loop["id"] == id):
			var player := (loop["player"] as WeakRef).get_ref() as Node
			if player != null:
				player.queue_free()
			loop["stopped"] = true
	_drop_ended_loops()


## The loops of `id` on now.
func looping(id: StringName) -> int:
	_drop_ended_loops()
	return _loops.filter(func(loop: Dictionary) -> bool: return loop["id"] == id).size()


## True while `id` loops on `owner`.
func looping_on(id: StringName, owner: Node3D) -> bool:
	_drop_ended_loops()
	return _loops.any(func(loop: Dictionary) -> bool: return loop["id"] == id and (loop["owner"] as WeakRef).get_ref() == owner)


## The loops whose player or owner is gone (it went with its owner) out of the books.
func _drop_ended_loops() -> void:
	_loops = _loops.filter(func(loop: Dictionary) -> bool:
		var player := (loop["player"] as WeakRef).get_ref() as Node
		return not loop.get("stopped", false) and player != null and not player.is_queued_for_deletion() and (loop["owner"] as WeakRef).get_ref() != null)


## A copy of `stream` looped over the whole of it.
static func looped(stream: AudioStream) -> AudioStream:
	var wav := stream as AudioStreamWAV
	if wav == null:
		return stream
	var copy := wav.duplicate() as AudioStreamWAV
	copy.loop_mode = AudioStreamWAV.LOOP_FORWARD
	copy.loop_begin = 0
	copy.loop_end = int(wav.get_length() * wav.mix_rate)
	return copy
