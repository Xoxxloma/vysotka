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
	for index in layout.entry_points.size():
		var at := layout.entry_points[index]
		geometry.add_child(EntryPoint.new().setup(layout.entry_kinds[index], at, layout.inward_normal(at), top_at(layout, at)))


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
	return layout.is_free(at + inward * EntryPoint.DEPTH, CLEAR_RADIUS)
