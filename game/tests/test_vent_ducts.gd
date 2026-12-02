## The vents' net of ducts (the lead, task 10; the author's playtest of task
## 8, the polish backlog «Вентиляция — не тесная», §8а.6-7): ducts 3-4 m wide,
## a ring round (cut the spine and the crossroads is still reached), the open
## chambers to dodge in, the ambush out of the side grates near the hero, no
## gap of a trap (0.5-1.6 m) anywhere, every way wide enough for a brute
## (an agent of 1.35 m), the steel of a duct for its floor and walls - and the
## other two rooms of the vents on concrete, not the kitchens' tiles. The path
## of the vents gives it first.
extends TestCase

## The navigation of the widest walker (the lead: an agent of 1.35 m).
const WIDE_AGENT := 1.35
## A gap between two things narrower than a way and wider than a slit: a trap.
const TRAP_MIN := 0.5
const TRAP_MAX := 1.6
## The hero's chamber and the crossroads (away from its hole): the open places.
const CHAMBERS: Array[Vector2] = [Vector2(0.0, 8.0), Vector2(0.0, 0.0)]


func _layouts() -> Array[RoomLayout]:
	return [RoomTemplates.make(PlaceRooms.VENT_DUCTS, false), RoomTemplates.make(PlaceRooms.VENT_DUCTS, true)] as Array[RoomLayout]


func _label(layout: RoomLayout) -> String:
	return String(layout.id)


## Everything a walker stops at: the obstacles, the shaft, the hatches.
static func _solids(layout: RoomLayout) -> Array[Rect2]:
	var out: Array[Rect2] = []
	out.append_array(layout.obstacles)
	if layout.has_shaft():
		out.append(layout.shaft)
	out.append_array(layout.hatches)
	return out


## The gaps between two solids facing each other (nothing else in between), and
## between a solid and a wall.
static func _gaps(layout: RoomLayout) -> Array[float]:
	var half := layout.size * 0.5
	var solids := _solids(layout)
	var out: Array[float] = []
	for rect in solids:
		for gap: float in [rect.position.x + half.x, half.x - rect.end.x, rect.position.y + half.y, half.y - rect.end.y]:
			if gap > 0.001:
				out.append(gap)
		for other in solids:
			if other == rect:
				continue
			if other.position.y < rect.end.y - 0.001 and other.end.y > rect.position.y + 0.001:
				var gap := maxf(other.position.x - rect.end.x, rect.position.x - other.end.x)
				var middle := Vector2((minf(rect.end.x, other.end.x) + maxf(rect.position.x, other.position.x)) * 0.5,
					(maxf(rect.position.y, other.position.y) + minf(rect.end.y, other.end.y)) * 0.5)
				if gap > 0.001 and not _filled(solids, middle):
					out.append(gap)
			if other.position.x < rect.end.x - 0.001 and other.end.x > rect.position.x + 0.001:
				var gap := maxf(other.position.y - rect.end.y, rect.position.y - other.end.y)
				var middle := Vector2((maxf(rect.position.x, other.position.x) + minf(rect.end.x, other.end.x)) * 0.5,
					(minf(rect.end.y, other.end.y) + maxf(rect.position.y, other.position.y)) * 0.5)
				if gap > 0.001 and not _filled(solids, middle):
					out.append(gap)
	return out


## True when `point` (the middle of a gap) lies in a solid: the gap is no gap.
static func _filled(solids: Array[Rect2], point: Vector2) -> bool:
	for solid in solids:
		if solid.has_point(point):
			return true
	return false


func test_it_is_on_the_vents_path_and_given_first() -> bool:
	check(PlaceRooms.VENTS.has(PlaceRooms.VENT_DUCTS) and RoomTemplates.tier_pool(RoomTemplates.PATH_VENT).has(PlaceRooms.VENT_DUCTS), "§8а.7 in the pool of the vents")
	check_eq(RoomTemplates.tier_first(RoomTemplates.PATH_VENT), PlaceRooms.VENT_DUCTS, "the lead: given first")
	check_eq(RoomTemplates.tier_first(RoomTemplates.PATH_STAIRS), &"", "the other paths as they were")
	var rng := RandomNumberGenerator.new()
	var seen := {}
	for i in 40:
		rng.seed = i
		var pick := TierPlan.pick_room(TierPlan.VENT, {}, rng)
		check_eq(pick["template"], PlaceRooms.VENT_DUCTS, "the first room of the vents: the net (seed %d)" % i)
		seen[pick["mirrored"]] = true
	check_eq(seen.size(), 2, "plain or mirrored")
	var used := {TierPlan.room_key(PlaceRooms.VENT_DUCTS, false): true}
	var others := {}
	for i in 40:
		rng.seed = i
		others[TierPlan.pick_room(TierPlan.VENT, used, rng)["template"]] = true
	check(others.size() > 1, "once it came, the pool as it was: %s" % [others.keys()])
	return true


## §8г.20: a duct along Z has the sheets turned over it, and the dirt runs along
## the walls of every duct but where a chamber or a crossing opens it.
func test_the_sheets_along_each_duct_and_the_dirt_by_its_walls() -> bool:
	if not RoomLook.available():
		return true
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(PlaceRooms.VENT_DUCTS, false)
	add_node(arena)
	await physics_frames(2)
	var turned := arena.find_children("FloorZ", "MeshInstance3D", true, false)
	var along_z := arena.layout.decor.filter(func(item: Dictionary) -> bool: return item.get("kind") == "duct_ribs" and (item["rect"] as Rect2).size.y > (item["rect"] as Rect2).size.x)
	check_eq(turned.size(), along_z.size(), "each duct along Z has its sheets turned")
	for mesh in turned:
		check_eq((mesh as MeshInstance3D).mesh.surface_get_material(0), DuctSurfaces.duct_floor_z(), "the turned sheets")
	var grime := arena.find_children("Grime*", "MeshInstance3D", true, false)
	check(grime.size() >= 10, "the dirt along the ducts' walls: %d bands" % grime.size())
	for band in grime:
		var at := Vector2((band as Node3D).global_position.x, (band as Node3D).global_position.z)
		check(not arena.layout.is_free(at + Vector2(PlaceLook.GRIME_WIDTH, 0.0), 0.0) or not arena.layout.is_free(at - Vector2(PlaceLook.GRIME_WIDTH, 0.0), 0.0) or not arena.layout.is_free(at + Vector2(0.0, PlaceLook.GRIME_WIDTH), 0.0) or not arena.layout.is_free(at - Vector2(0.0, PlaceLook.GRIME_WIDTH), 0.0), "a band by a wall at %s" % at)
	return true


func test_the_surfaces() -> bool:
	for layout in _layouts():
		check_eq(layout.surface, RoomLayout.SURFACE_DUCT, "%s: a duct's steel" % _label(layout))
	for id: StringName in [PlaceRooms.VENT_BOX, PlaceRooms.TECH_FLOOR]:
		check_eq(RoomTemplates.make(id).surface, RoomLayout.SURFACE_CONCRETE, "the backlog: %s on concrete, not the tiles" % id)
	check_eq(RoomTemplates.make(PlaceRooms.KITCHEN).surface, RoomLayout.SURFACE_TILES, "a kitchen keeps its tiles")
	var duct := DuctSurfaces.duct_floor()
	check(duct.albedo_texture != null and duct.uv1_world_triplanar, "the duct's floor: its picture, mapped by the world")
	check(DuctSurfaces.duct_wall().albedo_texture != null and DuctSurfaces.concrete().albedo_texture != null, "its walls, the concrete")
	# §8г.20 (the lead after 4d45789): long sheets along the duct, no squares of tiles.
	var along := duct.albedo_texture.get_image()
	var turned := DuctSurfaces.duct_floor_z().albedo_texture.get_image()
	var strip := DuctSurfaces.FLOOR_PIXELS / DuctSurfaces.SHEETS
	var row := strip / 2 + 3
	var steps := 0
	var last := along.get_pixel(1, row).r
	for x in range(2, DuctSurfaces.FLOOR_PIXELS):
		var tone := along.get_pixel(x, row).r
		if absf(tone - last) > 0.06:
			steps += 1
		last = tone
	check_eq(steps, 0, "a sheet runs the whole tile along X: no seam across it")
	check(absf(along.get_pixel(40, 0).r - along.get_pixel(40, row).r) > 0.03, "its seam lengthwise")
	check_near(DuctSurfaces.SHEET_WIDTH, 1.0, "1 m sheets", 0.001)
	check(PlaceLook.RIB_EVERY >= 3.0 and PlaceLook.RIB_EVERY <= 4.0, "the joints 3-4 m apart: the sheets' ends")
	check(turned.get_pixel(row, 40).is_equal_approx(along.get_pixel(40, row)), "the turned sheets for a duct along Z")
	check(duct.metallic >= 0.4, "a metal's sheen")
	if RoomLook.available():
		check_eq(RoomLook.floor_material(RoomTemplates.make(PlaceRooms.VENT_DUCTS)), DuctSurfaces.duct_floor(), "the room's floor is it")
		check_eq(RoomLook.wall_material_of(RoomTemplates.make(PlaceRooms.VENT_DUCTS)), DuctSurfaces.duct_wall(), "and its walls")
		check_eq(RoomLook.wall_material_of(RoomTemplates.make(PlaceRooms.VENT_BOX)), RoomLook.wall_material(), "the vent box's walls as they were")
	return true


func test_no_gap_of_a_trap() -> bool:
	for layout in _layouts():
		for gap in _gaps(layout):
			check(gap < TRAP_MIN or gap >= TRAP_MAX - 0.001, "rules §2, the bot: no gap of %.2f m (0.5-1.6) in %s" % [gap, _label(layout)])
	return true


func test_ducts_3_to_4_m_wide_and_a_way_for_the_widest() -> bool:
	for layout in _layouts():
		var widths := {}
		var ducts := 0
		for index in layout.obstacles.size():
			if layout.obstacle_kind(index) == PlaceRooms.DUCT_WALL:
				ducts += 1
		check(ducts >= 6, "%s: the steel between the ducts: %d" % [_label(layout), ducts])
		for gap in _gaps(layout):
			if gap >= 3.0 and gap <= 4.0:
				widths[snappedf(gap, 0.1)] = true
		check(not widths.is_empty(), "%s: ducts 3-4 m wide: %s" % [_label(layout), widths.keys()])
		var nav := RoomNav.new(layout, WIDE_AGENT)
		var hero := Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y)
		for spawn in layout.enemy_spawns:
			check(not nav.find_path(Vector3(spawn.x, 0.0, spawn.y), hero).is_empty(), "%s: from %s to the hero for an agent of 1.35 m" % [_label(layout), spawn])
		for index in layout.entry_points.size():
			var at := layout.entry_points[index]
			var front := at + layout.inward_normal(at) * 2.0
			check(layout.inward_normal(at) != Vector2.ZERO, "%s: the way in %s on a face" % [_label(layout), at])
			check(not nav.find_path(Vector3(front.x, 0.0, front.y), hero).is_empty(), "%s: out of the way in %s to the hero" % [_label(layout), at])
	return true


## The ring: the spine between the hero's chamber and the crossroads cut, the
## crossroads is still reached - round by the side ducts.
func test_a_ring_round_not_a_dead_end() -> bool:
	for layout in _layouts():
		var cut := Rect2(-2.0, 3.0, 4.0, 2.0)
		layout.blocks.append(cut)
		var nav := RoomNav.new(layout, WIDE_AGENT)
		var hero := Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y)
		check(not nav.find_path(hero, Vector3(0.0, 0.0, 0.0)).is_empty(), "%s: the spine cut, the crossroads round the ring" % _label(layout))
		layout.blocks.append(Rect2(-13.0, 5.4, 10.0, 4.0))
		nav = RoomNav.new(layout, WIDE_AGENT)
		check(not nav.find_path(hero, Vector3(0.0, 0.0, 0.0)).is_empty(), "%s: the west way cut too, round the east one" % _label(layout))
		layout.blocks.clear()
	return true


func test_the_chambers_to_dodge_in() -> bool:
	for layout in _layouts():
		var mirror := -1.0 if String(layout.id).ends_with("_mirrored") else 1.0
		var open := 0
		for centre in CHAMBERS:
			var at := Vector2(centre.x * mirror, centre.y)
			if layout.is_free(at, 2.4):
				open += 1
		check_eq(open, 2, "§2: the hero's chamber and the crossroads open to dodge in (%s)" % _label(layout))
	return true


func test_the_ambush_out_of_the_grates() -> bool:
	for layout in _layouts():
		var half := layout.size * 0.5
		var inside := 0
		for index in layout.entry_points.size():
			var at := layout.entry_points[index]
			var on_room_wall := absf(absf(at.x) - half.x) < 0.01 or absf(absf(at.y) - half.y) < 0.01
			if layout.entry_kinds[index] == EntryPoint.KIND_VENT and not on_room_wall:
				inside += 1
		check(inside >= 3, "§8а.6 the grates along the ducts: %d in %s" % [inside, _label(layout)])
		var nearest := INF
		for at in layout.entry_points:
			nearest = minf(nearest, at.distance_to(layout.player_spawn))
		check(nearest < 7.0, "a grate near the hero's chamber: %.1f m" % nearest)
	return true
