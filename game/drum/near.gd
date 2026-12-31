## Whom a thing that goes over from one body to another takes (rules §8яяг): the nearest, and whether the way to him is
## open. No class_name: preload("res://drum/near.gd").
extends RefCounted


## The one of `among` nearest to `point`, no farther than `reach`; null - none.
static func nearest(among: Array[Actor], point: Vector3, reach: float) -> Actor:
	var out: Actor = null
	var best := reach
	for enemy in among:
		var distance := Flat.distance(enemy.global_position, point)
		if distance <= best and (out == null or distance < best):
			best = distance
			out = enemy
	return out


## The `most` of `among` nearest to `point`, the nearest first, each once, none farther than `reach`.
static func several(among: Array[Actor], point: Vector3, reach: float, most: int) -> Array[Actor]:
	var out: Array[Actor] = []
	var left := among.duplicate()
	while out.size() < most:
		var next := nearest(left, point, reach)
		if next == null:
			break
		left.erase(next)
		out.append(next)
	return out


## True when no wall and no thing of the room stands between `from` (on the floor) and `enemy`'s body.
static func open(from: Vector3, enemy: Actor) -> bool:
	var up := Vector3(0.0, Shot.LINE_HEIGHT, 0.0)
	# To the body's edge: one grown into a machine stands inside a thing of the room.
	var edge := Flat.of(enemy.global_position).move_toward(from, Shot.body_of(enemy))
	var query := PhysicsRayQueryParameters3D.create(from + up, edge + up, Layers.WORLD)
	return enemy.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
