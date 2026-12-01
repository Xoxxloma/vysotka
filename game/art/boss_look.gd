## The look of the Triple-Faced (rules §7а.6, the model of the author's design,
## assets/characters/boss_triple, notes.md «Правки по замечаниям автора»): the
## model on her capsule, its clips (fixed.glb and the libraries of EXTRAS), her
## head-drum turned about its own axis over the animation (drum_angle), her
## upper arms spread off her body (arm_spread), the violet of the glitch over
## her (glitch_alpha), the places on her body her tools and eyes hang from
## (attachment()), and where a tool sits in her fist or in its place
## (tool_transform()), her fingers closed into fists (the rig has finger bones,
## notes.md «Кулаки и оружие»). The lead's viewer game/art_test/boss_view.gd is
## the model.
class_name BossLook
extends CharacterVisual

const HEAD := "mixamorig_Head"
const HAND := "mixamorig_RightHand"
const FOREARM := "mixamorig_RightForeArm"
const HIPS := "mixamorig_Hips"
const BACK := "mixamorig_Spine2"
const ARMS: Array[String] = ["mixamorig_LeftArm", "mixamorig_RightArm"]
const PLACES: Dictionary[StringName, String] = {
	&"head": HEAD, &"hand": HAND, &"belt": HIPS, &"back": BACK, &"left_hand": "mixamorig_LeftHand",
}
## The other files of clips, by the library they become ("extra2/Head_Hold_in_Pain").
const EXTRAS: Dictionary[StringName, String] = {
	&"extra": "fixed_extra.glb", &"extra2": "fixed_extra2.glb", &"extra3": "fixed_extra3.glb",
}
## The drum (even_drum_faces.py: three faces 120 degrees apart, each looking
## outwards): its axis in the file's space (x, z; the model looks along +Z), the
## height of the eyes and how far they are from the axis, in the file's units.
const DRUM_AXIS := Vector2(-0.0195, -0.0735)
const EYE_Y := 1.64
const EYES_AT := 0.2
const EYE_APART := 0.032
## The upper arms off the body: the clips are made for a slim body (degrees).
const ARM_SPREAD_DEG := 16.0
## The tools (the lead's viewer, notes.md): the models of the props measured
## on their meshes, in the space of each file - the tip of the handle (the top
## of the keys' ring), the middle of the far end, the length along that line;
## the length in the world, m; how far the tip sits behind the middle of the fist.
const HELD: Dictionary[StringName, Dictionary] = {
	&"ladle": {"prop": "boss_ladle", "tip": Vector3(0.0, 0.324, -0.461), "far": Vector3(0.006, -0.249, 0.247), "file_length": 1.045, "length": 0.6, "behind": 0.05},
	&"keys": {"prop": "boss_keys", "tip": Vector3(0.02, 0.466, -0.1), "far": Vector3(0.005, -0.295, 0.048), "file_length": 0.963, "length": 0.45, "behind": 0.03},
	&"mop": {"prop": "mop", "tip": Vector3(0.008, 0.474, 0.0), "far": Vector3(0.001, -0.409, 0.002), "file_length": 0.95, "length": 1.6, "behind": 0.12},
}
## The author: what is not in her hand lies across her back, side by side and
## parallel, from the left shoulder down to the right hip (on the belt they
## floated off her hips). Three places, in the model's own space (the file's
## units, +Z ahead, her right is -X): the middle of each, side by side across
## the line, clear of her back (it stands out more at the hip); the line.
## (The author: a little too far off her back at z -0.33; at -0.29 no tool goes
## into her body in any of the three places.)
const BACK_PLACES: Array[Vector3] = [Vector3(0.072, 1.246, -0.29), Vector3(0.0, 1.3, -0.29), Vector3(-0.072, 1.354, -0.29)]
const BACK_LINE := Vector3(-0.6, -0.8, -0.105)
## From the grip to the far end, m (how low a hanging tool reaches).
const TOOL_LENGTH: Dictionary[StringName, float] = {&"keys": 0.45, &"ladle": 0.6, &"mop": 1.6}
## The fists: the turns of the finger bones in this clip at this second (both
## hands hold the hammer's handle the whole move), set over every clip (a bend
## of our own broke the fingers, notes.md «Кулаки из хвата анимации»).
const FIST_FROM := "Heavy_Hammer_Swing"
const FIST_AT := 0.0
const COLOR_GLITCH := Color(0.62, 0.3, 0.95)

## The turn of her head-drum about its axis, radians (Boss sets it).
var drum_angle: float = 0.0
## 1: her upper arms spread off her body; 0: as the clip has them.
var arm_spread: float = 1.0
## True while a long tool is in her fist: the hand turns at the wrist so the
## tool does not go into her body.
var guard_wrist: bool = false
## Which tool lies in each place on her back (&"": free).
var _back: Array[StringName] = [&"", &"", &""]
## The violet over her body, 0..1 (0: none).
var glitch_alpha: float = 0.0

var _places: Dictionary[StringName, BoneAttachment3D] = {}
## The file's space to the skeleton's (and back), and the head's rest in the file's space.
var _file_to_skeleton := Transform3D.IDENTITY
var _skeleton_to_file := Transform3D.IDENTITY
var _head_rest := Transform3D.IDENTITY
## The fist (in the hand bone's space): where a tool is held, the way it goes
## out of the fist (the thumb's side), the palm's side.
var _grip_at := Vector3.ZERO
var _grip_out := Vector3.UP
var _grip_palm := Vector3.FORWARD
var _glitch_material: StandardMaterial3D


func _ready() -> void:
	super._ready()
	if not has_model() or skeleton == null:
		return
	var to_file := _chain(skeleton, model)
	_skeleton_to_file = to_file
	_file_to_skeleton = to_file.affine_inverse()
	_add_extra_clips()
	var up := (_file_to_skeleton.basis * Vector3.UP).normalized()
	var forward := (_file_to_skeleton.basis * Vector3.BACK).normalized()
	var spread := ArmSpread.new()
	spread.name = "ArmSpread"
	spread.look = self
	spread.forward = forward
	for arm in ARMS:
		spread.bones.append(skeleton.find_bone(arm))
	skeleton.add_child(spread)
	_build_fists()
	var head := skeleton.find_bone(HEAD)
	var drum := HeadTurn.new()
	drum.name = "HeadTurn"
	drum.look = self
	drum.bone = head
	if head >= 0:
		var rest := skeleton.get_bone_global_rest(head)
		_head_rest = to_file * rest
		drum.axis = (rest.basis.inverse() * up).normalized()
		drum.pivot = rest.affine_inverse() * (_file_to_skeleton * Vector3(DRUM_AXIS.x, EYE_Y, DRUM_AXIS.y))
	skeleton.add_child(drum)
	for place: StringName in PLACES:
		var attachment := BoneAttachment3D.new()
		attachment.name = "At_%s" % String(place).capitalize()
		attachment.bone_name = PLACES[place]
		skeleton.add_child(attachment)
		_places[place] = attachment
	_find_grip(fist_poses())
	var guard := WristGuard.new()
	guard.name = "WristGuard"
	guard.look = self
	guard.hand = skeleton.find_bone(HAND)
	guard.hips = skeleton.find_bone(HIPS)
	guard.out = _grip_out
	guard.fist = _grip_at
	guard.up = up
	skeleton.add_child(guard)
	_glitch_material = StandardMaterial3D.new()
	_glitch_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glitch_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glitch_material.albedo_color = Color(COLOR_GLITCH, 0.0)


## The node on her body for `place` (&"head", &"hand", &"belt", &"back"); null
## without the model.
func attachment(place: StringName) -> Node3D:
	return _places.get(place)


## Where an eye of the face that looks `face_deg` (degrees from the file's +Z
## towards +X) is, in the head bone's space: on the drum, EYES_AT out from its
## axis, `side` (-1, 1) of the pair.
func eye_position(face_deg: float, side: float, out: float = EYES_AT) -> Vector3:
	var angle := deg_to_rad(face_deg)
	var outward := Vector3(sin(angle), 0.0, cos(angle))
	var across := Vector3(cos(angle), 0.0, -sin(angle))
	var centre := Vector3(DRUM_AXIS.x, EYE_Y, DRUM_AXIS.y) + outward * out
	return _head_rest.affine_inverse() * (centre + across * EYE_APART * side)


## The transform of `tool` (&"keys", &"ladle", &"mop") under attachment(place):
## in the fist (&"hand"), held at the end of its handle, going out of the fist
## (the keys hang, their ring in the fist); on her back (&"back"), its middle
## in the first free place, along BACK_LINE. A tool is built in metres of the
## world, its grip at the origin, going out along +Y.
func tool_transform(tool: StringName, place: StringName) -> Transform3D:
	var unscale := 1.0 / maxf(model_scale, 0.001)
	var basis := Basis.IDENTITY
	var at := Vector3.ZERO
	var slot := _back.find(tool)
	if place == &"hand":
		if slot >= 0:
			_back[slot] = &""
		var y := _grip_out if tool != &"keys" else _grip_palm
		var z := _grip_palm.cross(y).normalized() if tool != &"keys" else _grip_out
		basis = Basis(y.cross(z).normalized(), y, z)
		at = _grip_at
	else:
		if slot < 0:
			slot = maxi(_back.find(&""), 0)
			_back[slot] = tool
		var bone := skeleton.find_bone(BACK) if skeleton != null else -1
		if bone >= 0:
			var to_bone := (_skeleton_to_file * skeleton.get_bone_global_rest(bone)).affine_inverse()
			var along := (to_bone.basis * BACK_LINE).normalized()
			var side := along.cross(Vector3.FORWARD).normalized()
			basis = Basis(side, along, side.cross(along).normalized())
			var held: Dictionary = HELD.get(tool, {"length": 0.0, "behind": 0.0})
			var half := (float(held["length"]) * 0.5 - float(held["behind"])) * unscale
			at = to_bone * BACK_PLACES[slot] - along * half
	return Transform3D(basis.scaled(Vector3.ONE * unscale), at)


## The model of `tool` in its frame: the grip (the middle of the fist) at the
## origin, going out along +Y, the tip of its handle `behind` m behind the
## grip, `length` m along its line. Null without the model.
static func held_model(tool: StringName) -> Node3D:
	if not HELD.has(tool):
		return null
	var held: Dictionary = HELD[tool]
	var scene := ObstacleLook.scene_of(String(held["prop"]))
	if scene == null:
		return null
	var model_node := scene.instantiate() as Node3D
	var tip: Vector3 = held["tip"]
	var line: Vector3 = (held["far"] as Vector3) - tip
	var scale := float(held["length"]) / float(held["file_length"])
	var turn := Basis(Quaternion(line.normalized(), Vector3.UP))
	model_node.transform = Transform3D(turn.scaled(Vector3.ONE * scale), Vector3(0.0, -float(held["behind"]), 0.0) - turn * tip * scale)
	return model_node


## The point in the fist a tool is held at, in the hand bone's space.
func grip_at() -> Vector3:
	return _grip_at


## The place a tool rests in when not in her hand: her back, whatever it is.
static func rest_place(_tool: StringName) -> StringName:
	return &"back"


## The fist from the bones of the fingers in the fist's pose, in the hand's
## space: the curled middle finger rings the handle (the middle of its joints);
## the handle goes through the fist from the little finger's side.
func _find_grip(poses: Dictionary[int, Quaternion]) -> void:
	var hand := skeleton.find_bone(HAND)
	if hand < 0 or skeleton.find_bone(HAND + "Middle4") < 0 or skeleton.find_bone(HAND + "Pinky4") < 0:
		return
	var middle := Vector3.ZERO
	var pinky := Vector3.ZERO
	for joint in range(1, 5):
		middle += _in_hand(HAND + "Middle%d" % joint, hand, poses) / 4.0
		pinky += _in_hand(HAND + "Pinky%d" % joint, hand, poses) / 4.0
	_grip_at = middle
	_grip_out = (middle - pinky).normalized()
	_grip_palm = _grip_out.cross(_grip_at.normalized()).normalized()


## Where `bone_name` is in the space of the bone `hand`, its chain turned as
## `poses` has it (else as at rest).
func _in_hand(bone_name: String, hand: int, poses: Dictionary[int, Quaternion]) -> Vector3:
	var bone := skeleton.find_bone(bone_name)
	var t := Transform3D.IDENTITY
	while bone >= 0 and bone != hand:
		var rest := skeleton.get_bone_rest(bone)
		var turn: Quaternion = poses.get(bone, rest.basis.get_rotation_quaternion())
		t = Transform3D(Basis(turn).scaled(rest.basis.get_scale()), rest.origin) * t
		bone = skeleton.get_bone_parent(bone)
	return t.origin


## The turns of the finger bones (thumb, middle, little finger of both hands)
## in the fist: FIST_FROM at FIST_AT.
func fist_poses() -> Dictionary[int, Quaternion]:
	var poses: Dictionary[int, Quaternion] = {}
	if animation_player == null or not animation_player.has_animation(FIST_FROM):
		return poses
	var grip := animation_player.get_animation(FIST_FROM)
	for track in grip.get_track_count():
		if grip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var bone_name := String(grip.track_get_path(track).get_concatenated_subnames())
		if not bone_name.contains("Hand") or not (bone_name.contains("Thumb") or bone_name.contains("Middle") or bone_name.contains("Pinky")):
			continue
		var bone := skeleton.find_bone(bone_name)
		if bone >= 0:
			poses[bone] = grip.rotation_track_interpolate(track, FIST_AT)
	return poses


## Fists of both hands: every finger bone takes its turn from the grip of FIST_FROM.
func _build_fists() -> void:
	var fists := FingerFists.new()
	fists.name = "FingerFists"
	fists.poses = fist_poses()
	skeleton.add_child(fists)


## The hit's flash first, then the violet of the glitch.
func _wanted_overlay() -> Material:
	var wanted := super._wanted_overlay()
	if wanted != null or glitch_alpha <= 0.0 or _glitch_material == null:
		return wanted
	_glitch_material.albedo_color = Color(COLOR_GLITCH, clampf(glitch_alpha, 0.0, 1.0))
	return _glitch_material


## The clips of the other files as their libraries ("extra/falling_down").
func _add_extra_clips() -> void:
	var folder := ArtModel.character_path(model_name).get_base_dir()
	for library: StringName in EXTRAS:
		var extra := ArtModel.load_scene(folder.path_join(EXTRAS[library]))
		if extra == null:
			continue
		var player := ArtModel.animation_player_of(extra)
		if player != null and animation_player != null:
			# A file whose armature stands otherwise than the model's (fixed_extra3:
			# no turn, the model's -90 degrees about X): its root bone's keys are in
			# another space - she lay down and ran off in the charge (the author).
			var extra_skeleton := ArtModel.skeleton_of(extra)
			var to_model := Transform3D.IDENTITY
			if extra_skeleton != null:
				to_model = _skeleton_to_file.affine_inverse() * _chain(extra_skeleton, extra)
			var clips := AnimationLibrary.new()
			for clip in player.get_animation_list():
				var animation := player.get_animation(clip).duplicate() as Animation
				animation.loop_mode = Animation.LOOP_NONE
				if not to_model.is_equal_approx(Transform3D.IDENTITY):
					_root_into(animation, to_model)
				ArtModel.pin_hips(animation, skeleton, model, ArtModel.Pin.DRIFT)
				clips.add_animation(clip, animation)
			animation_player.add_animation_library(library, clips)
		extra.free()


## The transform from `node` up to `root` (`root`'s own not counted).
static func _chain(node: Node, root: Node) -> Transform3D:
	var out := Transform3D.IDENTITY
	var at := node
	while at != null and at != root:
		if at is Node3D:
			out = (at as Node3D).transform * out
		at = at.get_parent()
	return out


## The keys of the skeleton's root bones in `animation` moved by `turn` (from
## the space of another file's skeleton into the model's); the other bones are
## local to their parents and stay.
func _root_into(animation: Animation, turn: Transform3D) -> void:
	var rotation := turn.basis.get_rotation_quaternion()
	for track in animation.get_track_count():
		var bone := skeleton.find_bone(String(animation.track_get_path(track).get_concatenated_subnames()))
		if bone < 0 or skeleton.get_bone_parent(bone) >= 0:
			continue
		for key in animation.track_get_key_count(track):
			var value: Variant = animation.track_get_key_value(track, key)
			match animation.track_get_type(track):
				Animation.TYPE_POSITION_3D:
					animation.track_set_key_value(track, key, turn * (value as Vector3))
				Animation.TYPE_ROTATION_3D:
					animation.track_set_key_value(track, key, rotation * (value as Quaternion))


## The drum turned over whatever the clip does with the head: about the drum's
## axis (a point fixed on the head), along the head's own vertical.
class HeadTurn:
	extends SkeletonModifier3D

	var look: BossLook
	var bone: int = -1
	## The head's vertical and the drum's axis, in the head's own space.
	var axis: Vector3 = Vector3.UP
	var pivot: Vector3 = Vector3.ZERO

	func _process_modification() -> void:
		var skeleton := get_skeleton()
		if skeleton == null or look == null or bone < 0 or absf(look.drum_angle) < 0.0001:
			return
		var pose := skeleton.get_bone_global_pose(bone)
		var turn := Basis((pose.basis * axis).normalized(), look.drum_angle)
		var centre := pose * pivot
		skeleton.set_bone_global_pose(bone, Transform3D(turn * pose.basis, centre + turn * (pose.origin - centre)))


## The fingers held in the fist of FIST_FROM whatever the clip does with them.
class FingerFists:
	extends SkeletonModifier3D

	## bone -> its turn in the fist.
	var poses: Dictionary[int, Quaternion] = {}

	func _process_modification() -> void:
		var skeleton := get_skeleton()
		if skeleton == null:
			return
		for bone: int in poses:
			skeleton.set_bone_pose_rotation(bone, poses[bone])


## A long tool never goes into her body: when the line out of the fist points
## into the body, the hand turns at the wrist until it points out and a little
## down (the clips were made with no tool in the hand).
class WristGuard:
	extends SkeletonModifier3D

	## A bigger turn twists the skin of the wrist.
	const MAX_TURN_DEG := 35.0

	var look: BossLook
	var hand: int = -1
	var hips: int = -1
	## The line out of the fist and the fist, in the hand's own space; the
	## vertical, in the skeleton's.
	var out: Vector3 = Vector3.UP
	var fist: Vector3 = Vector3.ZERO
	var up: Vector3 = Vector3.UP

	func _process_modification() -> void:
		var skeleton := get_skeleton()
		if skeleton == null or look == null or not look.guard_wrist or hand < 0 or hips < 0:
			return
		var pose := skeleton.get_bone_global_pose(hand)
		var line := (pose.basis * out).normalized()
		var at := pose * fist
		var to_body := skeleton.get_bone_global_pose(hips).origin - at
		to_body -= up * to_body.dot(up)
		if to_body.length() < 0.001:
			return
		to_body = to_body.normalized()
		var into := line.dot(to_body)
		if into <= 0.0:
			return
		# The part of the line that goes into the body mirrored, a little down;
		# no more than MAX_TURN_DEG, and smoothly by how far it points in.
		var wanted := (line - to_body * into * 2.0 - up * 0.3).normalized()
		var full := Quaternion(line, wanted)
		var share := minf(1.0, deg_to_rad(MAX_TURN_DEG) / maxf(full.get_angle(), 0.001)) * smoothstep(0.0, 0.35, into)
		var turn := Quaternion.IDENTITY.slerp(full, share)
		skeleton.set_bone_global_pose(hand, Transform3D(Basis(turn) * pose.basis, pose.origin))


## Both upper arms a little off the body, about the body's forward axis.
class ArmSpread:
	extends SkeletonModifier3D

	var look: BossLook
	var forward: Vector3 = Vector3.FORWARD
	var bones: Array[int] = []

	func _process_modification() -> void:
		var skeleton := get_skeleton()
		if skeleton == null or look == null or look.arm_spread <= 0.0:
			return
		for i in bones.size():
			if bones[i] < 0:
				continue
			# The left arm (+X side) turns to +X, the right one to -X.
			var angle := deg_to_rad(ARM_SPREAD_DEG) * look.arm_spread * (1.0 if i == 0 else -1.0)
			var pose := skeleton.get_bone_global_pose(bones[i])
			skeleton.set_bone_global_pose(bones[i], Transform3D(Basis(forward, angle) * pose.basis, pose.origin))
