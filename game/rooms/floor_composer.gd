## Builds a big floor out of room templates: four halls in a 2 x 2 grid, split by
## low walls with doorways. The result is an ordinary RoomLayout (one rectangle,
## the partitions are obstacles), so Arena, RoomNav and the camera need nothing new.
## Pure data: no nodes, no randomness of its own.
##
## Cell (0, 0) is the north-west hall; y grows to the south, towards the camera.
class_name FloorComposer
extends RefCounted

const GRID := Vector2i(2, 2)
## Every template fits in a cell; a smaller one leaves open floor around itself.
const CELL := Vector2(30.0, 20.0)
## Thickness of the walls between halls.
const WALL := 1.0
## Wide enough for the heavy with room to spare.
const DOOR_WIDTH := 5.0
## Above the height attacks are cast at, so walls and obstacles stop bullets.
const WALL_HEIGHT := 1.4
## Drawn lower than that: a wall across the view hides the floor behind it from
## the tilted camera, about 0.7 m of it at this height, and half of whoever stands there.
const WALL_VISUAL_HEIGHT := 1.0
## Doorways in the order of `doors`: north and south gaps of the north-south wall,
## west and east gaps of the west-east wall.
const DOOR_NORTH := 0
const DOOR_SOUTH := 1
const DOOR_WEST := 2
const DOOR_EAST := 3
const DOOR_COUNT := 4
## How far a doorway may sit from the middle of its hall edge.
const DOOR_SHIFT_NS := 6.0
const DOOR_SHIFT_WE := 9.0
const ID := &"big"
## Where a hall's loudspeaker may slide along its wall when the middle is taken.
const SPEAKER_SHIFTS: Array[float] = [0.0, 3.0, -3.0, 6.0, -6.0]
## Free floor a loudspeaker needs in front of itself: its own body and the snitch who calls from it.
const SPEAKER_CLEARANCE := 1.3
## The nearest enemy post to a loudspeaker.
const SPEAKER_POST_DISTANCE := 3.5


static func hall_count() -> int:
	return GRID.x * GRID.y


## Inner size of a composed floor.
static func floor_size() -> Vector2:
	return Vector2(GRID.x * CELL.x + (GRID.x - 1) * WALL, GRID.y * CELL.y + (GRID.y - 1) * WALL)


static func cell_of(hall_index: int) -> Vector2i:
	@warning_ignore("integer_division")
	return Vector2i(hall_index % GRID.x, hall_index / GRID.x)


static func cell_centre(cell: Vector2i) -> Vector2:
	var step := CELL + Vector2(WALL, WALL)
	return Vector2((cell.x - (GRID.x - 1) * 0.5) * step.x, (cell.y - (GRID.y - 1) * 0.5) * step.y)


static func cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(cell_centre(cell) - CELL * 0.5, CELL)


## `templates` and `mirrored` have one entry per hall, in cell order (north-west,
## north-east, south-west, south-east). `doors` holds the shift of each doorway
## from the middle of its hall edge. `closed_door` (DOOR_* or -1) walls one
## doorway up; the other three still connect every hall. The player starts in
## hall `start_hall`. Every hall gets a loudspeaker except `silent_hall` (-1: none
## is silent): the hall a snitch stands in, so he has to leave it to call.
static func compose(
	templates: Array[StringName], mirrored: Array[bool], doors: PackedFloat32Array,
	closed_door: int, start_hall: int, silent_hall: int = -1
) -> RoomLayout:
	var layout := RoomLayout.new()
	layout.id = ID
	layout.size = floor_size()
	layout.obstacle_height = WALL_HEIGHT
	layout.obstacle_visual_height = WALL_VISUAL_HEIGHT
	var obstacles: Array[Rect2] = []
	var all_spawns := PackedVector2Array()
	for index in hall_count():
		var room := RoomTemplates.make(templates[index], mirrored[index])
		var centre := cell_centre(cell_of(index))
		var hall := RoomHall.new()
		hall.template_id = room.id
		hall.rect = cell_rect(cell_of(index))
		for rect in room.obstacles:
			obstacles.append(Rect2(rect.position + centre, rect.size))
		for point in room.enemy_spawns:
			hall.enemy_spawns.append(point + centre)
			all_spawns.append(point + centre)
		if index == start_hall:
			layout.player_spawn = room.player_spawn + centre
		layout.halls.append(hall)
	obstacles.append_array(_partitions(doors, closed_door))
	layout.obstacles = obstacles
	layout.enemy_spawns = all_spawns
	for index in hall_count():
		if index != silent_hall:
			layout.speakers.append(_speaker_point(layout, cell_of(index)))
	return layout


## The loudspeaker of a hall, on the hall's outer wall: the north wall for the far
## halls, a side wall for the near ones (nothing hangs on the wall next to the camera).
static func _speaker_point(layout: RoomLayout, cell: Vector2i) -> Vector2:
	var half := layout.size * 0.5
	var centre := cell_centre(cell)
	var fallback := Vector2.ZERO
	for shift in SPEAKER_SHIFTS:
		var point: Vector2
		if cell.y == 0:
			point = Vector2(centre.x + shift, -half.y)
		else:
			point = Vector2(-half.x if cell.x == 0 else half.x, centre.y + shift)
		if shift == 0.0:
			fallback = point
		var front := point + layout.inward_normal(point) * SPEAKER_CLEARANCE
		if layout.is_free(front, SPEAKER_CLEARANCE - 0.05) and _clear_of_posts(layout, point):
			return point
	return fallback


## No enemy post right in front of the loudspeaker: a sleeper standing there would
## shield it from every shot.
static func _clear_of_posts(layout: RoomLayout, point: Vector2) -> bool:
	for post in layout.enemy_spawns:
		if post.distance_to(point) < SPEAKER_POST_DISTANCE:
			return false
	return true


## The two walls between the halls, cut into pieces by the doorways.
static func _partitions(doors: PackedFloat32Array, closed_door: int) -> Array[Rect2]:
	var half := floor_size() * 0.5
	var north_centre := cell_centre(Vector2i(0, 0)).y
	var south_centre := cell_centre(Vector2i(0, 1)).y
	var west_centre := cell_centre(Vector2i(0, 0)).x
	var east_centre := cell_centre(Vector2i(1, 0)).x
	var out: Array[Rect2] = []
	# North-south wall: runs along Z at x = 0.
	var gaps: Array[float] = []
	if closed_door != DOOR_NORTH:
		gaps.append(north_centre + _shift(doors, DOOR_NORTH, DOOR_SHIFT_NS))
	if closed_door != DOOR_SOUTH:
		gaps.append(south_centre + _shift(doors, DOOR_SOUTH, DOOR_SHIFT_NS))
	for span in _cut(-half.y, half.y, gaps):
		out.append(Rect2(-WALL * 0.5, span.x, WALL, span.y - span.x))
	# West-east wall: runs along X at z = 0.
	gaps.clear()
	if closed_door != DOOR_WEST:
		gaps.append(west_centre + _shift(doors, DOOR_WEST, DOOR_SHIFT_WE))
	if closed_door != DOOR_EAST:
		gaps.append(east_centre + _shift(doors, DOOR_EAST, DOOR_SHIFT_WE))
	for span in _cut(-half.x, half.x, gaps):
		out.append(Rect2(span.x, -WALL * 0.5, span.y - span.x, WALL))
	return out


static func _shift(doors: PackedFloat32Array, door: int, limit: float) -> float:
	if door >= doors.size():
		return 0.0
	return clampf(doors[door], -limit, limit)


## The segment from..to without a DOOR_WIDTH gap around each of `gaps` (sorted
## ascending, not overlapping). Vector2(start, end) per remaining piece.
static func _cut(from: float, to: float, gaps: Array[float]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var cursor := from
	for gap in gaps:
		var gap_start := gap - DOOR_WIDTH * 0.5
		if gap_start > cursor:
			out.append(Vector2(cursor, gap_start))
		cursor = gap + DOOR_WIDTH * 0.5
	if to > cursor:
		out.append(Vector2(cursor, to))
	return out
