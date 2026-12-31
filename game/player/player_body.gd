## The hero's body among the others (§2.5, §3.6-7): what he passes through and when, what blocks a spot,
## the step out of a body a dash ended in. Player holds it; it sees him as a Hero (engineering §14, П1).
## No class_name.
extends RefCounted

## §8ял.4: the dash passes every prop but a wall or a column (SOLID_KINDS), never
## the rail of a pit or the roof's edge (layers, not obstacles: §2.13).
## The obstacle kinds that are walls and columns (RoomLayout.obstacle_kind).
const SOLID_KINDS: Array[StringName] = [&"pillar", &"wall", &"duct", &"duct_wall"]
## Rules §8г.9: a dash that ended inside an enemy or a prop puts him on the
## nearest free point ahead along it, this far at most, else on the nearest
## free point round him, this far at most; tried every STEP_OUT_STEP metres,
## round him at STEP_OUT_ANGLES directions.
const STEP_OUT_AHEAD := 3.0
const STEP_OUT_AROUND := 3.0
const STEP_OUT_STEP := 0.1
const STEP_OUT_ANGLES := 16
## None within STEP_OUT_AROUND (§8г.9: «в ближайшую вообще»; a dash through a deep
## place by a wall can end that far from free floor): on farther rings, every STEP_OUT_FAR_STEP metres to STEP_OUT_FAR, at STEP_OUT_FAR_ANGLES.
const STEP_OUT_FAR := 8.0
const STEP_OUT_FAR_STEP := 0.25
const STEP_OUT_FAR_ANGLES := 32
## The body of that check is thinner than his by this: touching a wall or an
## enemy is not being inside it.
const STEP_OUT_SLACK := 0.03
## A wall or the rail of a pit between him and a free point: not that one. The
## height the line runs at.
const STEP_OUT_RAY_Y := 0.5

var _body: Hero
## The obstacles' bodies his body passes now (its collision
## exceptions) and what they were taken for: [geometry's id, dashing]; empty while one is passed because he stands in it.
var _through: Array[CollisionObject3D] = []
var _through_for: Array = []
## His body, a little thinner, for the check of being inside something (body_blocked_at).
var _blocked_shape: CapsuleShape3D


func _init(body: Hero) -> void:
	_body = body


## What his body bumps into this step, of `body_mask` (his own, the roof's edge in it). Walking, the edge
## holds; a dash or a push carries over it (rules §2.13). A dash goes through every enemy, the boss and the
## phantoms too (rules §8г.9); walls and props stop it. Its own layer is off the enemies' masks meanwhile.
static func step_mask(body_mask: int, dashing: bool, pushed: bool) -> int:
	if dashing:
		return body_mask & ~(Layers.RAIL | Layers.ENEMY_BODY)
	if pushed:
		return body_mask & ~Layers.RAIL
	return body_mask


## §8ял.4: true when his body passes the `index`-th obstacle
## of `layout` - dashing, all but a wall or a column; running, none. Its body
## alone: the rail of a pit and the roof's edge are layers (step_mask), never
## passed this way.
static func passes(layout: RoomLayout, index: int, dashing: bool) -> bool:
	if layout == null or index < 0 or index >= layout.obstacles.size():
		return false
	return dashing and not SOLID_KINDS.has(layout.obstacle_kind(index))


## The bodies of the obstacles of `arena` his body passes now.
func passable(arena: Arena, dashing: bool) -> Array[CollisionObject3D]:
	var out: Array[CollisionObject3D] = []
	if arena == null or arena.layout == null:
		return out
	for index in arena.layout.obstacles.size():
		if not passes(arena.layout, index, dashing):
			continue
		var body := arena.get_node_or_null(NodePath("Geometry/Obstacle%d" % index)) as CollisionObject3D
		if body != null:
			out.append(body)
	return out


## His collision exceptions now (passes), `dashing` or not: taken afresh when he starts or ends a
## dash or the room is built anew. A thing he is inside of stays passed till he is out of it, whatever ended the dash (a
## flight cut it): solid round him, it would throw him out by its nearest side - by a wall, into the wall (§8г.9).
func sync_through(dashing: bool) -> void:
	var arena := _body.get_tree().get_first_node_in_group(Groups.ARENA) as Arena
	var geometry := arena.get_node_or_null(^"Geometry") if arena != null else null
	var key: Array = [geometry.get_instance_id() if geometry != null else 0, dashing]
	if key == _through_for:
		return
	var bodies := passable(arena, dashing)
	var left := _through.filter(func(body: Variant) -> bool: return is_instance_valid(body) and not bodies.has(body))
	var inside := _inside_of(left)
	bodies.append_array(inside)
	_through_for = key if inside.is_empty() else []
	for body in _through:
		if is_instance_valid(body) and not bodies.has(body):
			_body.remove_collision_exception_with(body)
	for body in bodies:
		if not _through.has(body):
			_body.add_collision_exception_with(body)
	_through = bodies


## Those of `bodies` his body is inside of where it stands.
func _inside_of(bodies: Array[CollisionObject3D]) -> Array[CollisionObject3D]:
	if bodies.is_empty():
		return bodies
	var query := _check_query(_body.global_position)
	query.collision_mask = Layers.WORLD
	var found := _body.get_world_3d().direct_space_state.intersect_shape(query)
	return bodies.filter(func(body: CollisionObject3D) -> bool:
		return found.any(func(hit: Dictionary) -> bool: return hit.get("collider") == body))


## The obstacles' bodies his body passes now (Player._launch_step, tests, the soak's watch).
func passing() -> Array[CollisionObject3D]:
	var out: Array[CollisionObject3D] = []
	for body in _through:
		if is_instance_valid(body):
			out.append(body)
	return out


## True when his body standing at `at` would be inside a wall, a prop or an
## enemy: touching one is not being inside it (STEP_OUT_SLACK).
func body_blocked_at(at: Vector3) -> bool:
	return blocking_body(at) != null


## What his body standing at `at` would be inside of (a wall, a prop, an
## enemy); null when nothing.
func blocking_body(at: Vector3) -> Node:
	if not _body.is_inside_tree():
		return null
	var found := _body.get_world_3d().direct_space_state.intersect_shape(_check_query(at), 1)
	return found[0].get("collider") as Node if not found.is_empty() else null


## His body at `at` against the walls, the props and the enemies.
func _check_query(at: Vector3) -> PhysicsShapeQueryParameters3D:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _check_shape()
	query.transform = Transform3D(Basis.IDENTITY, Flat.of(at) + _shape_offset())
	query.collision_mask = Layers.WORLD | Layers.ENEMY_BODY
	query.exclude = [_body.get_rid()]
	return query


## Rules §8г.9: the dash ended inside an enemy or a prop. He stands on the
## nearest free point ahead along `along`, with none there on the nearest free
## point round him; a free point is clear of bodies and of pits, and no wall or
## rail stands between. Over a pit he falls (D-040).
func step_out(along: Vector3) -> void:
	var arena := _body.get_tree().get_first_node_in_group(Groups.ARENA) as Arena
	if arena != null and arena.over_pit(_body.global_position):
		return
	if not body_blocked_at(_body.global_position):
		return
	var here := Flat.of(_body.global_position)
	var ahead := Flat.of(along).normalized()
	var found := Vector3.INF
	# The way out runs through what the dash passes (a machine
	# island's next lathe), never a wall, a column or a rail.
	var skip := _passed_rids(arena)
	var steps := int(STEP_OUT_AHEAD / STEP_OUT_STEP + 0.5)
	for i in range(1, steps + 1):
		if ahead.is_zero_approx():
			break
		var point := here + ahead * STEP_OUT_STEP * i
		if _free_spot(here, point, arena, skip):
			found = point
			break
	if not found.is_finite():
		found = nearest_free_round(here, arena, skip)
	if found.is_finite():
		_body.global_position = found
		_body.reset_physics_interpolation()


## The nearest free point round `here`, ring by ring - fine to STEP_OUT_AROUND, coarser
## past it to STEP_OUT_FAR; INF when there is none.
func nearest_free_round(here: Vector3, arena: Arena, skip: Array[RID] = []) -> Vector3:
	var rings := int(STEP_OUT_AROUND / STEP_OUT_STEP + 0.5)
	for ring in range(1, rings + 1):
		var found := _free_on_ring(here, STEP_OUT_STEP * ring, STEP_OUT_ANGLES, arena, skip)
		if found.is_finite():
			return found
	var far_rings := int((STEP_OUT_FAR - STEP_OUT_AROUND) / STEP_OUT_FAR_STEP + 0.5)
	for ring in range(1, far_rings + 1):
		var radius := STEP_OUT_AROUND + STEP_OUT_FAR_STEP * ring
		var found := _free_on_ring(here, radius, STEP_OUT_FAR_ANGLES, arena, skip)
		if found.is_finite():
			return found
	return Vector3.INF


## The first free point of `angles` round `here` at `radius`; INF when none.
func _free_on_ring(here: Vector3, radius: float, angles: int, arena: Arena, skip: Array[RID]) -> Vector3:
	for k in angles:
		var angle := TAU * k / angles
		var point := here + Vector3(cos(angle), 0.0, sin(angle)) * radius
		if _free_spot(here, point, arena, skip):
			return point
	return Vector3.INF


## The bodies of `arena` the dash passes (their RIDs), his own too -
## the step out's ray does not stop at them.
func _passed_rids(arena: Arena) -> Array[RID]:
	var out: Array[RID] = [_body.get_rid()]
	for body in passable(arena, true):
		out.append(body.get_rid())
	return out


func _free_spot(from: Vector3, point: Vector3, arena: Arena, skip: Array[RID] = []) -> bool:
	# From inside an outer wall the ray below does not meet it: the floor behind the house is no free point.
	if arena != null and (not arena.within_walls(point) or arena.over_pit(point, Hero.BODY_RADIUS)):
		return false
	if body_blocked_at(point):
		return false
	var lift := Vector3.UP * STEP_OUT_RAY_Y
	var ray := PhysicsRayQueryParameters3D.create(from + lift, point + lift, Layers.WORLD | Layers.RAIL, skip if not skip.is_empty() else ([_body.get_rid()] as Array[RID]))
	return _body.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## His body for the check of being inside something: STEP_OUT_SLACK thinner.
func _check_shape() -> CapsuleShape3D:
	if _blocked_shape == null:
		var own := _body_shape_node().shape as CapsuleShape3D if _body_shape_node() != null else null
		_blocked_shape = CapsuleShape3D.new()
		_blocked_shape.radius = (own.radius if own != null else Hero.BODY_RADIUS) - STEP_OUT_SLACK
		_blocked_shape.height = (own.height if own != null else 1.8) - 2.0 * STEP_OUT_SLACK
	return _blocked_shape


func _shape_offset() -> Vector3:
	var node := _body_shape_node()
	return node.position if node != null else Vector3(0.0, 0.98, 0.0)


func _body_shape_node() -> CollisionShape3D:
	return _body.get_node_or_null(^"CollisionShape3D") as CollisionShape3D
