## A figure's bones leaned over his clip, whatever it plays: a head hung in sleep, a back bent under a load. A modifier
## after the clip. No class_name: preload("res://art/bone_lean.gd").
extends SkeletonModifier3D

## Who leans, a row a model: his bones (past the prefix) in the order from the hips up, each [ahead, to his right]
## (degrees, in his own axes).
const LEANS: Dictionary[String, Dictionary] = {
	"overtime_sleeper": {"Spine1": Vector2(5.0, 3.0), "Neck": Vector2(4.0, 13.0), "Head": Vector2(2.0, 17.0)},
	"delivery_man": {"Spine": Vector2(8.0, 0.0), "Spine1": Vector2(8.0, 0.0), "Neck": Vector2(-8.0, 0.0), "Head": Vector2(-22.0, 0.0)},
	"window_seven": {"Spine": Vector2(5.0, 0.0), "Spine1": Vector2(7.0, 0.0), "Neck": Vector2(-5.0, 0.0), "Head": Vector2(-11.0, 0.0)},
	# His eyes on the empty circle on the floor.
	"lightman": {"Spine1": Vector2.ZERO, "Neck": Vector2(4.0, 0.0), "Head": Vector2(6.0, 0.0)},
	# Listening: an ear down to his right, his eyes to the floor.
	"tuner": {"Neck": Vector2(0.0, 9.0), "Head": Vector2(2.0, 15.0)},
	# Bent to her hand, her eyes past the hero.
	"fifth_left": {"Spine": Vector2(9.0, -3.0), "Spine1": Vector2(8.0, -3.0), "Neck": Vector2(-6.0, -3.0), "Head": Vector2(-14.0, -8.0)},
	# Lying in the dive's seat along its back, his feet on its step, his helmet up at the chandelier.
	"guest": {"Hips": Vector2(-17.0, 0.0), "LeftUpLeg": Vector2(12.0, 0.0), "RightUpLeg": Vector2(12.0, 0.0), "LeftLeg": Vector2(-10.0, 0.0), "RightLeg": Vector2(-10.0, 0.0), "Neck": Vector2(3.0, -8.0), "Head": Vector2(3.0, -10.0)},
}
## Who looks aside, a row a model: his bones of LEANS, each its turn to his right (degrees).
const TURNS: Dictionary[String, Dictionary] = {
	"lightman": {"Spine1": -6.0, "Neck": -13.0, "Head": -22.0},
}
## Who sways round his lean, a row a model: his bones, each [ahead, to his right: to each side (degrees), there and back
## (seconds), where in it he starts (0..1)].
const SWAYS: Dictionary[String, Dictionary] = {
	"tuner": {"Head": [Vector2(1.5, 4.0), 6.5, 0.0]},
}

var figure: Node3D

var _bones: Array[int] = []
var _leans: Array[Vector2] = []
var _turns: Array[float] = []
var _sways: Array[Array] = []
var _time: float = 0.0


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
			var aside: float = (TURNS.get(model, {}) as Dictionary).get(bone, 0.0)
			_turns.append(aside)
			_sways.append((SWAYS.get(model, {}) as Dictionary).get(bone, [Vector2.ZERO, 1.0, 0.0]) as Array)


func _process(delta: float) -> void:
	_time += delta


## `i`'s lean now (degrees).
func _by(i: int) -> Vector2:
	var sway: Vector2 = _sways[i][0]
	var period: float = _sways[i][1]
	var from: float = _sways[i][2]
	return _leans[i] + sway * sin(TAU * (_time / period + from))


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null or not is_instance_valid(figure):
		return
	var axes := (skeleton.global_basis.inverse() * figure.global_basis).orthonormalized()
	for i in _bones.size():
		var by := _by(i)
		# He faces -Z: a turn below zero about +X nods him ahead, about +Z leans him to his right.
		var turn := Basis(axes.y, -deg_to_rad(_turns[i])) * Basis(axes.x, -deg_to_rad(by.x)) * Basis(axes.z, -deg_to_rad(by.y))
		var parent := skeleton.get_bone_parent(_bones[i])
		var above := skeleton.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
		var turned := turn * skeleton.get_bone_global_pose(_bones[i]).basis
		skeleton.set_bone_pose_rotation(_bones[i], (above.inverse() * turned).get_rotation_quaternion())
