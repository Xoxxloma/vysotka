## Legs that step on the spot by themselves over their figure's stand: each foot in turn lifted, put down where it stood,
## now and then only a jerk of it. A modifier after the clip; the soles at rest are the clip's.
## No class_name: preload("res://art/restless_legs.gd").
extends SkeletonModifier3D

const RAISED_HAND := preload("res://art/raised_hand.gd")
## Whose legs walk on by themselves.
const WALKERS: Array[String] = ["delivery_man"]
const SIDES: Array[String] = ["Left", "Right"]
## A round of both feet, seconds; a foot is in the air this share of it.
const ROUND := 1.7
const IN_AIR := 0.4
## A full step: up, back under him (m; ahead it would hide its own lift from the game's camera), the toe down (degrees).
const LIFT := 0.17
const BACK := 0.12
const TOE_DOWN := 24.0
## The rounds' steps in turn, shares of a full one: a small one is a jerk of the foot.
const STEPS: Array[float] = [1.0, 0.8, 0.3, 1.0, 0.3, 0.9]
## The step's rise and fall: quick up, a stamp down.
const RISE := 0.62

var figure: Node3D

## His legs: [thigh, shin, foot] bones each.
var _legs: Array[Array] = []
var _time: float = 0.0


## `model`'s legs on `p_figure`'s `skeleton`, where he is of WALKERS.
static func walk_on(p_figure: Node3D, skeleton: Skeleton3D, model: String) -> void:
	if not WALKERS.has(model):
		return
	var legs := new()
	legs.name = "RestlessLegs"
	legs.figure = p_figure
	legs.setup(skeleton)
	skeleton.add_child(legs)


func setup(skeleton: Skeleton3D) -> void:
	for side in SIDES:
		var bones: Array[int] = []
		for part: String in ["UpLeg", "Leg", "Foot"]:
			bones.append(skeleton.find_bone(MixamoClip.BONE_PREFIX + side + part))
		if bones.min() >= 0:
			_legs.append(bones)


func _process(delta: float) -> void:
	_time += delta


## How high foot `i` is now, 0..1 of a full step.
func lifted(i: int) -> float:
	var turn := _time / ROUND + 0.5 * i
	var at := fposmod(turn, 1.0) / IN_AIR
	if at >= 1.0:
		return 0.0
	var share := at / RISE if at < RISE else (1.0 - at) / (1.0 - RISE)
	return sin(share * PI * 0.5) * STEPS[(int(turn) * _legs.size() + i) % STEPS.size()]


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null or not is_instance_valid(figure):
		return
	var axes := (skeleton.global_basis.inverse() * figure.global_basis).orthonormalized()
	var scale_to := 1.0 / maxf(skeleton.global_basis.get_scale().y, 0.0001)
	for i in _legs.size():
		var up := lifted(i)
		if up <= 0.0:
			continue
		var thigh: int = _legs[i][0]
		var shin: int = _legs[i][1]
		var foot: int = _legs[i][2]
		var stood := skeleton.get_bone_global_pose(foot)
		var to := stood.origin + (axes.y * LIFT + axes.z * BACK) * up * scale_to
		RAISED_HAND.bend(skeleton, thigh, shin, foot, to, -axes.z)
		var turned := Basis(axes.x, -deg_to_rad(TOE_DOWN) * up) * stood.basis
		skeleton.set_bone_pose_rotation(foot, (skeleton.get_bone_global_pose(shin).basis.inverse() * turned).get_rotation_quaternion())
