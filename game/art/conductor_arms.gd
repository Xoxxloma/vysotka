## The Conductor's six arms and his back over whatever his clip does (a SkeletonModifier3D runs after it): each
## hand flows to its place of the pose (POSES, BLOWS) or, as he rests, of the figure (conductor_figures.gd), the arm
## bends to it. His own pair turns bones, the four
## machine arms are nodes under his chest (tools/models/conductor_arms.py). No rule here: conductor_look.gd says
## which pose. Order of the six: top left, top right, middle left, middle right, bottom left, bottom right.
extends SkeletonModifier3D

const FIGURES := preload("res://art/conductor_figures.gd")

enum Pose {
	IDLE, LUNGE, CADENZA, FORTE, WAVE, FANFARE, TIMPANI, OPEN, BOW,
	UPBEAT, SWEEP, CADENZA_BACK, CADENZA_TWO, STUCK,
}

const PAIRS: Array[String] = ["Upper", "Middle", "Lower"]
const TOP := 0
const MIDDLE := 1
const BOTTOM := 2
const COUNT := 6
## A pose's pairs, top to bottom: the wrist's place from his chest and the baton's way - out to its side, up,
## ahead (m at his file's size). Every pose spreads the pairs: each is seen from above.
const POSES: Dictionary[Pose, Array] = {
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
	# Wings over a crouched body, thrown up for the leap.
	Pose.UPBEAT: [
		[Vector3(0.44, 0.6, -0.16), Vector3(0.4, 0.9, -0.3)],
		[Vector3(0.6, 0.3, -0.2), Vector3(0.85, 0.55, -0.35)],
		[Vector3(0.62, -0.08, -0.36), Vector3(0.9, 0.1, -0.55)]],
	# The four ahead and the two behind him: two wedges, opposite.
	Pose.CADENZA_TWO: [
		[Vector3(0.22, 0.2, 0.42), Vector3(0.1, 0.45, 0.9)],
		[Vector3(0.34, -0.1, 0.42), Vector3(0.3, 0.0, 0.95)],
		[Vector3(0.36, 0.0, -0.5), Vector3(0.25, 0.35, -0.9)]],
	# All six into the hoop he is caught in, the lower ones braced on the floor.
	Pose.STUCK: [
		[Vector3(0.24, -0.16, 0.6), Vector3(0.1, -0.65, 0.75)],
		[Vector3(0.2, -0.36, 0.62), Vector3(-0.12, -0.7, 0.7)],
		[Vector3(0.56, -0.5, 0.16), Vector3(0.5, -0.85, 0.15)]],
}
## The poses whose arms are another's: only the turning of his body tells them apart.
const AS: Dictionary[Pose, Pose] = {Pose.CADENZA_BACK: Pose.CADENZA}
## Where the arms fly at the blow; none said - the pose stays.
const BLOWS: Dictionary[Pose, Array] = {
	Pose.LUNGE: [
		[Vector3(0.18, 0.12, 0.42), Vector3.ZERO],
		[Vector3(0.16, -0.08, 0.5), Vector3.ZERO],
		[Vector3(0.22, -0.26, 0.38), Vector3.ZERO]],
	Pose.CADENZA: [
		[Vector3(0.6, -0.08, 0.5), Vector3(0.7, -0.15, 0.72)],
		[Vector3(0.3, -0.08, 0.9), Vector3(0.08, -0.15, 1.0)],
		[Vector3(0.7, -0.05, -0.6), Vector3(0.75, 0.0, -0.66)]],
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
	Pose.UPBEAT: [
		[Vector3(0.5, -0.3, 0.42), Vector3(0.6, -0.65, 0.5)],
		[Vector3(0.32, -0.42, 0.46), Vector3(0.2, -0.8, 0.6)],
		[Vector3(0.62, -0.42, -0.12), Vector3(0.85, -0.55, -0.1)]],
	Pose.CADENZA_TWO: [
		[Vector3(0.2, -0.06, 0.6), Vector3(0.1, -0.12, 1.0)],
		[Vector3(0.32, -0.1, 0.86), Vector3(0.1, -0.15, 1.0)],
		[Vector3(0.34, -0.06, -0.7), Vector3(0.12, 0.0, -1.0)]],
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
## The sweep: the three arms of its side drawn far out behind it, the other three across his chest to the same side;
## at the blow all six go through the front and out to the other side.
const SWEEP_DRAWN: Array = [
	[Vector3(0.62, 0.24, -0.26), Vector3(0.8, 0.45, -0.45)],
	[Vector3(0.6, 0.02, -0.06), Vector3(0.95, 0.15, -0.25)],
	[Vector3(0.62, -0.16, -0.34), Vector3(0.85, -0.15, -0.5)]]
const SWEEP_ACROSS: Array = [
	[Vector3(-0.1, 0.26, 0.36), Vector3(-0.9, 0.35, 0.2)],
	[Vector3(-0.06, 0.0, 0.42), Vector3(-0.95, 0.1, 0.25)],
	[Vector3(0.06, -0.24, 0.36), Vector3(-0.9, -0.1, 0.35)]]
const SWEEP_THROUGH: Array = [
	[Vector3(-0.02, 0.1, 0.5), Vector3(-0.75, 0.0, 0.65)],
	[Vector3(-0.06, -0.08, 0.5), Vector3(-0.85, -0.05, 0.5)],
	[Vector3(0.1, -0.24, 0.44), Vector3(-0.7, -0.1, 0.7)]]
const SWEEP_OUT: Array = [
	[Vector3(0.6, 0.14, 0.12), Vector3(0.95, 0.05, 0.25)],
	[Vector3(0.56, -0.06, 0.26), Vector3(0.9, -0.05, 0.45)],
	[Vector3(0.62, -0.24, 0.02), Vector3(0.97, -0.15, 0.1)]]
## A pair that shows a place of the hall (point_at): both hands stretched to it from their own sides, the one on the
## far side before his chest; to a place behind him - over his shoulders.
const POINT_FAR := 0.52
const POINT_ASIDE := 0.13
const POINT_ACROSS := Vector3(0.24, 0.06, 0.4)
const POINT_BEHIND := Vector3(0.42, 0.34, -0.3)
const POINT_LIFT := 0.16
const POINT_SEC := 0.28
## A place gone round him by less than this (degrees) is the same one: a hand is not sent again every frame he turns.
const POINT_SLACK := 8.0
## His right hand on his heart as he bows.
const HEART: Array = [Vector3(-0.04, -0.14, 0.25), Vector3(-0.9, 0.35, 0.1)]
## The one point (from his chest) all six batons look at in the lunge, drawn back and thrown.
const POINT_DRAWN := Vector3(0.0, -0.1, 0.95)
const POINT_THROWN := Vector3(0.0, -0.08, 1.1)
## His back over the clip: how far it leans ahead and turns to the wave's side (degrees): drawn, at the blow.
const LEANS: Dictionary[Pose, Vector2] = {
	Pose.LUNGE: Vector2(0.0, 10.0), Pose.CADENZA: Vector2(12.0, 56.0), Pose.FORTE: Vector2(-10.0, 24.0),
	Pose.WAVE: Vector2(0.0, 8.0), Pose.FANFARE: Vector2(-6.0, 16.0), Pose.TIMPANI: Vector2(-10.0, 30.0),
	Pose.OPEN: Vector2(26.0, 26.0), Pose.BOW: Vector2(62.0, 62.0),
	Pose.UPBEAT: Vector2(-10.0, 36.0), Pose.SWEEP: Vector2(6.0, 14.0), Pose.CADENZA_BACK: Vector2(12.0, 56.0),
	Pose.CADENZA_TWO: Vector2(4.0, 10.0), Pose.STUCK: Vector2(48.0, 48.0),
}
## The poses that turn his back to the blow's side: drawn, at the blow (degrees).
const TURNS: Dictionary[Pose, Vector2] = {Pose.WAVE: Vector2(34.0, -28.0), Pose.SWEEP: Vector2(46.0, -40.0)}
## Caught, he tugs: this often, this long (s), his back going up by so much (degrees), his hands staying where they are.
const TUG_EVERY := 0.7
const TUG_SEC := 0.3
const TUG := 26.0
## The share of the lean his head gives back (he looks at the hero over a bent back, not in a bow or a stupor).
const HEAD_BACK := 0.6
const BACK_BONES: Array[String] = ["Spine", "Spine1", "Spine2"]
## His back's share of the way left a second: into a pose, into a blow.
const EASE := 9.0
const EASE_BLOW := 30.0
## A hand flows into a pose in this share of its warning and in no longer than so many seconds: the rest of the
## warning it stands. Into a fall, an end or a hanging hand - quicker.
const FLOW_SHARE := 0.6
const FLOW_SEC := 0.42
const DROP_SEC := 0.35
## The baton goes this far ahead of the hand (s).
const BATON_AHEAD := 0.07
## How stiffly a hand keeps to its way (1/s): a flow, a blow. Its speed never breaks, whatever cuts the flow short.
const STIFF := 26.0
const STIFF_BLOW := 48.0
## An elbow turns to where its pose has it at this pace (1/s).
const ELBOW_EASE := 10.0
## As he walks his chest and his hands stand still over his step: how far the clip's chest goes
## (m, degrees) before it takes them along, how much of the turn past that is followed in a second (a new clip's
## lean, not its steps).
const LEASH := 0.07
const LEASH_TURN := 6.0
const LEASH_TURN_RATE := 0.8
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
	var place_speed: Vector3
	var way_speed: Vector3
	## Its flow: from where to where, how long, how long it has gone (below 0 it waits its turn).
	var from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var goal: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var sec: float = 0.0
	var gone: float = 0.0
	## Which way its elbow points off the line from the shoulder to the hand.
	var bend: Vector3 = Vector3.ZERO

var shown: Pose = Pose.IDLE
## His own +1 left, -1 right (the file's x): the side the wave is drawn on, the way a cadenza goes.
var side: float = 1.0
## The dance between the blows.
var figures: FIGURES = FIGURES.new()
## Which of the six burn: a hand whose light is out hangs, but in the forte that lights them.
var lit: Array[bool] = [true, true, true, true, true, true]
## Fallen: his own arms are the clip's, the machine ones hang along his back however it lies.
var limp: bool = false
var arms: Array[Arm] = []
## The place each pair shows whatever his pose is: its way from him in his file's space, flat (ZERO - none).
var points: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]

var _tugged: float = 0.0
var _blow_left: float = 0.0
## The seconds the pose shown has to come (its warning).
var _warn: float = 0.0
## The time told (s) and the share of the way made since his bones were last posed.
var _told: float = 0.0
var _share: float = 1.0
var _lean: float = 0.0
var _turn: float = 0.0
var _chest: int = -1
var _head: int = -1
var _back: Array[int] = []
## The skeleton's space in his file's (metres, +Z his front).
var _to_file: Transform3D
## His chest as the hands know it (his file's space, its height over the floor), and as it is held.
var _anchor: Vector3
var _held: Quaternion
var _is_held: bool = false
var _stand: Node3D
var _model: Node3D
## The block on his back in the chest bone's space.
var _mount: Transform3D


## Its joints found in `model` (his scene) and its `to_file` (the skeleton's space in the model's); `stand` is what
## his feet move to the floor. False without the machine arms.
func build(model: Node3D, to_file: Transform3D, stand: Node3D) -> bool:
	var skeleton := get_skeleton()
	_model = model
	_stand = stand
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
	_choose(0.0)
	for arm in arms:
		arm.place = arm.goal[0]
		arm.way = arm.goal[1]
		arm.gone = arm.sec
	return true


func _rest_at(bone: int) -> Vector3:
	return _to_file * get_skeleton().get_bone_global_rest(bone).origin


## The blow of the pose shown, `seconds` long.
func strike(seconds: float) -> void:
	_blow_left = maxf(seconds, 0.05)


## `seconds`: its warning, the hands stand in it before that is over.
func show_pose(kind: Pose, to_side: float, seconds: float) -> void:
	_warn = seconds
	shown = kind
	side = to_side
	_blow_left = 0.0


func is_striking() -> bool:
	return _blow_left > 0.0


## One frame of his arms' way (his look's own time).
func advance(delta: float) -> void:
	_choose(delta)
	for arm in arms:
		_flow(arm, delta)
	var share := 1.0 - exp(-(EASE_BLOW if is_striking() else EASE) * delta)
	var lean: Vector2 = LEANS.get(shown, Vector2.ZERO)
	_tugged = fposmod(_tugged + delta, TUG_EVERY) if shown == Pose.STUCK else 0.0
	var tug := TUG if _tugged > TUG_EVERY - TUG_SEC else 0.0
	_lean = lerpf(_lean, (lean.y if is_striking() else lean.x) - tug, share)
	var turn: Vector2 = TURNS.get(shown, Vector2.ZERO)
	_turn = lerpf(_turn, (turn.y if is_striking() else turn.x) * side, share)
	_share = maxf(_share, share)
	_told += delta
	_blow_left = maxf(_blow_left - delta, 0.0)


## Every hand told where it goes now; one told a new place sets off from where it is.
func _choose(delta: float) -> void:
	if shown == Pose.IDLE:
		figures.advance(delta, lit.count(true) >> 1)
	for index in arms.size():
		var arm := arms[index]
		var row := _row_of(index)
		var place: Vector3 = row[0]
		var way: Vector3 = row[1]
		if way == Vector3.ZERO:
			way = (POINT_THROWN if is_striking() else POINT_DRAWN) - place
		way = way.normalized()
		if arm.goal[0] == place and arm.goal[1] == way:
			continue
		arm.from.assign([arm.place, arm.way])
		arm.goal.assign([place, way])
		arm.gone = 0.0
		if _points(arm):
			arm.sec = POINT_SEC
		elif shown == Pose.IDLE and lit[index]:
			arm.sec = figures.flow_seconds()
			arm.gone = -figures.lag_of(index)
		elif shown in [Pose.IDLE, Pose.OPEN]:
			arm.sec = DROP_SEC
		else:
			arm.sec = minf(_warn * FLOW_SHARE, FLOW_SEC)


## The hand on its way round him, off slowly and in slowly, the baton ahead of it; a blow goes straight there.
func _flow(arm: Arm, delta: float) -> void:
	arm.gone += delta
	var place := arm.goal[0]
	var way := arm.goal[1]
	if _points(arm) or not is_striking():
		place = arm.from[0].slerp(place, _eased(arm.gone, arm.sec))
		way = arm.from[1].slerp(way, _eased(arm.gone + BATON_AHEAD, arm.sec))
	var stiff := STIFF_BLOW if is_striking() else STIFF
	var left := exp(-stiff * delta)
	var off := arm.place - place
	var pull := arm.place_speed + off * stiff
	arm.place = place + (off + pull * delta) * left
	arm.place_speed = (arm.place_speed - pull * stiff * delta) * left
	off = arm.way - way
	pull = arm.way_speed + off * stiff
	arm.way = way + (off + pull * delta) * left
	arm.way_speed = (arm.way_speed - pull * stiff * delta) * left


static func _eased(gone: float, sec: float) -> float:
	return smoothstep(0.0, 1.0, clampf(gone / maxf(sec, 0.01), 0.0, 1.0))


## [the wrist's place, the baton's way] of the arm `index` now; a light out - the hand hangs.
func _row_of(index: int) -> Array:
	var arm := arms[index]
	if _points(arm):
		return _pointing(arm)
	var figure := figures.row_of(lit.slice(0, index).count(true)) if shown == Pose.IDLE and lit[index] else []
	if not figure.is_empty():
		return figure
	if shown == Pose.IDLE or (not lit[index] and shown != Pose.FORTE):
		return POSES[Pose.OPEN][arm.pair]
	if shown == Pose.WAVE and arm.side == side:
		return SWEPT[arm.pair] if is_striking() else DRAWN[arm.pair]
	if shown == Pose.SWEEP:
		if arm.side == side:
			return SWEEP_THROUGH[arm.pair] if is_striking() else SWEEP_DRAWN[arm.pair]
		return SWEEP_OUT[arm.pair] if is_striking() else SWEEP_ACROSS[arm.pair]
	if shown == Pose.BOW and arm.pair == MIDDLE and arm.side < 0.0:
		return HEART
	var rows_of: Pose = AS.get(shown, shown)
	if is_striking() and BLOWS.has(rows_of):
		return BLOWS[rows_of][arm.pair]
	return POSES[rows_of][arm.pair]


## `pair` shows what lies along `way` (his file's space); ZERO - no more.
func point_at(pair: int, way: Vector3) -> void:
	var flat := Vector3(way.x, 0.0, way.z).normalized()
	if flat == Vector3.ZERO or points[pair] == Vector3.ZERO or rad_to_deg(points[pair].angle_to(flat)) > POINT_SLACK:
		points[pair] = flat


func _points(arm: Arm) -> bool:
	return points[arm.pair] != Vector3.ZERO and not limp


func _pointing(arm: Arm) -> Array:
	var way := points[arm.pair]
	var out := way.x * arm.side
	var baton := Vector3(out, POINT_LIFT, way.z)
	if way.z < -0.6:
		return [POINT_BEHIND, baton]
	if out < -0.3:
		return [Vector3(-POINT_ACROSS.x * absf(out), POINT_ACROSS.y, maxf(POINT_ACROSS.z, way.z * POINT_FAR)), baton]
	return [Vector3(out * POINT_FAR + POINT_ASIDE, POINT_ACROSS.y, way.z * POINT_FAR), baton]


# --- on his skeleton -------------------------------------------------------------

func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null or arms.is_empty():
		return
	var told := _told
	_bend_back(skeleton)
	var chest := _held_chest(skeleton)
	var axes := Basis.IDENTITY
	if limp:
		axes = (chest.basis * (_to_file * skeleton.get_bone_global_rest(_chest)).basis.inverse()).orthonormalized()
	var centre := chest.origin if limp else _hands_centre(chest.origin)
	for arm in arms:
		var target := centre + axes * Vector3(arm.place.x * arm.side, arm.place.y, arm.place.z)
		var way := axes * Vector3(arm.way.x * arm.side, arm.way.y, arm.way.z).normalized()
		var pole := ELBOWS[arm.pair]
		pole = axes * Vector3(pole.x * arm.side, pole.y, pole.z)
		if arm.pair != MIDDLE:
			_turn_machine(arm, chest * _mount, target, way, pole, told)
		elif not limp:
			_turn_own(skeleton, arm, target, way, pole, told)


## His hands keep still over his steps: between the blows, on the move.
func _is_calm() -> bool:
	return shown == Pose.IDLE and figures.walking


## His chest (his file's space): turned by the clip as he acts, held still as he walks.
func _held_chest(skeleton: Skeleton3D) -> Transform3D:
	var pose := skeleton.get_bone_global_pose(_chest)
	var now := pose.basis.get_rotation_quaternion()
	if not _is_held or limp:
		_held = now
		_is_held = true
	var off := _held.angle_to(now)
	if not _is_calm():
		_held = _held.slerp(now, _share)
	elif off > deg_to_rad(LEASH_TURN):
		_held = _held.slerp(now, (1.0 - deg_to_rad(LEASH_TURN) / off) * minf(_told * LEASH_TURN_RATE, 1.0))
	if not limp:
		pose.basis = Basis(_held).scaled_local(pose.basis.get_scale())
		skeleton.set_bone_global_pose(_chest, pose)
	return _to_file * pose


## Where the hands' places are counted from: his chest `at`, left behind by a leash as he walks. Its height is over
## the floor: the step that lifts him does not lift his hands.
func _hands_centre(at: Vector3) -> Vector3:
	var lifted := Vector3(0.0, _stand.position.y / _model.scale.y, 0.0)
	var now := at + lifted
	var off := now - _anchor
	if _anchor == Vector3.ZERO:
		_anchor = now
	elif not _is_calm():
		_anchor += off * _share
	elif off.length() > LEASH:
		_anchor = now - off.normalized() * LEASH
	_share = 0.0
	_told = 0.0
	return _anchor - lifted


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


## The elbow of `arm` between `from` and `target` (the target no further than the limb reaches), turning to `pole` in
## the `told` seconds: [the elbow, the wrist].
static func _bent(arm: Arm, from: Vector3, target: Vector3, pole: Vector3, told: float) -> Array[Vector3]:
	var way := target - from
	var far := clampf(way.length(), absf(arm.upper - arm.fore) + 0.01, (arm.upper + arm.fore) * REACH)
	var along := way.normalized() if way.length() > 0.001 else Vector3.DOWN
	if arm.bend == Vector3.ZERO:
		arm.bend = pole
	# Off the line, from where it was: a hand that passes through the pole's own way does not flip the elbow.
	arm.bend = arm.bend.lerp(pole, 1.0 - exp(-ELBOW_EASE * told)).slide(along).normalized()
	var out := arm.bend
	var near := (arm.upper * arm.upper - arm.fore * arm.fore + far * far) / (2.0 * far)
	var high := sqrt(maxf(arm.upper * arm.upper - near * near, 0.0))
	return [from + along * near + out * high, from + along * far] as Array[Vector3]


func _turn_machine(arm: Arm, mount: Transform3D, target: Vector3, way: Vector3, pole: Vector3, told: float) -> void:
	var from := mount * arm.shoulder.position
	var joints := _bent(arm, from, target, pole, told)
	# The hinge's axle across the plane the arm bends in.
	var axle := (joints[0] - from).cross(arm.bend).normalized() * arm.side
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


func _turn_own(skeleton: Skeleton3D, arm: Arm, target: Vector3, way: Vector3, pole: Vector3, told: float) -> void:
	var from := (_to_file * skeleton.get_bone_global_pose(arm.bones[0])).origin
	var joints := _bent(arm, from, target, pole, told)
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
