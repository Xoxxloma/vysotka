## An enemy's way through the other enemies (the route grid knows walls only): round one that stands in its way -
## the side it takes, its headway on it, its tries - and through them when that fails (STEER_TRIES) or when its walk
## has gone nowhere against their bodies (JAM_SEC); its squeeze. A part of the enemy (docs/engineering.md §14 П1):
## it sees its body as an Actor and the others as the bodies in the way its host gives it.
## No class_name: preload("res://enemies/enemy_sidestep.gd").
extends RefCounted

## An enemy that stands in the way of a route (one that waits or winds up)
## is walked round, not pushed against. Others are looked for this far ahead of the two bodies touching...
const STEER_AHEAD := 1.2
## ...and passed with this much room to spare.
const STEER_GAP := 0.15
## How much of the step leads away from a body that is being walked round at arm's length.
const STEER_OFF := 0.2
## Less than this share of a full step made in a tick: no headway.
const STEER_HEADWAY := 0.25
## Nobody further ahead than this can be in the way, whatever the two radii are.
const STEER_REACH := 4.0
## Both sides tried this many times and still no way round (somebody stands in
## a gap the body only just fits): the enemy squeezes through. Until it is clear of
## other enemies its body neither stops at them nor shoves them. Never through
## walls or the player.
const STEER_TRIES := 2
## Slower than this, another enemy counts as standing. Faster ones move out of
## the way themselves and are left to separation.
const STEER_SLOW_SPEED := 1.0
## No headway for this long on the side chosen (a wall is there): try the other.
## Every next try on the same errand lasts twice as long, so a tight spot is not
## left half way round.
const STEER_FLIP_SEC := 0.5
## A walk held this long by enemies' bodies (no way on) passes through them...
const JAM_SEC := 1.5
## ...when it is this far or farther from its target (the crowd round the hero keeps its bodies).
const JAM_FAR := 4.0

var _body: Actor
## Its route looked for again as soon as near a goal: func() -> void (the next turn cannot be reached).
var _repath_soon: Callable
## Which side a standing enemy is being passed on: -1 left, 1 right, 0 nobody is in the way.
var _side: float = 0.0
var _blocked: float = 0.0
var _patience: float = STEER_FLIP_SEC
## Where the body was a tick ago: a body pressed into a wall keeps its velocity
## and goes nowhere, so headway is measured by place.
var _was_at: Vector3 = Vector3.INF
var _flips: int = 0
## The one in the way this tick (_find_blocker): where it is from the body, the room to pass it, how far ahead
## (INF: nobody).
var _blocker_to: Vector3 = Vector3.ZERO
var _blocker_room: float = 0.0
var _blocker_ahead: float = INF
## True while the body passes through other enemies.
var _squeezing: bool = false
## How long its walk has gone nowhere against an enemy's body, and where it stood.
var _jammed: float = 0.0
var _jam_was: Vector2 = Vector2.INF


func _init(body: Actor, repath_soon: Callable) -> void:
	_body = body
	_repath_soon = repath_soon


## `along` (flat, unit: where the route leads), turned aside while an enemy of `in_way` (the others in the way)
## that stands still is in the way: the body heads for a point beside it and goes back to the route once it is
## past. `next_turn` - the next turn of its route, flat (INF: past its end).
func steered(along: Vector3, speed: float, delta: float, in_way: Array[Actor], next_turn: Vector3) -> Vector3:
	var here := Flat.of(_body.global_position)
	var moved := here.distance_to(_was_at)
	_was_at = here
	if _squeezing:
		if not _inside_one(in_way):
			_end_squeeze()
		return along
	var right := Vector3(-along.z, 0.0, along.x)
	_find_blocker(along, right, in_way)
	if _blocker_ahead == INF:
		if _side != 0.0:
			# Off the route by a body or two: look at it again.
			_side = 0.0
			_body.repath_now()
		_blocked = 0.0
		_patience = STEER_FLIP_SEC
		_flips = 0
		return along
	if _side == 0.0:
		var aside := _blocker_to.dot(right)
		if absf(aside) > 0.05:
			_side = -signf(aside)
		else:
			# Head-on: a side that is the same every time for this enemy.
			_side = 1.0 if _body.get_instance_id() % 2 == 0 else -1.0
	if next_turn != Vector3.INF and next_turn.distance_to(here + _blocker_to) < _blocker_room:
		# The next turn of the route is where the other one stands: it cannot be
		# reached. The route is looked at again as often as near a goal, and
		# from the other side of that body it no longer has this turn.
		_repath_soon.call()
	if _no_way(moved, speed, delta):
		return along
	return _round_blocker(along, right)


## A walk that goes nowhere while enemies' bodies hold it (`held`: func() -> bool, this frame's move met one - asked
## only when it counts: reading a move's collisions makes them), not `near` its target
## (JAM_FAR), passes through the other enemies after JAM_SEC; ended once clear of `in_way` - by steered() as it
## walks, here once it stops (`wants`: the step it wants this tick). The sidestep's own squeeze meets only a body
## that stands still; walking bodies could pin one another in a corner for good.
func unjam(delta: float, wants: float, held: Callable, near: bool, in_way: Array[Actor]) -> void:
	var here := Vector2(_body.global_position.x, _body.global_position.z)
	var went := here.distance_to(_jam_was) if _jam_was.is_finite() else INF
	_jam_was = here
	if _squeezing:
		_jammed = 0.0
		# Stopped while it passes (its walk over): out of the squeeze once clear.
		if wants < 0.0001 and not _inside_one(in_way):
			_end_squeeze()
		return
	if wants < 0.0001 or went >= wants * STEER_HEADWAY or not held.call():
		_jammed = 0.0
		return
	if near:
		_jammed = 0.0
		return
	_jammed += delta
	if _jammed < JAM_SEC:
		return
	_jammed = 0.0
	_begin_squeeze()
	_body.repath_now()


## Its squeeze forgotten: its body's layers were put back by its host.
func forget_squeeze() -> void:
	_squeezing = false


## It passes through other enemies from now: its body neither stops at them nor shoves them.
func _begin_squeeze() -> void:
	_squeezing = true
	_body.collision_layer &= ~Layers.ENEMY_BODY
	_body.collision_mask &= ~Layers.ENEMY_BODY


## Clear of the others: its body stops at them again, its route is looked at again.
func _end_squeeze() -> void:
	_squeezing = false
	_body.collision_layer |= Layers.ENEMY_BODY
	_body.collision_mask |= Layers.ENEMY_BODY
	_body.repath_now()


## A body of `in_way` still overlaps its own: a squeeze is not over yet.
func _inside_one(in_way: Array[Actor]) -> bool:
	for other in in_way:
		if Flat.distance(other.global_position, _body.global_position) < _body.body_radius + other.body_radius + STEER_GAP:
			return true
	return false


## The nearest of `in_way` ahead that stands still (_blocker_to, _blocker_room, _blocker_ahead).
func _find_blocker(along: Vector3, right: Vector3, in_way: Array[Actor]) -> void:
	_blocker_to = Vector3.ZERO
	_blocker_room = 0.0
	_blocker_ahead = INF
	for other in in_way:
		var to := other.global_position - _body.global_position
		to.y = 0.0
		var ahead := to.dot(along)
		# Most of the floor is far away or behind: dropped before anything else is asked.
		if ahead <= 0.0 or ahead >= _blocker_ahead or ahead > STEER_REACH:
			continue
		var room := _body.body_radius + other.body_radius + STEER_GAP
		if ahead > room + STEER_AHEAD or absf(to.dot(right)) >= room:
			continue
		if Flat.of(other.velocity).length() > STEER_SLOW_SPEED:
			continue
		_blocker_to = to
		_blocker_room = room
		_blocker_ahead = ahead


## No headway on its side for its patience: the other side; both tried STEER_TRIES times - it squeezes through.
## True when it does (it goes along its route).
func _no_way(moved: float, speed: float, delta: float) -> bool:
	if moved >= speed * delta * STEER_HEADWAY:
		_blocked = 0.0
		return false
	_blocked += delta
	if _blocked < _patience:
		return false
	_blocked = 0.0
	_patience *= 2.0
	_side = -_side
	_flips += 1
	if _flips < STEER_TRIES:
		return false
	_begin_squeeze()
	_side = 0.0
	_flips = 0
	_patience = STEER_FLIP_SEC
	return true


## Its way past the one in the way: round it when too close to aim beside it, else at a point beside it.
func _round_blocker(along: Vector3, right: Vector3) -> Vector3:
	var distance := _blocker_to.length()
	if distance < _blocker_room and distance > 0.001:
		# Too close to aim beside it: round it, along its side and a little off it.
		var towards := _blocker_to / distance
		var way_round := Vector3(-towards.z, 0.0, towards.x)
		if way_round.dot(right) * _side < 0.0:
			way_round = -way_round
		return (way_round - towards * STEER_OFF).normalized()
	var beside := _blocker_to + right * (_side * _blocker_room)
	if beside.length_squared() < 0.0001:
		return along
	return beside.normalized()
