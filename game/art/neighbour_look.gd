## Task 35.7 (tasks/35-neighbours.md, the author's picks of 10 December): a
## resident of an event room on his own model (assets/characters/<name>: Meshy's
## rig, fixed) - in his own colours (no red, teal or violet, no outline: the
## models' own pictures), standing on a clip of our Mixamo library borrowed onto
## his skeleton (MixamoClip), each his own (the snitch looks aside, the radio ham
## works his set); his paint lifted LIFT over the enemies' (the lead: in the
## tambour he reads «не враг» by his tone). No class_name:
## preload("res://art/neighbour_look.gd").
extends CharacterVisual

const LIBRARY := &"neighbour"
## His paint's lift (the toon's albedo times it): lighter than the enemies' tone.
const LIFT := 1.6
const DEFAULT_CLIP := "idle_breathing"
## Our library's clips a neighbour stands on.
const CLIP_PATHS: Dictionary[String, String] = {
	"idle_breathing": "res://art/characters/hero/anims/mixamo/idle_breathing.fbx",
	"look_side": "res://art/characters/doctor/anims/mixamo/look_side.fbx",
	"working_device": "res://art/characters/engineer/anims/mixamo/working_device.fbx",
}
## The neighbours' models and their heights (their notes: Meshy's rig's), metres.
const HEIGHTS: Dictionary[String, float] = {
	"moonshiner": 1.72, "queue_woman": 1.62, "queue_man": 1.78, "queue_oldman": 1.7,
	"snitch": 1.8, "radio_ham": 1.75, "granny": 1.55, "foreman": 1.9,
	"storekeeper": 1.75, "lecturer": 1.78,
}
## A neighbour's own standing clip (DEFAULT_CLIP for the rest).
const STANDS: Dictionary[String, String] = {
	"snitch": "look_side",
	"radio_ham": "working_device",
}

## The clips made, by model and clip (each skeleton's rest its own).
static var _made: Dictionary = {}
## The lifted paints, by their model's material.
static var _lifted: Dictionary = {}


## True for a neighbour's own model (not an enemy's stand-in).
static func is_neighbour(model: String) -> bool:
	return HEIGHTS.has(model)


## A neighbour's look of `model`, standing.
static func make(model: String) -> CharacterVisual:
	var look: CharacterVisual = (load("res://art/neighbour_look.gd") as GDScript).new()
	look.model_name = StringName(model)
	look.height = HEIGHTS.get(model, 1.75)
	look.spot_strength = 0.0
	look.spot_glow = 0.0
	look.turn_self = true
	# His stand from the first frame (none of the base's «Walking» meanwhile).
	look.idle_animation = "%s/%s" % [LIBRARY, STANDS.get(model, DEFAULT_CLIP)]
	look.walk_animation = look.idle_animation
	look.run_animation = look.idle_animation
	return look


func _take_model(scene: Node3D) -> void:
	super._take_model(scene)
	if not has_model() or skeleton == null or animation_player == null:
		return
	_lift()
	var stand: String = STANDS.get(String(model_name), DEFAULT_CLIP)
	var clip := _clip(stand)
	if clip == null and stand != DEFAULT_CLIP:
		stand = DEFAULT_CLIP
		clip = _clip(stand)
	if clip == null:
		return
	var library := AnimationLibrary.new()
	library.add_animation(stand, clip)
	animation_player.add_animation_library(LIBRARY, library)
	idle_animation = "%s/%s" % [LIBRARY, stand]
	walk_animation = idle_animation
	run_animation = idle_animation
	_apply_movement(true)


## Nothing played till his stand is in his player (the base plays its walk at
## its model's taking, before his clip is made).
func _apply_movement(force: bool) -> void:
	if animation_player != null and not animation_player.has_animation(idle_animation):
		return
	super._apply_movement(force)


func _clip(clip_name: String) -> Animation:
	var key := "%s|%s" % [model_name, clip_name]
	if _made.has(key):
		return _made[key]
	var path: String = CLIP_PATHS.get(clip_name, "")
	var clip: Animation = null
	if not path.is_empty() and ResourceLoader.exists(path):
		var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
		clip = MixamoClip.retarget(load(path) as PackedScene, skeleton, ArtModel.to_root(skeleton, model), to_skeleton, MixamoClip.HIPS_NONE)
	if clip == null:
		push_warning("art: the neighbour %s's clip %s is missing" % [model_name, path])
	else:
		clip.loop_mode = Animation.LOOP_LINEAR
		ArtModel.pin_hips(clip, skeleton, model, ArtModel.Pin.DRIFT)
	_made[key] = clip
	return clip


## His paint lifted LIFT: each mesh one lifted copy of its material, kept as the
## meshes' own (ArtToon makes it toon now and through the scene's mode switches).
func _lift() -> void:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or mesh.mesh.get_surface_count() == 0:
			continue
		var source := mesh.mesh.surface_get_material(0) as BaseMaterial3D
		if source == null:
			continue
		if not _lifted.has(source):
			var lifted := source.duplicate() as BaseMaterial3D
			# Not the source's toon (ArtToon keeps it in the material's metadata).
			for key in lifted.get_meta_list():
				lifted.remove_meta(key)
			lifted.albedo_color = Color(source.albedo_color.r * LIFT, source.albedo_color.g * LIFT, source.albedo_color.b * LIFT, source.albedo_color.a)
			_lifted[source] = lifted
		mesh.material_override = _lifted[source]
		mesh.set_meta(ArtToon.META_OVERRIDE, _lifted[source])
	ArtToon.apply(model, ArtToon.mode)
