extends TestCase

const SEEDS: Array[int] = [1, 2, 3, 42, 2026, 777777, 123456789]
## Body radius of the biggest enemy (the mini-boss) plus a little slack.
const WIDEST_ENEMY_RADIUS := 0.9


func test_same_seed_gives_the_same_run() -> bool:
	for run_seed in SEEDS:
		var first := RunPlanner.describe(RunPlanner.plan(run_seed))
		var second := RunPlanner.describe(RunPlanner.plan(run_seed))
		check_eq(first, second, "seed %d is reproducible" % run_seed)
	var a := RunPlanner.plan(1)
	var b := RunPlanner.plan(1)
	for index in a.size():
		check_eq(a[index].seed, b[index].seed, "floor %d sub-seed is reproducible" % a[index].number)
	return true


func test_different_seeds_give_different_runs() -> bool:
	var seen: Dictionary[String, int] = {}
	for run_seed in SEEDS:
		seen[RunPlanner.describe(RunPlanner.plan(run_seed))] = run_seed
	check_eq(seen.size(), SEEDS.size(), "every seed produced its own sequence of floors")
	return true


func test_run_goes_from_50_to_41_with_a_boss_at_the_end() -> bool:
	var floors := RunPlanner.plan(42)
	check_eq(floors.size(), 10, "ten floors")
	check_eq(floors[0].number, 50, "starts on floor 50")
	check_eq(floors[floors.size() - 1].number, 41, "ends on floor 41")
	check_eq(floors[0].template_id, &"open", "the first floor is the open room")
	for index in floors.size():
		var floor_plan := floors[index]
		check_eq(floor_plan.number, 50 - index, "floors count down by one")
		check_eq(floor_plan.is_boss, floor_plan.number == 41, "only floor 41 is the boss floor")
	var boss := floors[floors.size() - 1]
	check_eq(boss.template_id, RoomTemplates.BOSS_ID, "boss floor uses the boss arena")
	check_eq(boss.waves.size(), 1, "the boss floor is a single wave")
	check(boss.waves[0].has(RunPlanner.MINIBOSS), "the boss wave has the mini-boss")
	return true


func test_second_half_always_has_a_heavy() -> bool:
	for run_seed in SEEDS:
		var floors := RunPlanner.plan(run_seed)
		for index in range(RunPlanner.HEAVY_GUARANTEED_FROM, floors.size() - 1):
			var last_wave: Array = floors[index].waves[floors[index].waves.size() - 1]
			check(last_wave.has(RunPlanner.HEAVY),
				"seed %d floor %d: the last wave has a heavy" % [run_seed, floors[index].number])
	return true


func test_floor_sub_seeds_are_distinct_and_streams_are_stable() -> bool:
	var floors := RunPlanner.plan(42)
	var seeds: Dictionary[int, bool] = {}
	for floor_plan in floors:
		seeds[floor_plan.seed] = true
	check_eq(seeds.size(), floors.size(), "each floor has its own sub-seed")
	var first := floors[3].rng(FloorPlan.STREAM_SPAWNS).randi()
	var again := floors[3].rng(FloorPlan.STREAM_SPAWNS).randi()
	var other := floors[3].rng(FloorPlan.STREAM_IMPLANTS).randi()
	check_eq(first, again, "a stream replays the same numbers")
	check(first != other, "streams of one floor are independent")
	return true


func test_waves_respect_budget_unlocks_and_caps() -> bool:
	for run_seed in SEEDS:
		var floors := RunPlanner.plan(run_seed)
		var previous_template := &""
		for index in floors.size():
			var floor_plan := floors[index]
			var label := "seed %d floor %d" % [run_seed, floor_plan.number]
			check(floor_plan.template_id != previous_template, "%s: room differs from the previous one" % label)
			previous_template = floor_plan.template_id
			if floor_plan.is_boss:
				continue
			var spent := 0
			check(floor_plan.waves.size() >= 2, "%s: at least two waves" % label)
			for wave in floor_plan.waves:
				check(not wave.is_empty(), "%s: no empty wave" % label)
				check(wave.size() <= RunPlanner.MAX_PER_WAVE, "%s: wave size cap" % label)
				check(wave.count(RunPlanner.SHOOTER) <= RunPlanner.MAX_SHOOTERS_PER_WAVE, "%s: shooter cap" % label)
				spent += RunPlanner.cost_of(wave)
				for id: StringName in wave:
					check(index >= RunPlanner.UNLOCK_AT[id], "%s: %s is unlocked" % [label, id])
			check(spent <= floor_plan.budget, "%s: spent %d of budget %d" % [label, spent, floor_plan.budget])
			check(spent >= floor_plan.budget - 1, "%s: budget is used (%d of %d)" % [label, spent, floor_plan.budget])
	return true


func test_difficulty_rises_floor_by_floor() -> bool:
	var floors := RunPlanner.plan(2026)
	for index in range(1, floors.size() - 1):
		check(floors[index].budget >= floors[index - 1].budget,
			"floor %d budget is not below the previous floor" % floors[index].number)
	check(floors[8].budget >= floors[0].budget * 3, "the last regular floor is at least 3x the first")
	return true


func test_budget_scale_changes_enemy_count_but_not_rooms() -> bool:
	var normal := RunPlanner.plan(42)
	var doubled := RunPlanner.plan(42, 2.0)
	var normal_enemies := 0
	var doubled_enemies := 0
	for index in normal.size():
		check_eq(doubled[index].template_id, normal[index].template_id, "floor %d keeps its room" % normal[index].number)
		check_eq(doubled[index].seed, normal[index].seed, "floor %d keeps its sub-seed" % normal[index].number)
		if not normal[index].is_boss:
			check_eq(doubled[index].budget, normal[index].budget * 2, "floor %d budget is doubled" % normal[index].number)
		normal_enemies += normal[index].enemy_count()
		doubled_enemies += doubled[index].enemy_count()
	check(doubled_enemies > normal_enemies * 3 / 2, "a doubled budget brings many more enemies (%d vs %d)" % [doubled_enemies, normal_enemies])
	check_eq(RunPlanner.describe(RunPlanner.plan(42, 2.0)), RunPlanner.describe(doubled), "a scaled plan is reproducible too")
	return true


func test_every_template_is_playable() -> bool:
	var ids: Array[StringName] = RoomTemplates.IDS.duplicate()
	ids.append(RoomTemplates.BOSS_ID)
	for id in ids:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			check(layout.is_free(layout.player_spawn, 0.6), "%s: player spawn is free" % label)
			check(layout.enemy_spawns.size() >= 5, "%s: at least five enemy spawns" % label)
			var nav := RoomNav.new(layout)
			var player := Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y)
			for point in layout.enemy_spawns:
				check(layout.is_free(point, 0.6), "%s: enemy spawn %s is free" % [label, point])
				check(point.distance_to(layout.player_spawn) >= 5.0,
					"%s: enemy spawn %s is not on top of the player" % [label, point])
				var path := nav.find_path(Vector3(point.x, 0.0, point.y), player)
				check(not path.is_empty(), "%s: enemy spawn %s can reach the player" % [label, point])
				var wide_path := nav.with_radius(WIDEST_ENEMY_RADIUS).find_path(Vector3(point.x, 0.0, point.y), player)
				check(not wide_path.is_empty(), "%s: the widest enemy can reach the player from %s" % [label, point])
	return true


func test_mirroring_flips_left_and_right() -> bool:
	var plain := RoomTemplates.make(&"split")
	var mirrored := RoomTemplates.make(&"split", true)
	check_near(mirrored.player_spawn.x, -plain.player_spawn.x, "player spawn is flipped")
	check_eq(mirrored.size, plain.size, "size is unchanged")
	check_eq(mirrored.obstacles.size(), plain.obstacles.size(), "same number of obstacles")
	check_near(mirrored.obstacles[0].get_center().x, -plain.obstacles[0].get_center().x, "obstacle is flipped")
	return true


func test_every_room_has_loudspeakers_on_a_wall_the_camera_shows() -> bool:
	for id in RoomTemplates.IDS:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			check_eq(layout.speakers.size(), 2, "%s: two loudspeakers" % label)
			for point in layout.speakers:
				var normal := layout.inward_normal(point)
				check(normal != Vector2.ZERO, "%s: loudspeaker %s is on a wall" % [label, point])
				# The wall nearest to the camera is a low curb: nothing can hang on it.
				check(normal != Vector2(0.0, -1.0), "%s: loudspeaker %s is not on the near wall" % [label, point])
				var body := point + normal * RoomLayout.SPEAKER_DEPTH * 0.5
				check(layout.is_free(body, RoomLayout.SPEAKER_DEPTH * 0.5 - 0.01),
					"%s: loudspeaker %s is clear of obstacles and corners" % [label, point])
				for spawn in layout.enemy_spawns:
					check(spawn.distance_to(point) >= 1.5, "%s: no enemy spawns inside loudspeaker %s" % [label, point])
	check(RoomTemplates.make(RoomTemplates.BOSS_ID).speakers.is_empty(), "the boss arena has no loudspeakers")
	var plain := RoomTemplates.make(&"split")
	var flipped := RoomTemplates.make(&"split", true)
	check_near(flipped.speakers[0].x, -plain.speakers[0].x, "mirroring flips the loudspeakers")
	return true


func test_inward_normal_points_into_the_room() -> bool:
	var layout := RoomLayout.new()
	layout.size = Vector2(20.0, 10.0)
	check_eq(layout.inward_normal(Vector2(-10.0, 2.0)), Vector2(1.0, 0.0), "west wall")
	check_eq(layout.inward_normal(Vector2(10.0, -3.0)), Vector2(-1.0, 0.0), "east wall")
	check_eq(layout.inward_normal(Vector2(4.0, -5.0)), Vector2(0.0, 1.0), "north wall")
	check_eq(layout.inward_normal(Vector2(4.0, 5.0)), Vector2(0.0, -1.0), "south wall")
	check_eq(layout.inward_normal(Vector2(0.0, 0.0)), Vector2.ZERO, "the middle of the room is no wall")
	check_eq(layout.inward_normal(Vector2(12.0, 0.0)), Vector2.ZERO, "a point outside the room is no wall")
	return true


func test_reinforcement_spends_its_budget_by_the_floor_rules() -> bool:
	for index in RunPlanner.floor_count() - 1:
		for budget in [1, 2, 3, 5, 8, 30]:
			var rng := RandomNumberGenerator.new()
			rng.seed = 1000 + index * 31 + budget
			var wave := RunPlanner.reinforcement(rng, index, budget)
			var label := "floor index %d budget %d" % [index, budget]
			check(not wave.is_empty(), "%s: never empty" % label)
			check(wave.size() <= RunPlanner.MAX_PER_WAVE, "%s: wave size cap" % label)
			check(RunPlanner.cost_of(wave) <= budget, "%s: costs %d" % [label, RunPlanner.cost_of(wave)])
			check(wave.count(RunPlanner.HEAVY) <= 1, "%s: at most one heavy" % label)
			check(wave.count(RunPlanner.SHOOTER) <= RunPlanner.MAX_SHOOTERS_PER_WAVE, "%s: shooter cap" % label)
			for id: StringName in wave:
				check(index >= RunPlanner.UNLOCK_AT[id], "%s: %s is unlocked" % [label, id])
	var first := RandomNumberGenerator.new()
	first.seed = 77
	var again := RandomNumberGenerator.new()
	again.seed = 77
	check_eq(RunPlanner.reinforcement(first, 6, 9), RunPlanner.reinforcement(again, 6, 9), "the same stream gives the same enemies")
	check_eq(RunPlanner.reinforcement(first, 0, 0), [RunPlanner.RAIDER] as Array[StringName], "a zero budget still sends one raider")
	return true
