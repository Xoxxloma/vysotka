## The seated guest's hands (rules §8ш): his forearms lie on his seat's arms, and now and then he applauds, slowly,
## someone who is not there. Moves RaisedHand's points. No class_name: preload("res://art/slow_applause.gd").
extends Node

const RAISED_HAND := preload("res://art/raised_hand.gd")
## Who, a row a model: his hands at rest on the seat's arms, rows as RaisedHand's POSES (there: where his palms meet).
const RESTS: Dictionary[String, Array] = {
	"guest": [
		["Right", Vector3(0.375, 0.775, -0.11), Vector3(0.8, -0.6, 0.4), Vector3(-0.05, -0.08, -1.0), -75.0],
		["Left", Vector3(-0.355, 0.735, -0.11), Vector3(-0.8, -0.6, 0.4), Vector3(0.05, -0.08, -1.0), 78.0],
	],
}
## He rests this long, then claps this many times; a hand goes from the one to the other for this long (seconds).
const REST_SEC := 9.0
const CLAPS := 4
const RAISE_SEC := 1.3
## A clap (seconds); its share the palms are parted and closed again; how far each goes aside from the clap (metres).
const CLAP_SEC := 1.9
const OPENING := 0.72
const APART := 0.10


## A pose of a hand: its wrist, its elbow's way, its fingers' way, its roll (radians).
class Pose:
	var wrist: Vector3
	var elbow_way: Vector3
	var fingers_way: Vector3
	var roll: float


## A hand between its two poses.
class Clapper:
	var hand: RAISED_HAND
	var rest := Pose.new()
	var meet := Pose.new()


var _hands: Array[Clapper] = []
var _time: float = 0.0


## `model`'s hands on `skeleton` (raised by RaisedHand before), a child of `figure`, where RESTS has a row.
static func applaud_on(figure: Node3D, skeleton: Skeleton3D, model: String) -> void:
	if not RESTS.has(model):
		return
	var applause := new()
	applause.name = "SlowApplause"
	for row: Array in RESTS[model]:
		var side: String = row[0]
		applause.lay(skeleton.get_node_or_null("RaisedHand" + side) as RAISED_HAND, row)
	figure.add_child(applause)


## `hand` rests by `row`, claps where it was raised.
func lay(hand: RAISED_HAND, row: Array) -> void:
	if hand == null:
		return
	var clapper := Clapper.new()
	clapper.hand = hand
	clapper.rest.wrist = row[1]
	clapper.rest.elbow_way = row[2]
	clapper.rest.fingers_way = row[3]
	var degrees: float = row[4]
	clapper.rest.roll = deg_to_rad(degrees)
	clapper.meet.wrist = hand.wrist
	clapper.meet.elbow_way = hand.elbow_way
	clapper.meet.fingers_way = hand.fingers_way
	clapper.meet.roll = hand.roll
	_hands.append(clapper)


## How far his hands are off the seat's arms, 0 at rest..1 before his chest.
func raised() -> float:
	var at := fposmod(_time, REST_SEC + CLAPS * CLAP_SEC)
	if at >= REST_SEC:
		return 1.0
	# Down from the last clap (not at the start: his first pose is the rest), up to the first one.
	var down := 1.0 - smoothstep(0.0, RAISE_SEC, at) if _time > REST_SEC else 0.0
	return maxf(down, smoothstep(REST_SEC - RAISE_SEC, REST_SEC, at))


## How far his palms are apart, 0..1.
func parted() -> float:
	var since := fposmod(_time, REST_SEC + CLAPS * CLAP_SEC) - REST_SEC
	if since < 0.0:
		return 1.0
	var at := fposmod(since / CLAP_SEC, 1.0)
	# Down onto the clap quickly, up from it slowly.
	return 1.0 - smoothstep(OPENING, 1.0, at) if at > OPENING else maxf(smoothstep(0.0, OPENING, at), 1.0 if since < CLAP_SEC * OPENING else 0.0)


func _process(delta: float) -> void:
	_time += delta
	var up := raised()
	var far := parted()
	for clapper in _hands:
		var aside := Vector3(signf(clapper.meet.wrist.x) * APART, 0.02, 0.0) * far
		clapper.hand.wrist = clapper.rest.wrist.lerp(clapper.meet.wrist + aside, up)
		clapper.hand.elbow_way = clapper.rest.elbow_way.lerp(clapper.meet.elbow_way, up)
		clapper.hand.fingers_way = clapper.rest.fingers_way.lerp(clapper.meet.fingers_way, up)
		clapper.hand.roll = lerpf(clapper.rest.roll, clapper.meet.roll, up)
