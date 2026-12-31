## Grid pathfinding over a RoomLayout. Deterministic, no physics, no baking:
## enemies ask for a list of waypoints and walk them.
class_name RoomNav
extends RefCounted

const CELL := 0.5
const SAMPLE_STEP := 0.25

var agent_radius: float = 0.45

var _layout: RoomLayout
var _grid: AStarGrid2D
var _origin: Vector2
## Navs for other agent sizes, built on demand and shared by every enemy of that size.
var _by_radius: Dictionary[int, RoomNav] = {}


func _init(layout: RoomLayout, p_agent_radius: float = 0.45) -> void:
	_layout = layout
	agent_radius = p_agent_radius
	var bounds := layout.bounds()
	_origin = bounds.position
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(Vector2i.ZERO, Vector2i((bounds.size / CELL).ceil()))
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.offset = _origin + Vector2(CELL, CELL) * 0.5
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for y in _grid.region.size.y:
		for x in _grid.region.size.x:
			var cell := Vector2i(x, y)
			if not layout.is_free(cell_centre(cell), agent_radius):
				_grid.set_point_solid(cell, true)


## Inner rectangle of the room on XZ (x = world X, y = world Z), same as RoomLayout.bounds().
func bounds() -> Rect2:
	return _layout.bounds()


## Its grid of cells (solid where the agent does not fit): to read a route by cells over it (a room audit).
func grid() -> AStarGrid2D:
	return _grid


## The room's layout this nav is laid over.
func layout() -> RoomLayout:
	return _layout


## Pathfinding over the same room for a wider (or narrower) agent. Bigger enemies
## must use this, or their routes cut corners their body cannot pass.
## Returns this nav when the radius already matches; results are cached.
func with_radius(radius: float) -> RoomNav:
	if absf(radius - agent_radius) < 0.01:
		return self
	var bucket := roundi(radius * 100.0)
	if not _by_radius.has(bucket):
		_by_radius[bucket] = RoomNav.new(_layout, radius)
	return _by_radius[bucket]


## The cells over `rect` (an obstacle just broken, the layout's is_free says
## so) walkable again, for this nav and the ones of the other radii.
func open(rect: Rect2) -> void:
	var near := rect.grow(agent_radius + CELL)
	var first := to_cell(near.position)
	var last := to_cell(near.end)
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var cell := Vector2i(x, y)
			_grid.set_point_solid(cell, not _layout.is_free(cell_centre(cell), agent_radius))
	for other: RoomNav in _by_radius.values():
		other.open(rect)


## The walkable point nearest `point` (x = world X, y = world Z): the centre of
## the nearest open cell; `point` itself when there is none.
func nearest_open(point: Vector2) -> Vector2:
	var cell := nearest_open_cell(to_cell(point))
	return cell_centre(cell) if cell.x >= 0 else point


## True when an agent can walk the straight segment between two world points.
func is_walkable_line(from: Vector3, to: Vector3) -> bool:
	return _segment_free(_flat(from), _flat(to))


## Waypoints from `from` to `to` in world space (y = 0), without the start point.
## The goal is moved to the nearest walkable spot when it is blocked or outside.
## Empty when there is no route.
func find_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var start := _flat(from)
	var goal := _flat(to)
	var out := PackedVector3Array()
	if _layout.is_free(goal, agent_radius) and _segment_free(start, goal):
		out.append(Vector3(goal.x, 0.0, goal.y))
		return out

	var start_cell := nearest_open_cell(to_cell(start))
	var goal_cell := nearest_open_cell(to_cell(goal))
	if start_cell.x < 0 or goal_cell.x < 0:
		return out
	var raw := _grid.get_point_path(start_cell, goal_cell)
	if raw.is_empty():
		return out
	var points: Array[Vector2] = []
	points.assign(raw)
	if _layout.is_free(goal, agent_radius):
		points.append(goal)

	# String pulling: from the current anchor, skip to a far point that is directly reachable.
	var anchor := start
	var index := 0
	while index < points.size():
		var farthest := _far_reachable(anchor, points, index)
		anchor = points[farthest]
		out.append(Vector3(anchor.x, 0.0, anchor.y))
		index = farthest + 1
	return out


## True when a route leads from `from` to within `reach` of `to` whose every step `passes` lets through (Callable:
## two points of the room, y = 0 -> bool). A step it refuses is gone round while there is a way round: the caller may
## know of a body the layout has no word of.
func is_passable(from: Vector3, to: Vector3, reach: float, passes: Callable) -> bool:
	var refused: Array[Vector2i] = []
	var through := false
	while not through:
		# Asked anew each time: with the cell under one of the ends refused, the next nearest within reach serves.
		var start := nearest_open_cell(to_cell(_flat(from)))
		var goal := nearest_open_cell(to_cell(_flat(to)))
		if not _is_by(start, from, reach) or not _is_by(goal, to, reach):
			break
		var cells := _grid.get_id_path(start, goal)
		if cells.is_empty():
			break
		var stop := _first_refused(from, cells, passes)
		through = stop.x < 0
		if not through:
			refused.append(stop)
			_grid.set_point_solid(stop)
	for cell in refused:
		_grid.set_point_solid(cell, false)
	return through


## The first of `cells`, walked from `from`, that `passes` does not let into; (-1, -1) when it lets into all.
func _first_refused(from: Vector3, cells: Array[Vector2i], passes: Callable) -> Vector2i:
	var here := Vector3(from.x, 0.0, from.z)
	for cell in cells:
		var centre := cell_centre(cell)
		var next := Vector3(centre.x, 0.0, centre.y)
		if not passes.call(here, next):
			return cell
		here = next
	return Vector2i(-1, -1)


func _is_by(cell: Vector2i, point: Vector3, reach: float) -> bool:
	return cell.x >= 0 and cell_centre(cell).distance_to(_flat(point)) <= reach


## A point of the route at or after `from` that `anchor` reaches in a straight
## line, as far along as a doubling search finds. Not always the farthest one
## (a point behind a corner may come into view again later), but every leg stays
## walkable, and a route of a few hundred points across a level costs a dozen
## line checks per waypoint, not hundreds.
func _far_reachable(anchor: Vector2, points: Array[Vector2], from: int) -> int:
	var reachable := from
	var blocked := points.size()
	var step := 1
	while reachable + step < points.size():
		if _segment_free(anchor, points[reachable + step]):
			reachable += step
			step *= 2
		else:
			blocked = reachable + step
			break
	while blocked - reachable > 1:
		@warning_ignore("integer_division")
		var middle := (reachable + blocked) / 2
		if _segment_free(anchor, points[middle]):
			reachable = middle
		else:
			blocked = middle
	return reachable


func _segment_free(a: Vector2, b: Vector2) -> bool:
	return _layout.is_free_line(a, b, agent_radius, SAMPLE_STEP)


## The cell under `point` (x = world X, y = world Z), clamped to the grid.
func to_cell(point: Vector2) -> Vector2i:
	var cell := Vector2i(((point - _origin) / CELL).floor())
	return cell.clamp(Vector2i.ZERO, _grid.region.size - Vector2i.ONE)


## The centre of `cell` (x = world X, y = world Z).
func cell_centre(cell: Vector2i) -> Vector2:
	return _origin + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


## Closest non-solid cell by rings around `cell`; (-1, -1) when the grid is full.
func nearest_open_cell(cell: Vector2i) -> Vector2i:
	if not _grid.is_point_solid(cell):
		return cell
	var max_ring := maxi(_grid.region.size.x, _grid.region.size.y)
	for ring in range(1, max_ring + 1):
		var best := Vector2i(-1, -1)
		var best_distance := INF
		for y in range(cell.y - ring, cell.y + ring + 1):
			for x in range(cell.x - ring, cell.x + ring + 1):
				if maxi(absi(x - cell.x), absi(y - cell.y)) != ring:
					continue
				var candidate := Vector2i(x, y)
				if not _grid.is_in_boundsv(candidate) or _grid.is_point_solid(candidate):
					continue
				var distance := Vector2(candidate - cell).length_squared()
				if distance < best_distance:
					best_distance = distance
					best = candidate
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)


static func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)
