## Task 83.3 (rules §8яяа.3): the Corridor's turns. Its enemies come at the hero as a
## wall from both ends and strike by turns, as in the film's corridor: the `most`
## nearest of them act on their own minds - walk in, wind up, strike; the rest wait in
## line on their side of him (Enemy.walk_off, their minds held as in a stun): the first
## `gap` m off him, each next `step` m further, spread over the corridor's width
## (LANES) - a wall. One waiting never steps back: he came nearer - it stands. An acting
## one in its attack (busy()) is never sent back to the line; one that is not and is
## no longer among the nearest is, its place to a nearer one. So no more than `most`
## ever strike at once - the brute too, which takes no attack token elsewhere.
## CorridorRoom ticks it after the enemies. No class_name: preload("res://run/easter/corridor_queue.gd").
extends RefCounted

## The line's places across the corridor (z off the hero's line), by rank.
const LANES: Array[float] = [0.0, -0.8, 0.8]
## Nearer than this to its place in line, a waiting one faces the hero.
const AT_PLACE := 0.3

var _acting: Array[Enemy] = []


## One step: `enemies` (the live of the room), `hero`, at most `most` acting.
func tick(hero: Node3D, enemies: Array, most: int, gap: float, step: float, speed: float) -> void:
	var live: Array[Enemy] = []
	for node: Variant in enemies:
		var enemy := node as Enemy if is_instance_valid(node) else null
		if enemy != null and _alive(enemy) and enemy.is_active():
			live.append(enemy)
	var from := Enemy.flat(hero.global_position)
	live.sort_custom(func(a: Enemy, b: Enemy) -> bool: return Enemy.flat_distance(a.global_position, from) < Enemy.flat_distance(b.global_position, from))
	var wanted := live.slice(0, maxi(most, 0))
	# Untyped: a freed one in a typed parameter is an error of its own.
	_acting = _acting.filter(func(enemy: Variant) -> bool: return is_instance_valid(enemy) and live.has(enemy))
	for enemy in _acting.duplicate():
		if not wanted.has(enemy) and not busy(enemy):
			_acting.erase(enemy)
	for enemy: Enemy in wanted:
		if _acting.size() >= most:
			break
		if not _acting.has(enemy):
			_acting.append(enemy)
	var ranks := {-1: 0, 1: 0}
	for enemy in live:
		if _acting.has(enemy):
			enemy.walk_off_end()
			continue
		_wait(enemy, from, ranks, gap, step, speed)


## `enemy` to its place in line on its side of the hero at `from`.
func _wait(enemy: Enemy, from: Vector3, ranks: Dictionary, gap: float, step: float, speed: float) -> void:
	var at := enemy.global_position
	var side := 1 if at.x >= from.x else -1
	var rank: int = ranks[side]
	ranks[side] = rank + 1
	var keep := gap + step * rank
	var off := (at.x - from.x) * side
	var goal := Vector3(from.x + side * keep if off > keep else at.x, at.y, from.z + LANES[rank % LANES.size()])
	enemy.walk_off(goal, speed)
	if Enemy.flat_distance(goal, at) <= AT_PLACE:
		enemy.face(Enemy.flat(from - at))


## Every enemy let go of the line (the corridor over).
func release(enemies: Array) -> void:
	for node: Variant in enemies:
		var enemy := node as Enemy if is_instance_valid(node) else null
		if enemy != null:
			enemy.walk_off_end()
	_acting.clear()


## The enemies acting now (their own minds).
func acting() -> Array[Enemy]:
	return _acting.filter(func(enemy: Variant) -> bool: return is_instance_valid(enemy))


## True while `enemy`'s attack is under way - its windup, its blow, its rest after it
## (a creep's; a brute's every state but its walk).
static func busy(enemy: Enemy) -> bool:
	if enemy is Creep:
		var state := (enemy as Creep).state
		return state == Creep.State.WINDUP or state == Creep.State.LUNGE or state == Creep.State.RECOVERY
	if enemy is Brute:
		var state := (enemy as Brute).state
		return state != Brute.State.IDLE and state != Brute.State.CHASE
	return false


## True while `enemy` strikes - winds up or deals its blow (its rest after it not).
static func striking(enemy: Enemy) -> bool:
	if enemy is Creep:
		var state := (enemy as Creep).state
		return state == Creep.State.WINDUP or state == Creep.State.LUNGE
	if enemy is Brute:
		var state := (enemy as Brute).state
		return busy(enemy) and state != Brute.State.RECOVERY and state != Brute.State.JAMMED
	return false


static func _alive(enemy: Enemy) -> bool:
	return enemy.health != null and not enemy.health.is_dead() and not enemy.is_queued_for_deletion()
