## One straight leg of a rolling chair (§8ях.6): how far its round body goes along the floor before a thing of the room
## stops it, the face it meets there, whether that face throws it back - and the way out of a bounce. The Nomenklatura
## man's ram and the Kadrovik's ride (KadrRoute) roll by it.
## No class_name: preload("res://enemies/chair_leg.gd").
extends RefCounted

## What stops a chair.
const STOPS := Layers.WORLD | Layers.RAIL
## Its body's bottom off the floor (m).
const FLOOR_GAP := 0.05


class Leg:
	extends RefCounted

	var length: float
	## The face at its end, flat (ZERO: nothing met).
	var normal := Vector3.ZERO
	## The body met there.
	var body: CollisionObject3D


## The leg of a body `radius` wide from `from` along `direction`, `limit` at most; `past` - the bodies it does not see.
static func cast(space: PhysicsDirectSpaceState3D, from: Vector3, direction: Vector3, radius: float, limit: float, past: Array[RID] = []) -> Leg:
	var out := Leg.new()
	out.length = limit
	var shape := SphereShape3D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, Vector3(from.x, radius + FLOOR_GAP, from.z))
	query.motion = direction * limit
	query.collision_mask = STOPS
	query.exclude = past
	var share := space.cast_motion(query)
	if share.is_empty() or share[1] >= 1.0:
		return out
	out.length = maxf(limit * share[0], 0.0)
	query.transform.origin += direction * limit * share[1]
	query.motion = Vector3.ZERO
	var info := space.get_rest_info(query)
	out.normal = -direction
	if info.is_empty():
		return out
	var met: Vector3 = info["normal"]
	if Flat.of(met).length_squared() > 0.0001:
		out.normal = Flat.of(met).normalized()
	var id: int = info["collider_id"]
	out.body = instance_from_id(id) as CollisionObject3D
	return out


## True when the leg's end throws the chair back: a wall's or a long thing's flat face, `face` metres along the floor
## at least.
static func bounces(leg: Leg, face: float) -> bool:
	return leg.body != null and leg.body.collision_layer & Layers.WORLD != 0 and _face_length(leg.body, leg.normal) >= face


## The way out of a bounce: the angle out the angle in (flat).
static func reflect(direction: Vector3, normal: Vector3) -> Vector3:
	var n := Flat.of(normal).normalized()
	if n.length_squared() < 0.0001:
		return -direction
	return Flat.of(direction - 2.0 * direction.dot(n) * n).normalized()


## The flat face of `body` facing `normal`: how long it runs along the floor
## (its box's side across the normal); 0 for a body of no box.
static func _face_length(body: CollisionObject3D, normal: Vector3) -> float:
	for child in body.get_children():
		var shape_node := child as CollisionShape3D
		if shape_node == null or shape_node.shape is not BoxShape3D:
			continue
		var size := (shape_node.shape as BoxShape3D).size
		var basis := shape_node.global_transform.basis
		var across := normal.cross(Vector3.UP).normalized()
		# The box's flat sides in the world, and how far each runs across the normal.
		var x := basis.x * size.x
		var z := basis.z * size.z
		return absf(x.dot(across)) + absf(z.dot(across))
	return 0.0
