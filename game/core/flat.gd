## The floor's plane (XZ): the game moves on it, so a direction or a distance between
## bodies is read flat - its height dropped. In the core: rooms, enemies, the drum and
## the director all measure so (docs/engineering.md §1.1).
class_name Flat
extends RefCounted


## `point` on the floor: its y nought.
static func of(point: Vector3) -> Vector3:
	return Vector3(point.x, 0.0, point.z)


## The distance of `a` and `b` across the floor, their heights not counted.
static func distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
