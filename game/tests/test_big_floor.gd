extends TestCase

const SOURCE := &"test_big_floor"
const SEEDS: Array[int] = [1, 2, 3, 42, 2026, 777777, 123456789]
const WIDEST_ENEMY_RADIUS := 0.9
const TEMPLATES: Array[StringName] = [&"open", &"hall", &"courtyard", &"bunkers"]
const PLAIN: Array[bool] = [false, false, false, false]


static func _vec3(point: Vector2) -> Vector3:
	return Vector3(point.x, 0.0, point.y)


func _check_connected(layout: RoomLayout, label: String) -> void:
	var nav := RoomNav.new(layout).with_radius(WIDEST_ENEMY_RADIUS)
	var player := _vec3(layout.player_spawn)
	for hall in layout.halls:
		for point in hall.enemy_spawns:
			var path := nav.find_path(_vec3(point), player)
			check(not path.is_empty(), "%s: the widest enemy can walk from %s to the player" % [label, point])


func test_composed_floor_is_four_halls_in_one_rectangle() -> bool:
	var layout := FloorComposer.compose(TEMPLATES, PLAIN, PackedFloat32Array([0.0, 0.0, 0.0, 0.0]), -1, 2)
	check_eq(layout.size, Vector2(61.0, 41.0), "two cells and a wall each way")
	check_eq(layout.halls.size(), 4, "four halls")
	check_eq(layout.halls[0].rect, Rect2(-30.5, -20.5, 30.0, 20.0), "hall 0 is the north-west cell")
	check_eq(layout.halls[3].rect, Rect2(0.5, 0.5, 30.0, 20.0), "hall 3 is the south-east cell")
	check(layout.halls[2].rect.has_point(layout.player_spawn), "the player starts in the start hall")
	check(layout.is_free(layout.player_spawn, 0.6), "on free floor")
	var bounds := layout.bounds()
	var total_spawns := 0
	for index in layout.halls.size():
		var hall := layout.halls[index]
		check_eq(hall.template_id, TEMPLATES[index], "hall %d keeps its template" % index)
		check(bounds.encloses(hall.rect), "hall %d is inside the floor" % index)
		for other in index:
			check(not hall.rect.intersects(layout.halls[other].rect), "halls %d and %d do not overlap" % [index, other])
		check(hall.enemy_spawns.size() >= 5, "hall %d has at least five posts" % index)
		for point in hall.enemy_spawns:
			check(hall.rect.has_point(point), "hall %d: post %s is inside the hall" % [index, point])
			check(layout.is_free(point, 0.6), "hall %d: post %s is free" % [index, point])
		total_spawns += hall.enemy_spawns.size()
	check_eq(layout.enemy_spawns.size(), total_spawns, "the floor lists every post of every hall")
	check_eq(layout.speakers.size(), 4, "a loudspeaker for every hall")
	check(layout.obstacle_height < 2.0, "walls between halls are low")
	check(layout.obstacle_height > WeaponBase.ATTACK_HEIGHT, "and still stop a bullet")
	return true


func test_doorways_are_open_and_walls_are_solid() -> bool:
	var layout := FloorComposer.compose(TEMPLATES, PLAIN, PackedFloat32Array([3.0, -6.0, 9.0, -3.0]), -1, 2)
	var half_door := FloorComposer.DOOR_WIDTH * 0.5 - 0.1
	# North and south doorways cross the wall at x = 0; west and east ones at z = 0.
	check(layout.is_free(Vector2(0.0, -10.5 + 3.0), half_door), "north doorway is where it was shifted to")
	check(layout.is_free(Vector2(0.0, 10.5 - 6.0), half_door), "south doorway")
	check(layout.is_free(Vector2(-15.5 + 9.0, 0.0), half_door), "west doorway")
	check(layout.is_free(Vector2(15.5 - 3.0, 0.0), half_door), "east doorway")
	check(not layout.is_free(Vector2(0.0, -10.5 - 4.0), 0.1), "the wall beside the north doorway is solid")
	check(not layout.is_free(Vector2(0.0, 0.0), 0.1), "the crossing of the two walls is solid")
	check(not layout.is_free(Vector2(-15.5 - 2.0, 0.0), 0.1), "the wall beside the west doorway is solid")
	var walled := FloorComposer.compose(TEMPLATES, PLAIN, PackedFloat32Array([3.0, -6.0, 9.0, -3.0]), FloorComposer.DOOR_WEST, 2)
	check(not walled.is_free(Vector2(-15.5 + 9.0, 0.0), 0.1), "a closed doorway is wall")
	check(walled.is_free(Vector2(15.5 - 3.0, 0.0), half_door), "the other doorways stay open")
	return true


func test_every_hall_is_reachable_with_any_doorway_closed() -> bool:
	var shifts: Array[PackedFloat32Array] = [
		PackedFloat32Array([0.0, 0.0, 0.0, 0.0]),
		PackedFloat32Array([-6.0, 6.0, -9.0, 9.0]),
		PackedFloat32Array([6.0, -6.0, 9.0, -9.0]),
	]
	for doors in shifts:
		for closed in range(-1, FloorComposer.DOOR_COUNT):
			for start_hall: int in [2, 3]:
				var layout := FloorComposer.compose(TEMPLATES, PLAIN, doors, closed, start_hall)
				_check_connected(layout, "doors %s closed %d start %d" % [doors, closed, start_hall])
	return true


func test_planned_big_floors_are_playable() -> bool:
	for run_seed in SEEDS:
		var floors := RunPlanner.plan(run_seed, 1.0, true)
		for floor_plan in floors:
			if floor_plan.is_boss:
				continue
			var label := "seed %d floor %d" % [run_seed, floor_plan.number]
			var layout := floor_plan.make_layout()
			check_eq(layout.halls.size(), FloorComposer.hall_count(), "%s: four halls" % label)
			check(layout.is_free(layout.player_spawn, 0.6), "%s: player spawn is free" % label)
			check(layout.halls[floor_plan.start_hall].rect.has_point(layout.player_spawn), "%s: the player starts in the start hall" % label)
			for index in layout.halls.size():
				for point in layout.halls[index].enemy_spawns:
					check(layout.is_free(point, 0.6), "%s: hall %d post %s is free" % [label, index, point])
			_check_connected(layout, label)
	return true


func test_big_plan_follows_the_floor_rules() -> bool:
	for run_seed in SEEDS:
		var floors := RunPlanner.plan(run_seed, 1.0, true)
		check_eq(floors.size(), RunPlanner.floor_count(), "seed %d: ten floors" % run_seed)
		var previous_budget := 0
		for index in floors.size():
			var floor_plan := floors[index]
			var label := "seed %d floor %d" % [run_seed, floor_plan.number]
			if floor_plan.is_boss:
				check(not floor_plan.is_big(), "%s: the boss floor is one arena" % label)
				check_eq(floor_plan.template_id, RoomTemplates.BOSS_ID, "%s: the boss arena" % label)
				continue
			check(floor_plan.is_big(), "%s: a big floor" % label)
			check(floor_plan.waves.is_empty(), "%s: no waves, the enemies stand in the halls" % label)
			check_eq(floor_plan.hall_templates.size(), 4, "%s: four halls" % label)
			check_eq(floor_plan.groups.size(), 4, "%s: a group for each hall" % label)
			check_eq(floor_plan.doors.size(), FloorComposer.DOOR_COUNT, "%s: four doorways" % label)
			check(floor_plan.closed_door >= -1 and floor_plan.closed_door < FloorComposer.DOOR_COUNT, "%s: closed doorway %d" % [label, floor_plan.closed_door])
			check(floor_plan.start_hall == 2 or floor_plan.start_hall == 3, "%s: the player starts near the camera" % label)
			for hall in 4:
				check_eq(floor_plan.hall_templates.count(floor_plan.hall_templates[hall]), 1, "%s: hall %d room is not repeated" % [label, hall])
				check(RoomTemplates.IDS.has(floor_plan.hall_templates[hall]), "%s: hall %d is a pool room" % [label, hall])
			if index == 0:
				check_eq(floor_plan.hall_templates[floor_plan.start_hall], &"open", "%s: the run opens in the open room" % label)
			var spent := 0
			for hall in 4:
				var group: Array = floor_plan.groups[hall]
				check(not group.is_empty(), "%s: hall %d is not empty" % [label, hall])
				var fighters := group.size() - group.count(RunPlanner.SNITCH)
				check(fighters <= RunPlanner.MAX_PER_HALL, "%s: hall %d size cap" % [label, hall])
				check(fighters >= 1, "%s: hall %d has somebody to fight" % [label, hall])
				check(group.count(RunPlanner.SHOOTER) <= RunPlanner.MAX_SHOOTERS_PER_WAVE, "%s: hall %d shooter cap" % [label, hall])
				spent += RunPlanner.cost_of(group)
				for id: StringName in group:
					check(index >= RunPlanner.UNLOCK_AT[id], "%s: %s is unlocked" % [label, id])
			check(spent <= floor_plan.budget, "%s: spent %d of budget %d" % [label, spent, floor_plan.budget])
			check(spent >= floor_plan.budget * 4 / 5, "%s: the budget is used (%d of %d)" % [label, spent, floor_plan.budget])
			var start_cost := RunPlanner.cost_of(floor_plan.groups[floor_plan.start_hall])
			check(start_cost * 4 <= spent, "%s: the start hall is not the hardest (%d of %d)" % [label, start_cost, spent])
			if index >= RunPlanner.HEAVY_GUARANTEED_FROM:
				var far: Array = floor_plan.groups[3 - floor_plan.start_hall]
				check(far.has(RunPlanner.HEAVY), "%s: the far hall holds a heavy" % label)
			check(floor_plan.budget >= previous_budget, "%s: the budget does not fall" % label)
			previous_budget = floor_plan.budget
	return true


func test_big_plan_is_a_function_of_the_seed() -> bool:
	var first := RunPlanner.describe(RunPlanner.plan(42, 1.0, true))
	check_eq(RunPlanner.describe(RunPlanner.plan(42, 1.0, true)), first, "one seed, one run")
	check(RunPlanner.describe(RunPlanner.plan(43, 1.0, true)) != first, "another seed, another run")
	var big := RunPlanner.plan(42, 1.0, true)
	var classic := RunPlanner.plan(42)
	for index in big.size():
		check_eq(big[index].seed, classic[index].seed, "floor %d keeps its sub-seed in both designs" % big[index].number)
	check_eq(big[9].describe(), classic[9].describe(), "the boss floor is the same in both designs")
	check(not classic[0].is_big(), "the first design is still one arena with waves")
	check(big[0].enemy_count() >= classic[0].enemy_count() * 2, "a big floor holds several arenas of enemies")
	var doubled := RunPlanner.plan(42, 2.0, true)
	check_eq(doubled[3].budget, big[3].budget * 2, "the budget scale works on big floors")
	check_eq(doubled[3].hall_templates, big[3].hall_templates, "and does not change the rooms")
	return true


func test_run_state_reads_the_big_floors_switch() -> bool:
	Tuning.add_modifier(SOURCE, RunState.LEVELS_KEY, Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, RunState.BIG_FLOORS_KEY, Tuning.Op.SET, 1.0)
	check(RunState.start(42).floors[0].is_big(), "switched on: big floors")
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, RunState.LEVELS_KEY, Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, RunState.BIG_FLOORS_KEY, Tuning.Op.SET, 0.0)
	check(not RunState.start(42).floors[0].is_big(), "switched off: arenas")
	Tuning.remove_modifiers(SOURCE)
	return true


func test_every_hall_has_a_loudspeaker_on_its_outer_wall() -> bool:
	for run_seed in SEEDS:
		for floor_plan in RunPlanner.plan(run_seed, 1.0, true):
			if floor_plan.is_boss:
				continue
			var label := "seed %d floor %d" % [run_seed, floor_plan.number]
			var layout := floor_plan.make_layout()
			var silent := floor_plan.snitch_hall()
			var expected := layout.halls.size() - (0 if silent < 0 else 1)
			check_eq(layout.speakers.size(), expected, "%s: a loudspeaker for every hall but the one of the snitch" % label)
			var speaker_halls: Array[int] = []
			for hall in layout.halls.size():
				if hall != silent:
					speaker_halls.append(hall)
			for slot in layout.speakers.size():
				var index := speaker_halls[slot]
				var point := layout.speakers[slot]
				var normal := layout.inward_normal(point)
				check(normal != Vector2.ZERO, "%s: loudspeaker %d is on an outer wall" % [label, index])
				# The wall nearest to the camera is a low curb: nothing can hang on it.
				check(normal != Vector2(0.0, -1.0), "%s: loudspeaker %d is not on the near wall" % [label, index])
				var front := point + normal * FloorComposer.SPEAKER_CLEARANCE
				check(layout.halls[index].rect.has_point(front), "%s: loudspeaker %d belongs to its hall" % [label, index])
				check(layout.is_free(front, 1.0), "%s: loudspeaker %d has free floor in front of it" % [label, index])
				for post in layout.enemy_spawns:
					check(post.distance_to(point) >= FloorComposer.SPEAKER_POST_DISTANCE,
						"%s: no enemy post in front of loudspeaker %d (%s)" % [label, index, post])
				var nav := RoomNav.new(layout)
				var path := nav.find_path(_vec3(layout.player_spawn), _vec3(front))
				check(not path.is_empty(), "%s: loudspeaker %d can be walked to" % [label, index])
	return true


func test_the_hall_of_the_snitch_has_no_loudspeaker() -> bool:
	for run_seed in SEEDS:
		for floor_plan in RunPlanner.plan(run_seed, 1.0, true):
			var silent := floor_plan.snitch_hall()
			if silent < 0:
				continue
			var label := "seed %d floor %d" % [run_seed, floor_plan.number]
			var layout := floor_plan.make_layout()
			check(floor_plan.groups[silent].has(RunPlanner.SNITCH), "%s: the silent hall is the one with the snitch" % label)
			for point in layout.speakers:
				var front := point + layout.inward_normal(point) * FloorComposer.SPEAKER_CLEARANCE
				check(not layout.halls[silent].rect.has_point(front), "%s: no loudspeaker in the hall of the snitch" % label)
	var plain := FloorComposer.compose(TEMPLATES, PLAIN, PackedFloat32Array([0.0, 0.0, 0.0, 0.0]), -1, 2)
	var muted := FloorComposer.compose(TEMPLATES, PLAIN, PackedFloat32Array([0.0, 0.0, 0.0, 0.0]), -1, 2, 1)
	check_eq(plain.speakers.size(), 4, "without a snitch every hall has a loudspeaker")
	check_eq(muted.speakers.size(), 3, "with one, his hall has none")
	check(not muted.speakers.has(plain.speakers[1]), "and it is his hall that lost it")
	return true


func test_a_snitch_is_an_event_and_never_stands_in_the_start_hall() -> bool:
	var floors_with := 0
	var floors_total := 0
	for run_seed in range(1, 41):
		var floors := RunPlanner.plan(run_seed, 1.0, true)
		for index in floors.size():
			var floor_plan := floors[index]
			var label := "seed %d floor %d" % [run_seed, floor_plan.number]
			var snitches := 0
			for hall in floor_plan.groups.size():
				var count: int = floor_plan.groups[hall].count(RunPlanner.SNITCH)
				snitches += count
				if hall == floor_plan.start_hall:
					check_eq(count, 0, "%s: no snitch in the start hall" % label)
			check(snitches <= 1, "%s: at most one snitch" % label)
			if index == 0 or floor_plan.is_boss:
				check_eq(snitches, 0, "%s: no snitch on the first floor and at the boss" % label)
			elif index == 1:
				check_eq(snitches, 1, "%s: the floor that introduces the snitch always has one" % label)
			else:
				floors_total += 1
				floors_with += snitches
	check(floors_with * 100 >= floors_total * 35 and floors_with * 100 <= floors_total * 65,
		"about half of the later floors have a snitch (%d of %d)" % [floors_with, floors_total])
	var classic := RunPlanner.plan(42)
	for floor_plan in classic:
		for wave in floor_plan.waves:
			check(not wave.has(RunPlanner.SNITCH), "arenas of the first design have no snitch")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for attempt in 50:
		check(not RunPlanner.reinforcement(rng, 6, 12).has(RunPlanner.SNITCH), "reinforcements never bring a snitch")
	return true
