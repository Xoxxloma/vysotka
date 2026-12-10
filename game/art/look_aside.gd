## Task 35.7: a neighbour's head turned aside over his clip (the snitch's look
## «вбок»: our library has no standing one - the doctor's look_side is seated):
## his head and neck turned about his model's up by `angle`, after his clip, in
## his skeleton's space (Meshy's bones each with axes of their own). No
## class_name: preload("res://art/look_aside.gd").
extends SkeletonModifier3D

## The turn (radians, + to his left), its share on the neck (the rest the head's).
var angle: float = 0.8
var neck_share: float = 0.35


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	var up := (skeleton.global_basis.inverse() * Vector3.UP).normalized()
	for pair: Array in [["mixamorig_Neck", neck_share], ["mixamorig_Head", 1.0 - neck_share]]:
		var bone := skeleton.find_bone(pair[0])
		var parent := skeleton.get_bone_parent(bone) if bone >= 0 else -1
		if bone < 0 or parent < 0:
			continue
		var global := skeleton.get_bone_global_pose(bone)
		var turned := Basis(up, angle * float(pair[1])) * global.basis
		var parent_global := skeleton.get_bone_global_pose(parent)
		skeleton.set_bone_pose_rotation(bone, (parent_global.basis.inverse() * turned).get_rotation_quaternion())
