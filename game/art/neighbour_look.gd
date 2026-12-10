## Task 35.7 (tasks/35-neighbours.md, the author's picks of 10 December): a
## resident of an event room on his own model (assets/characters/<name>: Meshy's
## rig, fixed) - in his own colours (no red, teal or violet, no outline: the
## models' own pictures), standing on a clip of our Mixamo library borrowed onto
## his skeleton (MixamoClip), each his own (the radio ham works his set; the
## snitch's head turned aside: LookAside); his paint lifted LIFT over the enemies' and warm - the toon
## keeping his picture's hues as the trio's (AllyLook.warm: the concepts' brown,
## beige and olive, where an enemy's turn cold grey; no lamp of theirs, no ochre)
## (the lead: in the tambour he reads «не враг» by his tone). No class_name:
## preload("res://art/neighbour_look.gd").
extends CharacterVisual

const LIBRARY := &"neighbour"
## His paint's lift (the toon's albedo times it): lighter than the enemies' tone,
## warm (Meshy's pictures came out near grey - saturation ~0.13 - where the
## concepts are brown, beige and olive; the tambour's light is cold).
const LIFT := Color(1.3, 1.18, 1.02)
## The cat's (its grey tabby fur pale under the people's lift).
const CAT_LIFT := Color(1.0, 0.95, 0.9)
const DEFAULT_CLIP := "idle_breathing"
## Our library's clips a neighbour stands on.
const CLIP_PATHS: Dictionary[String, String] = {
	"idle_breathing": "res://art/characters/hero/anims/mixamo/idle_breathing.fbx",
	"idle_warden": "res://art/characters/boss_triple/anims/mixamo/idle_warden.fbx",
	"hands_thighs": "res://art/characters/doctor/anims/mixamo/hands_thighs.fbx",
	"typing": "res://art/characters/teacher/anims/mixamo/typing.fbx",
}
## Seated clips: their hips' way all theirs (down onto the seat).
const SEATED: Array[String] = ["hands_thighs", "typing"]
## Task 39.2 (the author on the tour: «модели все как будто парят над полом и
## немного болтаются, те которые стоят»): a stand's clip had its hips' turns with
## none of their way (MixamoClip.HIPS_NONE) - his legs swung round still hips, his
## ankles walked 9 cm on the floor and rose 2.5 cm. Every clip keeps its hips' way
## now (HIPS_ALL: his soles stay where they stand, within 1 cm); a calm stand's
## (CALM) moves at this share of its clip round the clip's middle pose (its weight
## shift's 9-10 cm at the hips 3, his head's sway no more than it was).
const CALM: Dictionary[String, float] = {"idle_breathing": 0.3}
## Slice 4: the fixer off shift's own look (OffShiftLook: seated, his pack off);
## task 39: the radio ham's (RadioHamLook: seated at his room's table, his set on it).
const OFF_SHIFT_LOOK := "res://art/off_shift_look.gd"
const LOOKS: Dictionary[String, String] = {
	"fixer": OFF_SHIFT_LOOK,
	"radio_ham": "res://art/radio_ham_look.gd",
}
## The neighbours' models and their heights (their notes: Meshy's rig's), metres.
const HEIGHTS: Dictionary[String, float] = {
	"moonshiner": 1.72, "queue_woman": 1.62, "queue_man": 1.78, "queue_oldman": 1.7,
	"snitch": 1.8, "radio_ham": 1.75, "granny": 1.55, "foreman": 1.9,
	"storekeeper": 1.75, "lecturer": 1.78, "fixer": 1.8,
}
## A neighbour's own standing clip (DEFAULT_CLIP for the rest).
const STANDS: Dictionary[String, String] = {
	# Task 39: at his table, seated at work (RadioHamLook; kneeling on working_device
	# his knee hung over the floor).
	"radio_ham": "typing",
	# Her arms folded before her, the cat on them (held: STILLS).
	"granny": "idle_warden",
	"fixer": "hands_thighs",
}
## His head turned aside over his clip (radians; LookAside): the snitch's «взгляд
## вбок» (the doctor's look_side is a seated clip - his legs stood out in the air).
const ASIDE: Dictionary[String, float] = {
	"snitch": 0.75,
}
const LOOK_ASIDE := preload("res://art/look_aside.gd")
## A stand held still at this share of its clip (a pose, not a gesture).
const STILLS: Dictionary[String, float] = {
	"granny": 0.3,
}

## Slice 2: what each holds (HeldThings' kinds) - [kind, hand]: "Left", "Right"
## or "Both" (between his hands). Task 38.9 (the author 10 Dec: «крупные в меши,
## мелкие наверное вообще убрать»): the big ones only - the snitch's notebook and
## pencil, the storekeeper's ledger and keys, the lecturer's pointer and charter
## gone; the three stand on idle_breathing, their hands hanging empty, holding nothing.
const HOLDS: Dictionary[String, Array] = {
	"moonshiner": [[&"jug", "Right"]],
	"queue_woman": [[&"string_bag", "Left"]],
	"queue_man": [[&"case", "Right"]],
	"queue_oldman": [[&"can", "Left"]],
	"foreman": [[&"spanner", "Right"]],
	"granny": [[&"cat", "Both"]],
}
## A held thing's grip this far below the wrist (the palm), metres.
const PALM := 0.07
## Task 39.1 (the author on the tour: «ключ у передовика не в руке» - hung by its
## end 7 cm straight under the wrist, it hung under his fist): a thing in his fist -
## its grip in the palm's middle (this share of the way from the wrist to the middle
## finger's end, the hand as the clip turns it), its top this far above the grip (the
## fist round the handle's end, not under it), metres.
const FIST: Dictionary[StringName, float] = {&"spanner": 0.035}
const FIST_PALM := 0.45
const HELD_THINGS := preload("res://art/held_things.gd")
const GRANNY_CAT := preload("res://art/granny_cat.gd")

## His held things: [thing, bones (1 or 2)].
var held: Array[Array] = []
## His time (the cat's breath and tail by it).
var _time: float = 0.0
## His stand held still (STILLS): not played on by the base's frames.
var _still: bool = false

## The clips made, by model and clip (each skeleton's rest its own).
static var _made: Dictionary = {}
## The lifted paints, by their model's material.
static var _lifted: Dictionary = {}


## True for a neighbour's own model (not an enemy's stand-in).
static func is_neighbour(model: String) -> bool:
	return HEIGHTS.has(model)


## A neighbour's look of `model`, standing.
static func make(model: String) -> CharacterVisual:
	var look: CharacterVisual = (load(LOOKS.get(model, "res://art/neighbour_look.gd")) as GDScript).new()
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
	_lift(model)
	_hold()
	if ASIDE.has(String(model_name)):
		var aside := LOOK_ASIDE.new()
		aside.name = "LookAside"
		aside.angle = ASIDE[String(model_name)]
		skeleton.add_child(aside)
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
	if STILLS.has(String(model_name)):
		# Held at its pose: played with no blend, sought there, paused (a paused
		# blend never ends).
		animation_player.play(idle_animation, 0.0)
		animation_player.seek(clip.length * STILLS[String(model_name)], true)
		animation_player.pause()
		_still = true


## Nothing played till his stand is in his player (the base plays its walk at
## its model's taking, before his clip is made).
func _apply_movement(force: bool) -> void:
	if _still or (animation_player != null and not animation_player.has_animation(idle_animation)):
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
		clip = MixamoClip.retarget(load(path) as PackedScene, skeleton, ArtModel.to_root(skeleton, model), to_skeleton, MixamoClip.HIPS_ALL)
	if clip == null:
		push_warning("art: the neighbour %s's clip %s is missing" % [model_name, path])
	else:
		clip.loop_mode = Animation.LOOP_LINEAR
		if not SEATED.has(clip_name):
			ArtModel.pin_hips(clip, skeleton, model, ArtModel.Pin.DRIFT)
		if CALM.has(clip_name):
			calm(clip, CALM[clip_name])
	_made[key] = clip
	return clip


## 39.2: `clip`'s every turn and way at `share` of itself round its middle pose
## (each track's mean) - the same moves, smaller; his soles stay (they stand in
## every pose of it).
static func calm(clip: Animation, share: float) -> void:
	for track in clip.get_track_count():
		var keys := clip.track_get_key_count(track)
		if keys < 2:
			continue
		match clip.track_get_type(track):
			Animation.TYPE_ROTATION_3D:
				var first: Quaternion = clip.track_get_key_value(track, 0)
				var sum := Vector4.ZERO
				for k in keys:
					var turn: Quaternion = clip.track_get_key_value(track, k)
					if turn.dot(first) < 0.0:
						turn = -turn
					sum += Vector4(turn.x, turn.y, turn.z, turn.w)
				sum = sum.normalized()
				var middle := Quaternion(sum.x, sum.y, sum.z, sum.w)
				for k in keys:
					clip.track_set_key_value(track, k, middle.slerp(clip.track_get_key_value(track, k), share))
			Animation.TYPE_POSITION_3D:
				var mean := Vector3.ZERO
				for k in keys:
					mean += clip.track_get_key_value(track, k)
				mean /= float(keys)
				for k in keys:
					clip.track_set_key_value(track, k, mean.lerp(clip.track_get_key_value(track, k), share))


## The paint under `root` lifted LIFT (his model, his cat): each mesh one lifted
## copy of its material, kept as the meshes' own (ArtToon makes it toon now and
## through the scene's mode switches), warm.
func _lift(root: Node3D, tint: Color = LIFT) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or mesh.mesh.get_surface_count() == 0:
			continue
		var source := mesh.mesh.surface_get_material(0) as BaseMaterial3D
		if source == null:
			continue
		var key := [source, tint]
		if not _lifted.has(key):
			var lifted := source.duplicate() as BaseMaterial3D
			# Not the source's toon (ArtToon keeps it in the material's metadata).
			for meta in lifted.get_meta_list():
				lifted.remove_meta(meta)
			lifted.albedo_color = Color(source.albedo_color.r * tint.r, source.albedo_color.g * tint.g, source.albedo_color.b * tint.b, source.albedo_color.a)
			_dress(lifted)
			_lifted[key] = lifted
		mesh.material_override = _lifted[key]
		mesh.set_meta(ArtToon.META_OVERRIDE, _lifted[key])
		# The first toon's surfaces off (AllyLook.warm warms a surface's toon first,
		# hidden under the override).
		for surface in mesh.get_surface_override_material_count():
			mesh.set_surface_override_material(surface, null)
	# Warm after every apply (a mode's change makes his toons anew).
	root.set_meta(ArtToon.META_AFTER, Callable(AllyLook, &"warm"))
	ArtToon.apply(root, ArtToon.mode)


## Slice 2: his things in his hands (HOLDS) - each by its hand's palm, upright,
## his way (each frame: _process), not on the bone's own axes (Meshy's rigs each
## their own).
func _hold() -> void:
	for pair: Array in HOLDS.get(String(model_name), []):
		var thing := GRANNY_CAT.make() if pair[0] == &"cat" else HELD_THINGS.make(pair[0])
		if thing == null:
			continue
		if pair[0] == &"cat":
			ArtToon.attach(thing)
			_lift(thing, CAT_LIFT)
		var bones: Array[int] = []
		for side: String in (["Left", "Right"] if pair[1] == "Both" else [pair[1]]):
			var bone := skeleton.find_bone("mixamorig_%sHand" % side)
			if bone >= 0:
				bones.append(bone)
		if bones.is_empty():
			thing.free()
			continue
		add_child(thing)
		# 39.1: a thing in the fist (FIST) - its palm's middle by the middle finger's end.
		var tips: Array[int] = []
		if FIST.has(pair[0]):
			for bone in bones:
				tips.append(skeleton.find_bone(skeleton.get_bone_name(bone) + "Middle4"))
		held.append([thing, bones, tips, float(FIST.get(pair[0], 0.0))])
	_place_held()


func _process(delta: float) -> void:
	super._process(delta)
	_place_held()
	_time += delta
	for pair: Array in held:
		if (pair[0] as Node3D).name == &"Held_cat":
			GRANNY_CAT.animate(pair[0], _time)


func _place_held() -> void:
	if held.is_empty() or skeleton == null:
		return
	var turn := Basis(Vector3.UP, global_rotation.y)
	for pair: Array in held:
		var thing := pair[0] as Node3D
		var grip := Vector3.ZERO
		var tips: Array = pair[2]
		for k in (pair[1] as Array).size():
			var wrist := skeleton.global_transform * skeleton.get_bone_global_pose(pair[1][k]).origin
			if k < tips.size() and int(tips[k]) >= 0:
				var tip := skeleton.global_transform * skeleton.get_bone_global_pose(tips[k]).origin
				grip += wrist.lerp(tip, FIST_PALM)
			else:
				grip += wrist + Vector3.DOWN * PALM
		grip /= float((pair[1] as Array).size())
		thing.global_transform = Transform3D(turn, grip + Vector3.UP * float(pair[3]))


## A look's own touch on its lifted paint (OffShiftLook: his picture off shift).
func _dress(_lifted_paint: BaseMaterial3D) -> void:
	pass
