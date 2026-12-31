## Hands that type in the air over a sleeping man's stand (rules §8ш, the overtime sleeper): his exoskeleton holds them up
## (RaisedHand), this moves them; the call lights at his temple wink in their own order. After RAISED_HAND.raise_on.
## No class_name: preload("res://art/air_typing.gd").
extends Node

const RAISED_HAND := preload("res://art/raised_hand.gd")
## Whose hands type.
const TYPISTS: Array[String] = ["overtime_sleeper"]
## A stroke: how far the wrist drops (m), how far the fingers dip (the share of their length), strokes a second.
const STROKE := 0.022
const DIP := 0.34
const RATE := 3.4
## He types this long, then rests (seconds): a call answered, the next awaited.
const TYPING := 3.4
const REST := 1.3
## A hand's drift along the keys (m), its rounds a second.
const DRIFT := 0.035
const DRIFT_RATE := 0.23
## The call lights: a step of their order (seconds); which of them are lit at each step, a bit a light.
const CALL_STEP := 0.38
const CALL_ORDER: Array[int] = [0b0001, 0b0011, 0b0111, 0b0101, 0b1101, 0b1100, 0b1110, 0b0110, 0b1011, 0b1001]
const CALLS := "*Call?Light"

## His hands (RaisedHand's POSES), where each waits between strokes, how its fingers lie.
var _hands: Array[RAISED_HAND] = []
var _wrists: Array[Vector3] = []
var _fingers: Array[Vector3] = []
var _calls: Array[MeshInstance3D] = []
var _time: float = 0.0


## `model`'s hands on `figure`'s `skeleton`, where he is of TYPISTS.
static func type_on(figure: Node3D, skeleton: Skeleton3D, model: String) -> void:
	if not TYPISTS.has(model):
		return
	var typing := new()
	typing.name = "AirTyping"
	typing.setup(skeleton)
	figure.add_child(typing)


func setup(skeleton: Skeleton3D) -> void:
	for node in skeleton.find_children("RaisedHand*", "", false, false):
		var hand := node as RAISED_HAND
		_hands.append(hand)
		_wrists.append(hand.wrist)
		_fingers.append(hand.fingers_way)
	for node in skeleton.find_children(CALLS, "MeshInstance3D", true, false):
		_calls.append(node as MeshInstance3D)


func _process(delta: float) -> void:
	_time += delta
	var at := fposmod(_time, TYPING + REST)
	var pressing := smoothstep(0.0, 0.25, at) * (1.0 - smoothstep(TYPING - 0.25, TYPING, at))
	for i in _hands.size():
		# The two never strike together: the second half a stroke behind.
		var stroke := maxf(sin((_time * RATE + 0.5 * i) * TAU), 0.0) * pressing
		var drift := sin((_time * DRIFT_RATE + 0.31 * i) * TAU) * DRIFT * pressing
		_hands[i].wrist = _wrists[i] + Vector3(drift, -stroke * STROKE, 0.0)
		_hands[i].fingers_way = _fingers[i] + Vector3(0.0, (0.5 - stroke) * DIP, 0.0)
	var lit := CALL_ORDER[int(_time / CALL_STEP) % CALL_ORDER.size()]
	for i in _calls.size():
		_calls[i].visible = lit >> i & 1 == 1
