## An enemy's slows (in the hero's time, scaling walk, windup and blow; WorldTime.set_own) and its count of
## dazes; bosses, the mini-boss and elites resist the slow. Each slow lives its own seconds, the strongest of those
## alive holds, none add up. No class_name: preload("res://enemies/enemy_daze.gd").
extends RefCounted

## The least share of its speed a slow leaves (its time never stands).
const SLOW_LEAST := 0.05

var e: Enemy
var count: int = 0
## The slows alive: x - its share of the speed, y - its seconds left. The stronger first and each next one the longer: one
## both weaker and shorter than another never comes to hold and is not kept.
var _slows: Array[Vector2] = []


func _init(host: Enemy) -> void:
	e = host


## For `seconds` at `scale` of its speed (none on one that resists()).
func slow(seconds: float, scale: float) -> void:
	if seconds <= 0.0 or e.health == null or e.health.is_dead() or resists():
		return
	note()
	var one := Vector2(clampf(scale, SLOW_LEAST, 1.0), seconds)
	if _slows.any(func(other: Vector2) -> bool: return other.x <= one.x and other.y >= one.y):
		return
	_slows = _slows.filter(func(other: Vector2) -> bool: return other.x < one.x or other.y > one.y)
	_slows.append(one)
	_slows.sort()
	WorldTime.set_own(e, own())


## A stun or a slow begins: a new stretch when it was neither.
func note() -> void:
	if not e.is_stunned() and not slowed():
		count += 1


func slowed() -> bool:
	return not _slows.is_empty()


## The share of its speed the slow leaves it now (1: none).
func own() -> float:
	return _slows[0].x if slowed() else 1.0


func resists() -> bool:
	return e.is_elite or e.has_trait(Traits.DAZE_PROOF)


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
	WorldTime.set_own(e, own())


func clear() -> void:
	_slows.clear()
	WorldTime.set_own(e, 1.0)
