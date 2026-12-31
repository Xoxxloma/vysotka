## Bodies drawn in to a point over a moment (rules §8яяг): each to `stop` m of it, `most` m at most, one the pulls move
## at half (Traits.HALF_PULL) half of that way, a boss's body and one no pull moves (Traits.NO_PULL) where it stands. The
## push a body has meanwhile gives way to it. Its owner steps it, with the bodies there are now. No class_name:
## preload("res://drum/draw_in.gd").
extends RefCounted

const HALF_WAY := 0.5

## Those drawn strike nobody they come at (Enemy.pull()).
var strikes_none: bool = false
var _left: float
## Whom it took (instance ids: one may fall on its way), each with the speed it comes at (m/s, flat).
var _ways: Dictionary[int, Vector3] = {}


func _init(bodies: Array[Actor], centre: Vector3, stop: float, sec: float, most: float = INF) -> void:
	_left = maxf(sec, 0.01)
	for body in bodies:
		var offset := Shot.flat(body.global_position) - centre
		var way := clampf(offset.length() - stop, 0.0, most)
		if body.has_trait(Traits.BOSS_BODY) or body.has_trait(Traits.NO_PULL):
			way = 0.0
		elif body.has_trait(Traits.HALF_PULL):
			way *= HALF_WAY
		_ways[body.get_instance_id()] = -offset.normalized() * way / _left


## The next `delta` s of it; at its end they stand.
func step(delta: float, bodies: Array[Actor]) -> void:
	_left -= delta
	for body in bodies:
		if has(body) and body is Enemy:
			(body as Enemy).pull(Vector3.ZERO if is_over() else _ways[body.get_instance_id()], strikes_none)


func is_over() -> bool:
	return _left <= 0.0


func has(body: Actor) -> bool:
	return _ways.has(body.get_instance_id())


## `body` is drawn no more: another's push has it.
func release(body: Actor) -> void:
	_ways.erase(body.get_instance_id())
