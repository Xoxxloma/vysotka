## The hero's body among the others (rules §2.5, §3.6-7; task 46 T4 - out of player.gd):
## the bodies he passes through and while he may (a dash, a seat), what blocks a spot
## for his capsule, the step out of a body a dash ended in, the nearest free spot round
## him. Player holds it (_body_part). No class_name: preload("res://player/player_body.gd").
extends RefCounted

var p: Player
## Task 30.9: the obstacles' bodies his body passes now (its collision
## exceptions) and what they were taken for: [geometry's id, dashing, level].
var _through: Array[CollisionObject3D] = []
var _through_for: Array = []
## His body, a little thinner, for the check of being inside something (body_blocked_at).
var _blocked_shape: CapsuleShape3D


func _init(host: Player) -> void:
	p = host


## What his body bumps into this step. Walking, the edge holds; a dash or a
## push carries over it (rules §2.13). A dash goes through every enemy, the boss
## and the phantoms too (rules §8г.9); walls and props stop it. Its own layer is
## off the enemies' masks meanwhile (_start_dash).
func _step_mask() -> int:
	if p._dashing:
		return p._body_mask & ~(Layers.RAIL | Layers.ENEMY_BODY)
	if p._is_pushed():
		return p._body_mask & ~Layers.RAIL
	return p._body_mask


## Task 30.9 / 31.4 (§8ял.4): true when his body passes the `index`-th obstacle
## of `layout` - dashing, all but a wall or a column; running, none. Its body
## alone: the rail of a pit and the roof's edge are layers (_step_mask), never
## passed this way.
static func passes(layout: RoomLayout, index: int, dashing: bool) -> bool:
	if layout == null or index < 0 or index >= layout.obstacles.size():
		return false
	return dashing and not Player.SOLID_KINDS.has(layout.obstacle_kind(index))


## The bodies of the obstacles of `arena` his body passes now.
func _passable(arena: Arena, dashing: bool) -> Array[CollisionObject3D]:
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


## His collision exceptions now (passes): taken afresh when he starts or ends a
## dash or the room is built anew.
func _sync_through() -> void:
	var arena := p.get_tree().get_first_node_in_group(Player.ARENA_GROUP) as Arena
	var geometry := arena.get_node_or_null(^"Geometry") if arena != null else null
	var key: Array = [geometry.get_instance_id() if geometry != null else 0, p._dashing]
	if key == _through_for:
		return
	_through_for = key
	var bodies := _passable(arena, p._dashing)
	for body in _through:
		if is_instance_valid(body) and not bodies.has(body):
			p.remove_collision_exception_with(body)
	for body in bodies:
		if not _through.has(body):
			p.add_collision_exception_with(body)
	_through = bodies


## Task 30.9: the obstacles' bodies his body passes now (tests, the soak's watch).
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
	if not p.is_inside_tree():
		return null
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _check_shape()
	query.transform = Transform3D(Basis.IDENTITY, Player._flat(at) + _shape_offset())
	query.collision_mask = Layers.WORLD | Layers.ENEMY_BODY
	query.exclude = [p.get_rid()]
	var found := p.get_world_3d().direct_space_state.intersect_shape(query, 1)
	return found[0].get("collider") as Node if not found.is_empty() else null


## Rules §8г.9: the dash ended inside an enemy or a prop. He stands on the
## nearest free point ahead along `along`, with none there on the nearest free
## point round him; a free point is clear of bodies and of pits, and no wall or
## rail stands between. Over a pit he falls as before (D-040).
func _step_out(along: Vector3) -> void:
	var arena := p.get_tree().get_first_node_in_group(Player.ARENA_GROUP) as Arena
	if arena != null and arena.over_pit(p.global_position):
		return
	if not body_blocked_at(p.global_position):
		return
	var here := Player._flat(p.global_position)
	var ahead := Player._flat(along).normalized()
	var found := Vector3.INF
	# Task 31.4: the way out runs through what the dash passes (a machine
	# island's next lathe), never a wall, a column or a rail.
	var skip := _passed_rids(arena)
	var steps := int(Player.STEP_OUT_AHEAD / Player.STEP_OUT_STEP + 0.5)
	for i in range(1, steps + 1):
		if ahead.is_zero_approx():
			break
		var point := here + ahead * Player.STEP_OUT_STEP * i
		if _free_spot(here, point, arena, skip):
			found = point
			break
	if not found.is_finite():
		found = _nearest_free_round(here, arena, skip)
	if found.is_finite():
		p.global_position = found
		p.reset_physics_interpolation()


## The nearest free point round `here`, ring by ring - fine to STEP_OUT_AROUND, coarser
## past it to STEP_OUT_FAR (task 78.9); INF when there is none.
func _nearest_free_round(here: Vector3, arena: Arena, skip: Array[RID] = []) -> Vector3:
	var rings := int(Player.STEP_OUT_AROUND / Player.STEP_OUT_STEP + 0.5)
	for ring in range(1, rings + 1):
		var found := _free_on_ring(here, Player.STEP_OUT_STEP * ring, Player.STEP_OUT_ANGLES, arena, skip)
		if found.is_finite():
			return found
	var far_rings := int((Player.STEP_OUT_FAR - Player.STEP_OUT_AROUND) / Player.STEP_OUT_FAR_STEP + 0.5)
	for ring in range(1, far_rings + 1):
		var radius := Player.STEP_OUT_AROUND + Player.STEP_OUT_FAR_STEP * ring
		var found := _free_on_ring(here, radius, Player.STEP_OUT_FAR_ANGLES, arena, skip)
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


## Task 31.4: the bodies of `arena` the dash passes (their RIDs), his own too -
## the step out's ray does not stop at them.
func _passed_rids(arena: Arena) -> Array[RID]:
	var out: Array[RID] = [p.get_rid()]
	for body in _passable(arena, true):
		out.append(body.get_rid())
	return out


func _free_spot(from: Vector3, point: Vector3, arena: Arena, skip: Array[RID] = []) -> bool:
	if arena != null and arena.over_pit(point, Player.BODY_RADIUS):
		return false
	if body_blocked_at(point):
		return false
	var lift := Vector3.UP * Player.STEP_OUT_RAY_Y
	var ray := PhysicsRayQueryParameters3D.create(from + lift, point + lift, Layers.WORLD | Layers.RAIL, skip if not skip.is_empty() else ([p.get_rid()] as Array[RID]))
	return p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## His body for the check of being inside something: STEP_OUT_SLACK thinner.
func _check_shape() -> CapsuleShape3D:
	if _blocked_shape == null:
		var own := _body_shape_node().shape as CapsuleShape3D if _body_shape_node() != null else null
		_blocked_shape = CapsuleShape3D.new()
		_blocked_shape.radius = (own.radius if own != null else Player.BODY_RADIUS) - Player.STEP_OUT_SLACK
		_blocked_shape.height = (own.height if own != null else 1.8) - 2.0 * Player.STEP_OUT_SLACK
	return _blocked_shape


func _shape_offset() -> Vector3:
	var node := _body_shape_node()
	return node.position if node != null else Vector3(0.0, 0.98, 0.0)


func _body_shape_node() -> CollisionShape3D:
	return p.get_node_or_null(^"CollisionShape3D") as CollisionShape3D
