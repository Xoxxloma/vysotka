## A hand held up before its figure whatever the clip does with it: a modifier after the clip - the arm bent to the wrist's
## point by its two bones, the hand's fingers turned their way. No class_name: preload("res://art/raised_hand.gd").
extends SkeletonModifier3D

## Who holds a hand up, a row a model: [side, the wrist's point, where the elbow points, where the fingers point, the
## hand's roll (degrees)].
const POSES: Dictionary[String, Array] = {
	"chip_keeper": ["Right", Vector3(0.47, 1.24, -0.2), Vector3(0.75, -0.9, 0.1), Vector3(-0.1, 1.0, -0.12), 55.0],
}

## In the space of `figure` (metres, -Z ahead): the wrist's point, where the elbow points, where the fingers point.
var wrist: Vector3 = Vector3.ZERO
var elbow_way: Vector3 = Vector3.DOWN
var fingers_way: Vector3 = Vector3.UP
## The hand's turn about its fingers' line (radians).
var roll: float = 0.0
var figure: Node3D

var _arm: int = -1
var _forearm: int = -1
var _hand: int = -1
var _finger: int = -1


## `model`'s hand held up on `p_figure`'s `skeleton`, where POSES has one.
static func raise_on(p_figure: Node3D, skeleton: Skeleton3D, model: String) -> void:
	if not POSES.has(model):
		return
	var row := POSES[model]
	var hand := new()
	hand.name = "RaisedHand"
	hand.figure = p_figure
	hand.wrist = row[1]
	hand.elbow_way = row[2]
	hand.fingers_way = row[3]
	var degrees: float = row[4]
	hand.roll = deg_to_rad(degrees)
	var side: String = row[0]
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
	var shoulder := skeleton.get_bone_global_pose(_arm).origin
	var elbow := skeleton.get_bone_global_pose(_forearm).origin
	var upper := shoulder.distance_to(elbow)
	var lower := elbow.distance_to(skeleton.get_bone_global_pose(_hand).origin)
	var reach := to_skeleton * wrist - shoulder
	var far := clampf(reach.length(), absf(upper - lower) + 0.001, upper + lower - 0.001)
	var way := reach.normalized()
	var aside := to_skeleton.basis * elbow_way
	aside = (aside - way * aside.dot(way)).normalized()
	var along := (upper * upper - lower * lower + far * far) / (2.0 * far)
	var bent := shoulder + way * along + aside * sqrt(maxf(upper * upper - along * along, 0.0))
	_aim(skeleton, _arm, _forearm, bent - shoulder)
	_aim(skeleton, _forearm, _hand, shoulder + way * far - bent)
	_aim(skeleton, _hand, _finger, to_skeleton.basis * fingers_way, roll)


## `bone` turned the shortest way till its `child` lies toward `way` (the skeleton's space), then by `about` round it.
static func _aim(skeleton: Skeleton3D, bone: int, child: int, way: Vector3, about: float = 0.0) -> void:
	var at := skeleton.get_bone_global_pose(bone)
	var now := (skeleton.get_bone_global_pose(child).origin - at.origin).normalized()
	var turned := Basis(way.normalized(), about) * Basis(Quaternion(now, way.normalized())) * at.basis
	var above := skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone))
	skeleton.set_bone_pose_rotation(bone, (above.basis.inverse() * turned).get_rotation_quaternion())
