## The ways into a room from the world (rules §8, A4): ENTRIES_MIN–ENTRIES_MAX
## of them at the walls of every template — doors of communal flats or chute
## hatches in the side walls, a ventilation grate high in the far wall, the
## front door in the near one — laid by the room's own seed, the same in every
## run, clear of the doors out, the shaft, the obstacles, the surroundings and
## each other; one in each side wall and in the far wall first where they fit. place() writes them into the
## RoomLayout; build() makes EntryPoint nodes in an Arena.
class_name EntryPoints
extends RefCounted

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
## Rules §8яи (plan 26, the lead; QA's seed 5, room 1.11: a brute stood at the end of its way
## in with no way on, the next in by the same way pressed it into the wall - 50
## put-backs in 9 s): the way in's walk (from EntryPoint.DEPTH, Enemy.ENTRY_WALK
## on) is clear for the widest body of the waves as it is in the game - grown
## (§8ж.4: the brute 0.65 x brute/scale 1.2; QA: the scene's 0.65 was too
## narrow; an elite's wider still goes by the best there is, WaveDirector) - its
## floor looked at every WALK_STEP.
const WIDE_BODY := 0.78
const WALK_STEP := 0.25
## Its line on to here (m off the wall) clear too: the walk's end free is not
## enough - corridor_l's west way in met a pillar 3.5 m in, the next one in
## pressing the first into it (QA's seeds 5, 9; QA's audit's LINE_REACH).
const LINE_REACH := 4.0
## Plan 26, §8яи (the lead): a body this wide or wider comes only by a way in
## whose line is clear (WaveDirector); the narrower ones by any.
const WIDE_FROM := 0.55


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
		for i in range(spots.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var swap: Array = spots[i]
			spots[i] = spots[j]
			spots[j] = swap
	# One on each side wall and one in the far wall first; then any wall.
	var order: Array[String] = [str(Vector2(1.0, 0.0)), str(Vector2(-1.0, 0.0)), str(Vector2(0.0, 1.0))]
	var rest: Array = []
	for key in by_wall:
		rest.append_array(by_wall[key])
	for i in range(rest.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: Array = rest[i]
		rest[i] = rest[j]
		rest[j] = swap
	var taken: Array[Vector2] = []
	for key in order:
		for spot: Array in by_wall.get(key, []):
			if _take(layout, spot, taken, rng):
				break
	for spot: Array in rest:
		if taken.size() >= count:
			break
		_take(layout, spot, taken, rng)


## Builds the entries of `arena`'s layout under its geometry.
## One on a mass of the ducts stays under its cut (§8д.8, Q-30).
static func build(arena: Arena, geometry: Node3D) -> void:
	var layout := arena.layout
	# Task 31.9: tier 2's ways in are workshops' doors (its ducts' as they were);
	# the palace's clean ones too (tier4.md §1.0: no worn iron in it).
	var shop := RoomLook.enabled and (not ClassicHall.door_text(layout, 0).is_empty() or Palace.on(layout))
	for index in layout.entry_points.size():
		var at := layout.entry_points[index]
		var entry := EntryPoint.new().setup(layout.entry_kinds[index], at, layout.inward_normal(at), top_at(layout, at))
		entry.shop = shop
		geometry.add_child(entry)


## How high the wall under `at` goes: a mass's cut, INF a room's wall or another.
static func top_at(layout: RoomLayout, at: Vector2) -> float:
	for index in layout.obstacles.size():
		var kind := layout.obstacle_kind(index)
		if (kind == PlaceRooms.DUCT or kind == PlaceRooms.DUCT_WALL) and layout.obstacles[index].grow(RoomLayout.EDGE_EPS).has_point(at):
			return ObstacleLook.mass_height()
	return INF


## The entries of the room `node` is in, in the order of the layout.
static func of(node: Node) -> Array[EntryPoint]:
	var out: Array[EntryPoint] = []
	if node == null or not node.is_inside_tree():
		return out
	for found in node.get_tree().get_nodes_in_group(EntryPoint.GROUP):
		if found is EntryPoint and not found.is_queued_for_deletion():
			out.append(found as EntryPoint)
	return out


static func _take(layout: RoomLayout, spot: Array, taken: Array[Vector2], rng: RandomNumberGenerator) -> bool:
	var at: Vector2 = spot[0]
	var inward: Vector2 = spot[1]
	for other in taken:
		if other.distance_to(at) < BETWEEN:
			return false
	var kind := EntryPoint.KIND_DOOR
	if inward.y > 0.5:
		kind = EntryPoint.KIND_VENT
	elif inward.y < -0.5:
		kind = EntryPoint.KIND_FRONT
	elif rng.randf() < CHUTE_SHARE:
		kind = EntryPoint.KIND_CHUTE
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
	var front := at + inward * (EntryPoint.DEPTH + 0.3)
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
	if not layout.is_free(at + inward * EntryPoint.DEPTH, CLEAR_RADIUS):
		return false
	return walk_clear(layout, at, inward)


## Plan 26: the way in at `at` (its wall's point, `inward` into the room) -
## its walk clear for WIDE_BODY: from where such a body starts (its radius and
## Enemy.ENTRY_CLEAR off the wall, EntryPoint.DEPTH at least) past the walk's
## end to LINE_REACH.
static func walk_clear(layout: RoomLayout, at: Vector2, inward: Vector2, radius: float = WIDE_BODY) -> bool:
	return clear_reach(layout, at, inward, radius) >= line_end() - 0.001


## Plan 26, §8яи: how far (m off the wall) the way in at `at` is clear for a
## body of `radius` from where such a body starts, to line_end() at most; 0 when
## not even its start is.
static func clear_reach(layout: RoomLayout, at: Vector2, inward: Vector2, radius: float = WIDE_BODY) -> float:
	var end := line_end()
	var along := maxf(EntryPoint.DEPTH, radius + Enemy.ENTRY_CLEAR)
	var reach := 0.0
	while along <= end + 0.001:
		if not layout.is_free(at + inward * along, radius):
			return reach
		reach = along
		along += WALK_STEP
	return end if layout.is_free(at + inward * end, radius) else reach


## Plan 26, §8яи: where a way in's line ends for the check (m off the wall).
static func line_end() -> float:
	return maxf(EntryPoint.DEPTH + Enemy.ENTRY_WALK, LINE_REACH)


## Plan 26: where the walk of the way in at `at` ends.
static func walk_end(at: Vector2, inward: Vector2) -> Vector2:
	return at + inward * (EntryPoint.DEPTH + Enemy.ENTRY_WALK)
