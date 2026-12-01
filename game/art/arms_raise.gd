## Raises both arms of a character forward and up over whatever its animation
## does (a SkeletonModifier3D runs after the animation): the brute reaching for
## the hero (the critic's review of the run 1: only the hero's body moved).
## `amount` 0 leaves the arms to the animation, 1 points each upper arm along
## FORWARD_UP in front of the character.
class_name ArmsRaise
extends SkeletonModifier3D

const LEFT := "mixamorig_LeftArm"
const RIGHT := "mixamorig_RightArm"
const LEFT_ELBOW := "mixamorig_LeftForeArm"
const RIGHT_ELBOW := "mixamorig_RightForeArm"
## Forward and up from the shoulders, in the character's own frame (+Y up, -Z ahead).
const FORWARD_UP := Vector3(0.0, 0.55, -0.85)

## How far the arms are raised, 0..1.
var amount: float = 0.0
## The node whose -Z is the character's front (its look).
var front: Node3D
## The upper arms as the last modification left them, in the world (the
## skeleton puts its own poses back after skinning: they cannot be read later).
var _shown: Dictionary = {}


func _process_modification() -> void:
	var skeleton := get_skeleton()
	_shown.clear()
	if skeleton == null or amount <= 0.0001 or not is_instance_valid(front):
		return
	var target_world := (front.global_basis * FORWARD_UP).normalized()
	var to_skeleton := skeleton.global_basis.inverse()
	var target := (to_skeleton * target_world).normalized()
	for pair: Array in [[LEFT, LEFT_ELBOW], [RIGHT, RIGHT_ELBOW]]:
		var shoulder := skeleton.find_bone(pair[0])
		var elbow := skeleton.find_bone(pair[1])
		if shoulder < 0 or elbow < 0:
			continue
		var pose := skeleton.get_bone_global_pose(shoulder)
		var arm := skeleton.get_bone_global_pose(elbow).origin - pose.origin
		if arm.length_squared() < 0.000001:
			continue
		var turn := Quaternion(arm.normalized(), target)
		var partial := Quaternion.IDENTITY.slerp(turn, clampf(amount, 0.0, 1.0))
		skeleton.set_bone_global_pose(shoulder, Transform3D(Basis(partial) * pose.basis, pose.origin))
		_shown[pair[0] == LEFT] = (skeleton.global_basis * (partial * arm)).normalized()


## The direction of an upper arm as drawn, in the world: shoulder to elbow, as
## the modification turned it (the animation's own when it is not raising).
func arm_direction(left: bool) -> Vector3:
	if _shown.has(left):
		return _shown[left]
	var skeleton := get_skeleton()
	if skeleton == null:
		return Vector3.ZERO
	var shoulder := skeleton.find_bone(LEFT if left else RIGHT)
	var elbow := skeleton.find_bone(LEFT_ELBOW if left else RIGHT_ELBOW)
	if shoulder < 0 or elbow < 0:
		return Vector3.ZERO
	var from := skeleton.global_transform * skeleton.get_bone_global_pose(shoulder).origin
	var to := skeleton.global_transform * skeleton.get_bone_global_pose(elbow).origin
	return (to - from).normalized()
