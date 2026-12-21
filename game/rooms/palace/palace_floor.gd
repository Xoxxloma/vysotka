## Task 105.3: what tier 4's hazards that change the floor share (the fallen
## chandelier, the batten lying, a trap open): its place in the room's layout
## and nav on the fly (RoomLayout.blocks / hatches, RoomNav.open - as the boss's
## debris and «Капремонт» do), the bodies set out of what comes down, the thrown
## held till the blow (the press's rule, §8с.12), the hurtboxes under a blow.
## No class_name: preload("res://rooms/palace/palace_floor.gd").
extends RefCounted

## Set out this far past the edge of what came down.
const SET_OUT := 0.08
const MAX_VICTIMS := 32


static func arena_of(node: Node) -> Arena:
	if node == null or not node.is_inside_tree():
		return null
	return node.get_tree().get_first_node_in_group(Enemy.ARENA_GROUP) as Arena


## `world` in the room's XZ (x = X, y = Z).
static func local(arena: Arena, world: Vector3) -> Vector2:
	var at := arena.to_local(world) if arena != null else world
	return Vector2(at.x, at.z)


## `rect` (the room's XZ) in everybody's way now: a block of the layout, its nav anew.
static func block(arena: Arena, rect: Rect2) -> void:
	if arena == null or arena.layout == null:
		return
	arena.layout.blocks.append(rect)
	refresh(arena, rect)


## `rect` out of the way again - out of `layout` (the one it was blocked in;
## null: the arena's), the nav anew while the arena still holds that layout.
static func unblock(arena: Arena, rect: Rect2, layout: RoomLayout = null) -> void:
	if layout == null and arena != null:
		layout = arena.layout
	if layout == null:
		return
	var at := layout.blocks.find(rect)
	if at >= 0:
		layout.blocks.remove_at(at)
	if is_instance_valid(arena) and arena.layout == layout:
		refresh(arena, rect)


## The nav over `rect` read anew from the layout, and every enemy's route looked
## for again now (Enemy's own repath waits up to 2 s: a route through a wall
## that just came down would hold it at the wall till then).
static func refresh(arena: Arena, rect: Rect2) -> void:
	if arena.nav != null:
		arena.nav.open(rect)
	if not arena.is_inside_tree():
		return
	for node in arena.get_tree().get_nodes_in_group(Enemy.GROUP):
		if node is Enemy and is_instance_valid(node):
			node.set(&"_repath_left", 0.0)


## Every body (the hero, the enemies, the dead ones still lying) that overlaps
## the circle at `centre` (world), `radius`, set out to its nearest edge (the
## free floor nearest that when the edge is in a wall or a thing).
static func set_out_of_circle(node: Node, centre: Vector3, radius: float) -> void:
	var arena := arena_of(node)
	for body in _bodies(node):
		var away := Enemy.flat(body.global_position - centre)
		var room := radius + _radius_of(body) + SET_OUT
		if away.length() >= room - SET_OUT:
			continue
		var way := away.normalized() if away.length_squared() > 0.0001 else Vector3.BACK
		_set_out(arena, body, centre + way * room)


## The same for the rectangle `rect` (the room's XZ): out by its nearest side.
static func set_out_of_rect(node: Node, rect: Rect2) -> void:
	var arena := arena_of(node)
	if arena == null:
		return
	for body in _bodies(node):
		var at := local(arena, body.global_position)
		var grown := rect.grow(_radius_of(body))
		if not grown.has_point(at):
			continue
		var sides: Array = [
			[at.x - grown.position.x, Vector2(grown.position.x - SET_OUT, at.y)],
			[grown.end.x - at.x, Vector2(grown.end.x + SET_OUT, at.y)],
			[at.y - grown.position.y, Vector2(at.x, grown.position.y - SET_OUT)],
			[grown.end.y - at.y, Vector2(at.x, grown.end.y + SET_OUT)],
		]
		sides.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		var out: Vector2 = sides[0][1]
		for side: Array in sides:
			var point: Vector2 = side[1]
			if arena.layout.is_free(point, _radius_of(body) * 0.5):
				out = point
				break
		_set_out(arena, body, arena.to_global(Vector3(out.x, 0.0, out.y)))


static func _set_out(arena: Arena, body: Node3D, world: Vector3) -> void:
	var to := world
	if arena != null and arena.layout != null:
		var at := local(arena, world)
		if not arena.layout.is_free(at, _radius_of(body) * 0.5) and arena.nav != null:
			var open := arena.nav.nearest_open(at)
			to = arena.to_global(Vector3(open.x, 0.0, open.y))
	if body is Player:
		(body as Player).teleport(Vector3(to.x, body.global_position.y, to.z))
	else:
		body.global_position = Vector3(to.x, body.global_position.y, to.z)
		body.reset_physics_interpolation()


static func _bodies(node: Node) -> Array[Node3D]:
	var out: Array[Node3D] = []
	if node == null or not node.is_inside_tree():
		return out
	for found in node.get_tree().get_nodes_in_group(&"player") + node.get_tree().get_nodes_in_group(Enemy.GROUP):
		if found is Node3D and is_instance_valid(found) and not found.is_queued_for_deletion() and not out.has(found):
			if found is Enemy and (found as Enemy).is_held():
				continue
			out.append(found as Node3D)
	return out


static func _radius_of(body: Node3D) -> float:
	if body is Enemy:
		return (body as Enemy).body_radius
	return Player.BODY_RADIUS


## Rules §8с.12 (the press's): an enemy thrown or knocked into the zone (`covers`,
## a Callable(world: Vector3) -> bool) while it is warned lies there till the
## blow `till` seconds off. `held` and `flying`: the caller's, by instance id.
static func hold_the_thrown(node: Node, covers: Callable, till: float, held: Dictionary, flying: Dictionary) -> void:
	for found in node.get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy := found as Enemy
		if enemy == null or enemy.health == null or enemy.health.is_dead():
			continue
		var id := enemy.get_instance_id()
		if not covers.call(enemy.global_position):
			flying.erase(id)
			continue
		if enemy.is_thrown():
			flying[id] = true
			continue
		var landed := flying.has(id)
		flying.erase(id)
		if held.has(id):
			continue
		if landed or enemy.is_knocked():
			held[id] = true
			# §8с.13: its slide stops here.
			enemy.clear_knockback()
			enemy.stun(till + 0.2)


## The hurtboxes of the hero and the enemies (active ones) within `reach` of
## `centre` (world) whose owners `covers` takes.
static func hurtboxes(node: Node3D, centre: Vector3, reach: float, covers: Callable) -> Array[Hurtbox]:
	var out: Array[Hurtbox] = []
	if not node.is_inside_tree():
		return out
	var shape := SphereShape3D.new()
	shape.radius = reach + 1.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, Vector3(centre.x, 1.0, centre.z))
	query.collision_mask = Layers.PLAYER_HURTBOX | Layers.ENEMY_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result: Dictionary in node.get_world_3d().direct_space_state.intersect_shape(query, MAX_VICTIMS):
		var box := result.get("collider") as Hurtbox
		if box == null or out.has(box):
			continue
		var owner := box.get_parent() as Node3D
		if owner == null:
			continue
		if owner is Enemy and not (owner as Enemy).is_active():
			continue
		if covers.call(owner.global_position):
			out.append(box)
	return out


## The blow of a machine of tier 4 on `boxes`: `damage` to each enemy (the
## hero none: task 44, tier4.md §5 answer 2), a brute's armour (the piano's)
## broken as by the press; tagged `tag`.
static func strike(boxes: Array[Hurtbox], damage: float, tag: StringName) -> int:
	var struck := 0
	for box in boxes:
		var owner := box.get_parent() as Node3D
		if owner is Player or not is_instance_valid(owner):
			continue
		var enemy := owner as Enemy
		if enemy != null:
			var armor: Variant = enemy.call(&"armor") if enemy.has_method(&"armor") else null
			if armor is BruteArmor and (armor as BruteArmor).is_intact():
				(armor as BruteArmor).break_now(Guards.CAUSE_HAZARD)
		box.take_hit(HitInfo.make(damage, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, tag))
		struck += 1
	return struck


## A box body on `layer` over `rect` (the room's XZ), `high` tall: a wall of the
## floor's hazards (WORLD), the hero's alone (EDGE) or the walkers' (RAIL).
static func wall(body_name: String, rect: Rect2, high: float, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.collision_layer = layer
	body.collision_mask = 0
	body.position = Vector3(rect.get_center().x, high * 0.5, rect.get_center().y)
	var shape := BoxShape3D.new()
	shape.size = Vector3(rect.size.x, high, rect.size.y)
	var collision := CollisionShape3D.new()
	collision.name = "Shape"
	collision.shape = shape
	body.add_child(collision)
	return body
