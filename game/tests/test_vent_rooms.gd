## Task 6 (rules §8а.6-7), the rooms of the way through the ventilation made
## «place first»: the shaft-box with its branches and the technical floor with
## its pipes. They are on the vent path of the pool; fight rooms (2-4 hazards,
## 3 ways in or more, a narrow way, a part open to dodge in, the floor's
## patches, every spawn reaches the hero); narrow (no way wider than 6 m between
## their ducts and mains); the ambush comes out of a vent inside the room,
## nearer the hero's way in than the far wall; dark (no neon, no tubes, three
## weak lamps).
extends TestCase

## The weak lamps of a dark room: no more than this energy in all.
const DARK_ENERGY := 15.0


static func _hazards(layout: RoomLayout) -> int:
	return layout.panels.size() + layout.pipes.size() + layout.hatches.size() + layout.barrels.size() + layout.drops.size()


func test_the_vent_path_has_its_new_rooms() -> bool:
	var pool := RoomTemplates.tier_pool(RoomTemplates.PATH_VENT)
	for id: StringName in PlaceRooms.VENTS:
		check(pool.has(id), "§8а.7 the vents: %s" % id)
		check(RoomTemplates.FIGHT_IDS.has(id) and RoomTemplates.IDS.has(id), "%s is a fight room of the pool" % id)
	check(not pool.has(&"corridor_l"), "§8г.20 R-57: no L corridor (its flats' doors)")
	return true


func test_each_is_a_fight_room() -> bool:
	for id: StringName in PlaceRooms.VENTS:
		for mirrored: bool in [false, true]:
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var layout := RoomTemplates.make(id, mirrored)
			var hazards := _hazards(layout)
			check(hazards >= 2 and hazards <= 4, "%s: 2-4 hazards: %d" % [label, hazards])
			check(layout.entry_points.size() >= 3, "%s: 3 ways in or more" % label)
			check(layout.has_shaft(), "%s: the open well" % label)
			var open := false
			var half := layout.size * 0.5
			for x in range(roundi(-half.x) + 3, roundi(half.x) - 2):
				for y in range(roundi(-half.y) + 3, roundi(half.y) - 2):
					if layout.is_free(Vector2(x, y), 2.5):
						open = true
			check(open, "%s: a part open to dodge in" % label)
			# The lead (task 10): a duct has no coverings, only its steel and grates.
			if layout.surface == RoomLayout.SURFACE_DUCT:
				check(layout.floor_patches.is_empty() and layout.decor.any(func(item: Dictionary) -> bool: return item.get("kind") == "duct_ribs"), "%s: no coverings, the joints of its ducts" % label)
			else:
				# §8г.20: the bare concrete itself - its patches read as tiles.
				check(layout.floor_patches.is_empty() and not layout.decals.is_empty(), "%s: no patches, the floor's decals" % label)
			var nav := RoomNav.new(layout)
			for spawn in layout.enemy_spawns:
				check(layout.is_free(spawn, 0.7), "%s: the spawn %s is free" % [label, spawn])
				var route := nav.find_path(Vector3(spawn.x, 0.0, spawn.y), Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y))
				check(not route.is_empty(), "%s: the spawn %s reaches the hero" % [label, spawn])
	return true


## §8а.6: narrow - the ducts and the mains stand no more than 6 m from the next
## thing across; and some way between them is narrow (1.2-4 m).
func test_they_are_narrow() -> bool:
	for id: StringName in PlaceRooms.VENTS:
		var layout := RoomTemplates.make(id, false)
		var narrow := false
		var rows := 0
		for index in layout.obstacles.size():
			var kind := layout.obstacle_kind(index)
			if kind != PlaceRooms.DUCT and kind != PlaceRooms.MAINS and kind != PlaceRooms.DUCT_WALL:
				continue
			rows += 1
			var rect := layout.obstacles[index]
			for other in layout.obstacles:
				if other == rect:
					continue
				if other.position.y < rect.end.y and other.end.y > rect.position.y:
					var gap := maxf(other.position.x - rect.end.x, rect.position.x - other.end.x)
					narrow = narrow or (gap >= 1.2 and gap <= 4.0)
				if other.position.x < rect.end.x and other.end.x > rect.position.x:
					var gap := maxf(other.position.y - rect.end.y, rect.position.y - other.end.y)
					narrow = narrow or (gap >= 1.2 and gap <= 4.0)
		check(rows >= 4, "%s: its ducts or mains: %d" % [id, rows])
		check(narrow, "%s: a narrow way between them" % id)
	return true


## §8а.6: the creeps come in from an ambush nearer the hero - a vent inside the
## room (on the face of a duct), nearer his way in than the far wall.
func test_the_ambush_comes_out_inside_the_room() -> bool:
	for id: StringName in PlaceRooms.VENTS:
		for mirrored: bool in [false, true]:
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var layout := RoomTemplates.make(id, mirrored)
			var half := layout.size * 0.5
			var far := absf(layout.player_spawn.y + half.y)
			var inside := 0
			for index in layout.entry_points.size():
				var at := layout.entry_points[index]
				var on_room_wall := absf(absf(at.x) - half.x) < 0.01 or absf(absf(at.y) - half.y) < 0.01
				if layout.entry_kinds[index] == EntryPoint.KIND_VENT and not on_room_wall:
					inside += 1
					check(at.distance_to(layout.player_spawn) < far, "%s: the vent %s is nearer the hero's way in than the far wall" % [label, at])
			check(inside >= 1, "%s: a vent inside the room: %d" % [label, inside])
	return true


## §8а.6: dark - lit by their own few weak lamps, no neon of the far wall, no
## tubes on their inner walls (the ducts are no corridor's walls).
func test_they_are_dark() -> bool:
	for id: StringName in PlaceRooms.VENTS:
		var layout := RoomTemplates.make(id, false)
		check(not layout.neon, "%s: no neon" % id)
		check(not layout.obstacle_kinds.has(CorridorTemplate.WALL), "%s: no wall that takes tubes" % id)
		var energy := 0.0
		var lamps := 0
		for item in layout.decor:
			if item.get("kind") == "lamp":
				lamps += 1
				energy += float(item.get("energy", 7.0))
		check(lamps >= 2 and energy <= DARK_ENERGY, "%s: a few weak lamps: %d, %.1f" % [id, lamps, energy])
	return true
