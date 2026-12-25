## A figure's bones leaned over his clip, whatever it plays: a head hung in sleep, a back bent under a load. A modifier
## after the clip. No class_name: preload("res://art/bone_lean.gd").
extends SkeletonModifier3D

## Who leans, a row a model: his bones (past the prefix) in the order from the hips up, each [ahead, to his right]
## (degrees, in his own axes).
const LEANS: Dictionary[String, Dictionary] = {
	"overtime_sleeper": {"Spine1": Vector2(5.0, 3.0), "Neck": Vector2(4.0, 13.0), "Head": Vector2(2.0, 17.0)},
	"delivery_man": {"Spine": Vector2(8.0, 0.0), "Spine1": Vector2(8.0, 0.0), "Neck": Vector2(-8.0, 0.0), "Head": Vector2(-22.0, 0.0)},
	"window_seven": {"Spine": Vector2(5.0, 0.0), "Spine1": Vector2(7.0, 0.0), "Neck": Vector2(-5.0, 0.0), "Head": Vector2(-11.0, 0.0)},
}

var figure: Node3D

var _bones: Array[int] = []
var _leans: Array[Vector2] = []


## `model`'s lean on `p_figure`'s `skeleton`, where LEANS has one.
static func lean_on(p_figure: Node3D, skeleton: Skeleton3D, model: String) -> void:
	if not LEANS.has(model):
		return
	var lean := new()
	lean.name = "BoneLean"
	lean.figure = p_figure
	lean.setup(skeleton, model)
	skeleton.add_child(lean)


func setup(skeleton: Skeleton3D, model: String) -> void:
	for bone: String in LEANS[model]:
		var at := skeleton.find_bone(MixamoClip.BONE_PREFIX + bone)
		if at >= 0:
			var by: Vector2 = LEANS[model][bone]
			_bones.append(at)
			_leans.append(by)


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null or not is_instance_valid(figure):
		return
	var axes := (skeleton.global_basis.inverse() * figure.global_basis).orthonormalized()
	for i in _bones.size():
		var by := _leans[i]
		# He faces -Z: a turn below zero about +X nods him ahead, about +Z leans him to his right.
		var turn := Basis(axes.x, -deg_to_rad(by.x)) * Basis(axes.z, -deg_to_rad(by.y))
		var parent := skeleton.get_bone_parent(_bones[i])
		var above := skeleton.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
		var turned := turn * skeleton.get_bone_global_pose(_bones[i]).basis
		skeleton.set_bone_pose_rotation(_bones[i], (above.inverse() * turned).get_rotation_quaternion())
