## The Conductor's six arms and his back over whatever his clip does (a SkeletonModifier3D runs after it): each
## hand goes to its place of the pose (POSES, BLOWS), the arm bends to it. His own pair turns bones, the four
## machine arms are nodes under his chest (tools/models/conductor_arms.py). No rule here: conductor_look.gd says
## which pose. Order of the six: top left, top right, middle left, middle right, bottom left, bottom right.
extends SkeletonModifier3D

enum Pose { IDLE, LUNGE, CADENZA, FORTE, WAVE, FANFARE, TIMPANI, OPEN, BOW }

const PAIRS: Array[String] = ["Upper", "Middle", "Lower"]
const TOP := 0
const MIDDLE := 1
const BOTTOM := 2
const COUNT := 6
## A pose's pairs, top to bottom: the wrist's place from his chest and the baton's way - out to its side, up,
## ahead (m at his file's size). Every pose spreads the pairs: each is seen from above.
const POSES: Dictionary[Pose, Array] = {
	Pose.IDLE: [
		[Vector3(0.56, 0.2, 0.0), Vector3(0.45, 0.85, 0.25)],
		[Vector3(0.42, -0.3, 0.3), Vector3(0.4, -0.35, 0.85)],
		[Vector3(0.52, -0.46, -0.08), Vector3(0.75, -0.6, 0.05)]],
	Pose.LUNGE: [
		[Vector3(0.36, 0.26, 0.06), Vector3.ZERO],
		[Vector3(0.36, -0.12, 0.08), Vector3.ZERO],
		[Vector3(0.44, -0.34, 0.0), Vector3.ZERO]],
	Pose.CADENZA: [
		[Vector3(0.66, 0.02, -0.12), Vector3(1.0, 0.05, 0.0)],
		[Vector3(0.34, -0.06, 0.4), Vector3(0.5, 0.0, 0.85)],
		[Vector3(0.42, -0.14, -0.56), Vector3(0.6, 0.0, -0.8)]],
	Pose.FORTE: [
		[Vector3(0.24, 0.6, 0.0), Vector3(0.2, 1.0, 0.1)],
		[Vector3(0.42, 0.42, 0.14), Vector3(0.5, 0.85, 0.15)],
		[Vector3(0.6, 0.16, 0.0), Vector3(0.85, 0.5, 0.0)]],
	Pose.WAVE: [
		[Vector3(0.36, 0.3, 0.2), Vector3(0.1, 0.9, 0.4)],
		[Vector3(0.12, -0.2, 0.36), Vector3(-0.6, 0.1, 0.6)],
		[Vector3(0.4, -0.5, -0.05), Vector3(0.3, -0.9, 0.2)]],
	Pose.FANFARE: [
		[Vector3(0.56, 0.24, -0.16), Vector3(0.7, 0.7, -0.2)],
		[Vector3(0.24, 0.16, 0.36), Vector3(0.0, 0.5, 0.85)],
		[Vector3(0.54, -0.36, -0.22), Vector3(0.8, -0.5, -0.3)]],
	Pose.TIMPANI: [
		[Vector3(0.6, 0.12, -0.14), Vector3(0.85, 0.5, -0.1)],
		[Vector3(0.44, -0.28, 0.1), Vector3(0.8, -0.4, 0.4)],
		[Vector3(0.3, 0.2, 0.28), Vector3(0.1, 0.75, 0.6)]],
	Pose.OPEN: [
		[Vector3(0.34, -0.5, -0.1), Vector3(0.1, -1.0, 0.05)],
		[Vector3(0.27, -0.48, 0.1), Vector3(0.1, -1.0, 0.2)],
		[Vector3(0.24, -0.72, -0.14), Vector3(0.1, -1.0, 0.0)]],
	Pose.BOW: [
		[Vector3(0.62, 0.0, -0.1), Vector3(0.95, 0.1, 0.0)],
		[Vector3(0.5, -0.12, -0.16), Vector3(0.8, 0.1, -0.5)],
		[Vector3(0.5, -0.3, -0.4), Vector3(0.7, -0.1, -0.7)]],
}
## Where the arms fly at the blow; none said - the pose stays.
const BLOWS: Dictionary[Pose, Array] = {
	Pose.LUNGE: [
		[Vector3(0.18, 0.12, 0.42), Vector3.ZERO],
		[Vector3(0.16, -0.08, 0.5), Vector3.ZERO],
		[Vector3(0.22, -0.26, 0.38), Vector3.ZERO]],
	Pose.FORTE: [
		[Vector3(0.5, -0.22, 0.32), Vector3(0.6, -0.6, 0.5)],
		[Vector3(0.36, -0.36, 0.3), Vector3(0.3, -0.8, 0.5)],
		[Vector3(0.54, -0.46, -0.16), Vector3(0.8, -0.6, -0.1)]],
	Pose.FANFARE: [
		[Vector3(0.56, 0.24, -0.16), Vector3(0.7, 0.7, -0.2)],
		[Vector3(0.14, 0.1, 0.52), Vector3(0.0, 0.1, 1.0)],
		[Vector3(0.54, -0.36, -0.22), Vector3(0.8, -0.5, -0.3)]],
	Pose.TIMPANI: [
		[Vector3(0.6, 0.12, -0.14), Vector3(0.85, 0.5, -0.1)],
		[Vector3(0.44, -0.28, 0.1), Vector3(0.8, -0.4, 0.4)],
		[Vector3(0.22, -0.5, 0.3), Vector3(0.05, -0.8, 0.6)]],
}
## The three arms of the side a wave is drawn on, and where they sweep.
const DRAWN: Array = [
	[Vector3(0.6, 0.26, -0.2), Vector3(0.85, 0.5, -0.2)],
	[Vector3(0.52, 0.08, 0.0), Vector3(1.0, 0.1, 0.0)],
	[Vector3(0.62, -0.14, -0.24), Vector3(0.95, -0.2, -0.25)]]
const SWEPT: Array = [
	[Vector3(0.14, 0.14, 0.46), Vector3(-0.5, 0.1, 0.8)],
	[Vector3(0.04, -0.08, 0.46), Vector3(-0.6, 0.0, 0.7)],
	[Vector3(0.2, -0.24, 0.4), Vector3(-0.5, -0.1, 0.8)]]
## His right hand on his heart as he bows.
const HEART: Array = [Vector3(-0.04, -0.14, 0.25), Vector3(-0.9, 0.35, 0.1)]
## The one point (from his chest) all six batons look at in the lunge, drawn back and thrown.
const POINT_DRAWN := Vector3(0.0, -0.1, 0.95)
const POINT_THROWN := Vector3(0.0, -0.08, 1.1)
## His back over the clip: how far it leans ahead and turns to the wave's side (degrees): drawn, at the blow.
const LEANS: Dictionary[Pose, Vector2] = {
	Pose.LUNGE: Vector2(0.0, 10.0), Pose.CADENZA: Vector2(6.0, 10.0), Pose.FORTE: Vector2(-10.0, 24.0),
	Pose.WAVE: Vector2(0.0, 8.0), Pose.FANFARE: Vector2(-6.0, 16.0), Pose.TIMPANI: Vector2(-10.0, 30.0),
	Pose.OPEN: Vector2(26.0, 26.0), Pose.BOW: Vector2(62.0, 62.0),
}
const WAVE_TURN := Vector2(34.0, -28.0)
## The share of the lean his head gives back (he looks at the hero over a bent back, not in a bow or a stupor).
const HEAD_BACK := 0.6
const BACK_BONES: Array[String] = ["Spine", "Spine1", "Spine2"]
## A share of the way left a second: into a pose, into a blow.
const EASE := 9.0
const EASE_BLOW := 30.0
## The hands beat time: the way of each (m), the beats' pace (radians a second), a pair's lag behind the one
## above it; at rest on the floor, and conducting on his podium.
const BEAT := Vector3(0.09, 0.06, 0.02)
const BEAT_PACE := 1.6
const BEAT_CONDUCTING := Vector3(0.14, 0.18, 0.1)
const BEAT_CONDUCTING_PACE := 5.2
const BEAT_LAG := 1.1
## Where each pair's elbows go: out, up, ahead.
const ELBOWS: Array[Vector3] = [Vector3(0.3, -0.7, -0.4), Vector3(0.6, -0.6, -0.4), Vector3(0.6, 0.1, -0.8)]
## A limb never quite straightens (its knee would snap).
const REACH := 0.985

## One arm: its joints (the machine ones), its bones (his own), where its hand is going.
class Arm:
	var pair: int
	## +1 his left (the file's +X), -1 his right.
	var side: float
	var shoulder: Node3D
	var elbow: Node3D
	var wrist: Node3D
	var bones: Array[int] = []
	var upper: float
	var fore: float
	## The baton's way and the wrist's own frame: in the wrist's space.
	var baton_way: Vector3
	var place: Vector3
	var way: Vector3

var shown: Pose = Pose.IDLE
## His own +1 left, -1 right (the file's x): the side the wave is drawn on, the way a cadenza goes.
var side: float = 1.0
var conducting: bool = false
## Which of the six burn: a hand whose light is out hangs, but in the forte that lights them.
var lit: Array[bool] = [true, true, true, true, true, true]
## Fallen: his own arms are the clip's, the machine ones hang along his back however it lies.
var limp: bool = false
var arms: Array[Arm] = []

var _blow_left: float = 0.0
var _clock: float = 0.0
var _beat: float = 0.0
var _lean: float = 0.0
var _turn: float = 0.0
var _chest: int = -1
var _head: int = -1
var _back: Array[int] = []
## The skeleton's space in his file's (metres, +Z his front).
var _to_file: Transform3D
## The block on his back in the chest bone's space.
var _mount: Transform3D


## Its joints found in `model` (his scene) and its `to_file` (the skeleton's space in the model's); false without
## the machine arms.
func build(model: Node3D, to_file: Transform3D) -> bool:
	var skeleton := get_skeleton()
	_to_file = to_file
	_chest = skeleton.find_bone(MixamoClip.BONE_PREFIX + "Spine2")
	_head = skeleton.find_bone(MixamoClip.BONE_PREFIX + "Head")
	for short in BACK_BONES:
		_back.append(skeleton.find_bone(MixamoClip.BONE_PREFIX + short))
	var mount := model.find_child("ArmsMount", true, false) as Node3D
	if mount == null or _chest < 0:
		return false
	_mount = mount.transform
	for index in COUNT:
		var arm := Arm.new()
		arm.pair = floori(index / 2.0)
		arm.side = 1.0 if index % 2 == 0 else -1.0
		var letter := "L" if arm.side > 0.0 else "R"
		var baton := model.find_child("Baton%s%s" % [PAIRS[arm.pair], letter], true, false) as Node3D
		if baton == null:
			return false
		arm.baton_way = baton.transform.basis.y.normalized()
		if arm.pair == MIDDLE:
			var word := "Left" if arm.side > 0.0 else "Right"
			for short: String in ["Arm", "ForeArm", "Hand"]:
				arm.bones.append(skeleton.find_bone(MixamoClip.BONE_PREFIX + word + short))
			arm.upper = _rest_at(arm.bones[0]).distance_to(_rest_at(arm.bones[1]))
			arm.fore = _rest_at(arm.bones[1]).distance_to(_rest_at(arm.bones[2]))
		else:
			var tail := PAIRS[arm.pair] + letter
			arm.shoulder = mount.get_node("Arm" + tail) as Node3D
			arm.elbow = arm.shoulder.get_node("Elbow" + tail) as Node3D
			arm.wrist = arm.elbow.get_node("Wrist" + tail) as Node3D
			arm.upper = arm.elbow.position.length()
			arm.fore = arm.wrist.position.length()
		arms.append(arm)
	_ease_to_pose(1.0)
	return true


func _rest_at(bone: int) -> Vector3:
	return _to_file * get_skeleton().get_bone_global_rest(bone).origin


## The blow of the pose shown, `seconds` long.
func strike(seconds: float) -> void:
	_blow_left = maxf(seconds, 0.05)


func show_pose(kind: Pose, to_side: float) -> void:
	shown = kind
	side = to_side
	_blow_left = 0.0


func is_striking() -> bool:
	return _blow_left > 0.0


## One frame of his arms' way (his look's own time).
func advance(delta: float) -> void:
	_clock += delta
	_beat += delta * (BEAT_CONDUCTING_PACE if conducting else BEAT_PACE)
	var share := 1.0 - exp(-(EASE_BLOW if is_striking() else EASE) * delta)
	_ease_to_pose(share)
	_blow_left = maxf(_blow_left - delta, 0.0)


func _ease_to_pose(share: float) -> void:
	for index in arms.size():
		var arm := arms[index]
		var row := _row_of(arm, lit[index])
		var place: Vector3 = row[0]
		var way: Vector3 = row[1]
		if way == Vector3.ZERO:
			var point := POINT_THROWN if is_striking() else POINT_DRAWN
			way = point - place
		if shown == Pose.IDLE and lit[index]:
			var lag := _beat - float(arm.pair) * BEAT_LAG
			var beat := BEAT_CONDUCTING if conducting else BEAT
			# A lying eight, the two hands mirrored.
			var step := Vector3(sin(lag), cos(lag * 2.0), sin(lag * 2.0)) * beat
			place += step
			way = way.normalized() + step * 1.5
		arm.place = arm.place.lerp(place, share)
		arm.way = arm.way.lerp(way.normalized(), share)
	var lean: Vector2 = LEANS.get(shown, Vector2.ZERO)
	_lean = lerpf(_lean, lean.y if is_striking() else lean.x, share)
	var turn := (WAVE_TURN.y if is_striking() else WAVE_TURN.x) * side if shown == Pose.WAVE else 0.0
	_turn = lerpf(_turn, turn, share)


## [the wrist's place, the baton's way] of `arm` now; a light out - the hand hangs.
func _row_of(arm: Arm, burns: bool) -> Array:
	if not burns and shown != Pose.FORTE:
		return POSES[Pose.OPEN][arm.pair]
	if shown == Pose.WAVE and arm.side == side:
		return SWEPT[arm.pair] if is_striking() else DRAWN[arm.pair]
	if shown == Pose.BOW and arm.pair == MIDDLE and arm.side < 0.0:
		return HEART
	if is_striking() and BLOWS.has(shown):
		return BLOWS[shown][arm.pair]
	return POSES[shown][arm.pair]


# --- on his skeleton -------------------------------------------------------------

func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null or arms.is_empty():
		return
	_bend_back(skeleton)
	var chest := _to_file * skeleton.get_bone_global_pose(_chest)
	var axes := Basis.IDENTITY
	if limp:
		axes = (chest.basis * (_to_file * skeleton.get_bone_global_rest(_chest)).basis.inverse()).orthonormalized()
	for arm in arms:
		var target := chest.origin + axes * Vector3(arm.place.x * arm.side, arm.place.y, arm.place.z)
		var way := axes * Vector3(arm.way.x * arm.side, arm.way.y, arm.way.z).normalized()
		var pole := ELBOWS[arm.pair]
		pole = axes * Vector3(pole.x * arm.side, pole.y, pole.z)
		if arm.pair != MIDDLE:
			_turn_machine(arm, chest * _mount, target, way, pole)
		elif not limp:
			_turn_own(skeleton, arm, target, way, pole)


## His back leaned ahead by _lean and turned by _turn, a third at each bone; his head gives part of it back.
func _bend_back(skeleton: Skeleton3D) -> void:
	if limp or absf(_lean) + absf(_turn) < 0.01:
		return
	var from_file := _to_file.basis.orthonormalized().inverse()
	var turn := Basis(Vector3.UP, deg_to_rad(_turn) / 3.0) * Basis(Vector3.RIGHT, deg_to_rad(_lean) / 3.0)
	var bend := from_file * turn * from_file.inverse()
	for bone in _back:
		var pose := skeleton.get_bone_global_pose(bone)
		skeleton.set_bone_global_pose(bone, Transform3D(bend * pose.basis, pose.origin))
	if _head >= 0 and shown != Pose.BOW and shown != Pose.OPEN:
		var pose := skeleton.get_bone_global_pose(_head)
		var up := from_file * Basis(Vector3.RIGHT, -deg_to_rad(_lean) * HEAD_BACK) * from_file.inverse()
		skeleton.set_bone_global_pose(_head, Transform3D(up * pose.basis, pose.origin))


## The elbow between `from` and `target` (the target no further than the limb reaches), bent to `pole`:
## [the elbow, the wrist].
static func bent(from: Vector3, target: Vector3, upper: float, fore: float, pole: Vector3) -> Array[Vector3]:
	var way := target - from
	var far := clampf(way.length(), absf(upper - fore) + 0.01, (upper + fore) * REACH)
	var along := way.normalized() if way.length() > 0.001 else Vector3.DOWN
	var out := pole - along * pole.dot(along)
	out = out.normalized() if out.length() > 0.001 else along.cross(Vector3.RIGHT).normalized()
	var near := (upper * upper - fore * fore + far * far) / (2.0 * far)
	var high := sqrt(maxf(upper * upper - near * near, 0.0))
	return [from + along * near + out * high, from + along * far] as Array[Vector3]


func _turn_machine(arm: Arm, mount: Transform3D, target: Vector3, way: Vector3, pole: Vector3) -> void:
	var from := mount * arm.shoulder.position
	var joints := bent(from, target, arm.upper, arm.fore, pole)
	# The hinge's axle across the plane the arm bends in.
	var axle := (joints[0] - from).cross(pole).normalized() * arm.side
	var upper := Transform3D(_limb(joints[0] - from, axle), from)
	var fore := Transform3D(_limb(joints[1] - joints[0], axle), joints[0])
	var hand := Transform3D(_aimed(fore.basis, arm.baton_way, way), joints[1])
	arm.shoulder.transform = mount.affine_inverse() * upper
	arm.elbow.transform = upper.affine_inverse() * fore
	arm.wrist.transform = fore.affine_inverse() * hand


## A limb's frame: +Y along it, +Z the hinge's axle.
static func _limb(along: Vector3, axle: Vector3) -> Basis:
	var y := along.normalized()
	var z := (axle - y * axle.dot(y)).normalized()
	return Basis(y.cross(z), y, z)


## `frame` turned the shortest way so that its own `own` looks along `way`.
static func _aimed(frame: Basis, own: Vector3, way: Vector3) -> Basis:
	return Basis(Quaternion((frame * own).normalized(), way)) * frame


func _turn_own(skeleton: Skeleton3D, arm: Arm, target: Vector3, way: Vector3, pole: Vector3) -> void:
	var from := (_to_file * skeleton.get_bone_global_pose(arm.bones[0])).origin
	var joints := bent(from, target, arm.upper, arm.fore, pole)
	_point_bone(skeleton, arm.bones[0], arm.bones[1], joints[0])
	_point_bone(skeleton, arm.bones[1], arm.bones[2], joints[1])
	var from_file := _to_file.basis.orthonormalized().inverse()
	var pose := skeleton.get_bone_global_pose(arm.bones[2])
	var turned := Quaternion((pose.basis * arm.baton_way).normalized(), (from_file * way).normalized())
	skeleton.set_bone_global_pose(arm.bones[2], Transform3D(Basis(turned) * pose.basis, pose.origin))


## `bone` turned the shortest way so that its child `next` stands towards `at` (his file's space).
func _point_bone(skeleton: Skeleton3D, bone: int, next: int, at: Vector3) -> void:
	var pose := skeleton.get_bone_global_pose(bone)
	var now := (skeleton.get_bone_global_pose(next).origin - pose.origin).normalized()
	var want := (_to_file.affine_inverse() * at - pose.origin).normalized()
	skeleton.set_bone_global_pose(bone, Transform3D(Basis(Quaternion(now, want)) * pose.basis, pose.origin))
