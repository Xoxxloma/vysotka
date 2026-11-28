## Data for one arena: everything is in metres on the XZ plane, centred on the origin.
## Vector2/Rect2 use x = world X and y = world Z.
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


func bounds() -> Rect2:
	return Rect2(-size * 0.5, size)


## True when a circle of `radius` at `point` is inside the room and clear of every obstacle.
func is_free(point: Vector2, radius: float) -> bool:
	if not bounds().grow(-radius).has_point(point):
		return false
	for obstacle in obstacles:
		if obstacle.grow(radius).has_point(point):
			return false
	return true
