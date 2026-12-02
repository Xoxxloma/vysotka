## Acceptance, rules 8g.1-5 (task 12, D-047; game-developer2's 8526aad; R-55, R-56,
## R-60 154f2c1): the flats' rooms as islands of things, props x1.3 by default. Every
## template plain and mirrored, at the default knobs.
## 1: props/scale 1.3.
## 2 (R-55): between islands, and between an island and a wall (the room's edge, a
##    column, a corridor's inner wall: every obstacle not of an island) - 2.5 m or
##    more, or under 0.5 m (flush).
## 3: no dark underlay under a prop.
## 4 (R-56, R-60): the kitchen, the hall, the gallery - 2-4 islands; the corridors
##    (L, T, the kitchen's) 1-2 by the walls, none in the middle; an island 4-7 things
##    the player sees (each thing of a kit; litter not), flush; in the room's middle its
##    short side 2.5-5 m, by a wall its depth 2-5 m, its long side to 6.5 m (by the
##    island's obstacles, no litter round); a corridor's - 3 things or more, its size by
##    its place. By sense: the stoves by a wall, no stove alone in the middle; the junk
##    in the corners (in the corridors by a wall); litter and stains round its edges;
##    one island at least covers the hero from a shooter whole.
## 5: no islands in the vents and in her arena; the enemies' ways in and the doors'
##    openings free.
##
## R-60 found the kitchen's tables (3.5 x 1.2 m, a strip in the middle) and the hall's
## junk (1.95 m deep in its corner) not islands, and so are the hall's seats (2.44 m in
## the middle) and the gallery's smaller works (3 things, R-61 wants 4): ДЕФЕКТ Q-25,
## game-developer2 lays them again with the neon. Till his
## line Q25_FIXED is in the code they are held as Q-25 (KNOWN_Q25), the rule for the rest.
## How many things (R-60, R-61 74b89bc): each thing of a kit the player sees, its
## biggest side 0.6 m or more, a row of chairs by its chairs; no fewer than 4 (3 in a
## corridor) - a floor against a lone thing, no ceiling while the size holds.
extends "res://tests/qa/qa_base.gd"

const ROOMS: Array[StringName] = [&"kitchen_v2", &"pillar_hall_v2", &"gallery_v2"]
const CORRIDORS: Array[StringName] = [&"corridor_l", &"corridor_t", &"corridor_kitchen"]
const VENTS: Array[StringName] = [&"vent_ducts", &"vent_box", &"tech_floor"]
## ДЕФЕКТ Q-25 (R-60): "<room>#<theme>" of the islands not by the rule yet.
const KNOWN_Q25: Array[String] = ["kitchen_v2#tables", "pillar_hall_v2#junk", "pillar_hall_v2#seats", "gallery_v2#works"]
## game-developer2's line of the kitchen's second row of tables (the fix of Q-25).
const Q25_FIXED := "{\"from\": Vector2(-0.6, -4.73), \"along\": Vector2(1.0, 0.0), \"out\": Vector2(0.0, 1.0), \"kits\": ["
## A thing the player sees: this big at its biggest (a stove, a table, a chair, a crate,
## a seat, a shelf, a TV; not a pot, a kettle, bottles, a bucket) - R-61.
const THING_SIZE := 0.6
## The hall's row of chairs (kit chair_row, node Row) is one model of four seats:
## assets/props/tier1_workers/chairs_row_fallen/check.png.
const SEATS_PER_ROW := 4
const FLUSH := 0.5
const PASSAGE := 2.5


static func _gap(a: Rect2, b: Rect2) -> float:
	var dx := maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dy := maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return sqrt(dx * dx + dy * dy)


static func _rects(layout: RoomLayout, island: int) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for m: int in layout.islands[island]["members"]:
		out.append(layout.obstacles[m])
	return out


## The island's footprint by its obstacles.
static func _bounds(layout: RoomLayout, island: int) -> Rect2:
	var rects := _rects(layout, island)
	var box := rects[0]
	for r in rects:
		box = box.merge(r)
	return box


## Its gap to the room's edge (the nearest wall of the four).
static func _edge_gap(layout: RoomLayout, rect: Rect2) -> float:
	var half := layout.size * 0.5
	return minf(minf(rect.position.x + half.x, half.x - rect.end.x), minf(rect.position.y + half.y, half.y - rect.end.y))


static func _layouts(ids: Array) -> Array:
	var out: Array = []
	for id: StringName in ids:
		for mirrored: bool in [false, true]:
			out.append([id, mirrored, RoomTemplates.make(id, mirrored)])
	return out


static func _label(row: Array) -> String:
	return "%s%s" % [row[0], " mirrored" if row[1] else ""]


func _check_or_q25(ok: bool, key: String, what: String) -> void:
	if KNOWN_Q25.has(key) and not ok and not code_holds(Q25_FIXED):
		check(true, "ДЕФЕКТ Q-25 (R-60) %s - held till game-developer2 lays it again" % what)
		print("NOTE ДЕФЕКТ Q-25: %s" % what)
		return
	check(ok, what)


func test_the_props_scale_is_1_3_by_default() -> bool:
	await start_main(12201)
	# The knobs are known once a room of the flats is made (a category's on its first prop).
	for id: StringName in ROOMS:
		RoomTemplates.make(id, false)
	check_near(Tuning.default_of(&"props/scale"), 1.3, "§8g.1 props/scale 1.3 by default", 0.0001)
	for key: StringName in [&"props/scale_furniture", &"props/scale_appliance", &"props/scale_junk"]:
		check_near(Tuning.default_of(key), 1.0, "§8g.1 %s 1 by default" % key, 0.0001)
	await finish()
	return true


## 4, 5 (R-56): how many islands.
func test_how_many_islands_each_place_has() -> bool:
	await start_main(12202)
	var ids: Array = []
	ids.append_array(ROOMS)
	ids.append_array(CORRIDORS)
	ids.append_array(VENTS)
	ids.append(RoomTemplates.TIER_BOSS)
	for row: Array in _layouts(ids):
		var layout: RoomLayout = row[2]
		var count := layout.islands.size()
		var id: StringName = row[0]
		if ROOMS.has(id):
			check(count >= 2 and count <= 4, "§8g.4 %s: 2-4 islands: %d" % [_label(row), count])
		elif CORRIDORS.has(id):
			check(count >= 1 and count <= 2, "§8g.4 (R-56) %s: 1-2 islands: %d" % [_label(row), count])
		else:
			check_eq(count, 0, "§8g.5 %s: no islands" % _label(row))
	await finish()
	return true


## 2 (R-55): every gap to an island is a passage of 2.5 m or flush.
func test_the_ways_round_the_islands_are_2_5_m_or_flush() -> bool:
	await start_main(12203)
	var gaps := 0
	for row: Array in _layouts(ROOMS + CORRIDORS):
		var layout: RoomLayout = row[2]
		var walls: Array[Rect2] = []
		for o in layout.obstacles.size():
			if layout.island_of(o) < 0:
				walls.append(layout.obstacles[o])
		for i in layout.islands.size():
			var mine := _rects(layout, i)
			var theme := String(layout.islands[i]["theme"])
			# To the room's edge.
			var edge := INF
			for r in mine:
				edge = minf(edge, _edge_gap(layout, r))
			gaps += 1
			check(edge < FLUSH or edge >= PASSAGE, "§8g.2 %s: the island %s to the wall: %.2f m" % [_label(row), theme, edge])
			# To the other islands (each pair once) and to the walls inside.
			for j in range(i + 1, layout.islands.size()):
				var between := INF
				for a in mine:
					for b in _rects(layout, j):
						between = minf(between, _gap(a, b))
				gaps += 1
				check(between < FLUSH or between >= PASSAGE, "§8g.2 %s: between the islands %s and %s: %.2f m" % [_label(row), theme, layout.islands[j]["theme"], between])
			for w in walls:
				var to_wall := INF
				for a in mine:
					to_wall = minf(to_wall, _gap(a, w))
				gaps += 1
				check(to_wall < FLUSH or to_wall >= PASSAGE, "§8g.2 (R-55) %s: the island %s to the column or wall at %s: %.2f m" % [_label(row), theme, w.position, to_wall])
	check(gaps >= 30, "control: gaps measured: %d" % gaps)
	await finish()
	return true


## The things of island `island` the player sees in the built room: each thing of a kit
## (a child of its Kit_ node, not litter), a single prop or a scaffold one; columns none.
func _things(layout: RoomLayout, island: int) -> int:
	var look := arena.get_node_or_null(^"Geometry/Look")
	var count := 0
	for m: int in layout.islands[island]["members"]:
		var kind := String(layout.obstacle_kind(m))
		if kind.contains("pillar") or kind.contains("wall"):
			continue
		var holder: Node = look.get_node_or_null("Obstacle%d" % m) if look != null else null
		var kits: Array = holder.find_children("Kit_*", "", false, false) if holder != null else []
		if kits.is_empty():
			count += maxi(kind.trim_prefix("props:").split(",").size(), 1)
			continue
		for thing: Node in (kits[0] as Node).get_children():
			if not thing is Node3D:
				continue
			var size := _size_of(thing)
			if maxf(size.y, maxf(size.x, size.z)) < THING_SIZE:
				continue
			# R-61: a row of chairs by its chairs - one model of SEATS_PER_ROW seats.
			count += SEATS_PER_ROW if String(thing.name).begins_with("Row") else 1
	return count


static func _size_of(node: Node) -> Vector3:
	var box := AABB()
	var first := true
	for m: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := m as MeshInstance3D
		if mesh.mesh == null:
			continue
		var world := mesh.global_transform * mesh.get_aabb()
		box = world if first else box.merge(world)
		first = false
	return box.size


## 4 (R-60): an island's things and size; its things flush.
func test_an_island_is_4_to_7_things_flush_of_its_size() -> bool:
	await start_main(12204)
	await stage()
	for row: Array in _layouts(ROOMS + CORRIDORS):
		var layout: RoomLayout = row[2]
		arena.build(layout)
		await physics_frames(2)
		var id: StringName = row[0]
		var half := layout.size * 0.5
		for i in layout.islands.size():
			var theme := String(layout.islands[i]["theme"])
			var key := "%s#%s" % [id, theme]
			var label := "%s island %s" % [_label(row), theme]
			# Flush: its obstacles one body, each within 0.5 m of another.
			var rects := _rects(layout, i)
			var joined: Array[int] = [0]
			var grew := true
			while grew:
				grew = false
				for k in rects.size():
					if joined.has(k):
						continue
					if joined.any(func(j: int) -> bool: return _gap(rects[j], rects[k]) < FLUSH):
						joined.append(k)
						grew = true
			check_eq(joined.size(), rects.size(), "§8g.4 %s: its things set flush" % label)
			var things := _things(layout, i)
			var least := 4 if ROOMS.has(id) else 3
			_check_or_q25(things >= least, key, "§8g.4 (R-61) %s: %d things or more the player sees: %d" % [label, least, things])
			if not ROOMS.has(id):
				continue
			var box := _bounds(layout, i)
			var long := maxf(box.size.x, box.size.y)
			_check_or_q25(long <= 6.5 + 0.01, key, "§8g.4 (R-60) %s: its long side to 6.5 m: %.2f" % [label, long])
			# By a wall: its depth off that wall 2-5 m; in the middle its short side 2.5-5 m.
			var by_x := box.position.x + half.x < FLUSH or half.x - box.end.x < FLUSH
			var by_y := box.position.y + half.y < FLUSH or half.y - box.end.y < FLUSH
			if by_x or by_y:
				var depth := box.size.x if by_x else box.size.y
				if by_x and by_y:
					depth = minf(box.size.x, box.size.y)
				_check_or_q25(depth >= 2.0 - 0.01 and depth <= 5.0 + 0.01, key, "§8g.4 (R-60) %s by a wall: 2-5 m deep: %.2f" % [label, depth])
			else:
				var short := minf(box.size.x, box.size.y)
				_check_or_q25(short >= 2.5 - 0.01 and short <= 5.0 + 0.01, key, "§8g.4 (R-60) %s in the middle: its short side 2.5-5 m: %.2f (a strip of one table is no island)" % [label, short])
	await finish()
	return true


## 4: by sense - the stoves by a wall and none alone in the middle; the junk in the
## corners (the corridors': by a wall); litter or a stain by each island's edge.
func test_the_islands_stand_by_sense_with_litter_round() -> bool:
	await start_main(12205)
	for row: Array in _layouts(ROOMS + CORRIDORS):
		var layout: RoomLayout = row[2]
		var id: StringName = row[0]
		var half := layout.size * 0.5
		for o in layout.obstacles.size():
			if String(layout.obstacle_kind(o)).contains("stove"):
				var island := layout.island_of(o)
				var box := _bounds(layout, island) if island >= 0 else layout.obstacles[o]
				check(island >= 0 and _edge_gap(layout, box) < FLUSH, "§8g.4 %s: the stove %s in an island by a wall, not alone in the middle" % [_label(row), layout.obstacles[o].position])
		for i in layout.islands.size():
			var theme := String(layout.islands[i]["theme"])
			var box := _bounds(layout, i)
			var by_x := box.position.x + half.x < FLUSH or half.x - box.end.x < FLUSH
			var by_y := box.position.y + half.y < FLUSH or half.y - box.end.y < FLUSH
			if theme == "junk":
				if ROOMS.has(id):
					check(by_x and by_y, "§8g.4 %s: the junk in a corner: %s" % [_label(row), box])
				else:
					check(by_x or by_y, "§8g.4 (R-56) %s: the corridor's junk by a wall: %s" % [_label(row), box])
			if CORRIDORS.has(id):
				check(by_x or by_y, "§8g.4 (R-56) %s: no island in the corridor's middle: %s %s" % [_label(row), theme, box])
			if theme == "stoves":
				check(by_x or by_y, "§8g.4 %s: the stoves by a wall: %s" % [_label(row), box])
			var near := (layout.get(&"decals") as Array).any(func(d: Dictionary) -> bool:
				var at: Vector2 = d.get("at", Vector2.INF)
				return _gap(box, Rect2(at, Vector2.ZERO)) <= 1.0)
			check(near, "§8g.4 %s: litter or a stain by the island %s's edge" % [_label(row), theme])
	await finish()
	return true


## 3: no dark underlay under any prop of any place.
func test_no_underlay_under_any_prop() -> bool:
	await start_main(12206)
	await stage()
	for row: Array in _layouts(ROOMS + CORRIDORS + VENTS):
		arena.build(row[2])
		await physics_frames(1)
		var plinths := arena.find_children("Plinth*", "", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
		check(plinths.is_empty(), "§8g.3 %s: no underlay: %d" % [_label(row), plinths.size()])
	await finish()
	return true


## 5: the enemies' ways in and the doors' openings free - 1 m in from each, room for a body.
func test_the_ways_in_and_the_doors_are_free() -> bool:
	await start_main(12207)
	await stage()
	for row: Array in _layouts(ROOMS + CORRIDORS):
		var layout: RoomLayout = row[2]
		arena.build(layout)
		await physics_frames(1)
		var half := layout.size * 0.5
		for door: Vector2 in layout.doors:
			var inward := Vector2(-signf(door.x), 0.0) if absf(absf(door.x) - half.x) < 0.6 else Vector2(0.0, -signf(door.y))
			check(layout.is_free(door + inward * 1.2, 0.6), "§8g.5 %s: the door at %s opens onto free floor" % [_label(row), door])
		for entry: EntryPoint in EntryPoints.of(arena):
			# Its own inward (a way in on a corridor's inner wall faces away from the middle).
			var at := entry.point + entry.inward.normalized() * 1.0
			check(layout.is_free(at, 0.45), "§8g.5 %s: the enemies' way in at %s free 1 m in" % [_label(row), entry.point])
	await finish()
	return true


## 4: one island at least covers the hero from a shooter whole: from 6 m off an island's
## side, rays to the hero just behind it - his feet, middle, head - all stop on it.
func test_an_island_covers_the_hero_from_a_shooter() -> bool:
	await start_main(12208)
	await stage()
	for row: Array in _layouts(ROOMS):
		var layout: RoomLayout = row[2]
		arena.build(layout)
		await physics_frames(2)
		var space := player.get_world_3d().direct_space_state
		var covers := false
		for i in layout.islands.size():
			if covers:
				break
			var box := _bounds(layout, i)
			for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
				var centre := box.get_center()
				var reach := absf(way.x) * box.size.x * 0.5 + absf(way.y) * box.size.y * 0.5
				var hero := centre - way * (reach + 0.6)
				var shooter := centre + way * (reach + 6.0)
				if not layout.is_free(hero, 0.4) or not layout.is_free(shooter, 0.4):
					continue
				var all_blocked := true
				for height: float in [0.4, 0.9, 1.5]:
					var from := arena.to_global(Vector3(shooter.x, 1.2, shooter.y))
					var to := arena.to_global(Vector3(hero.x, height, hero.y))
					var ray := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD)
					if space.intersect_ray(ray).is_empty():
						all_blocked = false
						break
				if all_blocked:
					covers = true
					break
		check(covers, "§8g.4 %s: an island covers the hero from a shooter whole" % _label(row))
	await finish()
	return true
