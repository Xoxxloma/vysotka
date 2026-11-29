## Data for one arena: everything is in metres on the XZ plane, centred on the origin.
## Vector2/Rect2 use x = world X and y = world Z.
class_name RoomLayout
extends Resource

## How far into the room a loudspeaker reaches from its wall.
const SPEAKER_DEPTH := 0.8
## A point this close to an edge of the room counts as lying on that wall.
const EDGE_EPS := 0.01
## Kinds of obstacle (`obstacle_kinds`): a wall of the floor plan or a thing standing in a room.
const KIND_WALL := 0
const KIND_PROP := 1
## Side of a bucket of the obstacle index.
const INDEX_CELL := 4.0

@export var id: StringName = &"room"
## Inner playable size: x = width (world X), y = depth (world Z).
@export var size: Vector2 = Vector2(24.0, 14.0)
## Solid blocks; `position` is the min corner.
@export var obstacles: Array[Rect2] = []
## KIND_* of every obstacle, same order. Shorter than `obstacles`: the rest are props.
@export var obstacle_kinds: PackedByteArray = PackedByteArray()
@export var obstacle_height: float = 2.2
## Height the obstacles are drawn at. Negative: as tall as they are. A big floor
## draws its walls lower than they stop a bullet, so they hide less of the floor.
@export var obstacle_visual_height: float = -1.0
@export var player_spawn: Vector2 = Vector2(0.0, 4.5)
@export var enemy_spawns: PackedVector2Array = PackedVector2Array()
## Loudspeakers of the hunt: points on a wall face.
@export var speakers: PackedVector2Array = PackedVector2Array()
## Unit vector from the wall into the room for every loudspeaker, same order.
## Empty: the loudspeakers hang on the outer walls (see inward_normal).
@export var speaker_normals: PackedVector2Array = PackedVector2Array()
## Halls of a big floor (see FloorComposer). Empty: the room is one arena.
@export var halls: Array[RoomHall] = []
## Ways off the floor (a level). Empty: the floor ends when it is cleared.
@export var exits: Array[ExitSpot] = []
## Where the player lands after a fall through the floor above, and the hall
## that is awake to meet him. `hot_hall` -1: this floor has no such place.
@export var hot_spawn: Vector2 = Vector2.ZERO
@export var hot_hall: int = -1

## Obstacle indices by bucket, built by build_index(). Empty: is_free() checks every obstacle.
var _index: Dictionary[Vector2i, PackedInt32Array] = {}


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


## Which way loudspeaker `index` looks: its own normal, or the outer wall it hangs on.
func speaker_normal(index: int) -> Vector2:
	if index < speaker_normals.size():
		return speaker_normals[index]
	return inward_normal(speakers[index])


func obstacle_kind(index: int) -> int:
	return obstacle_kinds[index] if index < obstacle_kinds.size() else KIND_PROP


## True when a circle of `radius` at `point` is inside the room and clear of every obstacle.
func is_free(point: Vector2, radius: float) -> bool:
	if not bounds().grow(-radius).has_point(point):
		return false
	if _index.is_empty():
		for obstacle in obstacles:
			if obstacle.grow(radius).has_point(point):
				return false
		return true
	var from := _bucket(point - Vector2(radius, radius))
	var to := _bucket(point + Vector2(radius, radius))
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var bucket: PackedInt32Array = _index.get(Vector2i(x, y), PackedInt32Array())
			for obstacle_index in bucket:
				if obstacles[obstacle_index].grow(radius).has_point(point):
					return false
	return true


## Sorts the obstacles into buckets so is_free() looks only at the ones nearby.
## For layouts with many obstacles (a level has a few hundred). Call again after
## changing `obstacles`.
func build_index() -> void:
	_index.clear()
	for obstacle_index in obstacles.size():
		var rect := obstacles[obstacle_index]
		var from := _bucket(rect.position)
		var to := _bucket(rect.end)
		for y in range(from.y, to.y + 1):
			for x in range(from.x, to.x + 1):
				var key := Vector2i(x, y)
				var bucket: PackedInt32Array = _index.get(key, PackedInt32Array())
				bucket.append(obstacle_index)
				_index[key] = bucket


static func _bucket(point: Vector2) -> Vector2i:
	return Vector2i((point / INDEX_CELL).floor())
