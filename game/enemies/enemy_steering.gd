## An enemy's search for a spot with a clear line to the hero and its press for it (rules §8ял.1). A part of the enemy
## (docs/engineering.md §14 П1): it sees its body as an Actor, the route grids and the hero's place come with the ask.
## No class_name: preload("res://enemies/enemy_steering.gd").
extends RefCounted

## §8ял.1 (sight_spot): the points round the hero tried on each ring, how
## often they are looked for again, how many of the nearest are measured by
## their routes, how far inside the room's walls they keep.
const SIGHT_ANGLES := 24
const SIGHT_EVERY := 0.5
const SIGHT_ROUTES := 4
const SIGHT_ROOM_MARGIN := 0.6

var _body: Actor
## §8ял.1: seconds it has gone without the line its attack needs; true
## once that passed ai/no_sight_sec, till its next attack begins (end_press);
## the point it sees the hero from (INF: none) and when it looks again.
var _blind_for: float = 0.0
var _pressing: bool = false
var _sight_at: Vector3 = Vector3.INF
var _sight_in: float = 0.0


func _init(body: Actor) -> void:
	_body = body


## §8ял.1: an enemy whose attack needs a clear line to the hero (shooter, welder, inspector) never waits behind
## cover. Its clock runs while its attack wants the line now (`counts`) and it has none (`sees`); after
## ai/no_sight_sec it presses - to the nearest point it sees him from (sight_spot), else round the cover at him -
## till its next attack begins (end_press). True while it presses.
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


## §8ял.1: the point it sees the hero (at `hero`; INF: no live one) from - `near` to `far` from him (rings of
## SIGHT_ANGLES round him, from its own bearing), open floor inside the room (`room_nav`'s bounds), `sees_from`
## (a point -> bool) true there; of those the one its route on `nav` reaches first (the SIGHT_ROUTES nearest in a
## straight line measured by their routes). Kept while it still sees him from it, looked for again every
## SIGHT_EVERY. Vector3.INF when there is none: it goes round the cover at him.
func sight_spot(near: float, far: float, sees_from: Callable, delta: float, hero: Vector3, nav: RoomNav, room_nav: RoomNav) -> Vector3:
	_sight_in -= delta
	if _sight_in > 0.0 and (_sight_at == Vector3.INF or bool(sees_from.call(_sight_at))):
		return _sight_at
	_sight_in = SIGHT_EVERY
	_sight_at = _find_sight(near, far, sees_from, hero, nav, room_nav)
	return _sight_at


func _find_sight(near: float, far: float, sees_from: Callable, hero_at: Vector3, nav: RoomNav, room_nav: RoomNav) -> Vector3:
	if hero_at == Vector3.INF:
		return Vector3.INF
	var hero := Flat.of(hero_at)
	var here := Flat.of(_body.global_position)
	var bearing := here - hero
	bearing = bearing.normalized() if bearing.length_squared() > 0.0001 else Vector3.BACK
	var room := room_nav.bounds().grow(-SIGHT_ROOM_MARGIN) if room_nav != null else Rect2()
	var found: Array = []
	for radius: float in [near, (near + far) * 0.5, far]:
		for step in SIGHT_ANGLES:
			var spot := hero + bearing.rotated(Vector3.UP, TAU * float(step) / SIGHT_ANGLES) * radius
			if room.has_area() and not room.has_point(Vector2(spot.x, spot.z)):
				continue
			if nav != null and not nav.is_walkable_line(spot, spot):
				continue
			if not bool(sees_from.call(spot)):
				continue
			found.append([here.distance_to(spot), spot])
	if found.is_empty():
		return Vector3.INF
	found.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	if nav == null:
		return found[0][1]
	var best := Vector3.INF
	var best_length := INF
	for index in mini(found.size(), SIGHT_ROUTES):
		var spot: Vector3 = found[index][1]
		var route := nav.find_path(here, spot)
		if route.is_empty():
			continue
		var length := 0.0
		var at := here
		for point in route:
			length += at.distance_to(Flat.of(point))
			at = Flat.of(point)
		if length < best_length:
			best_length = length
			best = spot
	return best
