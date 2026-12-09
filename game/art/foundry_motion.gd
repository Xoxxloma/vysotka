## Task 30.8 (the author after playing task-28: «в сталеплавильном было бы
## прикольно добавить динамики: ведро посередине время от времени опускалось,
## и роборуки в центре тоже что-то делали»): the foundry's machines move - a
## look only: no body, no harm, no hazard (the lead: none without the author's
## word). Each a child Node of what it moves, its time its own (pauses with the
## game).
##
## The ladle over the pit (PlaceLook._ladle, on its model): from time to time
## it goes down into the pit, scoops, and comes up - the ladle, its melt and the
## chains' links lowered as one, the chains paid out of the hoist (links hidden
## while inside it).
##
## The pouring robots (art/props/pouring_robot: tools/models/props/pour_robot.py
## cut it into Base, Turret, LowerArm, UpperArm, Cup): each turns on its
## turntable - one way, the next time the other (ROBOT_TURN either way keeps its
## cup over the pit, a mirrored room too) - reaches out, tips its cup (pours),
## and turns home. The moving parts' meshes are in the group MOVING: overlays
## and the workers' ports go on the still base only (Overlays._meshes).
class_name FoundryMotion
extends Node

## The meshes that move: no overlay or port on them.
const MOVING := &"foundry_moving"
const NODE_NAME := "FoundryMotion"
const ROBOT := "pouring_robot"

## The ladle: still up there, its way down, scooping down there, its way up
## (seconds); how far it goes down (m: its bottom from 1.0 m over the floor to
## 1.0 m under it, the melt at -1.58 - over the melt).
const LADLE_REST := 8.0
const LADLE_DOWN := 3.5
const LADLE_SCOOP := 2.0
const LADLE_UP := 4.5
const LADLE_DROP := 2.0
## Scooping: a slow sway about its bottom's level (m).
const LADLE_SWAY := 0.06

## The robot's turn (seconds): still, turning and reaching out, pouring (tip,
## hold, back), turning home.
const ROBOT_REST := 3.0
const ROBOT_OUT := 2.5
const ROBOT_TIP := 1.2
const ROBOT_HOLD := 1.4
const ROBOT_TIP_BACK := 1.0
const ROBOT_HOME := 2.8
## Its angles at the far end (degrees): the turntable's turn (either way: its
## cup 0.34 m aside, over the pit by 0.16 m at least), the shoulder's and the
## elbow's tilts (+ out over the pit and down), the cup's tip (+ its spout down).
const ROBOT_TURN := 15.0
const ROBOT_SHOULDER := 9.0
const ROBOT_ELBOW := 10.0
const ROBOT_POUR := 65.0

enum Kind { LADLE, ROBOT }

var kind: int = Kind.LADLE
## Seconds into its cycle.
var clock: float = 0.0

# The ladle's: what goes down, each at its place up there; the chains' links and
# where they hide (inside the hoist).
var _lowered: Array[Node3D] = []
var _rest_y: Array[float] = []
var _links: Array[Node3D] = []
var _link_rest_y: Array[float] = []
var _hoist_y: float = 0.0
# The robot's parts.
var _turret: Node3D
var _lower: Node3D
var _upper: Node3D
var _cup: Node3D


## The ladle of `kit` (its Ladle and Molten, `links` its chains' links - those
## over `hoist_y`, the hoist in the kit's space, hidden till paid out): lowered
## from time to time. Starts still, `phase` of its rest gone.
static func ladle(kit: Node3D, links: Array[Node3D], hoist_y: float, phase: float) -> FoundryMotion:
	var motion := FoundryMotion.new()
	motion.name = NODE_NAME
	motion.kind = Kind.LADLE
	for name: String in ["Ladle", "Molten"]:
		var part := kit.get_node_or_null(NodePath(name)) as Node3D
		if part != null:
			motion._lowered.append(part)
			motion._rest_y.append(part.position.y)
	motion._links = links
	for link in links:
		motion._link_rest_y.append(link.position.y)
	motion._hoist_y = hoist_y
	motion.clock = phase * LADLE_REST
	kit.add_child(motion)
	motion._place_ladle(0.0)
	return motion


## Its cycle's length (s).
static func ladle_period() -> float:
	return LADLE_REST + LADLE_DOWN + LADLE_SCOOP + LADLE_UP


## How far down the ladle is `at` seconds into its cycle (m).
static func ladle_drop(at: float) -> float:
	var t := fposmod(at, ladle_period())
	if t < LADLE_REST:
		return 0.0
	t -= LADLE_REST
	if t < LADLE_DOWN:
		return LADLE_DROP * _ease(t / LADLE_DOWN)
	t -= LADLE_DOWN
	if t < LADLE_SCOOP:
		return LADLE_DROP + LADLE_SWAY * sin(t / LADLE_SCOOP * TAU)
	t -= LADLE_SCOOP
	return LADLE_DROP * (1.0 - _ease(t / LADLE_UP))


## The robot `item` (a KitItem whose model was cut into its parts): moving,
## its parts' meshes in MOVING. Null when its model is not the cut one.
static func robot(item: Node3D, model: Node3D, phase: float) -> FoundryMotion:
	var turret := model.find_child("Turret", true, false) as Node3D
	if turret == null:
		return null
	var motion := FoundryMotion.new()
	motion.name = NODE_NAME
	motion.kind = Kind.ROBOT
	motion._turret = turret
	motion._lower = turret.find_child("LowerArm", true, false) as Node3D
	motion._upper = turret.find_child("UpperArm", true, false) as Node3D
	motion._cup = turret.find_child("Cup", true, false) as Node3D
	for node in turret.find_children("*", "MeshInstance3D", true, false):
		node.add_to_group(MOVING)
	if turret is MeshInstance3D:
		turret.add_to_group(MOVING)
	motion.clock = phase * ROBOT_REST
	item.add_child(motion)
	motion._place_robot()
	return motion


## Its cycle's length (s).
static func robot_period() -> float:
	return ROBOT_REST + ROBOT_OUT + ROBOT_TIP + ROBOT_HOLD + ROBOT_TIP_BACK + ROBOT_HOME


## Its reach (0 home, 1 out over the pit) and its cup's tip (0 to 1) `at` seconds in.
static func robot_pose(at: float) -> Vector2:
	var t := fposmod(at, robot_period())
	if t < ROBOT_REST:
		return Vector2.ZERO
	t -= ROBOT_REST
	if t < ROBOT_OUT:
		return Vector2(_ease(t / ROBOT_OUT), 0.0)
	t -= ROBOT_OUT
	if t < ROBOT_TIP:
		return Vector2(1.0, _ease(t / ROBOT_TIP))
	t -= ROBOT_TIP
	if t < ROBOT_HOLD:
		return Vector2(1.0, 1.0)
	t -= ROBOT_HOLD
	if t < ROBOT_TIP_BACK:
		return Vector2(1.0, 1.0 - _ease(t / ROBOT_TIP_BACK))
	t -= ROBOT_TIP_BACK
	return Vector2(1.0 - _ease(t / ROBOT_HOME), 0.0)


static func _ease(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


func _process(delta: float) -> void:
	delta *= WorldTime.of(self)  # §8яо.2: the world's step (Четвёртое измерение)
	clock += delta
	if kind == Kind.LADLE:
		_place_ladle(ladle_drop(clock))
	else:
		_place_robot()


func _place_ladle(drop: float) -> void:
	for i in _lowered.size():
		_lowered[i].position.y = _rest_y[i] - drop
	for i in _links.size():
		var y := _link_rest_y[i] - drop
		_links[i].position.y = y
		_links[i].visible = y <= _hoist_y + 0.01


## Which way it turns in the cycle `at` seconds in: 1 or -1 by turns.
static func robot_side(at: float) -> float:
	return 1.0 if posmod(floori(at / robot_period()), 2) == 0 else -1.0


func _place_robot() -> void:
	var pose := robot_pose(clock)
	_turret.rotation.y = deg_to_rad(ROBOT_TURN) * pose.x * robot_side(clock)
	if _lower != null:
		_lower.rotation.x = deg_to_rad(ROBOT_SHOULDER) * pose.x
	if _upper != null:
		_upper.rotation.x = deg_to_rad(ROBOT_ELBOW) * pose.x
	if _cup != null:
		_cup.rotation.x = deg_to_rad(ROBOT_POUR) * pose.y
