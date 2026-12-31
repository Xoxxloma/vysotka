## A runner's blades on his treadmill: a planted one goes back with the belt, exactly at its pace, whatever little the
## clip's own foot slips; a blade is of one piece with its shin and gives at the ankle a little, where the clip bends a
## foot. A modifier after the clip: each leg bent till its blade's ball stands in the clip's place, moved along the belt.
## No class_name: preload("res://art/belt_feet.gd").
extends SkeletonModifier3D

const RAISED_HAND := preload("res://art/raised_hand.gd")
const SIDES: Array[String] = ["Left", "Right"]
## A ball within this of its lowest stands on the belt (metres); a lifted one goes back to the clip's place in about
## this long (seconds).
const PLANTED := 0.012
const LET_GO := 0.07
## The most a foot is moved off the clip's place (metres).
const MOST := 0.12
## The share of the clip's bend at the ankle a blade gives; the leg bent this many times for it (its shin turns with it).
const GIVE := 0.3
const ROUNDS := 6


## A leg: its bones, its ball's lowest height so far, the clip's place of it along the belt the last time, how far off
## it stands.
class Leg:
	var thigh: int
	var shin: int
	var foot: int
	var ball: int
	var low: float = INF
	var last: float = NAN
	var off: float = 0.0


var figure: Node3D
## The belt's pace (metres a second).
var pace: float = 0.0

var _legs: Array[Leg] = []
var _step: float = 0.0


## The feet of `p_figure`'s `skeleton` on a belt of pace `p_pace`.
static func run_on(p_figure: Node3D, skeleton: Skeleton3D, p_pace: float) -> void:
	var feet := new()
	feet.name = "BeltFeet"
	feet.figure = p_figure
	feet.pace = p_pace
	feet.setup(skeleton)
	skeleton.add_child(feet)


func setup(skeleton: Skeleton3D) -> void:
	for side in SIDES:
		var leg := Leg.new()
		leg.thigh = skeleton.find_bone(MixamoClip.BONE_PREFIX + side + "UpLeg")
		leg.shin = skeleton.find_bone(MixamoClip.BONE_PREFIX + side + "Leg")
		leg.foot = skeleton.find_bone(MixamoClip.BONE_PREFIX + side + "Foot")
		leg.ball = skeleton.find_bone(MixamoClip.BONE_PREFIX + side + "ToeBase")
		if mini(mini(leg.thigh, leg.shin), mini(leg.foot, leg.ball)) >= 0:
			_legs.append(leg)


func _process(delta: float) -> void:
	_step += delta * WorldTime.of(figure)


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null or not is_instance_valid(figure):
		return
	var to_figure := figure.global_transform.affine_inverse() * skeleton.global_transform
	var back := to_figure.basis.inverse()
	for leg in _legs:
		var ball := skeleton.get_bone_global_pose(leg.ball).origin
		_follow(leg, to_figure * ball)
		ball += back * Vector3(0.0, 0.0, leg.off)
		var bent := skeleton.get_bone_rest(leg.foot).basis.get_rotation_quaternion().slerp(skeleton.get_bone_pose_rotation(leg.foot), GIVE)
		skeleton.set_bone_pose_rotation(leg.foot, bent)
		for k in ROUNDS:
			var over := skeleton.get_bone_global_pose(leg.foot).origin - skeleton.get_bone_global_pose(leg.ball).origin
			RAISED_HAND.bend(skeleton, leg.thigh, leg.shin, leg.foot, ball + over, back * Vector3.FORWARD)
	_step = 0.0


## `leg`'s place off the clip's by its ball's `at` in the figure's space (he runs to -Z: the belt goes to +Z).
func _follow(leg: Leg, at: Vector3) -> void:
	leg.low = minf(leg.low, at.y)
	var moved := at.z - leg.last if not is_nan(leg.last) else 0.0
	leg.last = at.z
	if at.y - leg.low <= PLANTED and moved >= 0.0:
		leg.off = clampf(leg.off + pace * _step - moved, -MOST, MOST)
	else:
		leg.off *= exp(-_step / LET_GO)
