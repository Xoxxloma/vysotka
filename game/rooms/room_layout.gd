## Data for one arena: everything is in metres on the XZ plane, centred on the origin.
## Vector2/Rect2 use x = world X and y = world Z.
class_name RoomLayout
extends Resource

## How far into the room a loudspeaker reaches from its wall.
const SPEAKER_DEPTH := 0.8
## A point this close to an edge of the room counts as lying on that wall.
const EDGE_EPS := 0.01

@export var id: StringName = &"room"
## Inner playable size: x = width (world X), y = depth (world Z).
@export var size: Vector2 = Vector2(24.0, 14.0)
## Solid blocks; `position` is the min corner.
@export var obstacles: Array[Rect2] = []
@export var obstacle_height: float = 2.2
## Height the obstacles are drawn at. Negative: as tall as they are. A big floor
## draws its walls lower than they stop a bullet, so they hide less of the floor.
@export var obstacle_visual_height: float = -1.0
@export var player_spawn: Vector2 = Vector2(0.0, 4.5)
@export var enemy_spawns: PackedVector2Array = PackedVector2Array()
## Loudspeakers of the hunt: points on the inner edge of the room (on a wall face).
@export var speakers: PackedVector2Array = PackedVector2Array()
## Halls of a big floor (see FloorComposer). Empty: the room is one arena.
@export var halls: Array[RoomHall] = []


func bounds() -> Rect2:
	return Rect2(-size * 0.5, size)


## Unit vector pointing from the wall under `point` into the room, or zero when
## `point` is not on the edge of the room. A corner belongs to the side wall.
func inward_normal(point: Vector2) -> Vector2:
	var half := size * 0.5
	if absf(absf(point.x) - half.x) <= EDGE_EPS and absf(point.y) <= half.y + EDGE_EPS:
		return Vector2(-signf(point.x), 0.0)
	if absf(absf(point.y) - half.y) <= EDGE_EPS and absf(point.x) <= half.x + EDGE_EPS:
		return Vector2(0.0, -signf(point.y))
	return Vector2.ZERO


## True when a circle of `radius` at `point` is inside the room and clear of every obstacle.
func is_free(point: Vector2, radius: float) -> bool:
	if not bounds().grow(-radius).has_point(point):
		return false
	for obstacle in obstacles:
		if obstacle.grow(radius).has_point(point):
			return false
	return true
