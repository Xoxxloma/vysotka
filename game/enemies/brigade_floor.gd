## The Brigade's open floor (§8у.14): a place kept off the walls and out of the room's things with its worker's body
## round it - the line goes along a wall, the ring flattens on it. The Brigade's part `open_floor`.
extends RefCounted

## A place out of a thing slides toward the middle by this step (m).
const SLIDE_STEP := 0.1
## The ring's middle: the hero's spot kept this far off the walls (a worker's body and room).
const RING_SIDE := 0.85

var brigade: Brigade


func _init(owner_brigade: Brigade) -> void:
	brigade = owner_brigade


## The body's radius of worker `index` (and a little room).
func body_of(index: int) -> float:
	var worker: BrigadeWorker = brigade.workers[index] if index < brigade.workers.size() else null
	return (worker.body_radius if worker != null else Brigade.PLACE_BODY) + Brigade.PLACE_ROOM


## The widest of their bodies (and room).
func widest_body() -> float:
	var widest := Brigade.PLACE_BODY + Brigade.PLACE_ROOM
	for index in brigade.workers.size():
		widest = maxf(widest, body_of(index))
	return widest


## §8у.14: `place` kept on the open floor with a body of `body` round it.
## `slide` (the ring, the star): seen from `toward`, the formation's middle -
## the last open point on the way from the middle out to it (a wall or a thing
## stops it: the ring flattens on them, drawn in, never stretched, never behind
## a thing from its middle). `way_room` - how near the things that way out may
## pass, a `body` at its end all the same (never wider than the body). Else (the
## line): inside the room's walls (clamped: along a wall), out of its things by
## their nearest side.
func open(place: Vector3, toward: Vector3, body: float, slide: bool = false, way_room: float = INF) -> Vector3:
	var room := brigade.arena().grow(-body)
	if room.size.x <= 0.0 or room.size.y <= 0.0:
		return Brigade.flat(place)
	var blocks: Array[Rect2] = []
	var stops: Array[Rect2] = []
	if brigade.nav != null:
		var layout := brigade.nav.layout()
		for index in layout.obstacles.size():
			if not layout.is_broken(index):
				blocks.append(layout.obstacles[index].grow(body))
				stops.append(layout.obstacles[index].grow(minf(body, way_room)))
	if slide:
		var from := Vector2(toward.x, toward.z)
		var to := Vector2(place.x, place.z)
		var seen := from
		var steps := ceili(from.distance_to(to) / SLIDE_STEP)
		for step in range(1, steps + 1):
			var point := from.lerp(to, float(step) / float(steps))
			if not room.has_point(point) or _in_any(stops, point):
				break
			if way_room >= body or not _in_any(blocks, point):
				seen = point
		return Vector3(seen.x, 0.0, seen.y)
	var at := Vector2(clampf(place.x, room.position.x, room.end.x), clampf(place.z, room.position.y, room.end.y))
	for block in blocks:
		if block.has_point(at):
			at = _out_of(block, at, room)
	return Vector3(at.x, 0.0, at.y)


## The point of `block`'s sides nearest `at` that is still in `room`.
static func _out_of(block: Rect2, at: Vector2, room: Rect2) -> Vector2:
	var best := at
	var best_distance := INF
	for side: Vector2 in [
		Vector2(block.position.x, at.y), Vector2(block.end.x, at.y),
		Vector2(at.x, block.position.y), Vector2(at.x, block.end.y),
	]:
		if not room.grow(0.001).has_point(side):
			continue
		var distance := side.distance_to(at)
		if distance < best_distance:
			best_distance = distance
			best = side
	return best


## `point` on the open floor (a worker's body round it): itself, or the nearest
## open spot (a middle by the things: the ring's at the hero by the cabinets).
func open_point(point: Vector3) -> Vector3:
	if brigade.nav == null:
		return point
	var widest := Brigade.PLACE_BODY
	for index in brigade.workers.size():
		widest = maxf(widest, body_of(index))
	var body := brigade.nav.with_radius(widest)
	if body.is_walkable_line(point, point):
		return point
	var open_spot := body.nearest_open(Vector2(point.x, point.z))
	return Vector3(open_spot.x, 0.0, open_spot.y)


static func _in_any(blocks: Array[Rect2], at: Vector2) -> bool:
	for block in blocks:
		if block.has_point(at):
			return true
	return false


## The room's middle on the open floor.
func center() -> Vector3:
	var room := brigade.arena()
	var middle := room.get_center()
	if brigade.nav != null:
		middle = brigade.nav.nearest_open(middle)
	return Vector3(middle.x, 0.0, middle.y)


## `point` moved in from the walls by half of `reach` (not all of it: the hero
## by a wall stays near the ring's middle, the ring flattening on the wall).
func clamped(point: Vector3, reach: float) -> Vector3:
	var room := brigade.arena().grow(-reach * 0.5)
	if room.size.x <= 0.0 or room.size.y <= 0.0:
		return Brigade.flat(center())
	return Vector3(clampf(point.x, room.position.x, room.end.x), 0.0, clampf(point.z, room.position.y, room.end.y))


## The place `to` as one coming from `from` finds it: on the hero (within `near` of him) it is his near side, where a
## worker leans on him - sent on, he goes round behind him, his chain slack.
func short_of_hero(from: Vector3, to: Vector3, near: float) -> Vector3:
	var hero := brigade.hero_flat()
	var way := Brigade.flat(to - from)
	var along := Brigade.flat(hero - from).dot(way.normalized())
	var aside := Brigade.flat(hero - from).distance_to(way.normalized() * along)
	if to.distance_to(hero) >= near or aside >= near or along <= 0.0:
		return to
	return from + way.limit_length(maxf(along - sqrt(near * near - aside * aside), 0.0))


## The ring's middle: the hero's spot, RING_SIDE in from the walls (a worker's
## body beside him), out of the room's things (the nearest open spot).
func ring_middle() -> Vector3:
	var hero := brigade.hero_flat()
	var room := brigade.arena().grow(-RING_SIDE)
	if room.size.x > 0.0 and room.size.y > 0.0:
		hero = Vector3(clampf(hero.x, room.position.x, room.end.x), 0.0, clampf(hero.z, room.position.y, room.end.y))
	return open_point(hero)
