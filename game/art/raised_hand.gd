## A hand held up before its figure whatever the clip does with it: a modifier after the clip - the arm bent to the wrist's
## point by its two bones, the hand's fingers turned their way. No class_name: preload("res://art/raised_hand.gd").
extends SkeletonModifier3D

## Who holds a hand where, a row a hand: [side, the wrist's point, where the elbow points, where the fingers point, the
## hand's roll (degrees), the forearm's share of the roll (none by default; a big roll all at the wrist wrings its skin)].
const POSES: Dictionary[String, Array] = {
	"chip_keeper": [["Right", Vector3(0.47, 1.24, -0.2), Vector3(0.75, -0.9, 0.1), Vector3(-0.1, 1.0, -0.12), 145.0, 0.5]],
	# Asleep, his hands over keys that are not there (air_typing.gd types with them).
	"overtime_sleeper": [
		["Right", Vector3(0.17, 1.13, -0.27), Vector3(0.35, -0.8, 0.6), Vector3(-0.15, -0.1, -1.0), -75.0],
		["Left", Vector3(-0.17, 1.13, -0.27), Vector3(-0.35, -0.8, 0.6), Vector3(0.15, -0.1, -1.0), 75.0],
	],
	# His hand on the bar of the spotlight by him (nb_spotlight's Bar).
	"lightman": [
		["Right", Vector3(0.24, 1.212, -0.248), Vector3(0.25, -1.0, 0.5), Vector3(0.0, -0.05, -1.0), -95.7],
		["Left", Vector3(-0.27, 0.975, -0.01), Vector3(-0.35, 0.0, 1.0), Vector3(0.04, -1.0, -0.12), 25.0],
	],
	# His finger up by the glass; the other hand under the folder.
	"prompter": [
		["Right", Vector3(0.35, 1.30, -0.13), Vector3(0.15, -1.0, 0.1), Vector3(0.05, 1.0, -0.12), -31.0],
		["Left", Vector3(-0.208, 0.972, -0.112), Vector3(-0.8, -0.2, 0.7), Vector3(0.05, -0.88, -0.46), 8.0],
	],
	# The fork up by his ear; the other arm round the felt.
	"tuner": [
		["Right", Vector3(0.281, 1.401, -0.126), Vector3(0.25, -1.0, 0.05), Vector3(-0.10, 0.34, -0.93), 36.0],
		["Left", Vector3(-0.330, 1.10, -0.085), Vector3(-1.0, 0.0, 0.4), Vector3(0.50, -0.30, -0.80), 30.0],
	],
	# Her chin on her hand, the elbow on her knee.
	"fifth_left": [
		["Left", Vector3(-0.09, 0.90, -0.26), Vector3(-0.35, -1.0, -0.3), Vector3(0.05, 1.0, 0.12), 0.0],
		["Right", Vector3(0.13, 0.675, -0.24), Vector3(1.0, -0.1, 0.5), Vector3(-0.3, -0.05, -1.0), -64.0],
	],
	# His palms where they meet (slow_applause.gd claps with them and lays them on the seat's arms).
	"guest": [
		["Right", Vector3(0.055, 0.91, -0.22), Vector3(0.8, -0.8, 0.2), Vector3(-0.1, 0.75, -0.65), -46.0],
		["Left", Vector3(-0.055, 0.93, -0.22), Vector3(-0.8, -0.8, 0.2), Vector3(0.1, 0.75, -0.65), 47.0],
	],
}

## In the space of `figure` (metres, -Z ahead): the wrist's point, where the elbow points, where the fingers point.
var wrist: Vector3 = Vector3.ZERO
var elbow_way: Vector3 = Vector3.DOWN
var fingers_way: Vector3 = Vector3.UP
## The hand's turn about its fingers' line (radians), the forearm's share of it.
var roll: float = 0.0
var forearm_share: float = 0.0
var figure: Node3D

var _arm: int = -1
var _forearm: int = -1
var _hand: int = -1
var _finger: int = -1


## `model`'s hands held on `p_figure`'s `skeleton`, where POSES has any.
static func raise_on(p_figure: Node3D, skeleton: Skeleton3D, model: String) -> void:
	for row: Array in POSES.get(model, []):
		var hand := new()
		var side: String = row[0]
		hand.name = "RaisedHand" + side
		hand.figure = p_figure
		hand.wrist = row[1]
		hand.elbow_way = row[2]
		hand.fingers_way = row[3]
		var degrees: float = row[4]
		hand.roll = deg_to_rad(degrees)
		if row.size() > 5:
			hand.forearm_share = row[5]
		if hand.setup(skeleton, side):
			skeleton.add_child(hand)
		else:
			hand.free()


## `side` "Left" or "Right"; false on a skeleton without the arm's bones.
func setup(skeleton: Skeleton3D, side: String) -> bool:
	_arm = skeleton.find_bone(MixamoClip.BONE_PREFIX + side + "Arm")
	_forearm = skeleton.find_bone(MixamoClip.BONE_PREFIX + side + "ForeArm")
	_hand = skeleton.find_bone(MixamoClip.BONE_PREFIX + side + "Hand")
	_finger = skeleton.find_bone(MixamoClip.BONE_PREFIX + side + "HandMiddle4")
	return _arm >= 0 and _forearm >= 0 and _hand >= 0 and _finger >= 0


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null or _finger < 0 or not is_instance_valid(figure):
		return
	var to_skeleton := skeleton.global_transform.affine_inverse() * figure.global_transform
	bend(skeleton, _arm, _forearm, _hand, to_skeleton * wrist, to_skeleton.basis * elbow_way)
	var fore := skeleton.get_bone_global_pose(_hand).origin - skeleton.get_bone_global_pose(_forearm).origin
	aim(skeleton, _forearm, _hand, fore, roll * forearm_share)
	aim(skeleton, _hand, _finger, to_skeleton.basis * fingers_way, roll * (1.0 - forearm_share))


## A limb of two bones (`upper`, `lower`) bent till its `end` stands at `at`, its joint toward `aside` (the skeleton's space).
static func bend(skeleton: Skeleton3D, upper: int, lower: int, end: int, at: Vector3, aside: Vector3) -> void:
	var root := skeleton.get_bone_global_pose(upper).origin
	var joint := skeleton.get_bone_global_pose(lower).origin
	var first := root.distance_to(joint)
	var second := joint.distance_to(skeleton.get_bone_global_pose(end).origin)
	var reach := at - root
	var far := clampf(reach.length(), absf(first - second) + 0.001, first + second - 0.001)
	var way := reach.normalized()
	var out := (aside - way * aside.dot(way)).normalized()
	var along := (first * first - second * second + far * far) / (2.0 * far)
	var bent := root + way * along + out * sqrt(maxf(first * first - along * along, 0.0))
	aim(skeleton, upper, lower, bent - root)
	aim(skeleton, lower, end, root + way * far - bent)


## `bone` turned the shortest way till its `child` lies toward `way` (the skeleton's space), then by `about` round it.
static func aim(skeleton: Skeleton3D, bone: int, child: int, way: Vector3, about: float = 0.0) -> void:
	var at := skeleton.get_bone_global_pose(bone)
	var now := (skeleton.get_bone_global_pose(child).origin - at.origin).normalized()
	var turned := Basis(way.normalized(), about) * Basis(Quaternion(now, way.normalized())) * at.basis
	var above := skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone))
	skeleton.set_bone_pose_rotation(bone, (above.basis.inverse() * turned).get_rotation_quaternion())
