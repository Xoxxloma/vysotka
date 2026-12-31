## Prosthetic feet that dance by themselves under their seated figure: up on the toes, quick small steps in turn, both
## drifting aside and back, now and then a rest. A modifier after the clip; the hips stay in the seat.
## No class_name: preload("res://art/pointe_feet.gd").
extends SkeletonModifier3D

const RAISED_HAND := preload("res://art/raised_hand.gd")
const SIDES: Array[String] = ["Left", "Right"]
## Whose feet, a row a model: "ankle" - his left ankle's place on the toes (metres, the figure's space: -Z ahead; the right
## one's its mirror), "toes" - where the toes point.
const DANCERS: Dictionary[String, Dictionary] = {
	"fifth_left": {"ankle": Vector3(-0.09, 0.2, -0.36), "toes": Vector3(-0.1, -1.0, -0.3)},
}
## Steps a second, a step's height; the drift aside, its round (seconds).
const RATE := 2.6
const STEP := 0.055
const DRIFT := 0.09
const DRIFT_SEC := 3.1
## She dances this long, then stands on her toes this long (seconds).
const DANCE := 5.2
const REST := 1.0

var figure: Node3D

## A leg: its bones, its ankle's place on the toes, the toes' way.
class Leg:
	var thigh: int
	var shin: int
	var foot: int
	var toe: int
	var ankle: Vector3
	var toes: Vector3


var _legs: Array[Leg] = []
var _time: float = 0.0


static func dance_on(p_figure: Node3D, skeleton: Skeleton3D, model: String) -> void:
	if not DANCERS.has(model):
		return
	var feet := new()
	feet.name = "PointeFeet"
	feet.figure = p_figure
	var ankle: Vector3 = DANCERS[model]["ankle"]
	var toes: Vector3 = DANCERS[model]["toes"]
	for side in SIDES:
		feet.take(skeleton, MixamoClip.BONE_PREFIX + side, ankle, toes, Vector3(1.0 if side == "Left" else -1.0, 1.0, 1.0))
	skeleton.add_child(feet)


## The leg whose bones begin with `prefix` dances too, its places `mirror`ed; none without its bones.
func take(skeleton: Skeleton3D, prefix: String, ankle: Vector3, toes: Vector3, mirror: Vector3) -> void:
	var leg := Leg.new()
	leg.thigh = skeleton.find_bone(prefix + "UpLeg")
	leg.shin = skeleton.find_bone(prefix + "Leg")
	leg.foot = skeleton.find_bone(prefix + "Foot")
	leg.toe = skeleton.find_bone(prefix + "ToeBase")
	leg.ankle = ankle * mirror
	leg.toes = toes * mirror
	if mini(mini(leg.thigh, leg.shin), mini(leg.foot, leg.toe)) >= 0:
		_legs.append(leg)


func _process(delta: float) -> void:
	_time += delta


## Foot `i`'s step from its place now (metres, the figure's space).
func step_of(i: int) -> Vector3:
	var at := fposmod(_time, DANCE + REST)
	var dancing := smoothstep(0.0, 0.3, at) * (1.0 - smoothstep(DANCE - 0.3, DANCE, at))
	var up := maxf(sin((at * RATE + 0.5 * i) * TAU), 0.0)
	return Vector3(sin(at / DRIFT_SEC * TAU) * DRIFT, up * STEP, 0.0) * dancing


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null or not is_instance_valid(figure):
		return
	var to_skeleton := skeleton.global_transform.affine_inverse() * figure.global_transform
	for i in _legs.size():
		var leg := _legs[i]
		RAISED_HAND.bend(skeleton, leg.thigh, leg.shin, leg.foot, to_skeleton * (leg.ankle + step_of(i)), to_skeleton.basis * Vector3.FORWARD)
		RAISED_HAND.aim(skeleton, leg.foot, leg.toe, to_skeleton.basis * leg.toes)
