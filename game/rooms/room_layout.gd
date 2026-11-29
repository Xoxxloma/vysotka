## Data for one room: everything is in metres on the XZ plane, centred on the origin.
## Vector2/Rect2 use x = world X and y = world Z. The player comes in from the
## south (+Z); the far wall is the north one (-Z).
class_name RoomLayout
extends Resource

@export var id: StringName = &"room"
## Inner playable size: x = width (world X), y = depth (world Z).
@export var size: Vector2 = Vector2(24.0, 14.0)
## Solid blocks; `position` is the min corner.
@export var obstacles: Array[Rect2] = []
@export var obstacle_height: float = 2.2
@export var player_spawn: Vector2 = Vector2(0.0, 4.5)
@export var enemy_spawns: PackedVector2Array = PackedVector2Array()
## The open lift shaft. No area: the room has none. Nobody walks into it: for
## routes and spawn points it is an obstacle.
@export var shaft: Rect2 = Rect2()
## Places of the doors: points on the inner face of the far wall. A single door
## stands on the first one; two doors take the first two.
@export var doors: PackedVector2Array = PackedVector2Array()

## A point this close to an edge of the room counts as lying on that wall.
const EDGE_EPS := 0.01


func bounds() -> Rect2:
	return Rect2(-size * 0.5, size)


## Unit vector from the wall under `point` into the room; zero when `point` is
## not on the edge of the room.
func inward_normal(point: Vector2) -> Vector2:
	var half := size * 0.5
	if absf(absf(point.y) - half.y) <= EDGE_EPS and absf(point.x) <= half.x + EDGE_EPS:
		return Vector2(0.0, -signf(point.y))
	if absf(absf(point.x) - half.x) <= EDGE_EPS and absf(point.y) <= half.y + EDGE_EPS:
		return Vector2(-signf(point.x), 0.0)
	return Vector2.ZERO


func has_shaft() -> bool:
	return shaft.has_area()


## True when a circle of `radius` at `point` is inside the room and clear of
## every obstacle and of the shaft.
func is_free(point: Vector2, radius: float) -> bool:
	if not bounds().grow(-radius).has_point(point):
		return false
	for obstacle in obstacles:
		if obstacle.grow(radius).has_point(point):
			return false
	if has_shaft() and shaft.grow(radius).has_point(point):
		return false
	return true
