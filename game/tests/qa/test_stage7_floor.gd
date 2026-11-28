## Stage 7 acceptance: the big floor on the real run scene, rule by rule.
## Rules: docs/features/big-floor/design.md (numbers in the labels are rule numbers).
extends "res://tests/qa/big_floor_case.gd"

const SEED := 271828
const HEAVY_SCENE := preload("res://enemies/heavy.tscn")
## Seeds looked at on the level of the plan (no scene).
const PLAN_SEEDS := 40


# --- rules 1, 2, 4, 5: the shape of a floor ---------------------------------------

func test_a_regular_floor_is_four_different_rooms_in_a_grid() -> bool:
	if not await start_run(SEED):
		return true
	check(plan().is_big(), "13: with run/big_floors on a regular floor is a big one")
	check_eq(arena.layout.size, Vector2(61.0, 41.0), "1: the floor is 61 x 41 m")
	check_eq(halls().size(), 4, "1: four halls")
	var names: Dictionary[String, bool] = {}
	for index in halls().size():
		var hall := halls()[index]
		names[String(hall.template_id).trim_suffix("_mirrored")] = true
		check_eq(hall.rect.size, Vector2(30.0, 20.0), "1: hall %d is 30 x 20 m" % index)
		check(arena.get_bounds().encloses(hall.rect), "1: hall %d lies inside the floor" % index)
		for other in index:
			check(not hall.rect.intersects(halls()[other].rect), "1: halls %d and %d do not overlap" % [other, index])
		check(RoomTemplates.IDS.has(StringName(String(hall.template_id).trim_suffix("_mirrored"))), "2: hall %d is a room of the pool (%s)" % [index, hall.template_id])
	check_eq(names.size(), 4, "2: the four halls are four different rooms (%s)" % [names.keys()])
	var start := start_hall()
	check(start == 2 or start == 3, "5: the player starts in one of the two halls nearest to the camera (hall %d)" % start)
	check(halls()[start].rect.position.y > 0.0, "5: that hall is on the camera side of the floor")
	check_eq(hall_at(player.global_position), start, "5: the player stands in the start hall")
	check(String(halls()[start].template_id).begins_with("open"), "2: floor 50 starts in the open room (%s)" % halls()[start].template_id)
	check_eq(waves.wave_count, 0, "13: a big floor has no waves")
	check_eq(waves.garrison_count(), 4, "6: a group for every hall")

	# The same on the level of the plan, for many seeds.
	var closed := 0
	var regular := 0
	var closed_doors: Dictionary[int, bool] = {}
	var starts: Dictionary[int, bool] = {}
	for run_seed in range(1000, 1000 + PLAN_SEEDS):
		var floors := RunPlanner.plan(run_seed, 1.0, true)
		check_eq(floors.size(), RunPlanner.floor_count(), "control: ten floors")
		for floor_plan in floors:
			if floor_plan.is_boss:
				check(not floor_plan.is_big(), "1: the boss floor is the old arena (seed %d)" % run_seed)
				continue
			regular += 1
			var label := "seed %d floor %d" % [run_seed, floor_plan.number]
			check(floor_plan.is_big(), "1: a regular floor is big (%s)" % label)
			var rooms: Dictionary[StringName, bool] = {}
			for id in floor_plan.hall_templates:
				rooms[id] = true
			check_eq(rooms.size(), 4, "2: four different rooms (%s: %s)" % [label, floor_plan.hall_templates])
			check(floor_plan.start_hall == 2 or floor_plan.start_hall == 3, "5: start hall near the camera (%s)" % label)
			starts[floor_plan.start_hall] = true
			if floor_plan.number == RunPlanner.FIRST_FLOOR:
				check_eq(floor_plan.hall_templates[floor_plan.start_hall], &"open", "2: floor 50 starts in the open room (%s)" % label)
			if floor_plan.closed_door >= 0:
				closed += 1
				closed_doors[floor_plan.closed_door] = true
	var share := float(closed) / float(regular)
	check(share > 0.38 and share < 0.62, "4: a doorway is walled up on about half of the floors (%d of %d)" % [closed, regular])
	check_eq(closed_doors.size(), FloorComposer.DOOR_COUNT, "4: each of the four doorways gets walled up on some floor")
	check_eq(starts.size(), 2, "5: both near halls get to be the start")

	# The boss floor of the real run.
	director.begin(SEED, RunPlanner.LAST_FLOOR)
	await physics_frames(3)
	check(not plan().is_big(), "1: the boss floor is not a big floor")
	check_eq(arena.layout.id, RoomTemplates.BOSS_ID, "1: it is the boss arena")
	check_eq(halls().size(), 0, "1: it has no halls")
	return true


## Rule 4: with any doorway walled up the other three connect every hall, for the
## player and for the widest enemy.
func test_every_hall_can_be_reached_with_any_doorway_walled_up() -> bool:
	var heavy := HEAVY_SCENE.instantiate() as Enemy
	var widest := heavy.body_radius + Enemy.NAV_MARGIN
	heavy.free()
	check(widest > 0.6, "control: the heavy is the widest enemy (%.2f m with its margin)" % widest)
	var by_door: Dictionary[int, int] = {}
	for run_seed in range(2000, 2000 + PLAN_SEEDS):
		for floor_plan in RunPlanner.plan(run_seed, 1.0, true):
			# Six floors for each state of the doorways are enough; the rest repeat them.
			if not floor_plan.is_big() or int(by_door.get(floor_plan.closed_door, 0)) >= 6:
				continue
			by_door[floor_plan.closed_door] = int(by_door.get(floor_plan.closed_door, 0)) + 1
			var layout := floor_plan.make_layout()
			var label := "seed %d floor %s" % [run_seed, floor_plan.describe()]
			for radius: float in [0.45, widest]:
				var nav := RoomNav.new(layout, radius)
				var from := Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y)
				for index in layout.halls.size():
					for post in layout.halls[index].enemy_spawns:
						var route := nav.find_path(from, Vector3(post.x, 0.0, post.y))
						check(not route.is_empty(), "4: a body of %.2f m gets from the start to a post of hall %d (%s)" % [radius, index, label])
	check_eq(by_door.size(), FloorComposer.DOOR_COUNT + 1, "control: floors with every doorway walled up and with none (%s)" % [by_door])
	return true


# --- rules 6, 7, 8, 9: sleeping and waking ----------------------------------------

func test_sleeping_groups_wait_until_the_player_walks_into_their_hall() -> bool:
	if not await start_run(SEED):
		return true
	var start := start_hall()
	check(waves.is_garrison_awake(start), "6: the group of the start hall is awake from the start")
	check(group(start).size() > 0, "6: the start hall has a group")
	for enemy in group(start):
		check(not enemy.is_dormant(), "6: an enemy of the start hall does not sleep")
		check(enemy.get_node_or_null(^"SpawnMark") != null, "6: it appears with the usual spawn mark")
	var posts: Dictionary[int, Vector3] = {}
	for index in halls().size():
		if index == start:
			continue
		check(group(index).size() > 0, "6: hall %d has a group" % index)
		check(is_asleep(index), "6: the group of hall %d sleeps" % index)
		for enemy in group(index):
			posts[enemy.get_instance_id()] = enemy.global_position
			check_eq(hall_at(enemy.global_position), index, "6: %s of hall %d stands in its hall" % [kind_of(enemy), index])
			check(not enemy.is_active(), "7: a sleeper does not act")
			check(not enemy.health.invulnerable, "7: a sleeper can be hurt")
			check(enemy.visible, "7: a sleeper is visible")

	kill_group(start)
	await physics_frames(ticks_for(8.0))
	check_eq(director.state, FIGHT, "control: the floor is still being fought")
	for index in halls().size():
		if index == start:
			continue
		check(is_asleep(index), "7: after 8 s the group of hall %d still sleeps" % index)
		for enemy in group(index):
			check(enemy.global_position.distance_to(posts[enemy.get_instance_id()]) < 0.01, "7: %s of hall %d has not moved from its post" % [kind_of(enemy), index])
	check_eq(player_hits.size(), 0, "7: nobody attacked the player")
	check_eq(journal, ["cleared:%d" % start] as Array[String], "8: nothing woke up")

	# To the doorway, and through it with the movement keys.
	var next := _open_neighbour()
	var door := doorway(start, next)
	var into := (hall_centre(next) - hall_centre(start)).normalized()
	var before := door - into * 2.0
	if not await walk_to(before):
		return true
	await physics_frames(30)
	check(is_asleep(next), "8: the player in front of the doorway wakes nobody")
	var key: StringName = &"move_left"
	if into.x > 0.5:
		key = &"move_right"
	elif into.z > 0.5:
		key = &"move_down"
	elif into.z < -0.5:
		key = &"move_up"
	press(key)
	var was_inside := false
	var woke_inside := false
	var woke_early := false
	for tick in 240:
		was_inside = hall_at(player.global_position) == next
		await physics_frames(1)
		if said("woken") > 0:
			woke_inside = hall_at(player.global_position) == next
			woke_early = not was_inside and not woke_inside
			break
	release_all()
	check_eq(journal.back(), "woken:%d" % next, "8: walking into the hall wakes its group")
	check(woke_inside and not woke_early, "8: the group wakes when the player is inside the hall, not before")
	check_eq(said("woken"), 1, "8: only that group wakes")
	for index in halls().size():
		if index != start and index != next:
			check(is_asleep(index), "8: the group of hall %d sleeps on" % index)
	var woken := group(next)
	for enemy in woken:
		check(not enemy.is_dormant(), "8: every enemy of the group is awake")
		check(not enemy.is_active(), "9: it does not act during the alert mark")
		check(enemy.get_node_or_null(^"AlertMark") != null, "9: the alert mark is over it")
	var waited := 0.0
	for tick in 120:
		var acting := 0
		for enemy in woken:
			if is_instance_valid(enemy) and enemy.is_active():
				acting += 1
		if acting == woken.size():
			break
		player.health.heal(99.0)
		await physics_frames(1)
		waited += Engine.time_scale / float(Engine.physics_ticks_per_second)
	check_near(waited, tuned(&"wave/alert_delay"), "9: the group acts after wave/alert_delay", 0.07)
	var reached := await wait_for(func() -> bool: return not player_hits.is_empty() or _nearest(woken) < 2.5, 900)
	check(reached, "9: the woken group comes for the player")
	return true


## Edge case: a shot at a sleeper through a doorway wakes its whole group, and only it.
func test_a_shot_through_a_doorway_wakes_the_whole_group_and_only_it() -> bool:
	if not await start_run(SEED):
		return true
	var start := start_hall()
	kill_group(start)
	await physics_frames(3)
	var next := _open_neighbour()
	var line := _line_of_fire(start, next)
	if line.is_empty():
		failures.append("arrangement: no sleeper of hall %d can be seen through the doorway from hall %d" % [next, start])
		return true
	var stand: Vector3 = line[0]
	var sleeper: Enemy = line[1]
	await place_player(stand.x, stand.z)
	check_eq(hall_at(player.global_position), start, "control: the player stays in the start hall")
	check(is_asleep(next), "control: the group still sleeps")
	if not await aim_at(sleeper.global_position):
		return true
	var hp := sleeper.health.hp
	var size := group(next).size()
	await tap(&"shoot")
	await physics_frames(3)
	check(sleeper.health.hp < hp, "3: the bullet goes through the doorway and hits the sleeper (hp %.0f -> %.0f)" % [hp, sleeper.health.hp])
	check_eq(journal.back(), "woken:%d" % next, "8: the shot wakes the group")
	check_eq(said("woken"), 1, "8: and only that group")
	check_eq(group(next).size(), size, "control: nobody of the group died")
	for enemy in group(next):
		check(not enemy.is_dormant(), "8: every enemy of the group is awake, not only the one that was hit")
	for index in halls().size():
		if index != start and index != next:
			check(is_asleep(index), "8: the group of hall %d sleeps on" % index)
	check_eq(hall_at(player.global_position), start, "control: the player never left the start hall")
	var came := await wait_for(func() -> bool: return _somebody_in(next, start), 900)
	check(came, "9: the woken group comes to the player's hall")
	return true


## Rule 9 and an edge case: a woken group follows the player to any hall. Floor 45:
## the group across the floor from the start has a heavy, the slowest and widest enemy.
func test_a_woken_group_follows_the_player_across_the_floor() -> bool:
	if not await start_run(SEED):
		return true
	director.begin(SEED, 45)
	await physics_frames(3)
	var start := start_hall()
	var far := diagonal(start)
	kill_group(start)
	var has_heavy := false
	for enemy in group(far):
		has_heavy = has_heavy or enemy is Heavy
	check(has_heavy, "12: on floor 45 the hall across the floor from the start holds a heavy")
	var visit := _free_point_near(hall_centre(far))
	await place_player(visit.x, visit.z)
	check(await wait_for(func() -> bool: return waves.is_garrison_awake(far), 10), "8: the far group wakes when the player stands in its hall")
	await wait_for(func() -> bool: return _all_active(far), 120)
	var home := arena.get_player_spawn()
	await place_player(home.x, home.z)
	check_eq(hall_at(player.global_position), start, "control: the player is back in the start hall")
	var followers := group(far)
	var arrived := await wait_for(func() -> bool: return _stragglers(followers, start).is_empty(), 3600)
	check(arrived, "9: every enemy of the far group reaches the player's hall (still away: %s)" % [_stragglers(followers, start)])
	for index in neighbours(start):
		check(is_asleep(index), "8: the groups of the halls they passed sleep on (hall %d)" % index)
	return true


# --- rule 3: the walls between halls ------------------------------------------------

func test_a_wall_between_halls_stops_the_bullet_the_swing_and_the_player() -> bool:
	if not await start_run(SEED):
		return true
	var start := start_hall()
	var beyond := start ^ 2
	kill_group(start)
	await physics_frames(3)
	var x := _wall_spot(start)
	if is_nan(x):
		failures.append("arrangement: no stretch of the wall between halls %d and %d away from the doorways" % [start, beyond])
		return true
	# The start hall is south of the wall. The player touches it, a sleeper stands right behind it.
	var near_z := FloorComposer.WALL * 0.5 + 0.45
	var sleeper := group(beyond)[0]
	sleeper.global_position = Vector3(x, sleeper.global_position.y, -(FloorComposer.WALL * 0.5 + sleeper.body_radius + 0.1))
	sleeper.reset_physics_interpolation()
	await place_player(x, near_z)
	var gap := flat(player.global_position).distance_to(flat(sleeper.global_position))
	check(gap < tuned(&"melee/range"), "control: the sleeper is within the reach of a swing (%.2f m)" % gap)
	if not await aim_at(sleeper.global_position):
		return true
	var hp := sleeper.health.hp
	var flights: Array[float] = []
	listen(gun.fired, func(from: Vector3, to: Vector3) -> void: flights.append(from.distance_to(to)))
	var ammo := gun.ammo
	await tap(&"shoot")
	await physics_frames(3)
	check_eq(gun.ammo, ammo - 1, "control: one round is fired")
	check_near(sleeper.health.hp, hp, "3: the wall stops the bullet", 0.001)
	check(not flights.is_empty() and flights[0] < 1.0, "3: the bullet ends at the wall (it flew %.2f m)" % (flights[0] if not flights.is_empty() else -1.0))
	check(is_asleep(beyond), "8: a bullet in the wall wakes nobody")

	ammo = gun.ammo
	await tap(&"melee")
	await physics_frames(ticks_for(tuned(&"melee/cooldown")) + 3)
	check_near(sleeper.health.hp, hp, "3: the wall stops the swing", 0.001)
	check_eq(gun.ammo, ammo, "3: the swing returns no round")
	check(is_asleep(beyond), "8: a swing at the wall wakes nobody")

	press(&"move_up")
	await physics_frames(45)
	check(player.global_position.z > FloorComposer.WALL * 0.5 + 0.3, "3: the wall stops the walking player (z %.2f)" % player.global_position.z)
	await tap(&"dash")
	await physics_frames(ticks_for(tuned(&"player/dash_duration")) + 6)
	check(player.global_position.z > FloorComposer.WALL * 0.5 + 0.3, "3: the wall stops the dash (z %.2f)" % player.global_position.z)
	release_all()
	ImplantDb.find(&"blade_dash").apply()
	await physics_frames(ticks_for(tuned(&"player/dash_cooldown")) + 3)
	press(&"move_up")
	await physics_frames(2)
	await tap(&"dash")
	await physics_frames(ticks_for(tuned(&"player/dash_duration")) + 12)
	release_all()
	check(player.global_position.z > FloorComposer.WALL * 0.5 + 0.3, "3: the wall stops the blade dash (z %.2f)" % player.global_position.z)
	check_eq(hall_at(player.global_position), start, "3: the player is still in the start hall")
	check_near(sleeper.health.hp, hp, "3: the blade dash does not cut through the wall", 0.001)
	check(is_asleep(beyond), "8: nobody woke up")
	return true


# --- rule 10: the end of a floor ------------------------------------------------------

func test_the_floor_is_cleared_only_when_every_group_is_dead() -> bool:
	if not await start_run(SEED):
		return true
	var start := start_hall()
	var order: Array[int] = [start, start ^ 1, start ^ 2, diagonal(start)]
	var killed := 0
	for step in order.size():
		killed += kill_group(order[step])
		await physics_frames(ticks_for(tuned(&"wave/clear_beat")) * 3)
		if step < order.size() - 1:
			check_eq(director.state, FIGHT, "10: the floor is not cleared with %d groups alive" % (order.size() - 1 - step))
			check(not choice_open(), "10: no implant choice yet")
	check_eq(director.state, CHOOSING, "10: with every group dead the floor is cleared")
	check(choice_open(), "10: the implant choice opens")
	check_eq(said("cleared"), 4, "10: every group was reported as cleared (%s)" % [journal])
	check_eq(director.run.kills, killed, "10: every enemy of the floor is counted (%d)" % killed)
	check_eq(killed, plan().enemy_count(), "control: the plan and the floor hold the same number of enemies")
	if not await take_first_implant():
		return true
	check_eq(plan().number, RunPlanner.FIRST_FLOOR - 1, "10: the run goes down to floor 49")
	check(plan().is_big(), "10: which is a big floor again")
	check_eq(enemies().size(), plan().enemy_count(), "6: with its own groups")
	check_eq(hall_at(player.global_position), start_hall(), "5: the player stands in its start hall")
	return true


# --- rule 11: one seed, one floor -----------------------------------------------------

func test_one_seed_gives_the_same_big_floors_down_to_the_boss() -> bool:
	if not await start_run(SEED):
		return true
	var first := await _survey_run()
	await stop_game()
	if not await start_run(SEED):
		return true
	var second := await _survey_run()
	check_eq(first.size(), RunPlanner.floor_count() - 1, "control: nine regular floors were recorded")
	check_eq(second.size(), first.size(), "11: the second run has as many floors")
	for index in mini(first.size(), second.size()):
		check_eq(second[index], first[index], "11: floor %d is the same both times" % (RunPlanner.FIRST_FLOOR - index))
	check_eq(director.state, RunDirector.State.VICTORY, "10: the run of big floors ends with the boss and a victory")
	await stop_game()
	if not await start_run(SEED + 1):
		return true
	var other := await _survey_run()
	check(not other.is_empty() and other[0] != first[0], "11: another seed gives another floor 50")
	return true


# --- rule 12: the budget ---------------------------------------------------------------

## Two whole runs: what stands on every floor against what the rules promise.
func test_groups_follow_the_budget_and_stand_in_sound_places() -> bool:
	for run_seed: int in [SEED, 5001]:
		if not await start_run(run_seed):
			return true
		for step in RunPlanner.floor_count():
			if plan().is_boss:
				break
			var label := "seed %d floor %d" % [run_seed, plan().number]
			var start := start_hall()
			# FloorComposer.DOOR_*: north, south, west, east.
			var door_halls: Array[Array] = [[0, 1], [2, 3], [0, 2], [1, 3]]
			for door in door_halls.size():
				var open := doorway(door_halls[door][0], door_halls[door][1]) != Vector3.INF
				check_eq(open, door != plan().closed_door, "4: doorway %d is open unless the plan walls it up (%s)" % [door, label])
				if open:
					check(doorway_width > 4.4 and doorway_width < 5.3, "4: doorway %d is about 5 m wide (%.2f m, %s)" % [door, doorway_width, label])
			var costs: Array[int] = []
			var total := 0
			var all: Array[Enemy] = []
			for index in halls().size():
				var ids: Array[StringName] = []
				for enemy in group(index):
					ids.append(planner_id(enemy))
					all.append(enemy)
					check_eq(hall_at(enemy.global_position), index, "6: %s stands in its own hall %d (%s)" % [kind_of(enemy), index, label])
					var local := arena.to_local(enemy.global_position)
					check(arena.layout.is_free(Vector2(local.x, local.z), enemy.body_radius - WALL_SLACK), "6: %s at %s is clear of walls and obstacles (%s)" % [kind_of(enemy), _point_text(enemy.global_position), label])
					check_eq(enemy.is_dormant(), index != start, "6: only the start group is awake (%s)" % label)
					var route := arena.nav.with_radius(enemy.body_radius + Enemy.NAV_MARGIN).find_path(enemy.global_position, player.global_position)
					check(not route.is_empty(), "4: %s at %s has a way to the player (%s)" % [kind_of(enemy), _point_text(enemy.global_position), label])
				# The snitch (stage 8) is placed on top of a group and costs nothing.
				var fighters := ids.size() - ids.count(RunPlanner.SNITCH)
				check(fighters >= 1 and fighters <= RunPlanner.MAX_PER_HALL, "numbers: 1 to 9 fighters in hall %d (%d, %s)" % [index, fighters, label])
				check_eq(ids, plan().groups[index], "11: hall %d holds the group of the plan, in its order (%s)" % [index, label])
				costs.append(RunPlanner.cost_of(ids))
				total += costs[index]
				if index == diagonal(start) and plan().number <= 45:
					check(ids.has(RunPlanner.HEAVY), "12: from floor 45 the hall across from the start holds a heavy (%s: %s)" % [label, ids])
			for a in all.size():
				for b in a:
					check(flat(all[a].global_position).distance_to(flat(all[b].global_position)) > 0.5, "6: %s and %s do not stand in one spot at %s (%s)" % [kind_of(all[a]), kind_of(all[b]), _point_text(all[a].global_position), label])
			check(total <= plan().budget, "12: the groups cost no more than the budget (%d of %d, %s)" % [total, plan().budget, label])
			var others := 0.0
			for index in costs.size():
				if index != start:
					others += costs[index] / 3.0
					check(costs[start] <= costs[index], "12: the start hall is not stronger than hall %d (%s: %s)" % [index, label, costs])
			check(float(costs[start]) <= others * 0.7, "12: the start hall is clearly the weakest (%s: %s)" % [label, costs])
			var gap := flat(player.global_position).distance_to(flat(_nearest_enemy_position(group(start))))
			check(gap >= tuned(&"wave/min_spawn_distance") - 2.0 * tuned(&"wave/spawn_spread"), "6: the start group does not appear on top of the player (%.1f m, %s)" % [gap, label])
			if not await _finish_floor():
				return true
		await stop_game()
	return true


# --- the camera ---------------------------------------------------------------------------

## From every part of the floor: the camera stays where the stage allows, the
## player is on the screen and no wall between halls covers the player's body.
func test_the_camera_keeps_the_player_in_sight_everywhere() -> bool:
	if not await start_run(SEED):
		return true
	kill_all()
	var rig := _first_child_of_type(main, "CameraRig") as CameraRig
	var view := Rect2(Vector2.ZERO, Vector2(tree.root.size))
	var bounds := arena.get_bounds()
	var allowed := Stage.camera_bounds(bounds).grow(0.01)
	var points := 0
	var problems: Array[String] = []
	var x := bounds.position.x + 0.5
	while x <= bounds.end.x - 0.5:
		var z := bounds.position.y + 0.5
		while z <= bounds.end.y - 0.5:
			if arena.layout.is_free(Vector2(x, z), 0.42):
				points += 1
				player.global_position = Vector3(x, 0.0, z)
				player.reset_physics_interpolation()
				# The camera leads towards the cursor: the centre and two far corners of the screen.
				for mouse: Vector2 in [view.size * 0.5, Vector2.ZERO, view.size]:
					move_mouse(mouse)
					await frames(1)
					rig.snap_to_target()
					await frames(1)
					var camera := tree.root.get_camera_3d()
					var where := "player at %.1f,%.1f, cursor at %s" % [x, z, mouse]
					if not allowed.has_point(Vector2(rig.global_position.x, rig.global_position.z)):
						problems.append("the camera leaves its bounds (%s)" % where)
					for height: float in [1.0, 1.7]:
						var body := player.global_position + Vector3(0.0, height, 0.0)
						if not view.has_point(camera.unproject_position(body)):
							problems.append("the player is off the screen (%s)" % where)
						var query := PhysicsRayQueryParameters3D.create(camera.global_position, body, Layers.WORLD)
						var result := arena.get_world_3d().direct_space_state.intersect_ray(query)
						# The wall nearest to the camera is drawn as a low curb and hides nothing.
						if not result.is_empty() and (result["collider"] as Node).name != &"WallSouth":
							if (result["position"] as Vector3).distance_to(body) > 0.05:
								problems.append("%s covers the player at %.1f m of height (%s)" % [(result["collider"] as Node).name, height, where])
			z += 1.5
		x += 1.5
	check(points > 700, "control: the floor was walked over (%d points)" % points)
	check_eq(problems.size(), 0, "the camera keeps the player in sight (%d problems, first: %s)" % [problems.size(), problems[0] if not problems.is_empty() else ""])
	return true


# --- helpers --------------------------------------------------------------------------------

func planner_id(enemy: Node) -> StringName:
	return StringName(kind_of(enemy).to_lower())


## A hall next to the start hall with an open doorway between them.
func _open_neighbour() -> int:
	for index in neighbours(start_hall()):
		if doorway(start_hall(), index) != Vector3.INF:
			return index
	return -1


func _nearest(group_enemies: Array[Enemy]) -> float:
	var best := INF
	for enemy in group_enemies:
		if is_instance_valid(enemy) and not enemy.health.is_dead():
			best = minf(best, flat(enemy.global_position).distance_to(flat(player.global_position)))
	return best


func _nearest_enemy_position(group_enemies: Array[Enemy]) -> Vector3:
	var best := Vector3.INF
	var best_distance := INF
	for enemy in group_enemies:
		var distance := flat(enemy.global_position).distance_to(flat(player.global_position))
		if distance < best_distance:
			best_distance = distance
			best = enemy.global_position
	return best


func _somebody_in(group_index: int, hall: int) -> bool:
	for enemy in group(group_index):
		if hall_at(enemy.global_position) == hall:
			return true
	return false


func _all_active(group_index: int) -> bool:
	for enemy in group(group_index):
		if not enemy.is_active():
			return false
	return true


## Living enemies of `followers` that are neither in `hall` nor within 12 m of the player.
func _stragglers(followers: Array[Enemy], hall: int) -> Array[String]:
	var out: Array[String] = []
	for enemy in followers:
		if not is_instance_valid(enemy) or enemy.health.is_dead():
			continue
		if hall_at(enemy.global_position) == hall:
			continue
		if flat(enemy.global_position).distance_to(flat(player.global_position)) <= 12.0:
			continue
		out.append("%s@%s" % [kind_of(enemy), _point_text(enemy.global_position)])
	return out


func _free_point_near(centre: Vector3) -> Vector3:
	for ring in 8:
		for step in 8:
			var angle := TAU * step / 8.0
			var point := centre + Vector3(cos(angle), 0.0, sin(angle)) * float(ring)
			var local := arena.to_local(point)
			if arena.layout.is_free(Vector2(local.x, local.z), 0.6):
				return point
	return centre


## A place in `from_hall` and a sleeper of `to_hall` with nothing but the doorway
## between them: [Vector3, Enemy], or [] when there is none.
func _line_of_fire(from_hall: int, to_hall: int) -> Array:
	var door := doorway(from_hall, to_hall)
	var rect := halls()[from_hall].rect.grow(-0.6)
	var space := arena.get_world_3d().direct_space_state
	for dx in range(-8, 9):
		for dz in range(-8, 9):
			var point := Vector2(door.x + dx, door.z + dz)
			if not rect.has_point(point) or not arena.layout.is_free(point, 0.5):
				continue
			for enemy in group(to_hall):
				var from := Vector3(point.x, WeaponBase.ATTACK_HEIGHT, point.y)
				var to := Vector3(enemy.global_position.x, WeaponBase.ATTACK_HEIGHT, enemy.global_position.z)
				if from.distance_to(to) < 6.0:
					continue
				var query := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD | Layers.ENEMY_HURTBOX)
				query.collide_with_areas = true
				query.collide_with_bodies = true
				var result := space.intersect_ray(query)
				if result.get("collider") == enemy.hurtbox:
					return [Vector3(point.x, 0.0, point.y), enemy]
	return []


## X of a stretch of the west-east wall on the edge of hall `index`, at least 3 m
## from a doorway, with free floor on both sides. NAN when there is none.
func _wall_spot(index: int) -> float:
	var rect := halls()[index].rect
	var layout := arena.layout
	var x := rect.position.x + 4.0
	while x <= rect.end.x - 4.0:
		var solid := true
		for offset: float in [-3.0, -1.5, 0.0, 1.5, 3.0]:
			solid = solid and not layout.is_free(Vector2(x + offset, 0.0), 0.05)
		if solid and layout.is_free(Vector2(x, 1.0), 0.45) and layout.is_free(Vector2(x, -1.2), 0.6):
			return x
		x += 0.5
	return NAN


## Kills everybody until the fight is over and takes the first implant.
## True when the next floor (or the end of the run) is reached.
func _finish_floor() -> bool:
	for tick in 900:
		if director.state != FIGHT:
			break
		kill_all()
		await physics_frames(1)
	if director.state == RunDirector.State.VICTORY:
		return true
	if director.state != CHOOSING:
		failures.append("floor %d did not end with an implant choice (state %s)" % [plan().number, director.state])
		return false
	return await take_first_implant()


## Plays the run to its end. One line per regular floor: the plan, the walls and
## obstacles, the player's place and every enemy of every hall.
func _survey_run() -> Array[String]:
	var lines: Array[String] = []
	for step in RunPlanner.floor_count():
		if not plan().is_boss:
			var parts := PackedStringArray([plan().describe(), str(hash(var_to_str(arena.layout.obstacles))), _point_text(player.global_position)])
			for index in halls().size():
				var texts := PackedStringArray()
				for enemy in group(index):
					texts.append("%s@%s%s" % [kind_of(enemy), _point_text(enemy.global_position), " asleep" if enemy.is_dormant() else ""])
				parts.append("hall %d: %s" % [index, ",".join(texts)])
			lines.append(" | ".join(parts))
		if not await _finish_floor():
			return lines
		if director.state == RunDirector.State.VICTORY:
			break
	return lines
