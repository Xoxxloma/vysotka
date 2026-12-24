## The Conductor's tailcoat on its own bones (tools/models/rig/conductor_coat.py): six chains round his back swing
## after him by the engine's spring bones and are kept off his legs - never drawn after a hand or a foot.
extends RefCounted

const COLUMNS := 6
const SEGMENTS := 3
## How hard the cloth goes back to its cut, how it loses its swing, its weight.
const STIFFNESS := 6.0
const DRAG := 0.6
const GRAVITY := 0.25
## The cloth stands this far off a leg (m).
const CLOTH := 0.03
## His legs: the bone, the next one down it, its thickness (m).
const LEGS: Array = [
	["LeftUpLeg", "LeftLeg", 0.1], ["RightUpLeg", "RightLeg", 0.1],
	["LeftLeg", "LeftFoot", 0.085], ["RightLeg", "RightFoot", 0.085],
]


## The springs put on `skeleton` (null without the coat's bones), `units` of its space in a metre.
static func build(skeleton: Skeleton3D, units: float) -> SpringBoneSimulator3D:
	if skeleton.find_bone(bone_name(0, 0)) < 0:
		return null
	var springs := SpringBoneSimulator3D.new()
	springs.name = "Coat"
	skeleton.add_child(springs)
	for leg: Array in LEGS:
		springs.add_child(_leg(skeleton, leg[0] as String, leg[1] as String, (leg[2] as float) * units))
	springs.setting_count = COLUMNS
	for column in COLUMNS:
		springs.set_root_bone_name(column, bone_name(column, 0))
		springs.set_end_bone_name(column, bone_name(column, SEGMENTS - 1))
		# The hem swings too: the last bone reaches as far as the cloth hangs under it.
		springs.set_extend_end_bone(column, true)
		springs.set_end_bone_direction(column, SkeletonModifier3D.BONE_DIRECTION_FROM_PARENT)
		springs.set_end_bone_length(column, 0.38 * units)
		springs.set_radius(column, CLOTH * units)
		springs.set_stiffness(column, STIFFNESS)
		springs.set_drag(column, DRAG)
		springs.set_gravity(column, GRAVITY)
		springs.set_enable_all_child_collisions(column, true)
	return springs


static func bone_name(column: int, segment: int) -> String:
	return "Coat%d_%d" % [column, segment]


static func _leg(skeleton: Skeleton3D, from: String, to: String, radius: float) -> SpringBoneCollisionCapsule3D:
	var bone := skeleton.find_bone(MixamoClip.BONE_PREFIX + from)
	var next := skeleton.find_bone(MixamoClip.BONE_PREFIX + to)
	var way := skeleton.get_bone_global_rest(bone).affine_inverse() * skeleton.get_bone_global_rest(next).origin
	var capsule := SpringBoneCollisionCapsule3D.new()
	capsule.name = from
	capsule.radius = radius
	capsule.height = way.length() + radius * 2.0
	capsule.bone_name = skeleton.get_bone_name(bone)
	capsule.position_offset = way * 0.5
	capsule.rotation_offset = Quaternion(Vector3.UP, way.normalized())
	return capsule
