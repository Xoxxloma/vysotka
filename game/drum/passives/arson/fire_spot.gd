## A small fire of «Керогаз» a passive leaves on the floor (rules §8яяг): a strip between two points or a puddle. It strikes
## no one: whoever stands in it it sets on fire (ARSON.ignite), so that one in a pool too burns once. Seen as the pool,
## small. Gone with its room or with its passive. No class_name: preload("res://drum/passives/arson/fire_spot.gd").
extends Node3D

const SELF := preload("res://drum/passives/arson/fire_spot.gd")
const ARSON := preload("res://drum/effects/arson.gd")
const POOL_LOOK := preload("res://drum/fire_pool_look.gd")
## Who stands in it is lit so often, s.
const TICK_SEC := 0.25
const FADE_SEC := 0.3
## The strip's fires stand so far apart, a share of its width.
const STEP := 0.9

## It lit `enemy` now.
signal lit(enemy: Actor)

var _shot: Shot
var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO
var _half: float = 0.0
var _left: float = 0.0
var _tick_left: float = 0.0
var _looks: Array[POOL_LOOK.Pool] = []


## The fire of `shot` under `room` from `from` to `to` (flat; one point - a puddle), `half` m to each side, for `seconds`.
static func lay(room: Node, shot: Shot, from: Vector3, to: Vector3, half: float, seconds: float) -> SELF:
	var spot := SELF.new()
	spot.name = "FireSpot"
	room.add_child(spot)
	spot.burn(shot, from, to, half, seconds)
	return spot


func burn(shot: Shot, from: Vector3, to: Vector3, half: float, seconds: float) -> void:
	_shot = shot
	_from = from
	_to = to
	_half = half
	_left = seconds
	var pieces := maxi(ceili(from.distance_to(to) / (half * 2.0 * STEP)), 0)
	for index in pieces + 1:
		var piece := Node3D.new()
		add_child(piece)
		piece.global_position = from.lerp(to, float(index) / maxi(pieces, 1)) + Vector3(0.0, Shot.TRACES.TRACE_HEIGHT, 0.0)
		_looks.append(POOL_LOOK.Pool.dress(piece, half))


## True when `point` (any height) is in it.
func covers(point: Vector3) -> bool:
	var at := Vector2(point.x, point.z)
	return Geometry2D.get_closest_point_to_segment(at, Vector2(_from.x, _from.z), Vector2(_to.x, _to.z)).distance_to(at) <= _half


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0 or not _shot.is_live():
		queue_free()
		return
	if _left < FADE_SEC:
		for look in _looks:
			look.fade(_left, FADE_SEC)
	_tick_left -= delta
	if _tick_left > 0.0:
		return
	_tick_left += TICK_SEC
	for enemy in _shot.targets():
		if covers(enemy.global_position):
			ARSON.ignite(enemy, _shot)
			lit.emit(enemy)
