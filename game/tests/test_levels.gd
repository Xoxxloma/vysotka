extends TestCase

## Nav radius of the widest enemy that walks a level: the heavy and the mini-boss
## with the margin enemies add to their body.
const WIDE_AGENT := 1.0
## The widest body that stands at a post.
const BODY := 0.85


static func _tiny(rows: PackedStringArray) -> LevelDef:
	var level := LevelDef.new()
	level.id = &"tiny"
	level.rows = rows
	level.place("1", "Комната", RoomHall.ROOM, [RunPlanner.RAIDER])
	return level


func test_every_level_builds_without_problems() -> bool:
	check(LevelDb.IDS.size() >= 1, "the game has levels")
	for id in LevelDb.IDS:
		var level := LevelDb.find(id)
		check(level != null, "level %s exists" % id)
		check_eq(level.id, id, "level %s knows its id" % id)
		var problems := LevelBuilder.check(level)
		check(problems.is_empty(), "level %s: %s" % [id, "; ".join(problems)])
	return true


func test_levels_go_down_one_floor_at_a_time() -> bool:
	var number := RunPlanner.FIRST_FLOOR
	for id in LevelDb.IDS:
		check_eq(LevelDb.find(id).number, number, "level %s is floor %d" % [id, number])
		number -= 1
	return true


func test_every_group_has_a_post_for_each_enemy() -> bool:
	for id in LevelDb.IDS:
		var level := LevelDb.find(id)
		var layout := LevelBuilder.build(level)
		var index := 0
		for label in level.places:
			var place := level.places[label]
			var posts := layout.halls[index].enemy_spawns.size()
			check(posts >= place.group.size() or place.group.is_empty(),
				"%s `%s`: %d enemies on %d posts" % [id, place.title, place.group.size(), posts])
			check(not place.title.is_empty(), "%s: place %s has a title" % [id, label])
			index += 1
	return true


func test_every_post_can_reach_the_start_and_the_exits() -> bool:
	for id in LevelDb.IDS:
		var layout := LevelBuilder.build(LevelDb.find(id))
		check(not layout.exits.is_empty(), "%s has a way out" % id)
		check(layout.is_free(layout.player_spawn, WIDE_AGENT), "%s: the start is free" % id)
		var goals: Array[Vector2] = [layout.player_spawn]
		for spot in layout.exits:
			# In front of the lift doors, or on the slab.
			goals.append(spot.position + spot.facing * 1.5)
		if layout.hot_hall >= 0:
			goals.append(layout.hot_spawn)
		for radius: float in [0.45, WIDE_AGENT]:
			var nav := RoomNav.new(layout, radius)
			for post in layout.enemy_spawns:
				check(layout.is_free(post, BODY), "%s: post %s is too close to a wall" % [id, post])
				for goal in goals:
					var path := nav.find_path(Vector3(post.x, 0.0, post.y), Vector3(goal.x, 0.0, goal.y))
					check(not path.is_empty(), "%s: no way from post %s to %s for radius %.2f" % [id, post, goal, radius])
	return true


func test_the_start_wakes_nobody() -> bool:
	for id in LevelDb.IDS:
		var level := LevelDb.find(id)
		var layout := LevelBuilder.build(level)
		var index := 0
		for label in level.places:
			if not level.places[label].group.is_empty():
				check(not layout.halls[index].rect.has_point(layout.player_spawn),
					"%s: the player starts inside the room of a group (%s)" % [id, level.places[label].title])
			index += 1
	return true


func test_every_doorway_is_two_tiles_wide() -> bool:
	for id in LevelDb.IDS:
		var level := LevelDb.find(id)
		for row in level.rows.size():
			for col in level.rows[row].length():
				if level.rows[row][col] != LevelBuilder.DOOR:
					continue
				var wide := false
				for side in LevelBuilder.SIDES:
					var next: Vector2i = Vector2i(col, row) + side
					if next.y >= 0 and next.y < level.rows.size() and next.x >= 0 \
							and next.x < level.rows[next.y].length() \
							and level.rows[next.y][next.x] == LevelBuilder.DOOR:
						wide = true
				check(wide, "%s: the doorway at (%d, %d) is one tile wide" % [id, col, row])
	return true


func test_loudspeakers_face_a_free_floor() -> bool:
	for id in LevelDb.IDS:
		var layout := LevelBuilder.build(LevelDb.find(id))
		check_eq(layout.speaker_normals.size(), layout.speakers.size(), "%s: a normal for every loudspeaker" % id)
		for index in layout.speakers.size():
			var front := layout.speakers[index] + layout.speaker_normal(index) * 1.3
			check(layout.is_free(front, 0.5), "%s: loudspeaker %d has no floor in front" % [id, index])
			check(layout.speaker_normal(index).y >= 0.0, "%s: loudspeaker %d faces away from the camera" % [id, index])
	return true


func test_floor_50_is_what_the_design_says() -> bool:
	var level := LevelDb.find(&"floor_50")
	var layout := LevelBuilder.build(level)
	check_eq(layout.size, Vector2(76.0, 52.0), "38 x 26 tiles of two metres")
	check_eq(layout.halls.size(), 7, "seven places")
	check_eq(level.enemy_count(), 22, "twenty-two enemies")
	check_eq(layout.exits.size(), 1, "one way out")
	check_eq(layout.exits[0].kind, ExitSpot.LIFT, "the lift")
	check_eq(layout.exits[0].facing, Vector2(1.0, 0.0), "its doors look east, into the lift hall")
	check_eq(layout.hot_hall, -1, "nobody falls onto the first floor")
	check(layout.speakers.is_empty(), "no snitch, no loudspeakers")
	check_eq(layout.halls[0].kind, RoomHall.STAIRS, "the first place is the stairs")
	check(layout.halls[0].rect.has_point(layout.player_spawn), "and the player starts there")
	check_eq(layout.halls[6].kind, RoomHall.LIFT, "the last one is the lift hall")
	check_eq(layout.obstacle_kinds.size(), layout.obstacles.size(), "every obstacle has a kind")
	return true


func test_posts_are_listed_in_reading_order() -> bool:
	var level := _tiny(PackedStringArray([
		"1..e.e",
		"S.....",
		".e...e",
	]))
	var layout := LevelBuilder.build(level)
	var posts := layout.halls[0].enemy_spawns
	check_eq(posts.size(), 4, "four posts")
	# 6 x 3 tiles: x from -6 to 6, z from -3 to 3.
	check_eq(posts[0], Vector2(1.0, -2.0), "top row, left first")
	check_eq(posts[1], Vector2(5.0, -2.0), "then right")
	check_eq(posts[2], Vector2(-3.0, 2.0), "then the bottom row")
	check_eq(posts[3], Vector2(5.0, 2.0), "left to right again")
	return true


func test_walls_merge_into_few_obstacles_and_stay_solid() -> bool:
	var level := _tiny(PackedStringArray([
		"1.e.##",
		"S...##",
		"..o.##",
	]))
	var layout := LevelBuilder.build(level)
	check_eq(layout.obstacles.size(), 2, "one block of wall and one pillar")
	check_eq(layout.obstacles[0], Rect2(2.0, -3.0, 4.0, 6.0), "the wall is one rectangle")
	check_eq(layout.obstacle_kind(0), RoomLayout.KIND_WALL, "a wall")
	check_eq(layout.obstacle_kind(1), RoomLayout.KIND_PROP, "a pillar")
	check(not layout.is_free(Vector2(4.0, 0.0), 0.4), "nobody stands inside the wall")
	check(not layout.is_free(Vector2(-1.0, 2.0), 0.4), "nor inside the pillar")
	check(not layout.is_free(Vector2(1.8, 0.0), 0.4), "nor too close to the wall")
	check(layout.is_free(Vector2(-3.0, 0.0), 0.4), "the floor is free")
	return true


func test_indexed_layout_answers_like_a_plain_one() -> bool:
	var layout := LevelBuilder.build(LevelDb.find(&"floor_50"))
	var plain := RoomLayout.new()
	plain.size = layout.size
	plain.obstacles = layout.obstacles
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var differences := 0
	for i in 4000:
		var point := Vector2(rng.randf_range(-40.0, 40.0), rng.randf_range(-28.0, 28.0))
		var radius := rng.randf_range(0.2, 1.2)
		if layout.is_free(point, radius) != plain.is_free(point, radius):
			differences += 1
	check_eq(differences, 0, "the index changes no answer")
	return true


func test_place_rectangle_wakes_only_its_own_room() -> bool:
	var level := _tiny(PackedStringArray([
		"1..e#...",
		"....+..S",
		"....+...",
		"....#...",
	]))
	var layout := LevelBuilder.build(level)
	check(LevelBuilder.check(level).is_empty(), "the level is fine: %s" % "; ".join(LevelBuilder.check(level)))
	check_eq(layout.halls[0].rect, Rect2(-8.0, -4.0, 8.0, 8.0), "the room is its four columns")
	check(not layout.halls[0].rect.has_point(Vector2(1.0, -1.0)), "the doorway is outside it")
	check(not layout.halls[0].rect.has_point(layout.player_spawn), "and so is the corridor")
	return true


func test_lift_and_marks_are_read_from_the_map() -> bool:
	var level := _tiny(PackedStringArray([
		"##########",
		"#1..p...e#",
		"L.......X#",
		"L...F...S#",
		"##########",
	]))
	check(LevelBuilder.check(level).is_empty(), "the level is fine: %s" % "; ".join(LevelBuilder.check(level)))
	var layout := LevelBuilder.build(level)
	check_eq(layout.exits.size(), 2, "a lift and a hole")
	var lift: ExitSpot = null
	var hole: ExitSpot = null
	for spot in layout.exits:
		if spot.kind == ExitSpot.LIFT:
			lift = spot
		else:
			hole = spot
	# 10 x 5 tiles: x from -10 to 10, z from -5 to 5.
	check_eq(lift.facing, Vector2(1.0, 0.0), "the cabin opens to the east")
	check_eq(lift.position, Vector2(-8.0, 1.0), "the door line is the east edge of the cabin")
	check_eq(hole.position, Vector2(7.0, 0.0), "the slab is its tile")
	check_eq(layout.speakers.size(), 1, "one loudspeaker")
	check_eq(layout.speakers[0], Vector2(-1.0, -3.0), "on the wall to the north of its tile")
	check_eq(layout.speaker_normal(0), Vector2(0.0, 1.0), "looking south, at the camera")
	check_eq(layout.hot_hall, 0, "the landing place is in the room")
	check_eq(layout.hot_spawn, Vector2(-1.0, 2.0), "where the map says")
	check_eq(layout.player_spawn, Vector2(7.0, 2.0), "the start")
	return true


func test_builder_names_what_is_wrong() -> bool:
	var cases: Dictionary[String, PackedStringArray] = {
		"row 1 is": PackedStringArray(["1.S.", "..e"]),
		"exactly one start": PackedStringArray(["1.e.", "...."]),
		"stands in a corridor": PackedStringArray(["1.e+.e", "S..+.."]),
		"does not describe": PackedStringArray(["1.e+2.", "S..+.."]),
		"does not have": PackedStringArray(["...e", "S..."]),
		"no enemy post": PackedStringArray(["1...", "S..."]),
		"no wall to the north": PackedStringArray(["1.e.", ".p..", "S..."]),
		"two tiles side by side": PackedStringArray(["#L##", "1.e.", "S..."]),
		"open to exactly one side": PackedStringArray(["1.e.", "#LL#", "S..."]),
		"doors face north": PackedStringArray(["1.eS", "#LL#"]),
		"is not a rectangle": PackedStringArray(["1.e.", "S+#.", "...."]),
		"landing place must lie": PackedStringArray(["1.e+F.", "S..+.."]),
	}
	for expected in cases:
		var problems := "; ".join(LevelBuilder.check(_tiny(cases[expected])))
		check(problems.contains(expected), "expected `%s`, got `%s`" % [expected, problems])
	return true


func test_planner_turns_levels_into_floors() -> bool:
	var floors := RunPlanner.plan(42, 1.0, true, true)
	check_eq(floors.size(), LevelDb.IDS.size(), "one floor per level")
	for index in floors.size():
		var plan := floors[index]
		var level := LevelDb.find(LevelDb.IDS[index])
		check(plan.is_level() and plan.is_big(), "floor %d is a level" % plan.number)
		check_eq(plan.level_id, level.id, "it knows which")
		check_eq(plan.number, level.number, "its number")
		check_eq(plan.title, level.title, "its title")
		check_eq(plan.groups.size(), level.places.size(), "a group for every place")
		check_eq(plan.enemy_count(), level.enemy_count(), "every enemy of the level")
		check_eq(plan.start_hall, -1, "nobody is awake at the start")
		check(not plan.is_boss, "no boss floor")
		check(not plan.carriers.is_empty(), "a level has a carrier")
		check_eq(plan.carrier_slots.size(), plan.carriers.size(), "a slot for every carrier")
		check_eq(plan.carrier_notes.size(), plan.carriers.size(), "and a line about him")
		for entry in plan.carriers.size():
			var group: Array = plan.groups[plan.carriers[entry]]
			check(plan.carrier_slots[entry] < group.size(), "the carrier is one of his group")
			check(group[plan.carrier_slots[entry]] != RunPlanner.SNITCH, "and not the snitch")
			check(not plan.carrier_notes[entry].is_empty(), "the carrier has a name")
		check_eq(plan.make_layout().halls.size(), level.places.size(), "the layout has the places of the level")
	check_eq(RunPlanner.describe(RunPlanner.plan(42, 1.0, true, true)), RunPlanner.describe(floors), "same seed, same run")
	var other := RunPlanner.plan(43, 1.0, true, true)
	check(other[0].seed != floors[0].seed, "the seed still feeds the floor's random streams")
	check_eq(RunPlanner.plan(42, 1.0, true, false).size(), RunPlanner.floor_count(), "without levels the run is planned as before")
	return true


func test_levels_with_a_snitch_have_loudspeakers_and_a_crew() -> bool:
	for id in LevelDb.IDS:
		var level := LevelDb.find(id)
		var layout := LevelBuilder.build(level)
		var snitch_hall := -1
		var index := 0
		for label in level.places:
			if level.places[label].group.has(RunPlanner.SNITCH):
				snitch_hall = index
			index += 1
		if snitch_hall < 0:
			check(layout.speakers.is_empty(), "%s: loudspeakers without a snitch" % id)
			continue
		check(not layout.speakers.is_empty(), "%s: a snitch needs a loudspeaker" % id)
		check(not level.call_crew.is_empty(), "%s: the level says who comes on a call" % id)
		for speaker in layout.speakers:
			check(not layout.halls[snitch_hall].rect.grow(0.5).has_point(speaker),
				"%s: a loudspeaker hangs in the snitch's own room" % id)
		var plan := RunPlanner.plan(1, 1.0, true, true)[LevelDb.IDS.find(id)]
		check_eq(plan.call_crew, level.call_crew, "%s: the plan carries the crew" % id)
		check_eq(plan.snitch_hall(), snitch_hall, "%s: the plan knows where the snitch stands" % id)
	return true
