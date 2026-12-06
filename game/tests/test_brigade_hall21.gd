## Rules §8у.9-11 (task 21, idea 5), slice E2: the Brigade's assembly hall (22 x
## 16 m, its middle open, four pilasters - §8у.14 - the north door, three ways in,
## no hazards, the Brigade's place reaching the hero's), tier 2's boss room with
## t2boss/brigade 1, the run's record of its fight («boss2»).
extends TestCase

const SOURCE := &"test_brigade_hall21"


func test_the_hall_22_by_16_its_middle_open_four_pilasters() -> bool:
	var layout := RoomTemplates.make(AssemblyHall.ID)
	check_eq(layout.id, AssemblyHall.ID, "§8у.9 made by its id")
	check_eq(layout.size, Vector2(22.0, 16.0), "§8у.9 about 22 x 16")
	var columns := 0
	var bounds := layout.bounds()
	for index in layout.obstacles.size():
		if layout.obstacle_kinds[index] != RoomTemplates.PILLAR:
			continue
		columns += 1
		var rect := layout.obstacles[index]
		var in_wall := is_equal_approx(rect.position.x, bounds.position.x) or is_equal_approx(rect.end.x, bounds.end.x) or is_equal_approx(rect.position.y, bounds.position.y) or is_equal_approx(rect.end.y, bounds.end.y)
		check(in_wall and minf(rect.size.x, rect.size.y) <= 0.5 + 0.001, "§8у.14 a pilaster in a wall, 0.5 m deep at most: %s" % rect)
	check_eq(columns, 4, "§8у.9 four of them")
	# §8у.14: the ways in - the north wall's door and one in each short wall.
	check_eq(layout.entry_points.size(), 3, "§8у.14 three ways in")
	var walls := {}
	for at in layout.entry_points:
		var wall := "north" if is_equal_approx(at.y, bounds.position.y) else ("west" if is_equal_approx(at.x, bounds.position.x) else ("east" if is_equal_approx(at.x, bounds.end.x) else "?"))
		walls[wall] = true
		check(layout.doors[0].distance_to(at) >= 3.0, "off the way out: %s" % at)
	check_eq(walls.keys().size(), 3, "§8у.14 north, west, east: %s" % [walls.keys()])
	check(not walls.has("?"), "each on its wall")
	var middle := Rect2(-5.0, -3.5, 10.0, 7.0)
	for rect in layout.obstacles:
		check(not rect.intersects(middle), "§8у.9 its middle open (the formations'): %s" % rect)
	check(layout.gas.is_empty() and layout.hatches.is_empty() and layout.drops.is_empty() and layout.shaft.size == Vector2.ZERO, "§8у.9 no hazards: the formation is the danger")
	check_eq(layout.doors.size(), 1, "one door")
	check(not layout.doors.is_empty() and is_equal_approx(layout.doors[0].y, -8.0), "in the north wall")
	check(layout.is_free(layout.player_spawn, 0.6), "the hero's place free")
	check(layout.is_free(layout.enemy_spawns[0], 0.9), "the Brigade's place free")
	var nav := RoomNav.new(layout)
	var way := nav.find_path(Vector3(layout.enemy_spawns[0].x, 0.0, layout.enemy_spawns[0].y), Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y))
	check(not way.is_empty(), "the Brigade's place reaches the hero's")
	for rect in layout.obstacles:
		check(layout.bounds().encloses(rect), "inside its walls: %s" % rect)
	return true


func test_tier_two_s_boss_room_the_hall_with_the_brigade() -> bool:
	Tuning.add_modifier(SOURCE, &"t2boss/brigade", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/structure", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/tiers", Tuning.Op.SET, 2.0)
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	MetaPerks.open_tier(2)
	var arena := Arena.new()
	add_node(arena)
	var player := CharacterBody3D.new()
	var health := Health.new()
	health.name = "Health"
	health.max_hp = 100.0
	player.add_child(health)
	add_node(player)
	var waves := WaveDirector.new()
	add_node(waves)
	var director := RunDirector.new()
	add_node(director)
	director.setup(arena, player, waves)
	director.begin(4141)
	await physics_frames(3)
	director.call(&"_enter_tier", 2, true)
	await physics_frames(5)
	check_eq(director.room_info().get("template"), AssemblyHall.ID, "§8у.9 tier 2's boss room: the assembly hall")
	return true


func test_the_run_s_record_of_its_fight() -> bool:
	var record := RunLog.new()
	var tier: Dictionary = record.call(&"_new_tier")
	check(tier.has("boss2"), "§8у.11 a record of the Brigade's fight")
	if tier.has("boss2"):
		for key in ["fight_sec", "phase_sec", "phase_reached", "plan_peak", "rushes", "hero_damage", "torn", "won"]:
			check((tier["boss2"] as Dictionary).has(key), "§8у.11 %s" % key)
		check((tier["boss2"]["hero_damage"] as Dictionary).has("chain") and (tier["boss2"]["hero_damage"] as Dictionary).has("other"), "the hero's damage by the chain and the rest")
	record.free()
	return true


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	super()
