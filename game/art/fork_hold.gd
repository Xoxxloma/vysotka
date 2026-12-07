## Task 28, §5: the loader's forks held in its body's axes whatever its hands do
## (Meshy's walk and the runs turn the hands: the forks swung up like paddles) -
## a skeleton modifier after the clips: each fork bone (LeftFork / RightFork,
## tools/models/rig/loader_forks.py: children of the hands, their rest the
## model's axes) turned to the model's axes tilted `tilt` (degrees, the front
## down +), slid `lift` up and `reach` ahead (model units: the thrust's forks
## shoot out, §8як.15); the spine leant `lean` (degrees,
## the front down +, shared by its three bones) - the ram's pose. The hand's
## pose is composed here from the local poses (a global pose read from the
## skeleton in the middle of a modification may be a frame old).
class_name ForkHold
extends SkeletonModifier3D

var forks: Array[int] = []
var spines: Array[int] = []
## The model's axes in the skeleton's space.
var model_axes: Basis = Basis.IDENTITY
var tilt: float = 0.0
var lift: float = 0.0
var lean: float = 0.0
var reach: float = 0.0


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	var side := (model_axes * Vector3.RIGHT).normalized()
	var up := (model_axes * Vector3.UP).normalized()
	var front := (model_axes * Vector3.BACK).normalized()
	if not is_zero_approx(lean):
		for bone in spines:
			var above := _global(skeleton, skeleton.get_bone_parent(bone))
			var axis := (above.basis.inverse() * side).normalized()
			var turn := Quaternion(axis, deg_to_rad(lean / maxf(spines.size(), 1.0)))
			skeleton.set_bone_pose_rotation(bone, (turn * skeleton.get_bone_pose_rotation(bone)).normalized())
	var level := Basis(side, deg_to_rad(tilt)) * model_axes
	for bone in forks:
		var hand := _global(skeleton, skeleton.get_bone_parent(bone))
		var into_hand := hand.basis.inverse()
		skeleton.set_bone_pose_rotation(bone, (into_hand * level).get_rotation_quaternion())
		skeleton.set_bone_pose_position(bone, skeleton.get_bone_rest(bone).origin + into_hand * (up * lift + front * reach))


## `bone`'s pose in the skeleton's space, from the local poses up its chain.
static func _global(skeleton: Skeleton3D, bone: int) -> Transform3D:
	var out := Transform3D.IDENTITY
	while bone >= 0:
		out = skeleton.get_bone_pose(bone) * out
		bone = skeleton.get_bone_parent(bone)
	return out
