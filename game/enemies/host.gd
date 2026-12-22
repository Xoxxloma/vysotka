## Rules §8яе.2 (the author's plan 26, step 11; D-078): the Host of tier 3 - a
## presenter's hologram on the studio's stage (Exo Red under the hologram's
## shader of task 13, taller than a man), behind the ramp. He never strikes, and
## nothing of the hero's touches him: blows and shots go through, no damage (no
## hurtbox of the world; whatever reaches his health directly is refused). His
## «РЕЙТИНГ» - his health, 100 - is the boss's bar at the bottom, marked in four;
## each of his copies killed takes `host/copy_damage` 25 off it; four copies (the
## waves 1 + 1 + 2 at host/copy_scale_1..3) - his fall (`fell`), the arena's end.
## Between the waves «news» on the studio's board (LED_T3_*, `host/news_sec`): the
## intruder caught already. The audience (§8яе.6): a copy's hit on the hero lights
## «АПЛОДИСМЕНТЫ», a copy's death «ТИШИНА В СТУДИИ». In the room's count (the drum
## works); never moves, is pushed, grabbed, stunned or an elite.
class_name Host
extends Enemy

signal fell(host: Host)
## A wave of copies called: its number (1..3) and its copies.
signal wave_called(index: int, copies: Array)

const ROLE := &"host"
const SCENE := "res://enemies/host.tscn"
const TUNING: Dictionary[StringName, float] = {
	## His «РЕЙТИНГ» (his health); a copy killed takes this much off it.
	&"host/rating": 100.0,
	&"host/copy_damage": 25.0,
	## §8яе.3: the waves' copies' strength - what their blows and shots do of the hero's.
	&"host/copy_scale_1": 0.5,
	&"host/copy_scale_2": 0.75,
	&"host/copy_scale_3": 0.75,
	## A copy's health at strength 1 (a boss's number, x its strength: 500 / 750).
	&"host/copy_hp": 1000.0,
	## The pace of an enemy: the series' windup; a cast's red warning (slice B).
	&"host/copy_windup": 0.4,
	&"host/copy_warn": 0.5,
	&"host/copy_speed": 5.0,
	## After its dash it stands this long (the hero's window).
	&"host/copy_dash_window": 1.0,
	## §8яе.4-5 (slice C): the lie's chance while an antenna stands; the strong strikes an antenna takes.
	&"host/fake_chance": 0.35,
	&"host/antenna_hits": 3.0,
	## §8яе.5: a copy flung or thrown into an antenna is stunned this long (as by a barrel).
	&"host/antenna_stun": 1.5,
	## Between the waves: the news on the board this long.
	&"host/news_sec": 3.0,
	## The audience's boards' words stay this long.
	&"host/applause_sec": 1.5,
}
## His waves: how many copies each brings (their strength host/copy_scale_<n>).
const WAVES: Array[int] = [1, 1, 2]
## The only blow his health takes: a copy killed (its tag).
const RATING_TAG := &"host_rating"
const BAR_TITLE := &"HOST_BAR"
const NEWS_PATTERN := "LED_T3_%d"
const APPLAUSE := &"LED_HOST_APPLAUSE"
const SILENCE := &"LED_HOST_SILENCE"
## His figure: the presenter of task 13's ads, this many times a man's height.
const FIGURE_SCALE := 1.3
const FIGURE_HEIGHT := 1.8
## His draws' seed while the run has given him none (seed_with): never the clock or the
## instance, so a run and a test replay. His copies' seeds come from his.
const DEFAULT_SEED := 2705

## The studio's (the director's): call_copies(strengths: Array[float]) -> Array
## (the copies sent in, in the room's count).
var call_copies: Callable
## The run's (the director's): copy_drum() -> CopyDrum - the hero's drum now as a copy's (§8яе.3); none -
## a copy's drum empty.
var copy_drum: Callable
## His entrance (slice C) holds him: nothing called.
var held: bool = false
## The wave now (0 none yet; 1..3), the copies of it alive, killed in all.
var wave: int = 0
var copies: Array[HostCopy] = []
var killed: int = 0
var news_shown: Array[String] = []
var _news_left: float = -1.0
var _applause_left: float = 0.0
var _down: bool = false
## True once in the tree (_ready): before it, and freed without one, the bar is not its to tell.
var _bar_told: bool = false
var _figure: Node3D
var _news_rng := RandomNumberGenerator.new()
var _seed: int = DEFAULT_SEED
## §8яе.5: his broadcast antennas (the director's, at the studio's spots).
var antennas: Array[HostAntenna] = []
## §8яе.8: the arena's record (RunLog's result["host"]): its waves {index, strength,
## copies, t}, the copies' shots {wave, module, class, lied, inside, t}, the antennas
## broken {how, t}, the fight's seconds (fight_sec, at his fall).
var record: Dictionary = {"waves": [], "shots": [], "antennas_broken": [], "fight_sec": -1.0}
var _age: float = 0.0


func _init() -> void:
	role = ROLE


func _ready() -> void:
	super._ready()
	# The critic's look at slice A: in the room's count (the wave director's) but no
	# target - not in the enemies' group, which the drum's choices (ModuleEffects
	# ._targets: «Разрядник» struck the stage's glass), the grab and the rest scan.
	remove_from_group(Groups.ENEMIES)
	separation_enabled = false
	knockback_scale = 0.0
	# §8яе.2: blows and shots go through him - his hurtbox in no layer of the world
	# (its script puts it on the enemies' in its own ready).
	if hurtbox != null:
		hurtbox.collision_layer = 0
		hurtbox.set_deferred(&"monitorable", false)
	if health != null:
		health.pre_hit = _pre_hit
		health.changed.connect(func(_hp: float, _max: float) -> void: _tell_bar())
	seed_with(_seed)
	_dress()
	_bar_told = true
	_tell_bar()
	if not Events.player_hit.is_connected(_on_player_hit):
		Events.player_hit.connect(_on_player_hit)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _bar_told:
		Events.boss_bar_changed.emit("", -1.0, false, PackedFloat32Array())


func _exit_tree() -> void:
	if Events.player_hit.is_connected(_on_player_hit):
		Events.player_hit.disconnect(_on_player_hit)


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func _max_hp() -> float:
	return tuned(&"host/rating")


func _knockback_scale() -> float:
	return 0.0


func _strike_knockback_scale() -> float:
	return 0.0


func apply_knockback(_impulse: Vector3) -> void:
	pass


func stun(_seconds: float) -> void:
	pass


func make_elite() -> void:
	pass


func stops_thrown() -> bool:
	return true


## §8яу.42: a boss's own body - the ladder's «Злые» only (Enemy.is_boss_body).
func is_boss_body() -> bool: return true


func is_active() -> bool:
	return not _down and super.is_active()


func is_fallen() -> bool:
	return _down


## The strength of wave `index` (1..3)'s copies.
static func wave_strength(index: int) -> float:
	return tuned(StringName("host/copy_scale_%d" % clampi(index, 1, WAVES.size())))


## §8яе.2: nothing but a copy's death reaches his rating.
func _pre_hit(hit: HitInfo) -> bool:
	return not _down and hit != null and hit.tag == RATING_TAG


func _tick(delta: float) -> void:
	move_velocity = Vector3.ZERO
	_age += delta
	if _applause_left > 0.0:
		_applause_left -= delta
		if _applause_left <= 0.0:
			_board(StudioRoom.applause_of(_arena_node()), "")
	if held or _down:
		return
	var alive: Array[HostCopy] = []
	for copy in copies:
		if is_instance_valid(copy) and not copy.health.is_dead():
			alive.append(copy)
	copies = alive
	if not copies.is_empty():
		return
	if wave >= WAVES.size():
		return
	if wave == 0:
		_call_wave()
		return
	if _news_left < 0.0:
		# §8яе.5: all three antennas down - no more news (the board dark), the same pause.
		if standing().is_empty() and not antennas.is_empty():
			_news_left = tuned(&"host/news_sec")
			return
		_tell_news()
		return
	_news_left -= delta
	if _news_left <= 0.0:
		_news_left = -1.0
		_board(StudioRoom.news_of(_arena_node()), "")
		_call_wave()


## His draws (the news) and his copies' (their lies) by the run's seed (RunDirector, as
## he comes): the same seed, the same broadcast.
func seed_with(value: int) -> void:
	_seed = value
	_news_rng.seed = hash([value, &"host_news"])


## The next wave of copies, through the director.
func _call_wave() -> void:
	wave += 1
	var strengths: Array[float] = []
	for index in WAVES[wave - 1]:
		strengths.append(wave_strength(wave))
	var sent: Array = call_copies.call(strengths) if call_copies.is_valid() else []
	# §8яе.3: «со сборкой игрока» - each copy the hero's drum as its wave begins.
	for index in sent.size():
		var copy: Variant = sent[index]
		if copy is HostCopy:
			(copy as HostCopy).seed_with(hash([_seed, wave, index]))
			(copy as HostCopy).drum = copy_drum.call() if copy_drum.is_valid() else CopyDrum.new()
			(copy as HostCopy).host = self
			(copy as HostCopy).decide_lie()
			copies.append(copy as HostCopy)
			(copy as HostCopy).health.died.connect(_on_copy_died.bind(copy), CONNECT_ONE_SHOT)
	(record["waves"] as Array).append({"index": wave, "strength": wave_strength(wave), "copies": sent.size(), "t": snappedf(_age, 0.01)})
	wave_called.emit(wave, sent)
	# The room's line: «Студия · волна N/3» (Events: its index from 0).
	Events.wave_started.emit(wave - 1, WAVES.size())


## §8яе.5: an antenna of his put up (the director's).
func add_antenna(antenna: HostAntenna) -> void:
	if antenna == null or antennas.has(antenna):
		return
	antennas.append(antenna)
	antenna.health.died.connect(func(_hit: HitInfo) -> void:
		(record["antennas_broken"] as Array).append({"how": antenna.broken_by, "t": snappedf(_age, 0.01)})
		if standing().is_empty():
			_board(StudioRoom.news_of(_arena_node()), ""))


## His antennas still standing (§8яе.4: while one stands, the icons may lie).
func standing() -> Array[HostAntenna]:
	var out: Array[HostAntenna] = []
	for antenna in antennas:
		if is_instance_valid(antenna) and not antenna.broken and not antenna.health.is_dead():
			out.append(antenna)
	return out


## A copy's shot for the record (§8яе.8).
func note_shot(entry: Dictionary) -> void:
	var shot := entry.duplicate()
	shot["wave"] = wave
	shot["t"] = snappedf(_age, 0.01)
	(record["shots"] as Array).append(shot)


## §8яе.2: a copy killed - the rating down by host/copy_damage; the audience silent.
func _on_copy_died(_hit: HitInfo, _copy: HostCopy) -> void:
	if _down:
		return
	killed += 1
	_applause(SILENCE)
	var drop := HitInfo.make(tuned(&"host/copy_damage"), HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, RATING_TAG)
	drop.true_damage = true
	health.apply_hit(drop)


## §8яе.6: a copy's hit on the hero lights the applause.
func _on_player_hit(hit: HitInfo) -> void:
	if hit != null and hit.source is HostCopy and not _down:
		_applause(APPLAUSE)


func _applause(key: StringName) -> void:
	# Task 47.7 (No. 134): the studio's audience - its applause, its silence.
	Events.sfx.emit(&"host_applause" if key == APPLAUSE else &"host_silence", global_position)
	_board(StudioRoom.applause_of(_arena_node()), Strings.of(key))
	_applause_left = tuned(&"host/applause_sec")


## §8яе.2: the news between the waves (one of LED_T3_*, never the same twice), shown whole.
func _tell_news() -> void:
	_news_left = tuned(&"host/news_sec")
	var keys := LedBoard.numbered(NEWS_PATTERN)
	if keys.is_empty():
		return
	var pick := keys[_news_rng.randi_range(0, keys.size() - 1)]
	for i in keys.size():
		if not news_shown.has(Strings.of(pick)):
			break
		pick = keys[(keys.find(pick) + 1) % keys.size()]
	var text := Strings.of(pick)
	news_shown.append(text)
	_board(StudioRoom.news_of(_arena_node()), text)


func _board(board: LedBoard, text: String) -> void:
	if board != null:
		board.show_still(text)


func _arena_node() -> Node:
	return get_tree().get_first_node_in_group(Groups.ARENA) if is_inside_tree() else null


## His fall (§8яе.2): the figure out, the bar gone; the director ends the arena (fell).
func _die(_hit: HitInfo) -> void:
	_down = true
	record["fight_sec"] = snappedf(_age, 0.01)
	_interrupt()
	stop()
	collision_layer = 0
	collision_mask = 0
	if _figure != null:
		_figure.visible = false
	if _bar_told:
		Events.boss_bar_changed.emit("", -1.0, false, PackedFloat32Array())
	if Events.player_hit.is_connected(_on_player_hit):
		Events.player_hit.disconnect(_on_player_hit)
	fell.emit(self)


## The HUD's bar «РЕЙТИНГ»: his health over its full, marked in four.
func _tell_bar() -> void:
	if not _bar_told or health == null:
		return
	if _down:
		Events.boss_bar_changed.emit("", -1.0, false, PackedFloat32Array())
		return
	Events.boss_bar_changed.emit(Strings.of(BAR_TITLE), health.hp / maxf(health.max_hp, 1.0), false, PackedFloat32Array([0.75, 0.5, 0.25]))


## His figure: task 13's presenter (Exo Red) under the hologram's shader, taller
## than a man; a grey stand-in with no art.
func _dress() -> void:
	if visual == null:
		return
	var model := ArtModel.load_scene(Hologram.FIGURE_SCENE) if ResourceLoader.exists(Hologram.FIGURE_SCENE) else null
	if model == null:
		return
	_figure = Node3D.new()
	_figure.name = "Figure"
	visual.add_child(_figure)
	_figure.add_child(model)
	var tall := ArtModel.bounds(model).size.y
	if tall > 0.01:
		model.scale = Vector3.ONE * (FIGURE_HEIGHT * FIGURE_SCALE / tall)
	var shader := Shader.new()
	shader.code = Hologram.HOLO_CODE
	var material := ShaderMaterial.new()
	material.shader = shader
	# The house's amber, as the ads' (not the hero's teal, not the glitch's violet).
	material.set_shader_parameter(&"tint", Hologram.TINT)
	material.set_shader_parameter(&"glow_tint", Hologram.GLOW)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for body: CollisionObject3D in model.find_children("*", "CollisionObject3D", true, false):
		body.queue_free()
	var capsule := visual.get_node_or_null(^"Mesh") as Node3D
	if capsule != null:
		capsule.visible = false
	_gesture(model)


## Polish backlog 29 (task 46; as InspectorLook's 53bb7acd): His gesture (model's scene|clip's path -> Animation) made once a model
## a process - every spawn retargeted them from the FBX again (its frame's cost).
static var _kept_clips: Dictionary = {}


## He presents: the first of the ads' presenter's gestures there is (Hologram's),
## round and round (no T-pose).
func _gesture(model: Node3D) -> void:
	var skeleton := ArtModel.skeleton_of(model)
	if skeleton == null:
		return
	var player := ArtModel.animation_player_of(model)
	if player == null:
		player = AnimationPlayer.new()
		player.name = "AnimationPlayer"
		model.add_child(player)
	var path := ""
	for each in Hologram.GESTURE_CLIPS + [Hologram.GESTURE_CLIP]:
		if ResourceLoader.exists(each):
			path = each
			break
	if path.is_empty():
		return
	var to_skeleton := player.get_node(player.root_node).get_path_to(skeleton)
	var key := "%s|%s" % [model.scene_file_path, path]
	var clip: Animation = _kept_clips.get(key)
	if clip == null:
		clip = MixamoClip.retarget(load(path) as PackedScene, skeleton, ArtModel.to_root(skeleton, model), to_skeleton)
		if clip == null:
			return
		clip.loop_mode = Animation.LOOP_LINEAR
		_kept_clips[key] = clip
	var library := AnimationLibrary.new()
	library.add_animation(&"present", clip)
	player.add_animation_library(&"host", library)
	player.play(&"host/present")
