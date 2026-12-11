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
class_name BrigadeLook
extends CharacterVisual

enum Mode { MOVE, STUN }

const LIBRARY := &"brigade"
const CLIP_DIR := "res://art/characters/%s/anims/mixamo/%s.fbx"
const WALK_CLIP := "walk_warden"
const RUN_CLIP := "run_cleaner"
const IDLE_CLIP := "idle_warden"
const HURT_CLIP := "hurt_small"
const DEATH_CLIP := "death_knee"
const CLIPS: Dictionary[String, String] = {
	WALK_CLIP: "boss_triple",
	RUN_CLIP: "boss_triple",
	IDLE_CLIP: "boss_triple",
	HURT_CLIP: "hero",
	DEATH_CLIP: "hero",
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

var mode: Mode = Mode.MOVE


func _ready() -> void:
	# Its worker before the model loads: the foreman's model and height.
	var walker := get_parent()
	while walker != null and not walker is CharacterBody3D:
		walker = walker.get_parent()
	if walker != null and bool(walker.get(&"foreman")):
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
	_apply_movement(true)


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
		var next := Mode.STUN if worker.is_stunned() else Mode.MOVE
		if next != mode:
			mode = next
			if mode == Mode.STUN:
				var hurt := _named(HURT_CLIP)
				if animation_player.has_animation(hurt):
					play_action(hurt, STUN_SEC, 0.0, animation_player.get_animation(hurt).length * HURT_BY, INF)
			else:
				end_action()
	super._drive(delta)
