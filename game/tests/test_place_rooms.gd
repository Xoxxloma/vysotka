## The rooms of task 4 made as places (PlaceRooms: kitchen_v2, pillar_hall_v2,
## gallery_v2): each is a fight room with 2-4 hazards, covers, a narrow way, 3
## ways in or more, an open middle, its landmark, patches on its floor and
## decals; the kitchen has its breach and its gas, the hall its windows, the
## gallery its edge with the broken railing and its pits; set 3 fights in them.
extends TestCase

const OPEN_RADIUS := 3.0
## The open middle beside the large island (R-75: the kitchen's is north of it):
## a point this near the room's middle free OPEN_RADIUS round.
const OPEN_NEAR := 2.0
## Task 13 (§8д.5): the landmarks the templates keep - the hall's stage, the
## gallery's scaffolding; the kitchen's stoves and barricade went to its
## assemblies (an assembly of the kitchen's own theme, R-75).
const LANDMARKS: Dictionary[StringName, String] = {
	&"kitchen_v2": "kit:kitchen_", &"pillar_hall_v2": "kit:stage", &"gallery_v2": "scaffold",
}


static func _hazards(layout: RoomLayout) -> int:
	return layout.panels.size() + layout.pipes.size() + layout.hatches.size() + layout.barrels.size() + layout.drops.size()


## A point within OPEN_NEAR of the middle with OPEN_RADIUS free round it.
static func _open_middle(layout: RoomLayout) -> bool:
	for x in range(-4, 5):
		for y in range(-4, 5):
			var at := Vector2(x, y) * 0.5
			if at.length() <= OPEN_NEAR and layout.is_free(at, OPEN_RADIUS):
				return true
	return false


static func _gap_narrow(layout: RoomLayout) -> bool:
	var half := layout.size * 0.5
	for rect in layout.obstacles:
		var gaps: Array[float] = [rect.position.x + half.x, half.x - rect.end.x, rect.position.y + half.y, half.y - rect.end.y]
		for other in layout.obstacles:
			if other == rect:
				continue
			if other.position.y < rect.end.y and other.end.y > rect.position.y:
				gaps.append(maxf(other.position.x - rect.end.x, rect.position.x - other.end.x))
			if other.position.x < rect.end.x and other.end.x > rect.position.x:
				gaps.append(maxf(other.position.y - rect.end.y, rect.position.y - other.end.y))
		# Task 5, rule 8: a way is 3 m at least; a narrow one is up to 4 m.
		for gap in gaps:
			if gap >= 1.2 and gap <= 4.0:
				return true
	return false


func test_each_place_is_a_fight_room_as_the_rules_ask() -> bool:
	for id in PlaceRooms.IDS:
		if PlaceRooms.CORRIDORS.has(id) or PlaceRooms.VENTS.has(id):
			continue
		check(RoomTemplates.FIGHT_IDS.has(id) and RoomTemplates.IDS.has(id), "%s is a fight room of the pool" % id)
		for mirrored: bool in [false, true]:
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var layout := RoomTemplates.make(id, mirrored)
			var hazards := _hazards(layout)
			check(hazards >= 2 and hazards <= 4, "%s: §2.16 2-4 hazards: %d" % [label, hazards])
			check(layout.obstacles.size() >= 3, "%s: covers: %d" % [label, layout.obstacles.size()])
			check(_gap_narrow(layout), "%s: a narrow way" % label)
			check(layout.entry_points.size() >= 3, "%s: 3 ways in or more: %d" % [label, layout.entry_points.size()])
			check(_open_middle(layout), "%s: an open middle for dodging" % label)
			check(layout.has_shaft(), "%s: the lift shaft" % label)
			# §8г.3 (the author, 11 Dec: the worn floor's patches on the open floor): none under a thing; the litter stays.
			check(_patches_open(layout) and not layout.decals.is_empty(), "%s: §8г.3 no patch under a thing, the floor's litter" % label)
			var landmark := false
			for index in layout.obstacles.size():
				if String(layout.obstacle_kind(index)).contains(LANDMARKS[id]):
					landmark = true
			check(landmark, "%s: task 4: its landmark (%s)" % [label, LANDMARKS[id]])
			var nav := RoomNav.new(layout)
			for spawn in layout.enemy_spawns:
				check(layout.is_free(spawn, 0.7), "%s: the spawn %s is free" % [label, spawn])
				var route := nav.find_path(Vector3(spawn.x, 0.0, spawn.y), Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y))
				check(not route.is_empty(), "%s: the spawn %s reaches the hero" % [label, spawn])
			var again := RoomTemplates.make(id, mirrored)
			check(again.obstacles == layout.obstacles and again.entry_points == layout.entry_points, "%s: the same in every run" % label)
	return true


func test_the_kitchen_the_hall_and_the_gallery_have_their_own_things() -> bool:
	var kitchen := RoomTemplates.make(PlaceRooms.KITCHEN, false)
	check(kitchen.entry_kinds.has(EntryPoint.KIND_BREACH), "the kitchen: the breach into the room next door")
	check_eq(kitchen.gas.size(), 2, "its gas cylinders by the walls")
	# Task 13 (R-75): its stoves are an assembly of its own theme, on any seed.
	for seed in 6:
		var dressed := RoomTemplates.make(PlaceRooms.KITCHEN, seed % 2 == 1, null, seed)
		check(dressed.assemblies.any(func(row: Dictionary) -> bool: return row["theme"] == Assemblies.KITCHEN), "seed %d: an assembly of the kitchen: %s" % [seed, dressed.assemblies.map(func(row: Dictionary) -> StringName: return row["name"])])
	# Rules §8г.6: no washing on lines in any room, plain or mirrored.
	for id in RoomTemplates.IDS:
		for mirrored: bool in [false, true]:
			var room := RoomTemplates.make(id, mirrored)
			check(not room.decor.any(func(item: Dictionary) -> bool: return item.get("kind") == "laundry"), "§8г.6 no washing in %s%s" % [id, " mirrored" if mirrored else ""])
	var hall := RoomTemplates.make(PlaceRooms.HALL, false)
	check(hall.decor.any(func(item: Dictionary) -> bool: return item.get("kind") == "windows"), "the hall: a wall with windows")
	check(hall.obstacle_kinds.has(&"kit:stage"), "its stage")
	var widths := {}
	for index in hall.obstacles.size():
		if hall.obstacle_kind(index) == RoomTemplates.PILLAR:
			widths[snappedf(hall.obstacles[index].size.x, 0.1)] = true
	# (Task 27, §5: one size of column a room - the different ones were the author's bug.)
	check_eq(widths.size(), 1, "columns of one thickness")
	var gallery := RoomTemplates.make(PlaceRooms.GALLERY, false)
	check(gallery.drops.size() >= 2, "the gallery: its edge and pits")
	# 31.9c (rules §8ял.9, the author): its near edge fallen through to the floor below -
	# no railing over the city, no city's light; the drops as they were.
	check_eq(gallery.drops[0], Rect2(-18.0, 6.0, 36.0, 2.0), "31.9c the edge's drop as it was")
	check(gallery.decor.any(func(item: Dictionary) -> bool: return item.get("kind") == "fallen_edge" and item.get("edge") == gallery.drops[0]), "31.9c its fallen edge over the drop")
	check(not gallery.decor.any(func(item: Dictionary) -> bool: return item.get("kind") == "outside_light" or item.get("kind") == "railing"), "31.9c no city's light, no railing")
	return true


## The variants of the corridor (task 4): fight rooms with 2-4 hazards, 3 ways
## in or more, a narrow way, an open part to dodge in (no open middle: it is a
## corridor), no patches under its islands (§8г.3); the L its fallen slab at the turn, the one
## with the kitchen its wall with two doorways, the T its stairwell (a drop).
func test_the_variants_of_the_corridor() -> bool:
	for id in PlaceRooms.CORRIDORS:
		check(RoomTemplates.FIGHT_IDS.has(id), "%s is a fight room" % id)
		for mirrored: bool in [false, true]:
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var layout := RoomTemplates.make(id, mirrored)
			var hazards := _hazards(layout)
			check(hazards >= 2 and hazards <= 4, "%s: 2-4 hazards: %d" % [label, hazards])
			check(layout.entry_points.size() >= 3, "%s: 3 ways in or more" % label)
			check(_gap_narrow(layout), "%s: a narrow way" % label)
			var open := false
			var half := layout.size * 0.5
			for x in range(roundi(-half.x) + 3, roundi(half.x) - 2):
				for y in range(roundi(-half.y) + 3, roundi(half.y) - 2):
					if layout.is_free(Vector2(x, y), 2.5):
						open = true
			check(open, "%s: an open part to dodge in" % label)
			# §8г.3: no patch under a thing (test_islands holds the rest of them).
			check(_patches_open(layout), "%s: §8г.3 no patch under a thing" % label)
			var nav := RoomNav.new(layout)
			for spawn in layout.enemy_spawns:
				var route := nav.find_path(Vector3(spawn.x, 0.0, spawn.y), Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y))
				check(not route.is_empty(), "%s: the spawn %s reaches the hero" % [label, spawn])
	check(RoomTemplates.make(PlaceRooms.CORRIDOR_L).obstacle_kinds.has(&"kit:collapse"), "the L: the slab fallen at the turn")
	var walls := 0
	for kind in RoomTemplates.make(PlaceRooms.CORRIDOR_KITCHEN).obstacle_kinds:
		if kind == PlaceRooms.WALL:
			walls += 1
	check_eq(walls, 3, "the corridor and its kitchen: a wall of three pieces, two doorways")
	check_eq(RoomTemplates.make(PlaceRooms.CORRIDOR_T).drops.size(), 1, "the T: its stairwell")
	return true


## Item 5 of the autonomous run: a tier of six rooms in set 3 - the kitchen,
## the hall, the gallery and the three variants of the corridor - each once.
func test_set_3_has_a_tier_of_six_rooms_each_once() -> bool:
	Tuning.add_modifier(&"test_place_rooms", &"level/rooms", Tuning.Op.SET, 6.0)
	for level: int in [1, 2]:
		var templates: Array[StringName] = []
		for index in range(1, 7):
			templates.append(LevelTable.room(level, index, true, 0)["template"])
		for id: StringName in [&"kitchen_v2", &"pillar_hall_v2", &"gallery_v2", &"corridor_kitchen", &"corridor_l", &"corridor_t"]:
			check_eq(templates.count(id), 1, "level %d: %s once" % [level, id])
	Tuning.remove_modifiers(&"test_place_rooms")
	return true


func test_set_3_fights_in_the_places() -> bool:
	var seen := {}
	for level: int in [1, 2]:
		for index in range(1, 4):
			seen[LevelTable.room(level, index, true, 0)["template"]] = true
	for id in [PlaceRooms.KITCHEN, PlaceRooms.HALL, PlaceRooms.GALLERY]:
		check(seen.has(id), "set 3 fights in %s" % id)
	return true


func test_a_place_is_dressed_without_plinths_and_with_its_floor() -> bool:
	if not RoomLook.available() or ObstacleLook.scene_of("chandelier_fallen") == null:
		check(true, "no art in this clone")
		return true
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(PlaceRooms.HALL, false)
	add_node(arena)
	await physics_frames(1)
	var look := arena.get_node(^"Geometry").get_node(NodePath(RoomLook.LOOK_NAME))
	check(look.find_children("FloorPatch*", "", true, false).size() == arena.layout.floor_patches.size(), "every patch of the floor")
	# (The room's own; a kit lays its spill under itself, task 5.)
	check(look.find_children("*", "Decal", false, false).size() == arena.layout.decals.size(), "every decal")
	check(look.find_children("Window*", "", true, false).size() >= 3, "the windows")
	for index in arena.layout.obstacles.size():
		var holder := look.get_node_or_null(NodePath("Obstacle%d" % index))
		if String(arena.layout.obstacle_kind(index)).begins_with(ObstacleLook.THINGS_PREFIX):
			check(holder != null and holder.get_node_or_null(^"Plinth") == null, "obstacle %d: a thing, no plinth" % index)
	return true


## §8г.3: every patch of the worn floor (FloorWear) on open floor, its reach free.
func _patches_open(layout: RoomLayout) -> bool:
	return layout.floor_patches.all(func(patch: Dictionary) -> bool:
		var rect: Rect2 = patch["rect"]
		return layout.is_free(rect.get_center(), rect.size.length() * RoomTemplates.FLOOR_WEAR.REACH))
