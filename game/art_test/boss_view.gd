## The boss Triple-Faced (rules §7а) shown to the author before she is in the
## game: the model of the art folder under the game's camera, with the hero
## beside her for the scale. It goes round and round: each personality walks and
## does its moves with its weapon, then the switch of §7а.7 (the drum shudders,
## turns 120 degrees with an overshoot, the eyes go out and light on the new
## face, the weapon goes to the belt or the back and the new one into the hand,
## violet on the body), and at the end the finale (the drum spins, she falls).
## Not a part of the game: nothing leads here, the export leaves art_test/* out.
##
## Keys: Space pause, Right the next step, C the camera (closer / the head close
## up / the game's), S slow motion, Esc quit. Command line (after `--`):
## shots=<folder> saves frames of one round into the folder and quits (run with
## --fixed-fps 30).
extends Node3D

const ArtGlb := preload("res://art_test/art_glb.gd")

const BOSS_DIR := "assets/characters/boss_triple/"
## The model and the libraries of animations on the same skeleton: name -> file.
const LIBRARIES := {&"": "fixed.glb", &"extra": "fixed_extra.glb", &"extra2": "fixed_extra2.glb"}
## The fists are the grip of a library move made with a weapon in both hands: the
## fingers of Heavy_Hammer_Swing hold its handle the whole move (about 79 degrees).
const FIST_FROM := "Heavy_Hammer_Swing"
const FIST_AT := 0.0
const HERO_GLB := "assets/characters/hero/fixed.glb"
const MOP_GLB := "assets/props/tier1_workers/mop/model.glb"
const LADLE_GLB := "assets/props/tier1_workers/boss_ladle/model.glb"
const KEYS_GLB := "assets/props/tier1_workers/boss_keys/model.glb"
const BOSS_HEIGHT := 2.9
const HERO_HEIGHT := 1.8
const HEAD := "mixamorig_Head"
const HAND := "mixamorig_RightHand"
const FOREARM := "mixamorig_RightForeArm"
const BELT := "mixamorig_Hips"
const BACK := "mixamorig_Spine2"
const ARMS := ["mixamorig_LeftArm", "mixamorig_RightArm"]

## The drum (even_drum_faces.py put the three faces 120 degrees apart, each
## looking outwards): its axis in glTF space (x, z, metres; the model looks
## along +Z), where each face looks (degrees from +Z towards +X), how far its
## eyes are from the axis.
const DRUM_AXIS := Vector2(-0.0195, -0.0735)
const EYE_Y := 1.64
const EYES_AT := 0.2
const EYE_APART := 0.032
const FACES := {
	&"concierge": {"angle": -3.0, "name": "ВАХТЁРША", "weapon": &"keys"},
	&"cook": {"angle": 117.0, "name": "КУХАРКА", "weapon": &"ladle"},
	&"cleaner": {"angle": -123.0, "name": "УБОРЩИЦА", "weapon": &"mop"},
}
const WEAPON_NAMES := {&"keys": "связка ключей со свистком", &"ladle": "половник", &"mop": "швабра"}
## From the grip to the middle of a weapon, metres: where it is held from.
const WEAPON_HALF := {&"keys": 0.0, &"ladle": 0.33, &"mop": 0.72}
## The weapon models, measured on their meshes (glTF space of each prop): the tip of the handle (the top
## of the keys' ring), the middle of the far end, the length along that line in the file; the length in
## the world, metres; how far the tip sits behind the middle of the fist.
const HELD := {
	&"ladle": {"path": LADLE_GLB, "tip": Vector3(0.0, 0.324, -0.461), "far": Vector3(0.006, -0.249, 0.247), "file_length": 1.045, "length": 0.6, "behind": 0.05},
	&"keys": {"path": KEYS_GLB, "tip": Vector3(0.02, 0.466, -0.1), "far": Vector3(0.005, -0.295, 0.048), "file_length": 0.963, "length": 0.45, "behind": 0.03},
	&"mop": {"path": MOP_GLB, "tip": Vector3(0.008, 0.474, 0.0), "far": Vector3(0.001, -0.409, 0.002), "file_length": 0.95, "length": 1.6, "behind": 0.12},
}
## Where a weapon waits, in the model's own space (metres of the file, +Z ahead, her right is -X): on the
## belt at the hips, outside her belly, hanging down; the mop across the back, its stick over the left shoulder.
## The author: both weapons not in the hand lie across the back side by side,
## parallel (on the belt they floated off her hips). Two places on the back, in
## the model's own space (metres of the file, +Z ahead, her right is -X): the
## middle of each place, the line of the weapons (down to her right hip).
## Three places: in the glitch all three weapons are on the back (the author: empty hands while she glitches).
## Side by side across the line (the author: on one line the ladle and the mop stuck together), clear of
## her back: it stands out from 0.19 at the shoulder blades to 0.29 at the right hip (measured), so the line
## leans off the body towards its lower end.
const BACK_PLACES := [Vector3(0.072, 1.246, -0.33), Vector3(0.0, 1.3, -0.33), Vector3(-0.072, 1.354, -0.33)]
const BACK_LINE := Vector3(-0.6, -0.8, -0.075)
## From the grip to the far end, metres.
const WEAPON_LENGTH := {&"keys": 0.45, &"ladle": 0.8, &"mop": 1.6}
## While she is shocked a weapon hangs from her loose fist: this far from the vertical at least, swinging with the shocks.
const DANGLE_MIN_DEG := 20.0
const DANGLE_SWING_DEG := 12.0

## §7а.7, seconds.
const SWITCH_SEC := 1.75
const SHUDDER_SEC := 0.3
const SHUDDERS := 3.0
const SHUDDER_DEG := 10.0
const TURN_END := 1.1
const EYES_ON := 1.1
const EYES_BLINK_SEC := 0.2
const STRAIGHTEN_AT := 1.4
## The author: the hands are empty for the glitch - the weapon goes onto the back when the shocks begin, the new one comes into the hand when she straightens.
const SWAP_OUT := 0.3
const SWAP_IN := 1.15
const OVERSHOOT := 135.0 / 120.0
const FINALE_SPIN_SEC := 1.5
const FINALE_TURNS := 2.5
## The upper arms away from the body: the library moves are made for a slim body.
const ARM_SPREAD_DEG := 16.0
const SLOW := 0.25

const VIOLET := Color(0.62, 0.3, 0.95)
const EYE_RED := Color(1.0, 0.08, 0.05)
const CAMERA_FOV := 38.0
## The cameras, key C: closer than the game, the head close up (the drum and the faces), the game's own (24 m, 55 degrees).
const VIEWS := [
	{"distance": 6.0, "pitch": 50.0, "focus": Vector3(-0.5, 1.2, 0.0), "name": "ближе"},
	{"distance": 3.6, "pitch": 28.0, "focus": Vector3(0.0, 2.45, 0.0), "name": "голова крупно"},
	{"distance": 24.0, "pitch": 55.0, "focus": Vector3.ZERO, "name": "как в игре"},
	{"distance": 1.8, "pitch": 35.0, "focus": Vector3.ZERO, "name": "правая рука", "hand": HAND},
	{"distance": 1.8, "pitch": 35.0, "focus": Vector3.ZERO, "name": "левая рука", "hand": "mixamorig_LeftHand"},
	{"distance": 4.2, "pitch": 35.0, "focus": Vector3(0.0, 1.9, 0.0), "name": "спина", "behind": true},
]

## The drum turned over whatever the animation does with the head: about the
## drum's axis (a point fixed on the head), along the head's own vertical.
class ViewDrumTurn:
	extends SkeletonModifier3D
	var degrees: float = 0.0
	var bone: int = -1
	## The head's vertical and the drum's axis, in the head's own space.
	var axis: Vector3 = Vector3.UP
	var pivot: Vector3 = Vector3.ZERO

	func _process_modification() -> void:
		var skeleton := get_skeleton()
		if skeleton == null or bone < 0:
			return
		var pose := skeleton.get_bone_global_pose(bone)
		var turn := Basis((pose.basis * axis).normalized(), deg_to_rad(degrees))
		var centre := pose * pivot
		skeleton.set_bone_global_pose(bone, Transform3D(turn * pose.basis, centre + turn * (pose.origin - centre)))


## The fingers held in the fist of FIST_FROM whatever the move does with them
## (the moves without a weapon open the hands; a bend of my own broke the fingers).
class ViewFists:
	extends SkeletonModifier3D
	## bone -> its turn in the fist
	var poses: Dictionary = {}

	func _process_modification() -> void:
		var skeleton := get_skeleton()
		if skeleton == null:
			return
		for bone: int in poses:
			skeleton.set_bone_pose_rotation(bone, poses[bone])


## A long weapon never goes into her body: when the line out of the fist
## points into the body, the hand turns at the wrist until it points out (the
## library moves were made without a weapon in the hand).
class ViewWristGuard:
	extends SkeletonModifier3D
	## A bigger turn twists the skin of the wrist.
	const MAX_TURN_DEG := 35.0
	var guarding: bool = false
	var hand: int = -1
	var hips: int = -1
	## The line out of the fist and the fist, in the hand's own space; the vertical, in the skeleton's.
	var out: Vector3 = Vector3.UP
	var fist: Vector3 = Vector3.ZERO
	var up: Vector3 = Vector3.UP

	func _process_modification() -> void:
		var skeleton := get_skeleton()
		if skeleton == null or not guarding or hand < 0 or hips < 0:
			return
		var pose := skeleton.get_bone_global_pose(hand)
		var line := (pose.basis * out).normalized()
		var at := pose * fist
		var centre := skeleton.get_bone_global_pose(hips).origin
		var to_body := centre - at
		to_body -= up * to_body.dot(up)
		if to_body.length() < 0.001:
			return
		to_body = to_body.normalized()
		var into := line.dot(to_body)
		if into <= 0.0:
			return
		# mirror the part of the line that goes into the body, and let it go down a little
		var wanted := (line - to_body * into * 2.0 - up * 0.3).normalized()
		var full := Quaternion(line, wanted)
		var angle := full.get_angle()
		var share := minf(1.0, deg_to_rad(MAX_TURN_DEG) / maxf(angle, 0.001)) * smoothstep(0.0, 0.35, into)
		var turn := Quaternion.IDENTITY.slerp(full, share)
		skeleton.set_bone_global_pose(hand, Transform3D(Basis(turn) * pose.basis, pose.origin))


## Both upper arms a little away from the body, about the body's forward axis.
class ViewArmSpread:
	extends SkeletonModifier3D
	var amount: float = 1.0
	var forward: Vector3 = Vector3.FORWARD
	var bones: Array[int] = []

	func _process_modification() -> void:
		var skeleton := get_skeleton()
		if skeleton == null or amount <= 0.0:
			return
		for i in bones.size():
			if bones[i] < 0:
				continue
			# the left arm (+X side) turns to +X, the right one to -X
			var angle := deg_to_rad(ARM_SPREAD_DEG) * amount * (1.0 if i == 0 else -1.0)
			var pose := skeleton.get_bone_global_pose(bones[i])
			skeleton.set_bone_global_pose(bones[i], Transform3D(Basis(forward, angle) * pose.basis, pose.origin))


var _boss_root: Node3D
var _boss: Node3D
var _player: AnimationPlayer
var _skeleton: Skeleton3D
var _drum: ViewDrumTurn
var _spread: ViewArmSpread
var _guard: ViewWristGuard
var _eyes: Dictionary = {}
var _weapons: Dictionary = {}
var _attachments: Dictionary = {}
var _meshes: Array[MeshInstance3D] = []
var _glitch: StandardMaterial3D
var _camera: Camera3D
var _view: int = 0
## The camera turned round her (degrees), closer or farther, turning by itself (R).
var _yaw: float = 0.0
var _zoom: float = 1.0
var _orbit: bool = false
var _caption: Label
var _subcaption: Label
var _steps: Array[Dictionary] = []
var _step: int = -1
var _step_time: float = 0.0
var _paused: bool = false
var _slow: bool = false
var _drum_deg: float = 0.0
var _face: StringName = &"concierge"
## The weapon hanging from the loose fist (none: "").
var _dangling: StringName = &""
## The weapon in the fist ("": none); the hanging one swings hard while she is shocked.
var _in_hand: StringName = &""
## Which weapon lies in each place on the back ("": free).
var _back: Array[StringName] = [&"", &"", &""]
var _shocked: bool = false
## The grip in the right fist, in the hand bone's space: where, which way the
## weapon goes out of the fist, which way the palm faces.
var _grip_at: Vector3
var _skeleton_to_root: Transform3D
var _grip_out: Vector3
var _grip_palm: Vector3
var _shots_dir: String = ""
var _shot_times: Array = []
var _shot_count: int = 0


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("shots="):
			_shots_dir = argument.trim_prefix("shots=")
			DirAccess.make_dir_recursive_absolute(_shots_dir)
	_build_world()
	_build_boss()
	_build_hero()
	_build_steps()
	_next_step()


func _build_world() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.04, 0.04, 0.06)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.45, 0.48, 0.58)
	environment.ambient_light_energy = 0.3
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58.0, 35.0, 0.0)
	sun.light_color = Color(1.0, 0.88, 0.72)
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	add_child(sun)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 5.0, 1.0)
	lamp.light_color = Color(1.0, 0.8, 0.55)
	lamp.light_energy = 1.2
	lamp.omni_range = 11.0
	add_child(lamp)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(22.0, 22.0)
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.2, 0.22, 0.27)
	floor_material.roughness = 0.9
	plane.material = floor_material
	floor_mesh.mesh = plane
	add_child(floor_mesh)
	var spot := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.01
	var spot_material := StandardMaterial3D.new()
	spot_material.albedo_color = Color(0.42, 0.05, 0.04, 0.55)
	spot_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spot_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material = spot_material
	spot.mesh = disc
	spot.position.y = 0.01
	add_child(spot)
	_camera = Camera3D.new()
	_camera.fov = CAMERA_FOV
	_camera.far = 200.0
	add_child(_camera)
	_place_camera()
	var layer := CanvasLayer.new()
	add_child(layer)
	_caption = _label(layer, Vector2(30.0, 24.0), 44)
	_subcaption = _label(layer, Vector2(32.0, 84.0), 28)
	var help := _label(layer, Vector2(32.0, 0.0), 17)
	help.text = "Пробел — пауза · → — следующий шаг · C — камера: ближе / голова крупно / как в игре / правая рука / левая рука / спина · мышь — крутить, колесо — ближе · R — вращение · S — замедление ×4 · P — кадр · Esc — выход"
	help.anchor_top = 1.0
	help.anchor_bottom = 1.0
	help.offset_top = -44.0


func _label(parent: Node, at: Vector2, size: int) -> Label:
	var label := Label.new()
	label.position = at
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 6)
	parent.add_child(label)
	return label


func _place_camera() -> void:
	var view: Dictionary = VIEWS[_view]
	var distance: float = view["distance"]
	var pitch := deg_to_rad(float(view["pitch"]))
	var focus: Vector3 = view["focus"]
	if view.has("hand") and _skeleton != null:
		focus = _attach(String(view["hand"])).global_position
	var back := -1.0 if view.get("behind", false) else 1.0
	var offset := Vector3(0.0, sin(pitch), cos(pitch) * back) * distance * _zoom
	_camera.position = focus + Basis(Vector3.UP, deg_to_rad(_yaw)) * offset
	_camera.look_at(focus, Vector3.UP)


func _build_boss() -> void:
	_boss_root = Node3D.new()
	add_child(_boss_root)
	_boss = ArtGlb.load_glb(ArtGlb.asset_path(BOSS_DIR + String(LIBRARIES[&""])))
	if _boss == null:
		push_error("boss view: no model in %s (git lfs pull?)" % BOSS_DIR)
		return
	_boss_root.add_child(_boss)
	var file_height := ArtGlb.bounds(_boss).size.y
	_boss_root.scale = Vector3.ONE * (BOSS_HEIGHT / maxf(file_height, 0.01))
	ArtToon.attach(_boss)
	_player = _boss.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	_skeleton = _boss.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for library: StringName in LIBRARIES:
		if library == &"":
			continue
		var extra := ArtGlb.load_glb(ArtGlb.asset_path(BOSS_DIR + String(LIBRARIES[library])))
		if extra == null:
			continue
		var extra_player := extra.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		_player.add_animation_library(library, extra_player.get_animation_library(&"").duplicate(true))
		extra.free()
	for looped in [_anim("Idle"), _anim("Slow_Orc_Walk")]:
		_player.get_animation(looped).loop_mode = Animation.LOOP_LINEAR
	print("boss view: animations ", _player.get_animation_list())
	for node in _boss.find_children("*", "MeshInstance3D", true, false):
		_meshes.append(node as MeshInstance3D)
	_glitch = StandardMaterial3D.new()
	_glitch.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glitch.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glitch.albedo_color = Color(VIOLET, 0.0)
	var skeleton_to_root := ArtGlb.to_root(_skeleton, _boss)
	_skeleton_to_root = skeleton_to_root
	var root_to_skeleton := skeleton_to_root.affine_inverse()
	var up_s := (root_to_skeleton.basis * Vector3.UP).normalized()
	var forward_s := (root_to_skeleton.basis * Vector3.BACK).normalized()
	_spread = ViewArmSpread.new()
	_spread.forward = forward_s
	for arm: String in ARMS:
		_spread.bones.append(_skeleton.find_bone(arm))
	_skeleton.add_child(_spread)
	_build_fists()
	var head := _skeleton.find_bone(HEAD)
	var head_rest := _skeleton.get_bone_global_rest(head)
	_drum = ViewDrumTurn.new()
	_drum.bone = head
	_drum.axis = (head_rest.basis.inverse() * up_s).normalized()
	_drum.pivot = head_rest.affine_inverse() * (root_to_skeleton * Vector3(DRUM_AXIS.x, EYE_Y, DRUM_AXIS.y))
	_skeleton.add_child(_drum)
	var head_rest_root := skeleton_to_root * head_rest
	var on_head := _attach(HEAD)
	for face: StringName in FACES:
		var angle := deg_to_rad(float(FACES[face]["angle"]))
		var outward := Vector3(sin(angle), 0.0, cos(angle))
		var side := Vector3(cos(angle), 0.0, -sin(angle))
		var centre := Vector3(DRUM_AXIS.x, EYE_Y, DRUM_AXIS.y) + outward * EYES_AT
		var pair := Node3D.new()
		on_head.add_child(pair)
		for sign_ in [-1.0, 1.0]:
			var eye := MeshInstance3D.new()
			var ball := SphereMesh.new()
			ball.radius = 0.02
			ball.height = 0.04
			var glow := StandardMaterial3D.new()
			glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			glow.albedo_color = EYE_RED
			ball.material = glow
			eye.mesh = ball
			eye.position = head_rest_root.affine_inverse() * (centre + side * EYE_APART * sign_)
			pair.add_child(eye)
		_eyes[face] = pair
	_find_grip(root_to_skeleton)
	_guard = ViewWristGuard.new()
	_guard.hand = _skeleton.find_bone(HAND)
	_guard.hips = _skeleton.find_bone(BELT)
	_guard.out = _grip_out
	_guard.fist = _grip_at
	_guard.up = up_s
	_skeleton.add_child(_guard)
	_build_weapons()
	_show_face(&"concierge")


## Fists of both hands: every finger bone takes its turn from the grip of FIST_FROM.
func _build_fists() -> void:
	var fists := ViewFists.new()
	var grip := _player.get_animation(_anim(FIST_FROM))
	for track in grip.get_track_count():
		if grip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var bone_name := String(grip.track_get_path(track).get_concatenated_subnames())
		if not bone_name.contains("Hand") or not (bone_name.contains("Thumb") or bone_name.contains("Middle") or bone_name.contains("Pinky")):
			continue
		var bone := _skeleton.find_bone(bone_name)
		if bone >= 0:
			fists.poses[bone] = grip.rotation_track_interpolate(track, FIST_AT)
	if fists.poses.is_empty():
		push_warning("boss view: no finger tracks in %s, no fists" % FIST_FROM)
	print("boss view: fists from %s, %d finger bones" % [FIST_FROM, fists.poses.size()])
	_skeleton.add_child(fists)


## The first animation whose name holds `key` (the libraries: "extra/...").
func _anim(key: String) -> String:
	for name in _player.get_animation_list():
		if name.to_lower().contains(key.to_lower()):
			return name
	push_warning("boss view: no animation like %s" % key)
	return _player.get_animation_list()[0]


## The fist in the rest pose (A-pose, palms down): the fist is a third of the
## forearm past the wrist, a weapon goes out of it on the thumb's side (the
## body's forward), the palm faces the floor.
func _find_grip(_root_to_skeleton: Transform3D) -> void:
	# where the bones of the fingers are in the fist, in the hand's own space
	var fist := _skeleton.get_children().filter(func(n: Node) -> bool: return n is ViewFists)
	var poses: Dictionary = (fist[0] as ViewFists).poses if not fist.is_empty() else {}
	var hand := _skeleton.find_bone(HAND)
	var in_hand := func(bone_name: String) -> Vector3:
		var bone := _skeleton.find_bone(bone_name)
		var t := Transform3D.IDENTITY
		while bone >= 0 and bone != hand:
			var rest := _skeleton.get_bone_rest(bone)
			var turn: Quaternion = poses.get(bone, rest.basis.get_rotation_quaternion())
			t = Transform3D(Basis(turn).scaled(rest.basis.get_scale()), rest.origin) * t
			bone = _skeleton.get_bone_parent(bone)
		return t.origin
	var middle := Vector3.ZERO
	var pinky := Vector3.ZERO
	for joint in range(1, 5):
		middle += in_hand.call(HAND + "Middle%d" % joint) / 4.0
		pinky += in_hand.call(HAND + "Pinky%d" % joint) / 4.0
	# the curled middle finger rings the handle: the middle of its joints; the handle goes
	# through the fist from the little finger's side to the thumb's
	_grip_at = middle
	_grip_out = (middle - pinky).normalized()
	var wrist_to_fist := _grip_at.normalized()
	_grip_palm = _grip_out.cross(wrist_to_fist).normalized()


func _attach(bone_name: String) -> BoneAttachment3D:
	if _attachments.has(bone_name):
		return _attachments[bone_name]
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = bone_name
	_skeleton.add_child(attachment)
	_attachments[bone_name] = attachment
	return attachment


## Stand-ins for the weapons until their models (the author's "yes" first); the
## mop is the model of the props. Metres of the world; each weapon is held at
## its origin and goes out along its +Y (the keys hang down along -Y).
func _build_weapons() -> void:
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.55, 0.56, 0.58)
	metal.metallic = 0.6
	metal.roughness = 0.45
	var ladle := Node3D.new()
	var ladle_model := _held_model(&"ladle")
	if ladle_model != null:
		ladle.add_child(ladle_model)
	_weapons[&"ladle"] = ladle
	var keys := Node3D.new()
	var keys_model := _held_model(&"keys")
	if keys_model != null:
		keys.add_child(keys_model)
	_weapons[&"keys"] = keys
	if ladle_model == null:
		_stand_in_ladle(ladle, metal)
	if keys_model == null:
		_stand_in_keys(keys, metal)
	_build_mop(metal)
	for weapon: StringName in _weapons:
		ArtToon.attach(_weapons[weapon])


## A model of the props in the weapon's frame: the grip (the middle of the fist) at
## the origin, the weapon going out along +Y, its handle's tip `behind` metres behind
## the grip, scaled to `length` metres along its line.
func _held_model(weapon: StringName) -> Node3D:
	var held: Dictionary = HELD[weapon]
	var model := ArtGlb.load_glb(ArtGlb.asset_path(String(held["path"])))
	if model == null:
		return null
	var tip: Vector3 = held["tip"]
	var line: Vector3 = (held["far"] as Vector3) - tip
	var s := float(held["length"]) / float(held["file_length"])
	var turn := Basis(Quaternion(line.normalized(), Vector3.UP))
	model.transform = Transform3D(turn.scaled(Vector3.ONE * s), Vector3(0.0, -float(held["behind"]), 0.0) - turn * tip * s)
	return model


func _stand_in_ladle(ladle: Node3D, metal: Material) -> void:
	ladle.add_child(_piece(_cylinder(0.022, 0.75), metal, Vector3(0.0, 0.3, 0.0)))
	var bowl := SphereMesh.new()
	bowl.radius = 0.15
	bowl.height = 0.15
	bowl.is_hemisphere = true
	var bowl_piece := _piece(bowl, metal, Vector3(0.0, 0.72, 0.0))
	bowl_piece.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	ladle.add_child(bowl_piece)


func _stand_in_keys(keys: Node3D, metal: Material) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.1
	ring.outer_radius = 0.125
	var ring_piece := _piece(ring, metal, Vector3(0.0, -0.11, 0.0))
	ring_piece.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	keys.add_child(ring_piece)
	for k in 6:
		var key := BoxMesh.new()
		key.size = Vector3(0.03, 0.2, 0.012)
		var key_piece := _piece(key, metal, Vector3(-0.09 + 0.036 * k, -0.32, 0.0))
		key_piece.rotation_degrees = Vector3(0.0, 0.0, -20.0 + 8.0 * k)
		keys.add_child(key_piece)
	var whistle := _piece(_cylinder(0.025, 0.09), metal, Vector3(0.14, -0.24, 0.0))
	whistle.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	keys.add_child(whistle)


func _build_mop(metal: Material) -> void:
	var mop_holder := Node3D.new()
	var mop := _held_model(&"mop")
	if mop != null:
		mop_holder.add_child(mop)
	else:
		mop_holder.add_child(_piece(_cylinder(0.025, 1.7), metal, Vector3(0.0, 0.73, 0.0)))
	_weapons[&"mop"] = mop_holder


func _cylinder(radius: float, length: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	return mesh


func _piece(mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = material
	piece.position = at
	return piece


## The weapon in the fist (held at its end, going out of the fist on the thumb's
## side; the keys hang from the fist) or in its place: the ladle and the keys
## hang from the belt, the mop lies across the back.
func _put_weapon(weapon: StringName, in_hand: bool) -> void:
	var root: Node3D = _weapons[weapon]
	var bone := HAND
	if not in_hand:
		bone = BACK
	if root.get_parent() != null:
		root.get_parent().remove_child(root)
	_attach(bone).add_child(root)
	var unscale := 1.0 / _boss_root.scale.x
	var basis := Basis.IDENTITY
	var at := Vector3.ZERO
	if in_hand:
		var y := _grip_out if weapon != &"keys" else _grip_palm
		var z := _grip_palm.cross(y).normalized() if weapon != &"keys" else _grip_out
		basis = Basis(y.cross(z).normalized(), y, z)
		at = _grip_at
	else:
		# the free place on the back; the weapon's middle on it, along the line
		var slot := _back.find(weapon)
		if slot < 0:
			slot = _back.find(&"")
			_back[slot] = weapon
		var bone_rest_root := _skeleton_to_root * _skeleton.get_bone_global_rest(_skeleton.find_bone(BACK))
		var to_bone := bone_rest_root.affine_inverse()
		var along := (to_bone.basis * BACK_LINE).normalized()
		var side := along.cross(Vector3.FORWARD).normalized()
		basis = Basis(side, along, side.cross(along).normalized())
		var half := (float(HELD[weapon]["length"]) * 0.5 - float(HELD[weapon]["behind"])) * unscale
		at = to_bone * (BACK_PLACES[slot] as Vector3) - along * half
	root.transform = Transform3D(basis.scaled(Vector3.ONE * unscale), at)
	if in_hand:
		_in_hand = weapon
		var was := _back.find(weapon)
		if was >= 0:
			_back[was] = &""
	elif _in_hand == weapon:
		_in_hand = &""
	if _guard != null:
		_guard.guarding = _in_hand != &"" and _in_hand != &"keys"


## `weapon` hangs from the loose fist (she is shocked), or ("") every weapon
## back in a firm grip.
func _hold(weapon: StringName, shocked: bool = true) -> void:
	if weapon != &"keys":
		weapon = &""
	if _dangling != &"" and _dangling != weapon:
		_put_weapon(_dangling, true)
	_dangling = weapon
	_shocked = shocked and weapon != &""
	if weapon == &"":
		return
	var root: Node3D = _weapons[weapon]
	if root.get_parent() != self:
		root.get_parent().remove_child(root)
		add_child(root)
	_dangle()


## The hanging weapon follows the fist: down and a little outwards, off the
## body, never through the floor, swinging with the shocks.
func _dangle() -> void:
	if _dangling == &"":
		return
	var root: Node3D = _weapons[_dangling]
	var fist := _attach(HAND).global_transform * _grip_at
	var outward := Vector3(fist.x - _boss_root.global_position.x, 0.0, fist.z - _boss_root.global_position.z)
	outward = outward.normalized() if outward.length() > 0.01 else Vector3.LEFT
	var length: float = WEAPON_LENGTH[_dangling]
	var least := DANGLE_MIN_DEG if _shocked else 3.0
	var lean := maxf(least, rad_to_deg(acos(clampf((fist.y - 0.05) / length, -1.0, 1.0))))
	lean += DANGLE_SWING_DEG * sin(_step_time * 23.0) * sin(_step_time * 7.0) if _shocked else 4.0 * sin(_step_time * 2.5)
	var y := (Vector3.DOWN * cos(deg_to_rad(lean)) + outward * sin(deg_to_rad(lean))).normalized()
	var x := y.cross(Vector3.UP).normalized() if absf(y.y) < 0.99 else Vector3.RIGHT
	root.global_transform = Transform3D(Basis(x, y, x.cross(y)), fist)


func _show_face(face: StringName) -> void:
	_face = face
	for other: StringName in _eyes:
		(_eyes[other] as Node3D).visible = other == face
	for weapon: StringName in _weapons:
		_put_weapon(weapon, weapon == FACES[face]["weapon"])
	_drum_deg = _drum_for(face)
	_drum.degrees = _drum_deg


## The turn of the drum that brings `face` to the front (the concierge's at 0).
func _drum_for(face: StringName) -> float:
	return float(FACES[&"concierge"]["angle"]) - float(FACES[face]["angle"])


func _build_hero() -> void:
	var hero := ArtGlb.load_glb(ArtGlb.asset_path(HERO_GLB))
	if hero == null:
		return
	var holder := Node3D.new()
	add_child(holder)
	holder.add_child(hero)
	holder.scale = Vector3.ONE * (HERO_HEIGHT / maxf(ArtGlb.bounds(hero).size.y, 0.01))
	holder.position = Vector3(-3.2, 0.0, 1.2)
	holder.rotation_degrees.y = 70.0
	ArtToon.attach(hero)
	var players := hero.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		var hero_player := players[0] as AnimationPlayer
		var names := hero_player.get_animation_list()
		if not names.is_empty():
			hero_player.play(names[0])
			hero_player.seek(0.0, true)
			hero_player.pause()


## One round: three personalities, each walks and does its moves, a switch
## between them, a hit and the stun once, the finale.
func _build_steps() -> void:
	var order: Array[StringName] = [&"concierge", &"cook", &"cleaner"]
	var moves := {
		&"concierge": [["Zombie_Scream", "свисток — зовёт жильцов"], ["Over_Shoulder_Throw", "бросает связку в замок решётки"]],
		&"cook": [["Sword_Slash", "плещет кипятком из половника"], ["Crouch_Pull_and_Throw", "мечет ножи с пояса веером"],
			["Heavy_Hammer_Swing", "поджигает плиту ударом половника"]],
		&"cleaner": [["Axe_Spin_Attack", "мах шваброй по кругу"], ["Reaping_Swing", "разбрызгивает воду шваброй — лужи"],
			["Heavy_Hammer_Swing", "бьёт концом швабры по щитку"]],
	}
	for i in order.size():
		var face := order[i]
		_steps.append({"kind": "move", "face": face, "anim": "Idle", "sec": 1.6, "text": "покой", "shots": [0.8]})
		_steps.append({"kind": "move", "face": face, "anim": "Slow_Orc_Walk", "sec": 2.4, "text": "тяжёлый шаг", "shots": [1.0]})
		for move: Array in moves[face]:
			_steps.append({"kind": "move", "face": face, "anim": move[0], "sec": 0.0, "text": move[1], "shots": [0.35, 0.65]})
		if face == &"cleaner":
			_steps.append({"kind": "move", "face": face, "anim": "Hit_Reaction", "sec": 0.0, "text": "удар по ней", "shots": [0.4]})
			_steps.append({"kind": "move", "face": face, "anim": "Electrocution", "sec": 0.0, "text": "оглушена: аугментацию бьёт током", "shots": [0.2, 0.4, 0.6, 0.8],
				"dangle": true})
		if i < order.size() - 1:
			_steps.append({"kind": "switch", "face": face, "to": order[i + 1], "sec": SWITCH_SEC,
				"shots": [0.15, 0.5, 0.75, 0.95, 1.1, 1.25, 1.6]})
	_steps.append({"kind": "finale", "face": &"cleaner", "sec": 0.0, "shots": [0.3, 0.9, 1.3, 2.2, 3.4]})


func _next_step() -> void:
	_step += 1
	if _step >= _steps.size():
		if not _shots_dir.is_empty():
			get_tree().quit()
			return
		_step = 0
		_show_face(&"concierge")
	_step_time = 0.0
	var step := _steps[_step]
	if not _shots_dir.is_empty():
		_view = 1 if step["kind"] != "move" else (5 if step["text"] in ["покой", "тяжёлый шаг"] else (3 if step.get("dangle", false) else 0))
		_place_camera()
	_shot_times = (step.get("shots", []) as Array).duplicate()
	var face: StringName = step["face"]
	var info: Dictionary = FACES[face]
	_spread.amount = 1.0
	_hold(&"")
	match step["kind"]:
		"move":
			if _face != face:
				_show_face(face)
			if step.get("dangle", false):
				_hold(FACES[face]["weapon"])
			var anim := _anim(step["anim"])
			_player.play(anim, 0.2)
			if float(step["sec"]) <= 0.0:
				step["sec"] = _player.get_animation(anim).length
			_caption.text = "%s — %s" % [info["name"], WEAPON_NAMES[info["weapon"]]]
			_subcaption.text = String(step["text"])
		"switch":
			var to: StringName = step["to"]
			step["from_deg"] = _drum_deg
			# always the same way round: 120 degrees a switch
			step["to_deg"] = _drum_deg + wrapf(_drum_for(to) - _drum_deg, -360.0, 0.0)
			_player.play(_anim("Head_Hold"), 0.15)
			_spread.amount = 0.0
			_hold(FACES[face]["weapon"])
			_caption.text = "СМЕНА ЛИЧНОСТИ: %s → %s" % [info["name"], FACES[to]["name"]]
			_subcaption.text = "сбой 1.75 с: барабан дёргается, поворот на 120°, глаза, оружие"
		"finale":
			_player.play(_anim("Zombie_Scream"), 0.15)
			_hold(&"")
			_put_weapon(FACES[face]["weapon"], false)
			step["from_deg"] = _drum_deg
			step["sec"] = FINALE_SPIN_SEC + _player.get_animation(_anim("falling_down")).length + 0.8
			_caption.text = "ФИНАЛ: 0 %"
			_subcaption.text = "барабан крутится без остановки, крик трёх голосов, падение в люк"


func _process(delta: float) -> void:
	if _paused or _boss == null:
		return
	_step_time += delta
	var step := _steps[_step]
	match step["kind"]:
		"switch":
			_run_switch(step)
		"finale":
			_run_finale(step)
	_drum.degrees = _drum_deg
	if _dangling == &"" and _in_hand == &"keys":
		_hold(&"keys", false)
	_dangle()
	if _orbit:
		_yaw += 25.0 * delta / maxf(Engine.time_scale, 0.01)
	if VIEWS[_view].has("hand") or _orbit:
		_place_camera()
	# a move's frames are shares of its length; a switch's and the finale's are seconds
	if not _shot_times.is_empty():
		var shot_at := float(_shot_times[0]) * (float(step["sec"]) if step["kind"] == "move" else 1.0)
		if _step_time >= shot_at:
			_shot_times.pop_front()
			if not _shots_dir.is_empty():
				_save_shot.call_deferred()
	if _step_time >= float(step["sec"]):
		_set_glitch(0.0)
		_next_step()


func _run_switch(step: Dictionary) -> void:
	var t := _step_time
	var from: float = step["from_deg"]
	var to: float = step["to_deg"]
	var face: StringName = step["face"]
	var next: StringName = step["to"]
	_set_glitch(0.2 + 0.1 * sin(t * 40.0))
	if t < SHUDDER_SEC:
		_drum_deg = from + SHUDDER_DEG * sin(t / SHUDDER_SEC * SHUDDERS * TAU)
		(_eyes[face] as Node3D).visible = fmod(t, 0.1) < 0.05
	elif t < TURN_END:
		(_eyes[face] as Node3D).visible = false
		var u := (t - SHUDDER_SEC) / (TURN_END - SHUDDER_SEC)
		var over := from + (to - from) * OVERSHOOT
		if u < 0.7:
			_drum_deg = lerpf(from, over, ease(u / 0.7, -2.0))
		else:
			_drum_deg = lerpf(over, to, ease((u - 0.7) / 0.3, 0.5))
	else:
		_drum_deg = to
		var since := t - EYES_ON
		(_eyes[next] as Node3D).visible = since >= EYES_BLINK_SEC or fmod(since, 0.08) < 0.04
	if t >= SHUDDER_SEC and not step.get("shaking", false):
		step["shaking"] = true
		_player.play(_anim("Electrocution"), 0.2)
		_spread.amount = 1.0
		_hold(FACES[face]["weapon"])
	if t >= SWAP_OUT and not step.get("stowed", false):
		step["stowed"] = true
		_hold(&"")
		_put_weapon(FACES[face]["weapon"], false)
	if t >= STRAIGHTEN_AT and not step.get("straightened", false):
		step["straightened"] = true
		_put_weapon(FACES[next]["weapon"], true)
		_hold(FACES[next]["weapon"], false)
		_face = next
		_hold(&"")
		_player.play(_anim("Angry_Ground_Stomp"), 0.15)


func _run_finale(step: Dictionary) -> void:
	var t := _step_time
	var from: float = step["from_deg"]
	if t < FINALE_SPIN_SEC:
		_set_glitch(0.25 + 0.1 * sin(t * 40.0))
		_drum_deg = from - 360.0 * FINALE_TURNS * ease(t / FINALE_SPIN_SEC, 1.6)
		var lit := int(t / 0.12) % 3
		var i := 0
		for face: StringName in _eyes:
			(_eyes[face] as Node3D).visible = i == lit
			i += 1
	elif not step.get("falling", false):
		step["falling"] = true
		_set_glitch(0.0)
		for face: StringName in _eyes:
			(_eyes[face] as Node3D).visible = false
		_player.play(_anim("falling_down"), 0.15)


func _set_glitch(alpha: float) -> void:
	_glitch.albedo_color = Color(VIOLET, clampf(alpha, 0.0, 1.0))
	for mesh in _meshes:
		mesh.material_overlay = _glitch if alpha > 0.0 else null


func _save_shot() -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var step := _steps[_step]
	var path := _shots_dir.path_join("boss_%03d_%s.png" % [_shot_count, String(step["kind"])])
	image.save_png(path)
	_shot_count += 1


## A frame for the author's notes: .logs/boss_view/ in the repository (not in Git).
func _save_frame_for_author() -> void:
	await RenderingServer.frame_post_draw
	var folder := ArtGlb.repo_root().path_join(".logs/boss_view")
	DirAccess.make_dir_recursive_absolute(folder)
	var path := folder.path_join("shot_%s.png" % Time.get_datetime_string_from_system().replace(":", "-"))
	get_viewport().get_texture().get_image().save_png(path)
	_subcaption.text = "кадр сохранён: " + path


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_yaw -= motion.relative.x * 0.4
		_place_camera()
		return
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_zoom = clampf(_zoom * (0.9 if button.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1), 0.3, 3.0)
		_place_camera()
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_SPACE:
			_paused = not _paused
			_player.speed_scale = 0.0 if _paused else 1.0
		KEY_RIGHT:
			_set_glitch(0.0)
			_next_step()
		KEY_C:
			_view = (_view + 1) % VIEWS.size()
			_yaw = 0.0
			_zoom = 1.0
			_place_camera()
		KEY_S:
			_slow = not _slow
			Engine.time_scale = SLOW if _slow else 1.0
		KEY_ESCAPE:
			get_tree().quit()
		KEY_R:
			_orbit = not _orbit
		KEY_P:
			_save_frame_for_author.call_deferred()
