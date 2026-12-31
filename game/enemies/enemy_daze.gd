## An enemy's slows (in the hero's time, scaling walk, windup and blow; Enemy.run_at), an elite's and a boss's as any
## other's. Each slow lives its own seconds, the strongest of those alive holds, none add up.
## No class_name: preload("res://enemies/enemy_daze.gd").
extends RefCounted

## The least share of its speed a slow leaves (its time never stands).
const SLOW_LEAST := 0.05

var e: Enemy
## The bodies of one fight that keep one time, its own among them (the Brigade's formation, the Conductor's orchestra): a
## slow laid on one is laid on all. Empty - it is alone.
var together: Array[Enemy] = []
## The slows alive: x - its share of the speed, y - its seconds left. The stronger first and each next one the longer: one
## both weaker and shorter than another never comes to hold and is not kept.
var _slows: Array[Vector2] = []


func _init(host: Enemy) -> void:
	e = host


## For `seconds` at `scale` of its speed, with all that keep its time.
func slow(seconds: float, scale: float) -> void:
	if seconds <= 0.0:
		return
	var one := Vector2(clampf(scale, SLOW_LEAST, 1.0), seconds)
	if together.is_empty():
		take(one)
	for body in together:
		body.daze.take(one)


## The slow `one` (as _slows' ones) on it alone.
func take(one: Vector2) -> void:
	if e.health == null or e.health.is_dead():
		return
	e.note_weakened()
	if _slows.any(func(other: Vector2) -> bool: return other.x <= one.x and other.y >= one.y):
		return
	_slows = _slows.filter(func(other: Vector2) -> bool: return other.x < one.x or other.y > one.y)
	_slows.append(one)
	_slows.sort()
	e.run_at(own())


func slowed() -> bool:
	return not _slows.is_empty()


## The share of its speed the slow leaves it now (1: none).
func own() -> float:
	return _slows[0].x if slowed() else 1.0


## Its tick (`step` the enemy's, WorldTime.delta): the slows run in the hero's time, the shortest is the first.
func tick(step: float) -> void:
	if not slowed():
		return
	var passed := step / maxf(WorldTime.of(e), 0.0001)
	for index in _slows.size():
		_slows[index].y -= passed
	if _slows[0].y > 0.0:
		return
	while slowed() and _slows[0].y <= 0.0:
		_slows.pop_front()
	e.run_at(own())


func clear() -> void:
	_slows.clear()
	e.run_at(1.0)
