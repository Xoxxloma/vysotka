## Task 5 §1, the rules of laying the rooms out with kits (tasks/05_items.md):
## groups of things (Kit) that load, ways of at least 3 m for the fight (rule 8),
## two or three bearing covers in the open part of each room (rules 2a), the
## things that break marked for game-developer's Breakables, a stand-in box for
## a thing whose model has not come yet. Task 13 (§8д.3, R-75): the rooms as
## the run makes them - set with their assemblies, on several seeds.
extends TestCase

## Rule 8: a way for the fight is at least this wide.
const WAY := 3.0
## The open part: this far from the walls at least.
const OPEN_FROM_WALL := 2.0
const SEEDS := 4


func _layouts() -> Array[RoomLayout]:
	var out: Array[RoomLayout] = []
	for id in PlaceRooms.IDS:
		for seed in SEEDS:
			out.append(RoomTemplates.make(id, false, null, seed))
			out.append(RoomTemplates.make(id, true, null, seed))
	return out


func test_every_kit_a_room_names_is_there() -> bool:
	for layout in _layouts():
		for index in layout.obstacles.size():
			var kind := String(layout.obstacle_kind(index))
			if kind.begins_with(PlaceRooms.KIT_PREFIX):
				check(Kit.scene_of(kind.trim_prefix(PlaceRooms.KIT_PREFIX)) != null, "%s: kit %s" % [layout.id, kind])
		for item in layout.decor:
			if item.get("kind") == "kit":
				check(Kit.scene_of(String(item["kit"])) != null, "%s: kit %s" % [layout.id, item["kit"]])
	return true


func test_the_ways_of_the_fight_are_at_least_3_m_wide() -> bool:
	for layout in _layouts():
		# A body WAY wide gets from the hero's way in to every door out and to
		# the front of every way in of the enemies.
		# (A little narrower than half of it: the nav's cells are 0.5 m.)
		var wide := RoomNav.new(layout, WAY * 0.5 - 0.15)
		var from := Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y)
		var targets: Array[Vector2] = []
		for door in layout.doors:
			targets.append(door + layout.inward_normal(door) * 1.5)
		for way in layout.entry_points:
			targets.append(way + layout.inward_normal(way) * 1.5)
		for target in targets:
			var path := wide.find_path(from, Vector3(target.x, 0.0, target.y))
			var reached := not path.is_empty() and Vector2(path[-1].x, path[-1].z).distance_to(target) < WAY
			check(reached, "§1 rule 8, %s: a 3 m way from the way in to %s" % [layout.id, target])
	return true


func test_each_room_has_two_or_three_bearing_covers_in_its_open_part() -> bool:
	for layout in _layouts():
		var bearing := 0
		var inner := layout.bounds().grow(-OPEN_FROM_WALL)
		for index in layout.obstacles.size():
			var rect := layout.obstacles[index]
			if layout.obstacle_kind(index) == PlaceRooms.WALL:
				continue
			# (§2a.7: its middle in the open part, as QA's test_qa_break counts.)
			if layout.obstacle_break(index) == RoomLayout.BREAK_BEARING and inner.has_point(rect.get_center()):
				bearing += 1
		check(bearing >= 2, "rules 2a, %s: %d bearing covers in the open part" % [layout.id, bearing])
	return true


func test_covers_break_and_the_landmarks_do_not() -> bool:
	for layout in _layouts():
		var covers := 0
		for index in layout.obstacles.size():
			var kind := String(layout.obstacle_kind(index))
			if layout.obstacle_break(index) == RoomLayout.BREAK_COVER:
				covers += 1
			if kind == "props:chandelier_fallen" or kind.ends_with("stage") or kind == String(RoomTemplates.PILLAR) or kind == String(PlaceRooms.SCAFFOLD):
				check_eq(layout.obstacle_break(index), RoomLayout.BREAK_BEARING, "§3 %s: %s is bearing" % [layout.id, kind])
		check(covers >= Assemblies.MIN_BREAKING, "§3 R-75 %s: covers that break: %d" % [layout.id, covers])
	return true


func test_a_kit_marks_its_breaking_things_and_stands_in_for_a_missing_model() -> bool:
	var kit := Kit.make("dining_table", 7)
	check(kit != null, "control: the kit loads")
	add_node(kit)
	check_eq(kit.block, Vector2(1.3, 0.9), "its block")
	check_eq(kit.break_class, RoomLayout.BREAK_COVER, "a dinner table is a cover")
	var small := 0
	for node in kit.find_children("*", "Node3D", true, false):
		var item := node as KitItem
		if item == null or not item.visible:
			continue
		if item.break_class == RoomLayout.BREAK_SMALL:
			small += 1
			check(item.is_in_group(KitItem.GROUP) and item.get_meta(KitItem.META) == RoomLayout.BREAK_SMALL, "§3 %s is marked for Breakables" % item.name)
		check(item.get_child_count() == 1, "%s is drawn" % item.name)
	check(small >= 2, "§3 small things that break round the table: %d" % small)
	# A thing whose model has not come is a grey box of its size.
	var missing := KitItem.new()
	missing.prop = "no_such_prop_yet"
	missing.size = Vector3(0.4, 0.6, 0.3)
	add_node(missing)
	var rng := RandomNumberGenerator.new()
	check(missing.dress(rng), "control: it is there")
	var box := missing.get_child(0) as MeshInstance3D
	check(box != null and (box.mesh as BoxMesh).size == Vector3(0.4, 0.6, 0.3), "a stand-in box of its size")
	return true


func test_the_same_kit_varies_by_its_seed() -> bool:
	var seen: Dictionary = {}
	for seed in 12:
		var kit := Kit.make("dining_table", seed)
		var shown: Array[String] = []
		for node in kit.find_children("*", "Node3D", true, false):
			var item := node as KitItem
			if item != null and item.visible:
				shown.append("%s@%.2f" % [item.name, item.rotation.y])
		seen[",".join(shown)] = true
		kit.free()
	check(seen.size() >= 6, "§1 a kit used again is not the same: %d different of 12" % seen.size())
	return true

## The soak bot was wedged between a row of seats and the near curb (1.15 m):
## an obstacle by a wall stands against it or leaves a way of 1.6 m at least.
## (§8г.4: an island's front row stands off the wall its back row stands on - the island as a whole.)
func test_no_trap_between_an_obstacle_and_a_wall() -> bool:
	for layout in _layouts():
		var half := layout.size * 0.5
		for index in layout.obstacles.size():
			if layout.obstacle_kind(index) == PlaceRooms.WALL:
				continue
			var island := layout.island_of(index)
			var rect := layout.island_rect(island) if island >= 0 else layout.obstacles[index]
			for gap: float in [rect.position.x + half.x, half.x - rect.end.x, rect.position.y + half.y, half.y - rect.end.y]:
				check(gap < 0.5 or gap >= 1.6, "%s: obstacle %d %s leaves a trap of %.2f m to a wall" % [layout.id, index, layout.obstacle_kind(index), gap])
	return true


## The three layers of time (art bible §1): in every room a group of the future
## and a sign of the Housekeeper (its eye or its terminal). Task 13: an
## assembly with the things of 2146 is a group of the future (Assemblies.FUTURE).
func test_every_room_has_the_future_and_the_housekeeper() -> bool:
	# §8г.20 (R-58): in a duct the future is its cables' LED strip.
	const FUTURE: Array[String] = ["family_corner_tv", "dive_seat", "wall_neon", "wall_notice", "wall_cables"]
	for layout in _layouts():
		var kits: Array[String] = []
		for index in layout.obstacles.size():
			kits.append(String(layout.obstacle_kind(index)).trim_prefix(PlaceRooms.KIT_PREFIX))
		for item in layout.decor:
			if item.get("kind") == "kit":
				kits.append(String(item["kit"]))
		check(kits.any(func(k: String) -> bool: return FUTURE.has(k) or Assemblies.FUTURE.has(k)), "%s: a group of the future" % layout.id)
		check(kits.any(func(k: String) -> bool: return k.begins_with("upravdom_")), "%s: a sign of the Housekeeper" % layout.id)
	return true


## §8е.6 (R-67): the Housekeeper's eye is his sign in every room - the rest
## room too, plain and mirrored, on a wall clear of its hatch and its ways in.
func test_the_rest_room_has_the_housekeepers_eye() -> bool:
	for mirrored: bool in [false, true]:
		var layout := RoomTemplates.make(RoomTemplates.TIER_REST, mirrored)
		var eyes := layout.decor.filter(func(item: Dictionary) -> bool: return item.get("kit", "") == "upravdom_eye")
		check_eq(eyes.size(), 1, "§8е.6 the rest room%s: the Housekeeper's eye" % (" mirrored" if mirrored else ""))
		for eye: Dictionary in eyes:
			var at: Vector2 = eye["at"]
			check(absf(absf(at.y) - layout.size.y * 0.5) < 0.1 or absf(absf(at.x) - layout.size.x * 0.5) < 0.1, "on a wall: %s" % at)
			for hatch in layout.hatches:
				check(hatch.grow(0.8).has_point(at) == false, "off the hatch %s" % hatch)
			for way in layout.entry_points:
				check(way.distance_to(at) >= 1.5, "off the way in %s" % way)
			for hazard in Array(layout.panels) + Array(layout.pipes):
				check((hazard as Vector2).distance_to(at) >= 1.5, "off the hazard %s" % hazard)
	return true
