## An enemy's way to its target (task 46 T4 - out of enemy.gd): the route by the room's
## navigation and its repath, the search for a spot with a clear line to the target and
## the press for it. The steering round a body in the way stays the enemy's (_steered).
## Enemy holds it (_steering). No class_name: preload("res://enemies/enemy_steering.gd").
extends RefCounted

var e: Enemy
## Rules §8ял.1: seconds it has gone without the line its attack needs; true
## once that passed ai/no_sight_sec, till its next attack begins (end_press);
## the point it sees the hero from (INF: none) and when it looks again.
var _blind_for: float = 0.0
var _pressing: bool = false
var _sight_at: Vector3 = Vector3.INF
var _sight_in: float = 0.0


func _init(host: Enemy) -> void:
	e = host


func _set_route(route: PackedVector3Array, here: Vector3, goal: Vector3) -> void:
	e._path = route
	e._path_index = 0
	e._path_goal = goal
	e._repath_left = clampf(here.distance_to(goal) * Enemy.REPATH_SEC_PER_METRE, Enemy.REPATH_SEC, Enemy.REPATH_SEC_MAX)


## The goal moved to `goal`. True when no search is needed to follow it: there
## is a straight walk to it from the enemy itself (the route is now that walk),
## or from the last turn of the route in hand (only its end changes).
func _lead_route_to(here: Vector3, goal: Vector3) -> bool:
	var last := e._path.size() - 1
	if last < 0 or e._path_index > last:
		return false
	if e.nav.is_walkable_line(here, goal):
		e._path = PackedVector3Array([goal])
		e._path_index = 0
		e._path_goal = goal
		return true
	if e._path_index >= last or not e.nav.is_walkable_line(Enemy.flat(e._path[last - 1]), goal):
		return false
	e._path[last] = goal
	e._path_goal = goal
	return true


## Asks for a route search over `distance` metres in this physics tick (see
## SEARCH_METRES_PER_TICK). True: go ahead.
static func _take_search(distance: float) -> bool:
	var tick := Engine.get_physics_frames()
	if tick != Enemy._search_tick:
		Enemy._search_tick = tick
		Enemy._search_metres = 0.0
	elif Enemy._search_metres + distance > Enemy.SEARCH_METRES_PER_TICK:
		return false
	Enemy._search_metres += distance
	return true


## True when no `world` body is between this enemy and `point` at eye height.
func has_clear_line(point: Vector3) -> bool:
	return e._world_hit(e.global_position, point).is_empty()


## Rules §8ял.1 (the author after task 30: «я встал за станок, и оба просто
## стояли, ждали, пока я выйду; они должны быть агрессивнее»): an enemy whose
## attack needs a clear line to the hero (the shooter, the welder, the
## inspector) never waits behind a cover. Its clock: `counts` while its attack
## wants the line now (not its turn's wait behind a cover while another's
## attack goes on), `sees` it has one. Without one for ai/no_sight_sec it
## presses - to the nearest point it sees him from in its band (sight_spot),
## else round the cover at him - till its next attack begins (end_press).
## True while it presses.
func press_for_sight(sees: bool, counts: bool, delta: float) -> bool:
	if sees or not counts:
		_blind_for = 0.0
	else:
		_blind_for += delta
		if _blind_for >= AttackTokens.tune(&"ai/no_sight_sec"):
			_pressing = true
	return _pressing


## True while it presses for a line to the hero (§8ял.1).
func is_pressing() -> bool:
	return _pressing


## Its attack began (or was cut): it presses no more, its clock anew.
func end_press() -> void:
	_pressing = false
	_blind_for = 0.0
	_sight_at = Vector3.INF
	_sight_in = 0.0


## §8ял.1: the point it sees the hero from - `near` to `far` from him (rings of
## SIGHT_ANGLES round him, from its own bearing), open floor inside the room,
## `sees_from` (a point -> bool) true there; of those the one its route reaches
## first (the SIGHT_ROUTES nearest in a straight line measured by their routes).
## Kept while it still sees him from it, looked for again every SIGHT_EVERY.
## Vector3.INF when there is none: it goes round the cover at him.
func sight_spot(near: float, far: float, sees_from: Callable, delta: float) -> Vector3:
	_sight_in -= delta
	if _sight_in > 0.0 and (_sight_at == Vector3.INF or bool(sees_from.call(_sight_at))):
		return _sight_at
	_sight_in = Enemy.SIGHT_EVERY
	_sight_at = _find_sight(near, far, sees_from)
	return _sight_at


func _find_sight(near: float, far: float, sees_from: Callable) -> Vector3:
	if not e.has_live_target():
		return Vector3.INF
	var hero := Enemy.flat(e.target.global_position)
	var here := Enemy.flat(e.global_position)
	var bearing := here - hero
	bearing = bearing.normalized() if bearing.length_squared() > 0.0001 else Vector3.BACK
	var room := e.room_nav.bounds().grow(-Enemy.SIGHT_ROOM_MARGIN) if e.room_nav != null else Rect2()
	var found: Array = []
	for radius: float in [near, (near + far) * 0.5, far]:
		for step in Enemy.SIGHT_ANGLES:
			var spot := hero + bearing.rotated(Vector3.UP, TAU * float(step) / Enemy.SIGHT_ANGLES) * radius
			if room.has_area() and not room.has_point(Vector2(spot.x, spot.z)):
				continue
			if e.nav != null and not e.nav.is_walkable_line(spot, spot):
				continue
			if not bool(sees_from.call(spot)):
				continue
			found.append([here.distance_to(spot), spot])
	if found.is_empty():
		return Vector3.INF
	found.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	if e.nav == null:
		return found[0][1]
	var best := Vector3.INF
	var best_length := INF
	for index in mini(found.size(), Enemy.SIGHT_ROUTES):
		var spot: Vector3 = found[index][1]
		var route := e.nav.find_path(here, spot)
		if route.is_empty():
			continue
		var length := 0.0
		var at := here
		for point in route:
			length += at.distance_to(Enemy.flat(point))
			at = Enemy.flat(point)
		if length < best_length:
			best_length = length
			best = spot
	return best
