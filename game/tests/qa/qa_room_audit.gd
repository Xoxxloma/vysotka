## QA's audit of a room as it was built (task 26, A3-A4 - the night bot run and the
## rooms on many seeds; the lead, 7 December): the arena's own physics, not only its
## layout - a prop with a body the layout does not know shows here. Each check a line:
## {what, at, by} - `by` the body found there (its path in the arena), else "".
##   - the hero's spawn free (WORLD, EDGE);
##   - every door: the floor before it free, reached from the hero's spawn by the hero's
##     nav (its route ends at the door, not at the nearest open cell), its route clear of
##     bodies the layout does not know (sampled every PATH_STEP), and not only across a
##     machine (a belt or a press: §8с.12 - the only way never over one);
##   - every enemy spawn, way in and fused's spot free of WORLD bodies; a spawn reaches
##     the hero;
##   - points(): any points (a choice's things) free of WORLD bodies.
## Loaded at run time (tools/soak_many.gd names no project class); called as
## `load(path).room(arena)`. Not a test file: the runner takes test_*.gd only.
extends RefCounted

## The hero's body for the routes (the soak bot's BODY_RADIUS).
const HERO_RADIUS := 0.42
## A probe this wide must find nothing on a route the nav allows: a body is there the
## layout does not know (the nav keeps HERO_RADIUS from what it knows).
const PATH_PROBE := 0.25
## A standing body's probe: the hero's or an enemy's spawn, a door's floor.
const BODY_PROBE := 0.35
## A thing lying (a reward): small.
const THING_PROBE := 0.25
## The probe's cylinder: from this high off the floor (the floor itself never found),
## this tall (low props and covers found, lamps up a wall not).
const PROBE_FROM := 0.15
const PROBE_TALL := 1.0
const PATH_STEP := 0.3
## A route that stops this far from the door's floor did not reach it (the nav moves a
## blocked goal to the nearest open cell).
const REACH_SLACK := 0.75
## The floor before a door, this far in.
const DOOR_FRONT := 1.0
## §8с.13: a crossing of a belt is its width and this much more (a slant); longer on it - along it.
const BELT_CROSS := 1.0
## A belt's cell this many times dearer for the way that keeps off belts as it can.
const BELT_DEAR := 25.0
const WORLD := 1 << 0
const EDGE := 1 << 7


## Every problem of the room `arena` stands as now built (an empty array - none). `fought`: the
## room has a fight (its enemies' spawns and ways in checked; an event's or a rest's are not used).
static func room(arena: Node3D, fought: bool = true) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var layout: Variant = arena.get(&"layout")
	var nav: Variant = arena.get(&"nav")
	if layout == null or nav == null:
		return out
	var space := arena.get_world_3d().direct_space_state
	var hero: Vector3 = arena.call(&"get_player_spawn")
	_note(out, "hero_spawn_blocked", hero, _body_at(space, arena, hero, BODY_PROBE, WORLD | EDGE))
	var hero_nav: Object = nav.call(&"with_radius", HERO_RADIUS)
	var guarded: Object = _without_machines(layout)
	var index := 0
	for door: Node3D in arena.call(&"get_doors"):
		var front: Vector3 = door.global_position + door.global_basis.z * DOOR_FRONT
		front.y = 0.0
		var tag := "door%d" % index
		index += 1
		_note(out, tag + "_front_blocked", front, _body_at(space, arena, front, BODY_PROBE, WORLD | EDGE))
		var route: PackedVector3Array = hero_nav.call(&"find_path", hero, front)
		if route.is_empty() or _flat(route[route.size() - 1]).distance_to(_flat(front)) > REACH_SLACK:
			_note(out, tag + "_unreachable", front, "nav")
			continue
		# A body the layout does not know on the route (a figure, a prop's own body): laid
		# into the nav as a block and the way looked for again - only a door none reaches
		# then is cut off (a figure one walks round is not).
		var known: Array[Rect2] = []
		var blocker := _route_body(space, arena, hero, route)
		var tries := 0
		while not blocker.is_empty() and tries < 4:
			tries += 1
			known.append_array(_footprint(arena, blocker["node"]))
			var around_nav := _nav_with(layout, known)
			var again: PackedVector3Array = around_nav.call(&"find_path", hero, front)
			if again.is_empty() or _flat(again[again.size() - 1]).distance_to(_flat(front)) > REACH_SLACK:
				_note(out, tag + "_cut_off", blocker["at"], blocker["by"])
				blocker = {}
				break
			blocker = _route_body(space, arena, hero, again)
		# §8с.13 (4a06ee1): a way over the floor past the presses' plates; a belt crossed is fine,
		# a belt walked along as the whole way (a narrow bend) is not.
		if guarded != null:
			var around: PackedVector3Array = guarded.call(&"find_path", hero, front)
			if around.is_empty() or _flat(around[around.size() - 1]).distance_to(_flat(front)) > REACH_SLACK:
				_note(out, tag + "_only_over_press", front, "press")
				continue
		# A way off every belt: nothing to say. Else the way that keeps off them as it can (their
		# cells dear: it crosses where it must) - along one more than a crossing takes, said.
		if not (layout.get(&"belts") as Array).is_empty() and not _reaches(_nav_off_machines(layout, true), hero, front):
			var along := _along_belt(arena, layout, hero, front)
			if along.has_area():
				_note(out, tag + "_along_belt", arena.to_global(Vector3(along.get_center().x, 0.0, along.get_center().y)), "belt %s" % along)
	if not fought:
		return out
	for spawn: Vector3 in arena.call(&"get_enemy_spawns"):
		_note(out, "enemy_spawn_blocked", spawn, _body_at(space, arena, spawn, BODY_PROBE, WORLD))
		var to_hero: PackedVector3Array = nav.call(&"find_path", spawn, hero)
		if to_hero.is_empty():
			_note(out, "enemy_spawn_cut_off", spawn, "nav")
	for entry: Dictionary in arena.call(&"entry_points"):
		var at: Vector3 = entry["at"]
		_note(out, "way_in_blocked_%s" % entry.get("kind", ""), at, _body_at(space, arena, at, BODY_PROBE, WORLD))
	var spots: PackedVector2Array = layout.get(&"fused_spots")
	for spot in spots:
		var at := arena.to_global(Vector3(spot.x, 0.0, spot.y))
		_note(out, "fused_spot_blocked", at, _body_at(space, arena, at, BODY_PROBE, WORLD))
	return out


## The problems of `points` (things lying: a choice's) in `arena`, each `what`.
static func points(arena: Node3D, at: Array, what: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var space := arena.get_world_3d().direct_space_state
	for point: Vector3 in at:
		_note(out, what, point, _body_at(space, arena, point, THING_PROBE, WORLD))
	return out


## The WORLD body at `at` now (a probe of `radius`), as its path in `arena`; "" for none.
## For the runtime checks (the hero, an enemy inside a body).
static func body_at(arena: Node3D, at: Vector3, radius: float, mask: int = WORLD) -> String:
	return _body_at(arena.get_world_3d().direct_space_state, arena, at, radius, mask)


## A4's no fight: `enemy` falls at once (as QA's kill()); false when it has no health left.
static func fell(enemy: Node, by: Node) -> bool:
	var health := enemy.get_node_or_null(^"Health") as Health
	if health == null or health.hp <= 0.0:
		return false
	# A boss held by her entrance (BossIntro): not while it plays - a player cannot either.
	# (A property here; some enemies have a method of that name - get() gives a Callable then.)
	var held: Variant = enemy.get(&"held")
	if held is bool and held:
		return false
	health.invulnerable = false
	# Past every guard (an elite's shield, the brute's armour take a plain hit): true damage.
	var hit := HitInfo.make(health.hp + 10000.0, HitInfo.KIND_MELEE, by)
	hit.true_damage = true
	health.apply_hit(hit)
	return true


## The things of a choice lying in the room now (the director's).
static func rewards_of(director: Node) -> Array:
	var out: Array = []
	for pickup: Variant in director.get(&"_rewards"):
		if pickup is Node3D and is_instance_valid(pickup):
			out.append((pickup as Node3D).global_position)
	return out


static func _note(out: Array[Dictionary], what: String, at: Vector3, by: String) -> void:
	if by.is_empty():
		return
	out.append({"what": what, "at": at, "by": by})


static func _body_at(space: PhysicsDirectSpaceState3D, arena: Node3D, at: Vector3, radius: float, mask: int) -> String:
	var body := _body_node(space, _probe(at, radius, mask))
	return _name_of(arena, body) if body != null else ""


## The first body (not a door's) a query finds; null for none.
static func _body_node(space: PhysicsDirectSpaceState3D, query: PhysicsShapeQueryParameters3D) -> Node:
	for hit: Dictionary in space.intersect_shape(query, 8):
		var body := hit.get("collider") as Node
		if body == null or _is_door(body):
			continue
		return body
	return null


## The floor rects (the layout's, the arena's local XZ) `body`'s collision shapes cover.
static func _footprint(arena: Node3D, body: Node) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if body == null:
		return out
	for node in body.find_children("*", "CollisionShape3D", true, false):
		var holder := node as CollisionShape3D
		if holder.shape == null or holder.disabled:
			continue
		var box := holder.shape.get_debug_mesh().get_aabb()
		var to_arena := arena.global_transform.affine_inverse() * holder.global_transform
		var corners: Array[Vector3] = []
		for i in 8:
			corners.append(to_arena * box.get_endpoint(i))
		var rect := Rect2(Vector2(corners[0].x, corners[0].z), Vector2.ZERO)
		for corner in corners:
			rect = rect.expand(Vector2(corner.x, corner.z))
		out.append(rect)
	return out


## The hero's nav over a copy of `layout` with `more` as blocks.
static func _nav_with(layout: Object, more: Array[Rect2]) -> Object:
	var copy: Resource = (layout as Resource).duplicate()
	var blocks: Array[Rect2] = []
	blocks.assign(layout.get(&"blocks"))
	blocks.append_array(more)
	copy.set(&"blocks", blocks)
	var broken: Array[bool] = []
	broken.assign(layout.get(&"broken"))
	copy.set(&"broken", broken)
	return RoomNav.new(copy as RoomLayout, HERO_RADIUS)


## The first point of the route from `from` with a body on it, {at, by}; {} for none.
static func _route_body(space: PhysicsDirectSpaceState3D, arena: Node3D, from: Vector3, route: PackedVector3Array) -> Dictionary:
	var last := Vector3(from.x, 0.0, from.z)
	for point in route:
		var step := Vector3(point.x, 0.0, point.z)
		var count := maxi(ceili(last.distance_to(step) / PATH_STEP), 1)
		for i in range(1, count + 1):
			var at := last.lerp(step, float(i) / float(count))
			var body := _body_node(space, _probe(at, PATH_PROBE, WORLD | EDGE))
			if body != null:
				return {"at": at, "by": _name_of(arena, body), "node": body}
		last = step
	return {}


## A probe of `radius` at `at` (a cylinder from PROBE_FROM up, PROBE_TALL tall).
static func _probe(at: Vector3, radius: float, mask: int) -> PhysicsShapeQueryParameters3D:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = PROBE_TALL
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, PROBE_FROM + PROBE_TALL * 0.5, at.z))
	query.collision_mask = mask
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return query


## The hero's nav over a copy of `layout` with its presses' plates as blocks (§8с.13: the way
## past them over the floor; a belt may be crossed); null when the room has no press.
static func _without_machines(layout: Object) -> Object:
	var presses: Array = layout.get(&"presses")
	if presses.is_empty():
		return null
	var plates: Array[Rect2] = []
	for press: Rect2 in presses:
		plates.append(press)
	return _nav_with(layout, plates)


## The hero's nav off the presses' plates - and off the belts too with `belts`.
static func _nav_off_machines(layout: Object, belts: bool) -> Object:
	var blocks: Array[Rect2] = []
	for press: Rect2 in layout.get(&"presses"):
		blocks.append(press)
	if belts:
		for belt: Dictionary in layout.get(&"belts"):
			blocks.append(belt["rect"])
	return _nav_with(layout, blocks)


static func _reaches(nav: Object, from: Vector3, to: Vector3) -> bool:
	var route: PackedVector3Array = nav.call(&"find_path", from, to)
	return not route.is_empty() and _flat(route[route.size() - 1]).distance_to(_flat(to)) <= REACH_SLACK


## §8с.13: the belt (its rect, the layout's) the way from `from` to `to` must go along - off the
## presses' plates, the belts' cells BELT_DEAR times dearer (it crosses one where it must, by the
## shortest), more of it on one belt than a crossing takes (its width and BELT_CROSS); Rect2() for none.
static func _along_belt(arena: Node3D, layout: Object, from: Vector3, to: Vector3) -> Rect2:
	var belts: Array = layout.get(&"belts")
	var nav: Object = _nav_off_machines(layout, false)
	var grid: AStarGrid2D = nav.get(&"_grid")
	if belts.is_empty() or grid == null:
		return Rect2()
	var region := grid.region
	for y in region.size.y:
		for x in region.size.x:
			var cell := Vector2i(x, y)
			var centre: Vector2 = grid.get_point_position(cell)
			for belt: Dictionary in belts:
				if (belt["rect"] as Rect2).has_point(centre):
					grid.set_point_weight_scale(cell, BELT_DEAR)
	var start: Vector2i = nav.call(&"_nearest_open_cell", nav.call(&"_to_cell", _flat(arena.to_local(from))))
	var goal: Vector2i = nav.call(&"_nearest_open_cell", nav.call(&"_to_cell", _flat(arena.to_local(to))))
	if start.x < 0 or goal.x < 0:
		return Rect2()
	var cells := grid.get_point_path(start, goal)
	var on := PackedFloat32Array()
	on.resize(belts.size())
	for i in range(1, cells.size()):
		var a: Vector2 = cells[i - 1]
		var b: Vector2 = cells[i]
		var middle := a.lerp(b, 0.5)
		for k in belts.size():
			if ((belts[k] as Dictionary)["rect"] as Rect2).has_point(middle):
				on[k] += a.distance_to(b)
	for k in belts.size():
		var rect: Rect2 = (belts[k] as Dictionary)["rect"]
		if on[k] > minf(rect.size.x, rect.size.y) + BELT_CROSS:
			return rect
	return Rect2()


static func _is_door(node: Node) -> bool:
	var at := node
	while at != null:
		if at is Door:
			return true
		at = at.get_parent()
	return false


static func _name_of(arena: Node3D, body: Node) -> String:
	var path := String(arena.get_path_to(body))
	return path if path.length() <= 90 else "…" + path.right(89)


static func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)
