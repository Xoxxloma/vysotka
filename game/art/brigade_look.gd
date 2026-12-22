## Task 28, §5: the Brigade's workers on their own models (assets/characters/
## brigade_worker, brigadier: fixed_t28.glb by game-developer-3; their red visors
## a map of their own, the foreman's board a mesh of its own on Spine2 with its
## dark panel in front for the House's text, BoardFace). The look picks its model
## by its worker (BrigadeWorker.foreman, set before it enters the tree): the
## worker 2.4 m (the model whole), the foreman 2.6 m to its body's top with the
## board over it (task 28, §3). Its clips Mixamo ones on its skeleton (MixamoClip),
## each from its folder (CLIPS): it runs on the Trio cleaner's run (dev1's runs'
## table: x0.93 the worker, x0.98 the foreman at the formation's 3.5 m/s - one
## clip, the chain in step; from RUN_FROM), walks slow on the warden's walk, stands
## on her idle; a stun is the hero's hurt_small, its fall his
## death_knee (BrigadeWorker.fall_down). Their paces measured on the clips as
## they play here (MixamoClip.planted_pace, the foot flat on the floor - dev1's
## a56d360: within 1 % of his frames on these clips; a borrowed clip has no travel
## of its own for ArtModel.natural_speed, dd56d71). The visor's place on each
## model (VISOR) for the worker's visor quad (§8яд.7: dark while it can't be stunned).
## Rules §8яц.1 (task 59): its heat (set_heat, the Brigade's overheat) - white
## steam off its back, more with each formation done; in the overheat dense, and it
## sags (SAG_NAME: sunk on its knees, its arms hanging) till the wake.
class_name BrigadeLook
extends CharacterVisual

enum Mode { MOVE, STUN, SAG }

const LIBRARY := &"brigade"
const CLIP_DIR := "res://art/characters/%s/anims/mixamo/%s.fbx"
const WALK_CLIP := "walk_warden"
const RUN_CLIP := "run_cleaner"
const IDLE_CLIP := "idle_warden"
const HURT_CLIP := "hurt_small"
const DEATH_CLIP := "death_knee"
## Task 59: the overheat's sag (SAG_NAME, made once a model, _sag_clip): its body -
## hips, spine, legs, head - death_knee's at SAG_BODY_AT of it (sunk 0.45 m on its
## bent knees, upright), its arms the loader's dizzy idle's at SAG_ARMS_AT (hanging
## by its sides); sunk into from its stance in SAG_SEC, held till the wake.
## death_knee's frame alone (its 30 %, before) had its arms up at its head - the
## blow's flinch: from the top camera the five stood with their arms out; the
## loader's «stunned» bent over put its arms out before it.
const SAG_ARMS := "dizzy_idle"
const SAG_NAME := "sag"
const SAG_BODY_AT := 0.4
const SAG_ARMS_AT := 0.3
const SAG_SEC := 0.4
## Its arms' bones (by a part of their names): the arms take SAG_ARMS's turns.
const ARM_PARTS: Array[String] = ["Shoulder", "Arm", "Hand"]
const CLIPS: Dictionary[String, String] = {
	WALK_CLIP: "boss_triple",
	RUN_CLIP: "boss_triple",
	IDLE_CLIP: "boss_triple",
	HURT_CLIP: "hero",
	DEATH_CLIP: "hero",
	SAG_ARMS: "loader",
}
## The models: the worker's and the foreman's (BrigadeWorker.foreman).
const WORKER_MODEL := &"brigade_worker"
const FOREMAN_MODEL := &"brigadier"
## Their heights (task 28, §3): the worker's model whole 2.4 m; the foreman's body
## 2.6 m to its top, its board over it (the look's height counts the board: the
## file's 2.4 over its body's 2.129).
const WORKER_HEIGHT := 2.4
const FOREMAN_HEIGHT := 2.6 * 2.4 / 2.129
## Each model's visor slit in its head bone's frame (metres of the game, its
## model's scale counted; found on the red of its emission map) and the quad over it.
const VISOR: Dictionary[StringName, Array] = {
	WORKER_MODEL: [Vector3(0.059, 0.229, 0.395), Vector3(0.16, 0.05, 0.05)],
	FOREMAN_MODEL: [Vector3(0.060, 0.237, 0.327), Vector3(0.17, 0.055, 0.05)],
}
## Over this speed the run (the formation walks at 3.5 m/s: a run, not a walk).
const RUN_FROM := 1.5
## The run's pace (its file's metres a second) when its clip shows none.
const RUN_FALLBACK := 3.0
const STUN_SEC := 0.45
const HURT_BY := 0.6
## §8яц.1: the steam - white (no signal colour), off its back this high (share of
## its height) and this far behind (m). Task 59 (the lead on the first frames: the
## steam «жидковатый», the sag's arms not down on all): a puff white in its middle
## with a grey edge (STEAM_EDGE - the edge reads on the shop's light floor, the
## white on its dark one), growing as it rises; neutral - no teal, no grain (it is
## no glitch). A wisp off its back with each formation done (Steam: bigger and
## faster with the heat), in the overheat a dense jet as well (Jet).
const STEAM := Color(1.0, 1.0, 1.0, 1.0)
const STEAM_EDGE := Color(0.4, 0.4, 0.41)
const STEAM_AT := Vector2(0.72, 0.28)
const STEAM_PUFF := Vector2(0.6, 0.85)
const STEAM_AMOUNT := 16
const JET_AMOUNT := 50
const JET_PUFF := 0.9
static var _steam_material: StandardMaterial3D
var _steam: CPUParticles3D
var _jet: CPUParticles3D
var _heat: float = 0.0
var _sag: bool = false

var mode: Mode = Mode.MOVE


func _ready() -> void:
	# Its worker before the model loads: the foreman's model and height.
	var walker := get_parent()
	while walker != null and not walker is CharacterBody3D:
		walker = walker.get_parent()
	if walker is BrigadeWorker and (walker as BrigadeWorker).foreman:
		model_name = FOREMAN_MODEL
		height = FOREMAN_HEIGHT
	else:
		model_name = WORKER_MODEL
		height = WORKER_HEIGHT
	run_from = RUN_FROM
	super._ready()


## Polish backlog 29 (task 46; as InspectorLook's 53bb7acd): Its clips (model's scene|clip -> Animation) and their paces (clip -> m/s at scale 1) made once a model
## a process - every spawn retargeted them from the FBX again (its frame's cost).
static var _kept_clips: Dictionary = {}
static var _kept_paces: Dictionary = {}


func _take_model(scene: Node3D) -> void:
	super._take_model(scene)
	if not has_model() or skeleton == null or animation_player == null:
		return
	var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
	var to_model := ArtModel.to_root(skeleton, model)
	var library := AnimationLibrary.new()
	for clip_name: String in CLIPS:
		var key := "%s|%s" % [scene.scene_file_path, clip_name]
		var clip: Animation = _kept_clips.get(key)
		if clip == null:
			var path := CLIP_DIR % [CLIPS[clip_name], clip_name]
			if not ResourceLoader.exists(path):
				push_warning("art: the Brigade's clip %s is missing" % path)
				continue
			clip = MixamoClip.retarget(load(path) as PackedScene, skeleton, to_model, to_skeleton, MixamoClip.HIPS_HEIGHT)
			if clip == null:
				continue
			var looping := clip_name == WALK_CLIP or clip_name == RUN_CLIP or clip_name == IDLE_CLIP
			clip.loop_mode = Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
			ArtModel.pin_hips(clip, skeleton, model, ArtModel.Pin.DRIFT)
			_kept_clips[key] = clip
		library.add_animation(clip_name, clip)
	animation_player.add_animation_library(LIBRARY, library)
	if library.has_animation(WALK_CLIP):
		walk_animation = _named(WALK_CLIP)
		natural_walk_speed = _pace(library.get_animation(WALK_CLIP), to_model, LIBRARY_WALK_SPEED)
	if library.has_animation(RUN_CLIP):
		run_animation = _named(RUN_CLIP)
		natural_run_speed = _pace(library.get_animation(RUN_CLIP), to_model, RUN_FALLBACK)
	if library.has_animation(IDLE_CLIP):
		idle_animation = _named(IDLE_CLIP)
	if library.has_animation(DEATH_CLIP):
		death_animation = _named(DEATH_CLIP)
	if library.has_animation(DEATH_CLIP) and library.has_animation(SAG_ARMS) and library.has_animation(IDLE_CLIP):
		var key := "%s|%s" % [scene.scene_file_path, SAG_NAME]
		if not _kept_clips.has(key):
			_kept_clips[key] = _sag_clip(library.get_animation(DEATH_CLIP), library.get_animation(SAG_ARMS), library.get_animation(IDLE_CLIP))
		library.add_animation(SAG_NAME, _kept_clips[key])
	_steam_paint()
	_apply_movement(true)


## The overheat's sag: from `stand`'s first frame to `body`'s at SAG_BODY_AT, the
## arms `arms`' at SAG_ARMS_AT, over SAG_SEC.
static func _sag_clip(body: Animation, arms: Animation, stand: Animation) -> Animation:
	var clip := Animation.new()
	clip.length = SAG_SEC
	clip.loop_mode = Animation.LOOP_NONE
	for track in body.get_track_count():
		var type := body.track_get_type(track)
		if type != Animation.TYPE_ROTATION_3D and type != Animation.TYPE_POSITION_3D:
			continue
		var path := body.track_get_path(track)
		var bone := String(path.get_concatenated_subnames())
		var source := body
		var at := body.length * SAG_BODY_AT
		if ARM_PARTS.any(func(part: String) -> bool: return bone.contains(part)) and arms.find_track(path, type) >= 0:
			source = arms
			at = arms.length * SAG_ARMS_AT
		var to: Variant = _sample(source, source.find_track(path, type), type, at)
		var from_track := stand.find_track(path, type)
		var out := clip.add_track(type)
		clip.track_set_path(out, path)
		clip.track_insert_key(out, 0.0, _sample(stand, from_track, type, 0.0) if from_track >= 0 else to)
		clip.track_insert_key(out, SAG_SEC, to)
	return clip


static func _sample(clip: Animation, track: int, type: Animation.TrackType, at: float) -> Variant:
	if type == Animation.TYPE_ROTATION_3D:
		return clip.rotation_track_interpolate(track, at)
	return clip.position_track_interpolate(track, at)


func _named(clip_name: String) -> String:
	return "%s/%s" % [LIBRARY, clip_name]


## A clip's own pace in the game's metres a second (its planted foot's backward
## speed, the model's scale counted); `fallback` scaled if it has none.
func _pace(clip: Animation, to_model: Transform3D, fallback: float) -> float:
	if not _kept_paces.has(clip):
		_kept_paces[clip] = MixamoClip.planted_pace(clip, skeleton, to_model)
	var pace: float = _kept_paces[clip]
	return pace * model_scale if pace > 0.01 else fallback * model_scale


## The visor's place and size on this look's model (BrigadeWorker's quad).
func visor_at() -> Vector3:
	return VISOR.get(model_name, VISOR[WORKER_MODEL])[0]


func visor_size() -> Vector3:
	return VISOR.get(model_name, VISOR[WORKER_MODEL])[1]


func _drive(delta: float) -> void:
	var worker := host as Enemy
	if worker != null and has_model():
		var next := Mode.STUN if worker.is_stunned() else (Mode.SAG if _sag else Mode.MOVE)
		if next != mode:
			mode = next
			if mode == Mode.STUN:
				var hurt := _named(HURT_CLIP)
				if animation_player.has_animation(hurt):
					play_action(hurt, STUN_SEC, 0.0, animation_player.get_animation(hurt).length * HURT_BY, INF)
			elif mode == Mode.SAG and animation_player.has_animation(_named(SAG_NAME)):
				play_action(_named(SAG_NAME), SAG_SEC, 0.0, SAG_SEC, INF)
			else:
				end_action()
	super._drive(delta)


## §8яц.1: its heat 0..1 (the steam off its back; none at 0; the jet at 1, the
## overheat's) and whether it sags.
func set_heat(level: float, sag: bool) -> void:
	_sag = sag
	if not has_model() or (is_equal_approx(level, _heat) and _steam != null):
		return
	_heat = level
	if _steam == null:
		_steam = _make_steam(&"Steam", STEAM_AMOUNT, 0.9)
		_jet = _make_steam(&"Jet", JET_AMOUNT, 1.2)
		_jet.spread = 28.0
		_jet.initial_velocity_min = 2.0
		_jet.initial_velocity_max = 3.4
		_jet.damping_min = 1.5
		_jet.damping_max = 2.5
		_jet.scale_amount_min = JET_PUFF * 0.75
		_jet.scale_amount_max = JET_PUFF * 1.25
		# Thick, yet the five seen through it: they are to be hit in it.
		_jet.color = Color(STEAM, 0.8)
	var share := clampf(level, 0.0, 1.0)
	_steam.emitting = level > 0.01
	_jet.emitting = level >= 0.99
	var puff := lerpf(STEAM_PUFF.x, STEAM_PUFF.y, share)
	_steam.scale_amount_min = puff * 0.75
	_steam.scale_amount_max = puff * 1.25
	_steam.initial_velocity_min = 0.5 + 0.6 * share
	_steam.initial_velocity_max = 1.0 + 1.4 * share
	_steam.color = Color(STEAM, lerpf(0.35, 0.6, share))


## Its heat now and its steam (tests, the probe).
func heat() -> float:
	return _heat if _steam != null and _steam.emitting else 0.0


func is_sagging() -> bool:
	return mode == Mode.SAG


## One of its steam's emitters (puffs that grow as they rise and fade), off its back.
func _make_steam(steam_name: StringName, amount: int, life: float) -> CPUParticles3D:
	var steam := CPUParticles3D.new()
	steam.name = steam_name
	steam.amount = amount
	steam.lifetime = life
	steam.local_coords = false
	steam.emitting = false
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	steam.emission_sphere_radius = 0.12
	steam.direction = Vector3(0.0, 1.0, 0.45)
	steam.spread = 18.0
	steam.gravity = Vector3(0.0, 0.8, 0.0)
	steam.angle_max = 180.0
	# A curve keeps its points within its range (0..1 by default): 1.9 was cut to 1.
	var grow := Curve.new()
	grow.max_value = 2.0
	grow.add_point(Vector2(0.0, 0.5))
	grow.add_point(Vector2(1.0, 1.9))
	steam.scale_amount_curve = grow
	steam.mesh = ChamberFx._soft_puff(1.0)
	steam.material_override = _steam_paint()
	steam.color = STEAM
	steam.color_ramp = _steam_fade()
	steam.position = Vector3(0.0, height * STEAM_AT.x, STEAM_AT.y)
	add_child(steam)
	return steam


## The steam's material, made once a process as a model comes (its picture drawn then,
## not as the first formation ends in the fight).
static func _steam_paint() -> StandardMaterial3D:
	if _steam_material == null:
		_steam_material = ChamberFx._soft_smoke()
		_steam_material.albedo_texture = _steam_puff()
	return _steam_material


## The steam's life: it comes in, stands thick through its first half, thins away.
static func _steam_fade() -> Gradient:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.12, 0.5, 1.0])
	ramp.colors = PackedColorArray([Color(STEAM, 0.5), Color(STEAM, 0.95), Color(STEAM, 0.7), Color(STEAM, 0.0)])
	return ramp


## The steam's puff (once a process): soft and round, a little lumpy (as the dust's
## puff, ChamberFx._soft), white in its thick middle and grey towards its rim - one
## puff over another makes a plume, not beads or grains.
static func _steam_puff() -> ImageTexture:
	var size := 64
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2059
	var lumps: Array[Vector3] = []
	for i in 5:
		lumps.append(Vector3(rng.randf_range(-0.25, 0.25), rng.randf_range(-0.25, 0.25), rng.randf_range(0.3, 0.5)))
	for y in size:
		for x in size:
			var at := (Vector2(x, y) + Vector2(0.5, 0.5)) / float(size) - Vector2(0.5, 0.5)
			var lumpy := 0.0
			for lump in lumps:
				lumpy = maxf(lumpy, clampf(1.0 - at.distance_to(Vector2(lump.x, lump.y) * 0.6) / lump.z, 0.0, 1.0))
			var disc := clampf(1.0 - at.length() * 2.0, 0.0, 1.0)
			var alpha := smoothstep(0.0, 0.8, disc) * (0.65 + 0.35 * lumpy)
			image.set_pixel(x, y, Color(STEAM_EDGE.lerp(Color.WHITE, smoothstep(0.1, 0.55, disc)), alpha))
	return ImageTexture.create_from_image(image)
