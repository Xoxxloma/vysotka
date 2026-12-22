## Task 80.5 (rules §8л.17; the author: «нужна анимация и смерти и тому как он колет себе
## ремнабор и подъему и отбросу»): the hero's revive as a scene, played by the clock of
## his Player.revive (player/player_revive.gd: elapsed(), its `revive/*` knobs):
##   the fall - his death on a knee (death_knee, HeroLook's «revive_fall»: its hips' rise
##     and fall, no way over the floor) from its stagger down onto the knee, FALL_FROM
##     to KNEEL_AT in `revive/fall_sec`;
##   the shot - held on the knee, his right hand (the drum is on the left) brings the
##     repair kit's injector up and drives it into the top of his left shoulder (ShotArm,
##     a two-bone reach over the clip's pose; the lead: «в плечо или шею»); at
##     `revive/shot_at` the needle goes in: a teal flash over him and a teal light at the
##     needle (his colour, art bible);
##   the rise - the fall's last part played back, the knee to his feet, his stance after.
## Over the fall he turns to the game's camera (`revive/face_camera` 1): from behind the
## shot is not seen. He faces it after the scene till he moves or strikes.
## The wave on the rise is the rule's (PlayerRevive._wave, «Кинетика»'s look).
## The injector: a held thing (HeldThings.make(&"injector"): its dark body and needle)
## with a teal window of the kit; in his hand only through the shot. It and the light
## live in the world beside him (_in_world). No new asset (the
## lead: none ordered without the author's «да»). No Mixamo clip of a shot is in the
## project - the reach is code over the kneel (the report names the clip to buy).
## Task 80.6: before the scene, the moment the life is lost (art/revive_moment_look.gd,
## its child). A child of HeroLook (its _ready); nothing without his model.
## No class_name: preload("res://art/revive_look.gd").
extends Node

const REVIVE := preload("res://player/player_revive.gd")
const HELD_THINGS := preload("res://art/held_things.gd")
## Task 80.6: the moment the life is lost - the grey, «−1 ЖИЗНЬ».
const MOMENT := preload("res://art/revive_moment_look.gd")
const NODE_NAME := "ReviveLook"
## HeroLook's clips: the fall (death_knee, HIPS_HEIGHT), the rise made of it here.
const FALL_MOVE := &"revive_fall"
const RISE_MOVE := &"revive_rise"
## HeroLook.MIXAMO_LIBRARY.
const LIBRARY := &"mixamo"
## death_knee on him (measured, .logs/game-developer-3/t80/measure.gd): staggered back
## and still up at 1.0 s; the right knee down, the body upright, at 1.9-2.15; face
## down from 2.3. The fall plays FALL_FROM..KNEEL_AT, the rise KNEEL_AT back to STAND_AT.
const FALL_FROM := 1.0
const KNEEL_AT := 2.05
const STAND_AT := 1.3
## The rise's clip read at this many frames a second.
const RISE_FPS := 30.0
## The shot's arm (shares of `revive/shot_sec`): up to the shoulder by REACH_IN, the jab
## from JAB_BEFORE before the needle, held, back down from LET_GO.
const REACH_IN := 0.3
const JAB_BEFORE := 0.12
const LET_GO := 0.82
## The wrist's distance from the needle's point (skeleton metres): ready, and the needle
## in (the injector's tip GRIP + 0.34 off the wrist).
const WRIST_READY := 0.5
const WRIST_IN := 0.38
## DrumLoop's glows on his fists hang on bone attachments of these names.
const FIST_GLOW_PREFIX := "FistGlowBone"
const RIGHT_HAND := "mixamorig_RightHand"
## Over this share of the fall he turns to the camera (`revive/face_camera`): seen
## from behind, his body hid the hand and the injector at his chest.
const TURN_SHARE := 0.7
## The flash at the needle: over his body, and its light at the needle (energy, range, s).
const FLASH_SEC := 0.22
const LIGHT_ENERGY := 2.6
const LIGHT_RANGE := 2.2
const LIGHT_SEC := 0.45

## HeroLook (typed by its base: HeroLook preloads this script).
var look: CharacterVisual
var _arm: ShotArm
var _injector: Node3D
var _light: OmniLight3D
var _seen: int = 0
## The part of the scene shown last: 0 none, 1 the fall and the shot, 2 the rise.
var _part: int = 0
var _flashed: bool = false
var _light_left: float = 0.0
## His turn to the camera over the fall: from, to (the look's yaw).
var _turn_from: float = 0.0
var _turn_to: float = 0.0
## The rise's clip, made once a process.
static var _rise_clip: Animation


func _ready() -> void:
	look = get_parent() as CharacterVisual
	if look == null or not look.has_model() or look.skeleton == null:
		set_process(false)
		return
	var moment := MOMENT.new()
	moment.look = look
	add_child(moment)
	_add_rise()
	_injector = _make_injector()
	_in_world(_injector)
	_light = OmniLight3D.new()
	_light.name = "ReviveLight"
	_light.light_color = Palette.HERO
	_light.omni_range = LIGHT_RANGE
	_light.shadow_enabled = false
	_light.visible = false
	_light.top_level = true
	_light.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_in_world(_light)
	_arm = ShotArm.new()
	_arm.name = "ShotArm"
	_arm.injector = _injector
	_arm.frame = MixamoClip.frame_of(look.skeleton)
	for bone_name: String in ["RightArm", "RightForeArm", "RightHand", "Neck", "LeftArm"]:
		_arm.bones.append(look.skeleton.find_bone(MixamoClip.BONE_PREFIX + bone_name))
	look.skeleton.add_child(_arm)


func _process(delta: float) -> void:
	var player := look.host as Player
	if player == null:
		return
	_tick_light(delta)
	if _injector.visible:
		_injector.global_transform = _arm.held
	var revive := player.revive
	if revive.scenes != _seen:
		_seen = revive.scenes
		_part = 0
	if not revive.is_playing():
		if _part != 0:
			_finish()
		return
	var at := revive.elapsed()
	var fall := REVIVE.seconds(&"revive/fall_sec")
	var shot := REVIVE.seconds(&"revive/shot_sec")
	var rise := REVIVE.seconds(&"revive/rise_sec")
	if _part == 0:
		_part = 1
		_flashed = false
		_turn_from = look.rotation.y
		_turn_to = _camera_yaw()
		look.play_action(_clip(FALL_MOVE), fall, FALL_FROM, KNEEL_AT, shot + rise)
	if _part == 1 and REVIVE.tuned(&"revive/face_camera") >= 0.5 and look.turn_self:
		look.rotation.y = lerp_angle(_turn_from, _turn_to, smoothstep(0.0, fall * TURN_SHARE, at))
	if _part == 1 and at >= fall + shot:
		_part = 2
		look.play_action(_clip(RISE_MOVE), rise)
	_shot((at - fall) / maxf(shot, 0.001))


## The arm and the injector at `u` of the shot (0..1; outside it none).
func _shot(u: float) -> void:
	var needle := REVIVE.share(&"revive/shot_at")
	_injector.visible = u >= 0.0 and u <= 1.0
	_hide_fist_glow(_injector.visible)
	var weight := smoothstep(0.0, REACH_IN, u) * (1.0 - smoothstep(LET_GO, 1.0, u))
	_arm.weight = weight if _injector.visible else 0.0
	_arm.reach = lerpf(WRIST_READY, WRIST_IN, smoothstep(needle - JAB_BEFORE, needle, u))
	if not _flashed and u >= needle:
		_flashed = true
		look.flash_color(Palette.HERO, FLASH_SEC)
		_light_left = LIGHT_SEC
		_light.visible = true


func _tick_light(delta: float) -> void:
	if _light_left <= 0.0:
		return
	_light_left = maxf(_light_left - delta, 0.0)
	_light.light_energy = LIGHT_ENERGY * _light_left / LIGHT_SEC
	_light.global_position = _arm.point_world() if _arm.has_point() else look.global_position + Vector3.UP * 1.3
	_light.visible = _light_left > 0.0


## The look's yaw that faces the game's camera (its own the frame's front: -Z).
func _camera_yaw() -> float:
	var camera := look.get_viewport().get_camera_3d() if look.is_inside_tree() else null
	var way := Vector3.BACK
	if camera != null:
		way = camera.global_position - look.global_position
	way.y = 0.0
	if way.length() < 0.01:
		way = Vector3.BACK
	return atan2(-way.x, -way.z)


## `node` in the world beside him (his host's parent), gone with his look: under the
## player (physics-interpolated) a top-level thing set each frame was never drawn where
## it was set.
func _in_world(node: Node3D) -> void:
	var world := look.host.get_parent() if look.host != null else null
	if world == null:
		look.add_child(node)
		return
	world.add_child.call_deferred(node)
	tree_exiting.connect(node.queue_free)


## The scene over (or cut by a death): nothing of it left on him.
func _finish() -> void:
	_part = 0
	_injector.visible = false
	_arm.weight = 0.0
	_hide_fist_glow(false)


## The glow round his right fist (DrumLoop's, 0.17 m: on its bone, FIST_GLOW_PREFIX)
## hidden while the hand holds the kit - it swallowed the injector whole.
func _hide_fist_glow(hidden: bool) -> void:
	for child in look.skeleton.get_children():
		var attachment := child as BoneAttachment3D
		if attachment != null and attachment.name.begins_with(FIST_GLOW_PREFIX) and attachment.bone_name == RIGHT_HAND:
			attachment.visible = not hidden


func _clip(move: StringName) -> String:
	return "%s/%s" % [LIBRARY, move]


## The rise: the fall's KNEEL_AT back to STAND_AT, played forward.
func _add_rise() -> void:
	var fall_name := _clip(FALL_MOVE)
	if not look.animation_player.has_animation(fall_name):
		return
	if _rise_clip == null:
		_rise_clip = reversed(look.animation_player.get_animation(fall_name), STAND_AT, KNEEL_AT, RISE_FPS)
	(look as HeroLook).add_move_clip(RISE_MOVE, _rise_clip)


## `clip`'s seconds `from`..`to` backwards, as a clip of its own (keys at `fps`).
static func reversed(clip: Animation, from: float, to: float, fps: float) -> Animation:
	var out := Animation.new()
	var span := maxf(to - from, 0.0)
	out.length = span
	var steps := maxi(int(ceil(span * fps)), 1)
	for track in clip.get_track_count():
		var kind := clip.track_get_type(track)
		if kind != Animation.TYPE_ROTATION_3D and kind != Animation.TYPE_POSITION_3D:
			continue
		var made := out.add_track(kind)
		out.track_set_path(made, clip.track_get_path(track))
		for step in steps + 1:
			var time := span * float(step) / float(steps)
			if kind == Animation.TYPE_ROTATION_3D:
				out.rotation_track_insert_key(made, time, clip.rotation_track_interpolate(track, to - time))
			else:
				out.position_track_insert_key(made, time, clip.position_track_interpolate(track, to - time))
	return out


## The repair kit's injector: the held thing and the kit's teal window, its grip at
## its origin, the needle along -Z.
static func _make_injector() -> Node3D:
	var injector := HELD_THINGS.make(&"injector")
	injector.name = "ReviveInjector"
	injector.top_level = true
	injector.visible = false
	# Placed every frame from the arm's pass: no physics interpolation (with it the
	# thing was drawn where the physics tick last saw it - nowhere).
	injector.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var window := MeshInstance3D.new()
	window.name = "Window"
	var tube := CylinderMesh.new()
	tube.top_radius = HELD_THINGS.INJECTOR_RADIUS * 1.08
	tube.bottom_radius = tube.top_radius
	tube.height = 0.08
	tube.radial_segments = 10
	tube.rings = 1
	window.mesh = tube
	window.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	window.position = Vector3(0.0, 0.0, -0.2)
	window.material_override = _window_paint()
	window.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	injector.add_child(window)
	return injector


static var _window: StandardMaterial3D


## Unshaded and opaque - the kind the hit's white flash (Player) is drawn with every
## fight: nothing compiled at the first revive (engineering §7).
static func _window_paint() -> StandardMaterial3D:
	if _window == null:
		_window = StandardMaterial3D.new()
		_window.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_window.albedo_color = Palette.HERO
	return _window


## His right arm brought over his left shoulder over the clip's pose: a two-bone
## reach (the elbow up and out to his right), `weight` 0..1 of it; the wrist
## `reach` off the needle's point. The injector's place in the hand read here (`held`),
## its needle at that point.
class ShotArm extends SkeletonModifier3D:
	## The needle's point: from the neck to the left shoulder's joint this much, then out
	## to his left, ahead and up this much - the shoulder's top (the neck is under his
	## hood from the top camera).
	const NECK_SIDE := 0.9
	const SHOULDER_OUT := 0.0
	const NECK_FRONT := 0.0
	const NECK_UP := 0.05
	## The wrist comes from here (the frame's ahead, right, up) - from before him and
	## above, the long kit between his fist and his shoulder (shorter, it hid in the
	## glow round his fist, DrumLoop's).
	const FROM_AHEAD := 0.6
	const FROM_RIGHT := 0.2
	const FROM_UP := 0.6
	## The elbow's way (ahead, up, right): up and out to his right.
	const POLE := Vector3(0.5, 0.3, 0.8)
	## The grip ahead of the wrist (in the fist), skeleton metres.
	const GRIP := 0.06

	var weight: float = 0.0
	var reach: float = 0.3
	## The skeleton's left, up, ahead (MixamoClip.frame_of).
	var frame: Basis = Basis.IDENTITY
	## Right arm, forearm, hand; neck; left arm.
	var bones: PackedInt32Array = PackedInt32Array()
	var injector: Node3D
	## Where the injector goes (the world), read in the arm's pass; ReviveLook sets it
	## in its _process (set in the pass itself it was never drawn).
	var held: Transform3D = Transform3D.IDENTITY
	var _point_world: Vector3 = Vector3.ZERO
	var _has_point: bool = false

	func point_world() -> Vector3:
		return _point_world

	func has_point() -> bool:
		return _has_point

	func _process_modification() -> void:
		var skeleton := get_skeleton()
		if skeleton == null or bones.size() < 5 or bones.has(-1):
			return
		var left := frame.x
		var up := frame.y
		var ahead := frame.z
		var neck := skeleton.get_bone_global_pose(bones[3]).origin
		var target := neck.lerp(skeleton.get_bone_global_pose(bones[4]).origin, NECK_SIDE) + left * SHOULDER_OUT + ahead * NECK_FRONT + up * NECK_UP
		_point_world = skeleton.global_transform * target
		_has_point = true
		if weight > 0.001:
			_reach(skeleton, target, (ahead * FROM_AHEAD - left * FROM_RIGHT + up * FROM_UP).normalized())
		if injector != null and injector.visible:
			_hold(skeleton, target)

	func _reach(skeleton: Skeleton3D, target: Vector3, from: Vector3) -> void:
		var goal := target + from * reach
		var shoulder := skeleton.get_bone_global_pose(bones[0]).origin
		var elbow := skeleton.get_bone_global_pose(bones[1]).origin
		var wrist := skeleton.get_bone_global_pose(bones[2]).origin
		var upper := shoulder.distance_to(elbow)
		var lower := elbow.distance_to(wrist)
		var way := goal - shoulder
		if upper < 0.001 or lower < 0.001 or way.length() < 0.001:
			return
		var reach_to := clampf(way.length(), absf(upper - lower) + 0.001, upper + lower - 0.001)
		var along := way.normalized()
		var pole := frame.z * POLE.x + frame.y * POLE.y - frame.x * POLE.z
		pole = (pole - along * pole.dot(along)).normalized()
		var cosine := clampf((upper * upper + reach_to * reach_to - lower * lower) / (2.0 * upper * reach_to), -1.0, 1.0)
		var bent := shoulder + along * upper * cosine + pole * upper * sqrt(1.0 - cosine * cosine)
		_turn(skeleton, bones[0], elbow - shoulder, bent - shoulder)
		var elbow_now := skeleton.get_bone_global_pose(bones[1]).origin
		var wrist_now := skeleton.get_bone_global_pose(bones[2]).origin
		_turn(skeleton, bones[1], wrist_now - elbow_now, shoulder + along * reach_to - elbow_now)

	func _turn(skeleton: Skeleton3D, bone: int, now: Vector3, wanted: Vector3) -> void:
		if now.length_squared() < 0.000001 or wanted.length_squared() < 0.000001:
			return
		var turn := Quaternion.IDENTITY.slerp(Quaternion(now.normalized(), wanted.normalized()), weight)
		var pose := skeleton.get_bone_global_pose(bone)
		pose.basis = Basis(turn) * pose.basis
		skeleton.set_bone_global_pose(bone, pose)

	## The injector in the fist: along the forearm, turned to the neck with the reach.
	func _hold(skeleton: Skeleton3D, target: Vector3) -> void:
		var elbow := skeleton.get_bone_global_pose(bones[1]).origin
		var wrist := skeleton.get_bone_global_pose(bones[2]).origin
		var forearm := (wrist - elbow).normalized()
		var to_neck := (target - wrist).normalized()
		var way := forearm.slerp(to_neck, clampf(weight, 0.0, 1.0)) if forearm.dot(to_neck) > -0.99 else forearm
		var at := skeleton.global_transform * (wrist + way * GRIP)
		var world_way := (skeleton.global_basis * way).normalized()
		var up := Vector3.UP if absf(world_way.dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
		held = Transform3D(Basis.looking_at(world_way, up), at)
