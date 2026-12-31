## The ways into a room from the world (§8, A4): ENTRIES_MIN–ENTRIES_MAX per template, laid by the room's own
## seed clear of the doors out, the shaft, the obstacles and each other. place() writes them into the
## RoomLayout; build() makes EntryPoint nodes in an Arena.
class_name EntryPoints
extends RefCounted

const SHUFFLE := preload("res://core/shuffle.gd")
const ENTRIES_MIN := 4
const ENTRIES_MAX := 6
const STEP := 0.5
const CORNER := 1.5
const FROM_DOOR := 3.0
const FROM_SHAFT := 1.5
const FROM_OBSTACLE := 0.8
const FROM_ENV := 2.5
const BETWEEN := 4.0
## A side wall's entry is a chute instead of a door this often.
const CHUTE_SHARE := 0.3
## The floor in front of an entry must be free for a body this wide.
const CLEAR_RADIUS := 0.5
## §8яи: the way in's walk (from EntryPoints.DEPTH, EntryPoints.WALK on) is clear for the widest body of the
## waves as grown in the game (§8ж.4: the brute's radius × brute/scale), its floor looked at every WALK_STEP:
## a brute stuck at the end of a blocked way had the next one pressing it into the wall.
const WIDE_BODY := 0.78
const WALK_STEP := 0.25
## Its line on to here (m off the wall) is clear too: the walk's end free is not enough - a pillar a few
## metres in let the next body press the first one into it.
const LINE_REACH := 4.0
## §8яи: a body this wide or wider comes only by a way in whose line is clear (WaveDirector); the narrower
## ones by any.
const WIDE_FROM := 0.55
## The enemy appears this far in front of the wall.
const DEPTH := 0.7
## Coming in by it (Enemy.enter_from): how far an enemy walks in, how high a vent is that it drops from, the
## spread round the way it keeps (across the way, not into the wall), and how far a wider body clears the
## wall at least - the rooms lay their ways by them too.
const WALK := 1.2
const VENT_HEIGHT := 2.0
const SPREAD_MAX := 1.5
const CLEAR := 0.05
## Each wall's one across the room (a way in's "wall").
const OPPOSITE_WALLS: Dictionary[StringName, StringName] = {
	&"north": &"south", &"south": &"north", &"east": &"west", &"west": &"east",
}


## Lays the entries into `layout` (entry_points, entry_kinds) by its seed.
static func place(layout: RoomLayout) -> void:
	layout.entry_points = PackedVector2Array()
	layout.entry_kinds = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["entries", String(layout.id), layout.size, layout.shaft])
	var count := rng.randi_range(ENTRIES_MIN, ENTRIES_MAX)
	var by_wall: Dictionary = {}
	for spot: Array in _candidates(layout):
		var wall: Vector2 = spot[1]
		var key := str(wall)
		if not by_wall.has(key):
			by_wall[key] = []
		(by_wall[key] as Array).append(spot)
	for key in by_wall:
		var spots: Array = by_wall[key]
		SHUFFLE.in_place(spots, rng)
	# One on each side wall and one in the far wall first; then any wall.
	var order: Array[String] = [str(Vector2(1.0, 0.0)), str(Vector2(-1.0, 0.0)), str(Vector2(0.0, 1.0))]
	var rest: Array = []
	for key in by_wall:
		rest.append_array(by_wall[key])
	SHUFFLE.in_place(rest, rng)
	var taken: Array[Vector2] = []
	for key in order:
		for spot: Array in by_wall.get(key, []):
			if _take(layout, spot, taken, rng):
				break
	for spot: Array in rest:
		if taken.size() >= count:
			break
		_take(layout, spot, taken, rng)


## A tier with no refuse chute in its walls (TierDress.takes_chutes): each chute of `layout` is a door in its place,
## as many ways in as before.
static func chutes_to_doors(layout: RoomLayout) -> void:
	for index in layout.entry_kinds.size():
		if layout.entry_kinds[index] == RoomLayout.ENTRY_CHUTE:
			layout.entry_kinds[index] = RoomLayout.ENTRY_DOOR


## How high the wall under `at` goes: a mass's cut, INF a room's wall or another.
static func top_at(layout: RoomLayout, at: Vector2) -> float:
	for index in layout.obstacles.size():
		var kind := layout.obstacle_kind(index)
		if (kind == PlaceKit.DUCT or kind == PlaceKit.DUCT_WALL) and layout.obstacles[index].grow(RoomLayout.EDGE_EPS).has_point(at):
			return PlaceKit.mass_height()
	return INF


static func _take(layout: RoomLayout, spot: Array, taken: Array[Vector2], rng: RandomNumberGenerator) -> bool:
	var at: Vector2 = spot[0]
	var inward: Vector2 = spot[1]
	for other in taken:
		if other.distance_to(at) < BETWEEN:
			return false
	var kind := RoomLayout.ENTRY_DOOR
	if inward.y > 0.5:
		kind = RoomLayout.ENTRY_VENT
	elif inward.y < -0.5:
		kind = RoomLayout.ENTRY_FRONT
	elif rng.randf() < CHUTE_SHARE:
		kind = RoomLayout.ENTRY_CHUTE
	layout.entry_points.append(at)
	layout.entry_kinds.append(kind)
	taken.append(at)
	return true


## Every place along the four walls, with the way into the room, that keeps
## clear of the doors out, the shaft, the obstacles and the surroundings, the
## floor in front of it free.
static func _candidates(layout: RoomLayout) -> Array:
	var half := layout.size * 0.5
	var out: Array = []
	var walls := [
		[Vector2(-half.x, -half.y + CORNER), Vector2(-half.x, half.y - CORNER), Vector2(1.0, 0.0)],
		[Vector2(half.x, -half.y + CORNER), Vector2(half.x, half.y - CORNER), Vector2(-1.0, 0.0)],
		[Vector2(-half.x + CORNER, -half.y), Vector2(half.x - CORNER, -half.y), Vector2(0.0, 1.0)],
		[Vector2(-half.x + CORNER, half.y), Vector2(half.x - CORNER, half.y), Vector2(0.0, -1.0)],
	]
	for wall: Array in walls:
		var a: Vector2 = wall[0]
		var b: Vector2 = wall[1]
		var inward: Vector2 = wall[2]
		var steps := floori(a.distance_to(b) / STEP)
		for i in steps + 1:
			var at := a.lerp(b, float(i) / maxf(steps, 1))
			if _clear(layout, at, inward):
				out.append([at, inward])
	return out


static func _clear(layout: RoomLayout, at: Vector2, inward: Vector2) -> bool:
	for door in layout.doors:
		if door.distance_to(at) < FROM_DOOR:
			return false
	var front := at + inward * (EntryPoints.DEPTH + 0.3)
	if layout.has_shaft() and layout.shaft.grow(FROM_SHAFT).has_point(front):
		return false
	for obstacle in layout.obstacles:
		if obstacle.grow(FROM_OBSTACLE).has_point(front):
			return false
	for env in layout.panels + layout.pipes + layout.barrels:
		if env.distance_to(at) < FROM_ENV:
			return false
	for hatch in layout.hatches:
		if hatch.grow(FROM_ENV).has_point(at):
			return false
	if not layout.is_free(at + inward * EntryPoints.DEPTH, CLEAR_RADIUS):
		return false
	return walk_clear(layout, at, inward)


## The way in at `at` (its wall's point, `inward` into the room) - its walk clear for WIDE_BODY: from where
## such a body starts (its radius and EntryPoints.CLEAR off the wall, EntryPoints.DEPTH at least) past the
## walk's end to LINE_REACH.
static func walk_clear(layout: RoomLayout, at: Vector2, inward: Vector2, radius: float = WIDE_BODY) -> bool:
	return clear_reach(layout, at, inward, radius) >= line_end() - 0.001


## §8яи: how far (m off the wall) the way in at `at` is clear for a body of `radius` from where such a body
## starts, to line_end() at most; 0 when not even its start is.
static func clear_reach(layout: RoomLayout, at: Vector2, inward: Vector2, radius: float = WIDE_BODY) -> float:
	var end := line_end()
	var along := maxf(EntryPoints.DEPTH, radius + EntryPoints.CLEAR)
	var reach := 0.0
	while along <= end + 0.001:
		if not layout.is_free(at + inward * along, radius):
			return reach
		reach = along
		along += WALK_STEP
	return end if layout.is_free(at + inward * end, radius) else reach


## §8яи: where a way in's line ends for the check (m off the wall).
static func line_end() -> float:
	return maxf(EntryPoints.DEPTH + EntryPoints.WALK, LINE_REACH)


## Where the walk of the way in at `at` ends.
static func walk_end(at: Vector2, inward: Vector2) -> Vector2:
	return at + inward * (EntryPoints.DEPTH + EntryPoints.WALK)


## Two ways in on opposite walls, as far apart as there are; with no such pair,
## the two farthest apart (the one twice when alone).
static func opposite_pair(ways: Array[Dictionary]) -> Array[Dictionary]:
	var best: Array[Dictionary] = [ways[0], ways[0]]
	var best_distance := -1.0
	var any_opposite := false
	for a in ways.size():
		for b in range(a + 1, ways.size()):
			var opposite: bool = OPPOSITE_WALLS.get(ways[a].get("wall", &""), &"-") == ways[b].get("wall", &"")
			if any_opposite and not opposite:
				continue
			var from: Vector3 = ways[a]["at"]
			var to: Vector3 = ways[b]["at"]
			var distance := from.distance_squared_to(to)
			if (opposite and not any_opposite) or distance > best_distance:
				any_opposite = any_opposite or opposite
				best_distance = distance
				best = [ways[a], ways[b]]
	return best


## The two of `points` farthest from each other (the one point twice when alone).
static func farthest_pair(points: Array[Vector3]) -> Array[Vector3]:
	var best: Array[Vector3] = [points[0], points[0]]
	var best_distance := -1.0
	for a in points.size():
		for b in range(a + 1, points.size()):
			var distance := points[a].distance_squared_to(points[b])
			if distance > best_distance:
				best_distance = distance
				best = [points[a], points[b]]
	return best
