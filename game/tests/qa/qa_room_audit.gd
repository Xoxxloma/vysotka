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
##   - rules 8я-и (after the night bot's seeds 5, 9 (corridor_l) and 102 (3.1), 7 Dec): every
##     way in walked by the widest body of the waves (a brute's, a loader's, the Brigade's
##     worker's): from its start (its radius and EntryPoints.CLEAR off the wall) along the walk in
##     (Enemy.enter_from: EntryPoints.WALK) and on along that line to LINE_REACH from the wall free
##     for its body in the layout, the walk's end free of WORLD bodies, and from there its nav
##     finds a way to the hero (an empty way leaves it standing; the next one in presses it);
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
## The enemies that come in by a way and are the widest (their scenes' body_radius read at run
## time). Rules 8я-и (461a3de): the width is the real one, grown by §8ж.4 - brute/scale (the brute,
## the loader; the Brigade's worker no wider), the elite's elite/brute_scale more (BRUTE_SCRIPT's
## TUNING, live through Tuning). WIDE_FALLBACK (the scenes') if none is read.
const WIDE_SCENES: PackedStringArray = ["res://enemies/brute.tscn", "res://enemies/loader.tscn", "res://enemies/brigade_worker.tscn"]
const WIDE_FALLBACK := 0.65
const BRUTE_SCRIPT := "res://enemies/brute.gd"
## Its walk in as Enemy.enter_from() takes it (constants read from these scripts at run time).
const ENEMY_SCRIPT := "res://enemies/enemy.gd"
const ENTRY_SCRIPT := "res://rooms/entry_points.gd"
## The walk in sampled this often for the body's room in the layout.
const WALK_STEP := 0.2
## Rules 8я-и: the way's line this far from the wall free for the widest body too
## (way_in_line_blocked; corridor_l's way at (-15, 6) has a column 3.5 m in).
const LINE_REACH := 4.0
## The walk's end on the body's nav: an open cell this near (RoomNav.CELL), else it stands cut off.
const OPEN_CELL_REACH := 0.5

static var _walk: Dictionary = {}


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
	var holding := 0
	var entries: Array = arena.call(&"entry_points")
	for entry: Dictionary in entries:
		var at: Vector3 = entry["at"]
		_note(out, "way_in_blocked_%s" % entry.get("kind", ""), at, _body_at(space, arena, at, BODY_PROBE, WORLD))
		var problems := way_problems(arena, entry)
		out.append_array(problems)
		if problems.is_empty():
			holding += 1
			# Rules 8я-и (461a3de): an elite one (~0.90) with no way of its own comes by the best -
			# the ways it does not fit said apart (way_in_elite_short_<kind>_<wall>).
			var elite := way_problems(arena, entry, float(_walk_numbers()["elite"]))
			if not elite.is_empty():
				_note(out, "way_in_elite_short_%s_%s" % [entry.get("kind", ""), entry.get("wall", "")], elite[0]["at"], "r%.2f %s" % [float(_walk_numbers()["elite"]), str(elite[0]["what"]).trim_prefix("way_in_")])
	# Rules 8я-и (b248d61): with no way holding it, the wide come by the best one and the room
	# goes to the author's list.
	if not entries.is_empty() and holding == 0:
		_note(out, "room_no_wide_way", hero, "%d ways, none holds r%.2f" % [entries.size(), float(_walk_numbers()["radius"])])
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
	for pickup: Variant in director.call(&"get_rewards"):
		if pickup is Node3D and is_instance_valid(pickup):
			out.append((pickup as Node3D).global_position)
	return out


## Rules 8я-и for one way in of `arena` (Arena.entry_points()' dictionary): its problems for a body
## of `radius` (below 0: the widest plain one, grown - _walk_numbers()' radius); empty - the way
## holds the rule. Also for the runtime check of the way a wide one came by (tools/soak_many.gd:
## the rule checks a way by the radius of the one sent).
static func way_problems(arena: Node3D, entry: Dictionary, radius: float = -1.0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var layout: Variant = arena.get(&"layout")
	var nav: Variant = arena.get(&"nav")
	if layout == null or nav == null:
		return out
	var walk := _walk_numbers()
	var r := radius if radius > 0.0 else float(walk["radius"])
	var wide_nav: Object = (nav as Object).call(&"with_radius", r + float(walk["margin"]))
	var hero: Vector3 = arena.call(&"get_player_spawn")
	_walk_in(out, arena.get_world_3d().direct_space_state, arena, layout, wide_nav, entry, walk, hero, r)
	return out


## The way in `entry` walked by the widest body (`walk`: _walk_numbers()): way_in_walk_tight_<kind>_<wall>
## where its walk in leaves it no room in the layout, way_in_end_blocked_... a WORLD body at its
## walk's end, way_in_line_blocked_... its line on to LINE_REACH from the wall without room,
## way_in_no_path_... its nav (`wide_nav`) with no way from there to the hero (rules 8я-и).
static func _walk_in(out: Array[Dictionary], space: PhysicsDirectSpaceState3D, arena: Node3D, layout: Object, wide_nav: Object, entry: Dictionary, walk: Dictionary, hero: Vector3, radius: float) -> void:
	var at: Vector3 = entry["at"]
	var inward: Vector3 = entry.get("inward", Vector3.ZERO)
	inward.y = 0.0
	if inward.length_squared() < 0.0001:
		return
	inward = inward.normalized()
	var tag := "%s_%s" % [entry.get("kind", ""), entry.get("wall", "")]
	var start := at + inward * maxf(radius + float(walk["clear"]) - float(walk["depth"]), 0.0)
	var end := start + inward * float(walk["length"])
	var steps := maxi(ceili(float(walk["length"]) / WALK_STEP), 1)
	for i in steps + 1:
		var point := start.lerp(end, float(i) / float(steps))
		var local := arena.to_local(point)
		if not bool(layout.call(&"is_free", Vector2(local.x, local.z), radius)):
			_note(out, "way_in_walk_tight_" + tag, point, "r%.2f %.1f m in" % [radius, start.distance_to(point)])
			break
	# On along its line to LINE_REACH from the wall (`at` stands DEPTH off it).
	var line_end := at + inward * (LINE_REACH - float(walk["depth"]))
	var more := ceili(end.distance_to(line_end) / WALK_STEP)
	for i in range(1, more + 1):
		var point := end.lerp(line_end, float(i) / float(more))
		var local := arena.to_local(point)
		if not bool(layout.call(&"is_free", Vector2(local.x, local.z), radius)):
			_note(out, "way_in_line_blocked_" + tag, point, "r%.2f %.1f m from the wall" % [radius, at.distance_to(point) + float(walk["depth"])])
			break
	_note(out, "way_in_end_blocked_" + tag, end, _body_at(space, arena, end, radius, WORLD))
	# Its nav starts from the open cell nearest the walk's end: one farther than a cell (RoomNav.CELL
	# 0.5 m) is across a wall from it - no way from where it stands (game-developer2's reading too).
	var open: Vector2 = wide_nav.call(&"nearest_open", Vector2(end.x, end.z))
	if open.distance_to(Vector2(end.x, end.z)) > OPEN_CELL_REACH:
		_note(out, "way_in_no_path_" + tag, end, "r%.2f no open cell within %.1f m" % [radius, OPEN_CELL_REACH])
	elif (wide_nav.call(&"find_path", end, hero) as PackedVector3Array).is_empty():
		_note(out, "way_in_no_path_" + tag, end, "r%.2f to the hero" % radius)


## The widest coming-in body's radius and its walk in, read once from the game's scenes and
## scripts: {radius (grown by brute/scale), elite (and by elite/brute_scale), scene (as in the
## scenes), margin (Enemy.NAV_MARGIN), clear (EntryPoints.CLEAR), depth (EntryPoints.DEPTH), length
## (EntryPoints.WALK)}.
static func _walk_numbers() -> Dictionary:
	if not _walk.is_empty():
		return _walk
	var widest := 0.0
	for path in WIDE_SCENES:
		var scene := load(path) as PackedScene
		if scene == null:
			continue
		var state := scene.get_state()
		for i in state.get_node_property_count(0):
			if state.get_node_property_name(0, i) == &"body_radius":
				widest = maxf(widest, float(state.get_node_property_value(0, i)))
	var enemy: Dictionary = {}
	var enemy_script := load(ENEMY_SCRIPT) as Script
	if enemy_script != null:
		enemy = enemy_script.get_script_constant_map()
	var entry: Dictionary = {}
	var entry_script := load(ENTRY_SCRIPT) as Script
	if entry_script != null:
		entry = entry_script.get_script_constant_map()
	var brute: Dictionary = {}
	var brute_script := load(BRUTE_SCRIPT) as Script
	if brute_script != null:
		brute = brute_script.get_script_constant_map().get("TUNING", {})
	var grow := Tuning.f(&"brute/scale", float(brute.get(&"brute/scale", 1.2)))
	var elite_grow := Tuning.f(&"elite/brute_scale", float(brute.get(&"elite/brute_scale", 1.15)))
	var scene_radius := widest if widest > 0.0 else WIDE_FALLBACK
	_walk = {
		"radius": scene_radius * grow,
		"elite": scene_radius * grow * elite_grow,
		"scene": scene_radius,
		"margin": float(enemy.get("NAV_MARGIN", 0.05)),
		"clear": float(entry.get("CLEAR", 0.05)),
		"depth": float(entry.get("DEPTH", 0.7)),
		"length": float(entry.get("WALK", 1.2)),
	}
	return _walk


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
	var grid: AStarGrid2D = nav.call(&"grid")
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
	var start: Vector2i = nav.call(&"nearest_open_cell", nav.call(&"to_cell", _flat(arena.to_local(from))))
	var goal: Vector2i = nav.call(&"nearest_open_cell", nav.call(&"to_cell", _flat(arena.to_local(to))))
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
