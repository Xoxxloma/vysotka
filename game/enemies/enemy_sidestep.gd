## An enemy passing round another one that stands in its way (the route grid knows walls only): the side it takes,
## its headway on it, its tries and the squeeze through (Enemy.STEER_TRIES). Enemy holds it (_sidestep).
extends RefCounted

var e: Enemy
## Which side a standing enemy is being passed on: -1 left, 1 right, 0 nobody is in the way.
var _side: float = 0.0
var _blocked: float = 0.0
var _patience: float = Enemy.STEER_FLIP_SEC
## Where the body was a tick ago: a body pressed into a wall keeps its velocity
## and goes nowhere, so headway is measured by place.
var _was_at: Vector3 = Vector3.INF
var _flips: int = 0
## The one in the way this tick (_find_blocker): where it is from the body, the room to pass it, how far ahead
## (INF: nobody).
var _blocker_to: Vector3 = Vector3.ZERO
var _blocker_room: float = 0.0
var _blocker_ahead: float = INF


func _init(host: Enemy) -> void:
	e = host


## `along` (flat, unit: where the route leads), turned aside while an enemy
## that stands still is in the way: the body heads for a point beside it and
## goes back to the route once it is past.
func steered(along: Vector3, speed: float, delta: float) -> Vector3:
	var here := Flat.of(e.global_position)
	var moved := here.distance_to(_was_at)
	_was_at = here
	if e.is_squeezing():
		if not _inside_somebody():
			e.end_squeeze()
		return along
	var right := Vector3(-along.z, 0.0, along.x)
	_find_blocker(along, right)
	if _blocker_ahead == INF:
		if _side != 0.0:
			# Off the route by a body or two: look at it again.
			_side = 0.0
			e.repath_now()
		_blocked = 0.0
		_patience = Enemy.STEER_FLIP_SEC
		_flips = 0
		return along
	if _side == 0.0:
		var aside := _blocker_to.dot(right)
		if absf(aside) > 0.05:
			_side = -signf(aside)
		else:
			# Head-on: a side that is the same every time for this enemy.
			_side = 1.0 if e.get_instance_id() % 2 == 0 else -1.0
	var turn := e.next_turn()
	if turn != Vector3.INF and turn.distance_to(here + _blocker_to) < _blocker_room:
		# The next turn of the route is where the other one stands: it cannot be
		# reached. The route is looked at again as often as near a goal, and
		# from the other side of that body it no longer has this turn.
		e.repath_soon()
	if _no_way(moved, speed, delta):
		return along
	return _round_blocker(along, right)


## The nearest enemy ahead that stands in the way (_blocker_to, _blocker_room, _blocker_ahead).
func _find_blocker(along: Vector3, right: Vector3) -> void:
	_blocker_to = Vector3.ZERO
	_blocker_room = 0.0
	_blocker_ahead = INF
	for node: Node in e.get_tree().get_nodes_in_group(Groups.ENEMIES):
		if node == e or node is not Enemy:
			continue
		var other: Enemy = node
		var to := other.global_position - e.global_position
		to.y = 0.0
		var ahead := to.dot(along)
		# Most of the floor is far away or behind: dropped before anything else is asked.
		if ahead <= 0.0 or ahead >= _blocker_ahead or ahead > Enemy.STEER_REACH:
			continue
		var room := e.body_radius + other.body_radius + Enemy.STEER_GAP
		if ahead > room + Enemy.STEER_AHEAD or absf(to.dot(right)) >= room:
			continue
		if not other.blocks_way():
			continue
		if Flat.of(other.velocity).length() > Enemy.STEER_SLOW_SPEED:
			continue
		_blocker_to = to
		_blocker_room = room
		_blocker_ahead = ahead


## A body that blocks still overlaps its own while it squeezes through.
func _inside_somebody() -> bool:
	for node: Node in e.get_tree().get_nodes_in_group(Groups.ENEMIES):
		if node == e or node is not Enemy:
			continue
		var other: Enemy = node
		var to := other.global_position - e.global_position
		to.y = 0.0
		if to.length() < e.body_radius + other.body_radius + Enemy.STEER_GAP and other.blocks_way():
			return true
	return false


## No headway on its side for its patience: the other side; both tried STEER_TRIES times - it squeezes through.
## True when it does (it goes along its route).
func _no_way(moved: float, speed: float, delta: float) -> bool:
	if moved >= speed * delta * Enemy.STEER_HEADWAY:
		_blocked = 0.0
		return false
	_blocked += delta
	if _blocked < _patience:
		return false
	_blocked = 0.0
	_patience *= 2.0
	_side = -_side
	_flips += 1
	if _flips < Enemy.STEER_TRIES:
		return false
	e.begin_squeeze()
	_side = 0.0
	_flips = 0
	_patience = Enemy.STEER_FLIP_SEC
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
		return (way_round - towards * Enemy.STEER_OFF).normalized()
	var beside := _blocker_to + right * (_side * _blocker_room)
	if beside.length_squared() < 0.0001:
		return along
	return beside.normalized()
