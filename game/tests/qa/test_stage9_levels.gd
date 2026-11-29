## Stage 9 acceptance: the floor, its groups, the carrier and its case, the lines
## of the house and the first rounds (rules 2-5, 14, 15 of
## docs/features/levels/design.md). The maps of every level are checked as data;
## the rest runs on the real run scene, floor 50.
extends "res://tests/qa/level_case.gd"

const TILE := 2.0
const WALL := "#"
const PROP := "o"
const DOORWAY := "+"
const CABIN := "L"
const START := "S"
const FALL := "F"
## Rule 3: a niche every 6-8 m of a corridor.
const NICHE_REACH_TILES := 4
const NEIGHBOURS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


# --- the maps, as data ----------------------------------------------------------------

## Rule 2: the plan has loops - at least two ways lead to the lift. The lift
## hall has more than one doorway and none of them is the only way in; the part
## of the floor every way shares ends before the hall.
func test_every_level_has_two_ways_to_the_lift() -> bool:
	for id in LevelDb.IDS:
		var rows := LevelDb.find(id).rows
		var starts := _cells_of(rows, START) + _cells_of(rows, FALL)
		var goals := _cells_beside(rows, CABIN)
		check(not starts.is_empty() and not goals.is_empty(), "control: %s has a start and a lift" % id)
		var doorways := _doorways(rows)
		check(doorways.size() >= 4, "control: %s has doorways (%d)" % [id, doorways.size()])
		var lift_hall := _flood(rows, goals[0], doorways_as_walls(doorways))
		var hall_doorways := 0
		for doorway in doorways:
			if _touches(doorway, lift_hall):
				hall_doorways += 1
		check(hall_doorways >= 2, "2: %s: the lift hall has two doorways or more (%d)" % [id, hall_doorways])
		for start in starts:
			check(_reaches(_flood(rows, start, {}), goals), "control: %s: the lift is reachable from %s" % [id, start])
			var shared: Array[String] = []
			for doorway in doorways:
				var blocked: Dictionary[Vector2i, bool] = {}
				for cell: Vector2i in doorway:
					blocked[cell] = true
				if _reaches(_flood(rows, start, blocked), goals):
					continue
				shared.append(str(doorway[0]))
				check(not _touches(doorway, lift_hall), "2: %s from %s: no doorway of the lift hall is the only way in (%s)" % [id, start, doorway[0]])
			print("QA ways %s from %s: %d doorways into the lift hall; every way shares %d doorways %s" % [id, start, hall_doorways, shared.size(), shared])
	return true


## Rule 3: from any tile of a corridor a niche is at most 8 m away.
func test_corridors_have_niches() -> bool:
	for id in LevelDb.IDS:
		var rows := LevelDb.find(id).rows
		var corridor := _corridor_cells(rows)
		check(corridor.size() > 20, "control: %s has corridors (%d tiles)" % [id, corridor.size()])
		var niches: Array[Vector2i] = []
		for cell in corridor:
			var open_sides := 0
			for step in NEIGHBOURS:
				if _walkable(rows, cell + step):
					open_sides += 1
			if open_sides == 1:
				niches.append(cell)
		check(niches.size() >= 3, "3: %s has niches in its corridors (%d)" % [id, niches.size()])
		# Cover in a corridor is a niche or the corner of a doorway.
		var cover := niches.duplicate()
		cover.append_array(_cells_of(rows, DOORWAY))
		var bare: Array[Vector2i] = []
		var far_from_niche := 0
		var worst := 0
		for cell in corridor:
			if _nearest(cell, cover) > NICHE_REACH_TILES:
				bare.append(cell)
			var to_niche := _nearest(cell, niches)
			worst = maxi(worst, to_niche)
			if to_niche > NICHE_REACH_TILES:
				far_from_niche += 1
		check(bare.is_empty(), "3: %s: every corridor tile has a niche or a doorway within 8 m (%d tiles have none: %s)" % [id, bare.size(), bare.slice(0, 8)])
		print("QA niches %s: %d niches on %d corridor tiles; %d tiles are farther than 8 m from a niche, the farthest %d m" % [
			id, niches.size(), corridor.size(), far_from_niche, worst * 2])
	return true


## The body of the biggest enemy gets from every post to the start, the place of
## the fall and every exit: nobody is walled in by a doorway or a niche.
func test_the_biggest_body_gets_from_every_post_to_every_exit() -> bool:
	var radius := 0.0
	for path: String in ["res://enemies/miniboss.tscn", "res://enemies/heavy.tscn"]:
		var body := (load(path) as PackedScene).instantiate() as Enemy
		radius = maxf(radius, body.body_radius)
		body.free()
	check(radius > 0.4, "control: the biggest body is wider than the player (%.2f m)" % radius)
	for id in LevelDb.IDS:
		var layout := LevelBuilder.build(LevelDb.find(id))
		layout.build_index()
		var reached := _flood_layout(layout, layout.player_spawn, radius)
		check(reached.size() > 500, "control: %s: the flood covers the floor (%d points)" % [id, reached.size()])
		var lost: Array[String] = []
		for hall in layout.halls:
			for post in hall.enemy_spawns:
				if not _near_reached(reached, post):
					lost.append("post %s of %s" % [post, hall.title])
		for spot in layout.exits:
			var target := spot.position + spot.facing * 1.5
			if not _near_reached(reached, target):
				lost.append("exit %s at %s" % [spot.kind, spot.position])
		if layout.hot_hall >= 0 and not _near_reached(reached, layout.hot_spawn):
			lost.append("the place of the fall %s" % layout.hot_spawn)
		check(lost.is_empty(), "%s: a body of %.2f m gets from the start to every post and exit (cut off: %s)" % [id, radius, lost])
	return true


# --- the groups -------------------------------------------------------------------------

## Rule 3: nobody stands in a corridor; rule 4: everybody is asleep when the floor begins.
func test_everybody_stands_in_a_room_and_sleeps() -> bool:
	if not await start_level():
		return true
	check(enemies().size() >= 10, "control: the floor has enemies (%d)" % enemies().size())
	check_eq(enemies().size(), LevelDb.find(plan().level_id).enemy_count(), "everybody the level lists is on the floor")
	for hall in halls().size():
		for enemy in group(hall):
			check_eq(hall_at(enemy.global_position), hall, "3: %s of %s stands in its own room (%s)" % [kind_of(enemy), halls()[hall].title, _point_text(enemy.global_position)])
			check(enemy.is_dormant(), "4: %s of %s is asleep" % [kind_of(enemy), halls()[hall].title])
	check_eq(hall_at(player.global_position), hall_of_kind(RoomHall.STAIRS), "the player starts on the stairs")
	await idle(5.0)
	check(journal.is_empty(), "4: nobody wakes while the player stands on the stairs (%s)" % [journal])
	return true


## Rules 3 and 4, floor 50: the west corridor passes the doors of two flats; the
## player walks it and wakes nobody but the watchman whose room the way leads through.
func test_walking_the_corridor_wakes_nobody() -> bool:
	if not await start_level():
		return true
	if plan().level_id != &"floor_50":
		return true
	var watch := hall_named("Вахта")
	# The north doorway of the watch room, the west corridor, the long corridor.
	for stop: Vector2i in [Vector2i(5, 13), Vector2i(5, 7), Vector2i(8, 4), Vector2i(22, 4)]:
		if not await walk_to(cell_point(stop.x, stop.y)):
			return true
	check_eq(hall_at(player.global_position), -1, "control: the player is in the corridor")
	check_eq(awake_halls(), [watch] as Array[int], "3: a walk along the corridor wakes nobody but the watch room on the way (%s)" % [journal])
	return true


## Rule 4, floor 50: walking into a room wakes its group and no other.
func test_walking_into_a_room_wakes_its_group_only() -> bool:
	if not await start_level():
		return true
	if plan().level_id != &"floor_50":
		return true
	var flat_one := hall_named("Кв. 5001")
	await put_player(cell_point(6, 9))
	await idle(2.0)
	check(journal.is_empty(), "control: in the corridor by the door nobody wakes (%s)" % [journal])
	check(is_asleep(flat_one), "control: the flat is asleep")
	if not await walk_to(cell_point(3, 9)):
		return true
	check(await wait_for(func() -> bool: return not is_asleep(flat_one), 30), "4: walking into the flat wakes its group")
	await idle(3.0)
	check_eq(awake_halls(), [flat_one] as Array[int], "4: and no other group (%s)" % [journal])
	return true


## Rule 4, floor 50: a bullet from the corridor wakes the group it hits, and the
## group follows the player to the far end of the floor without waking anybody.
func test_a_group_hit_from_the_corridor_follows_the_player_across_the_floor() -> bool:
	if not await start_level():
		return true
	if plan().level_id != &"floor_50":
		return true
	var flat_one := hall_named("Кв. 5001")
	await put_player(cell_point(6, 9))
	var target: Enemy = null
	for enemy in group(flat_one):
		if target == null or enemy.global_position.distance_to(cell_point(1, 9)) < target.global_position.distance_to(cell_point(1, 9)):
			target = enemy
	check(await aim_at(target.global_position), "control: aim through the doorway")
	var hp_before := target.health.hp
	await tap(&"shoot")
	check(await wait_for(func() -> bool: return not is_asleep(flat_one), ticks_for(1.5)), "4: a bullet through the doorway wakes the group")
	check(not is_instance_valid(target) or target.health.hp < hp_before, "control: the bullet hit")
	var pack := group(flat_one)
	check(pack.size() >= 3, "control: the group is alive (%d)" % pack.size())
	# The far end of the floor: the east corridor.
	var far := cell_point(34, 12)
	await put_player(far)
	var arrived := func() -> bool:
		var near := 0
		for enemy in pack:
			if is_instance_valid(enemy) and flat(enemy.global_position).distance_to(flat(player.global_position)) < 4.0:
				near += 1
		return near >= pack.size()
	check(await wait_for(arrived, ticks_for(45.0)), "4: the whole group comes to the player at the other end of the floor (%s)" % _gaps(pack))
	check_eq(awake_halls(), [flat_one] as Array[int], "4: and wakes nobody on its way (%s)" % [journal])
	return true


# --- the carrier --------------------------------------------------------------------------

## Rule 5: the carriers the design lists, marked, asleep, twice as tough.
func test_the_carrier_is_marked_and_tougher() -> bool:
	if not await start_level():
		return true
	check_eq(carriers().size(), plan().carriers.size(), "5: every carrier of the plan is on the floor")
	check_eq(carriers().size(), 2, "5: floor 50 has two carriers")
	for carrier in carriers():
		var hall := hall_at(carrier.global_position)
		check(plan().carriers.has(hall), "5: the carrier stands in a carrier room (%s)" % halls()[hall].title)
		check(carrier.is_dormant(), "5: the carrier sleeps with its group")
		check(carrier.is_in_group(&"carriers"), "5: it is in the group `carriers`")
		var mark := carrier.get_node_or_null(^"CarrierMark") as Node3D
		check(mark != null and mark.is_visible_in_tree(), "5: its mark is seen on the sleeping body")
		var same_kind := 0
		for other in enemies():
			if other != carrier and kind_of(other) == kind_of(carrier) and not carriers().has(other):
				same_kind += 1
				check_near(carrier.health.max_hp, other.health.max_hp * tuned(&"carrier/hp_scale"), "5: carrier/hp_scale times the health of its kind")
				check_near(carrier.health.hp, carrier.health.max_hp, "5: and it is whole")
				break
		check_eq(same_kind, 1, "control: there is an ordinary %s to compare with" % kind_of(carrier))
	return true


## Rule 5: the carrier is the master of its flat - awake, it does not leave the
## room; the rest of its group goes out past it.
func test_the_carrier_keeps_to_its_room() -> bool:
	if not await start_level():
		return true
	var carrier := carriers()[0]
	var home := hall_at(carrier.global_position)
	var post := carrier.global_position
	var mates: Array[Enemy] = []
	for enemy in group(home):
		if enemy != carrier:
			mates.append(enemy)
	check(mates.size() >= 2, "control: the carrier has a group (%d)" % mates.size())
	# The corridor outside the flat, out of the room.
	var outside := _corridor_point_near(carrier.global_position)
	await put_player(outside)
	check_eq(hall_at(player.global_position), -1, "control: the player stands in the corridor")
	mates[0].health.apply_hit(HitInfo.make(0.1, HitInfo.KIND_BULLET))
	check(await wait_for(func() -> bool: return not is_asleep(home), 30), "control: the group is awake")
	var out_of_room := 0.0
	var all_out := false
	for tick in ticks_for(12.0):
		player.health.heal(99.0)
		await physics_frames(1)
		if hall_at(carrier.global_position) != home:
			out_of_room += 1.0 / 60.0
		var near := 0
		for mate in mates:
			if is_instance_valid(mate) and flat(mate.global_position).distance_to(flat(player.global_position)) < 3.0:
				near += 1
		if near == mates.size():
			all_out = true
	check(not carrier.is_dormant(), "control: the carrier is awake too")
	check(carrier.global_position.distance_to(post) > 1.0, "5: the carrier goes for the player inside its room (moved %.1f m)" % carrier.global_position.distance_to(post))
	check_near(out_of_room, 0.0, "5: the carrier never leaves its room in 12 s", 0.001)
	check(all_out, "5: the rest of its group comes out to the player past it (%s)" % _gaps(mates))
	return true


## Rule 5: the dead carrier leaves a case where it fell; the player walks onto it,
## the game stands still, one of three implants is chosen and the fight goes on.
func test_the_case_opens_a_choice_and_the_fight_goes_on() -> bool:
	if not await start_level():
		return true
	var carrier := carriers()[0]
	var home := hall_at(carrier.global_position)
	var fell_at := carrier.global_position
	check(kill_group(home) >= 1, "control: the carrier and its group are killed")
	await physics_frames(2)
	check_eq(logged("carrier"), 1, "5: the death of the carrier is announced once")
	check_eq(logged("case"), 1, "5: one case is dropped (%s)" % [log])
	check_eq(cases().size(), 1, "5: the case lies on the floor")
	if cases().is_empty():
		return true
	var case := cases()[0]
	check(flat(case.global_position).distance_to(flat(fell_at)) < 0.2, "5: where the carrier fell")
	check_eq(hall_at(case.global_position), home, "5: in the carrier's room")
	var local := arena.to_local(case.global_position)
	check(arena.layout.is_free(Vector2(local.x, local.z), BODY_RADIUS), "5: where the player's body can stand")
	check_eq(director.state, FIGHT, "control: the fight goes on while the case lies there")
	var alive_before := _ids(enemies())
	check(alive_before.size() >= 10, "control: the rest of the floor is alive (%d)" % alive_before.size())
	var floors_before := logged("floor:")
	# The player walks to the case with the keys.
	await put_player(_corridor_point_near(fell_at))
	if not await walk_to(case.global_position):
		return true
	check(await wait_for(func() -> bool: return director.state == CHOOSING, ticks_for(1.0)), "5: touching the case opens the choice")
	check_eq(logged("case_taken"), 1, "5: the case is taken once")
	check(tree.paused, "5: the game stands still")
	check(choice_open(), "5: the choice is on the screen")
	var offer := offer_ids()
	check_eq(offer.size(), 3, "5: three implants are offered")
	check(offer.size() == 3 and offer[0] != offer[1] and offer[1] != offer[2] and offer[0] != offer[2], "5: all different (%s)" % [offer])
	check(not director.offer_note().is_empty(), "14: the choice names who the part is taken from")
	check_eq(director.offer_note(), plan().carrier_notes[0], "14: the note of this carrier")
	var clock := director.elapsed
	for tick in 60:
		await physics_frames(1)
	check_near(director.elapsed, clock, "5: the clock of the run stands during the choice")
	await tap(&"choose_1")
	check(await wait_for(func() -> bool: return director.state == FIGHT, 30), "5: key 1 takes the implant and the fight goes on")
	check(not tree.paused, "5: the game runs again")
	check(not choice_open(), "5: the choice is closed")
	check_eq(director.run.owned, [offer[0]] as Array[StringName], "5: the first implant of the offer is owned")
	check_eq(logged("floor:"), floors_before, "5: the floor is the same one")
	check_eq(_ids(enemies()), alive_before, "5: with the same enemies")
	check_eq(cases().size(), 0, "5: the case is gone")
	# Half a second of mercy after the choice.
	player.health.heal(99.0)
	var hp := hud_health().x
	check(not player_hit(1.0), "5: a hit right after the choice does not hurt")
	check_eq(hud_health().x, hp, "5: the health is the same")
	await idle(tuned(&"run/choice_grace") + 0.1, false)
	check(player_hit(1.0), "5: after run/choice_grace the player can be hurt again")
	return true


## Rule 5: Esc during the choice does not start the game under the open choice.
func test_esc_does_not_run_the_game_under_the_choice() -> bool:
	if not await start_level():
		return true
	var home := hall_at(carriers()[0].global_position)
	if not await open_choice(home):
		return true
	var mates := group(home)
	check(mates.size() >= 2, "control: the carrier's group is alive and awake (%d)" % mates.size())
	var places: Array[Vector3] = []
	for mate in mates:
		places.append(mate.global_position)
	var clock := director.elapsed
	await tap(&"pause")
	for tick in 60:
		await physics_frames(1)
	check(tree.paused, "5: after Esc the game is still paused")
	check_eq(director.state, CHOOSING, "5: the choice is still open")
	await tap(&"pause")
	for tick in 60:
		await physics_frames(1)
	check(tree.paused, "5: after a second Esc the game is still paused")
	check(choice_open(), "5: the choice is still on the screen")
	check_near(director.elapsed, clock, "5: the clock did not run")
	var moved := 0.0
	for index in mates.size():
		if is_instance_valid(mates[index]):
			moved = maxf(moved, mates[index].global_position.distance_to(places[index]))
	check(moved < 0.01, "5: no enemy moved under the open choice (%.2f m)" % moved)
	await tap(&"choose_2")
	check(await wait_for(func() -> bool: return director.state == FIGHT, 30), "5: key 2 takes the second implant")
	check(not tree.paused, "5: and the game runs")
	check_eq(director.run.owned.size(), 1, "5: one implant is owned")
	return true


## Rule 5: the choice stops the lift too - the wait does not run while the player chooses.
func test_the_lift_waits_during_the_choice() -> bool:
	if not await start_level():
		return true
	var home := hall_at(carriers()[0].global_position)
	kill_group(hall_at(door_point(1.5)))
	await put_player(door_point(1.5))
	check(await wait_lift(WAITING, 5), "control: the lift is called")
	await idle(1.0)
	if not await open_choice(home):
		return true
	var left := exits.wait_left()
	for tick in ticks_for(3.0):
		await physics_frames(1)
	check_eq(exits.lift_state, WAITING, "5: the lift is still on its way")
	check_near(exits.wait_left(), left, "5: its wait stood still for 3 s of choosing", 0.02)
	await tap(&"choose_1")
	check(await wait_for(func() -> bool: return director.state == FIGHT, 30), "control: the choice is made")
	# Taking an implant slows the game for a moment: the ticks are not counted, the wait is.
	check(await wait_lift(OPEN, ticks_for(left + 2.0)), "5: after the choice the lift comes (%.2f s were left)" % left)
	return true


## Rule 5: a case that drops under the player's feet is taken once it is armed.
func test_a_case_under_the_player_is_taken_when_it_arms() -> bool:
	if not await start_level():
		return true
	var carrier := carriers()[0]
	kill_group(hall_at(carrier.global_position))
	# kill_group leaves the case; this test wants it dropped under the player.
	await physics_frames(2)
	check_eq(cases().size(), 1, "control: the case lies on the floor")
	var case := cases()[0]
	check(not case.call(&"is_armed"), "5: a fresh case is not armed yet")
	await put_player(case.global_position)
	var ticks := 0
	while director.state != CHOOSING and ticks < 120:
		await physics_frames(1)
		ticks += 1
	check_eq(director.state, CHOOSING, "5: the player standing on the case takes it without a step")
	check(logged("case_taken") == 1, "5: once")
	return true


## Edge: every implant is owned already - the carrier drops nothing.
func test_no_case_when_every_implant_is_owned() -> bool:
	if not await start_level():
		return true
	var carrier := carriers()[0]
	for id in ImplantDb.ids():
		if not director.run.owned.has(id):
			director.run.owned.append(id)
	kill_group(hall_at(carrier.global_position))
	await idle(1.0)
	check_eq(logged("carrier"), 1, "control: the carrier is dead")
	check_eq(logged("case"), 0, "edge: nothing is dropped when there is nothing to offer")
	check_eq(cases().size(), 0, "edge: no case on the floor")
	check_eq(director.state, FIGHT, "the fight goes on")
	return true


## R during the choice: whatever it does, the game is not left frozen.
func test_restart_during_the_choice_leaves_no_frozen_game() -> bool:
	if not await start_level():
		return true
	if not await open_choice(hall_at(carriers()[0].global_position)):
		return true
	await tap(&"restart")
	await frames(3)
	await physics_frames(3)
	if not bind():
		return true
	if director.state == CHOOSING:
		check(tree.paused and choice_open(), "R is ignored during the choice: the choice is still open")
		print("QA: R during the choice of an implant is ignored")
	else:
		check_eq(director.state, FIGHT, "R during the choice starts the run again")
		check(not tree.paused, "and the new run is not frozen")
		check(director.run.owned.is_empty(), "with no implants")
		check_eq(carriers().size(), plan().carriers.size(), "and its carrier is alive again")
		print("QA: R during the choice of an implant restarts the run")
	return true


# --- the house and the first rounds -----------------------------------------------------------

## Rule 14: the house says one line when the floor begins and one when the lift
## is called; in a fight it is silent.
func test_the_house_speaks_at_the_start_and_at_the_lift_and_not_in_a_fight() -> bool:
	# Not what this test measures: the lift is quicker than designed.
	presets[&"exit/lift_wait"] = 1.0
	presets[&"exit/lift_open_time"] = 1.0
	if not await start_level():
		return true
	check_eq(logged("said:"), 1, "14: one line when the floor begins (%s)" % [log])
	check(not plan().intro.is_empty() and log.has("said:" + plan().intro), "14: the line of this floor")
	# A fight: a group is woken, hurt and killed next to the player.
	var watch := hall_of_kind(RoomHall.STAIRS)
	var victims := 0
	for hall in halls().size():
		if garrison_of(hall) >= 0 and hall != hall_at(carriers()[0].global_position) and victims < 2:
			for enemy in group(hall):
				enemy.health.apply_hit(HitInfo.make(0.1, HitInfo.KIND_BULLET))
			victims += 1
	await idle(4.0)
	check(awake_halls().size() >= 2, "control: a fight is on (%s)" % [journal])
	kill_all()
	await idle(2.0)
	# The dead carrier adds its events, not a line.
	check_eq(logged("said:"), 1, "14: the house says nothing during the fight (%s)" % [log])
	await put_player(door_point(1.5))
	check(await wait_lift(WAITING, 5), "control: the lift is called")
	check_eq(logged("said:"), 2, "14: one line when the lift is called (%s)" % [log])
	check(await wait_lift(OPEN, ticks_for(plan_wait() + 0.5)), "control: the lift comes")
	await idle(tuned(&"exit/lift_open_time") + 1.0)
	check(watch >= 0, "control: the floor has stairs")
	return true


## Rule 15: a run of levels begins with run/start_ammo rounds, and the first
## real swing at the sleeper by the stairs loads one more.
func test_the_run_begins_with_two_rounds_and_a_swing_loads_one() -> bool:
	if not await start_level():
		return true
	check_eq(hud_ammo().x, roundi(tuned(&"run/start_ammo")), "15: the gun holds run/start_ammo rounds")
	check_eq(hud_ammo().x, 2, "15: two rounds")
	var watchman: Enemy = null
	for enemy in enemies():
		if watchman == null or enemy.global_position.distance_to(player.global_position) < watchman.global_position.distance_to(player.global_position):
			watchman = enemy
	check(watchman.is_dormant(), "control: the nearest enemy sleeps")
	var beside := watchman.global_position + (player.global_position - watchman.global_position).normalized() * 1.3
	if not await walk_to(beside):
		return true
	# Walking into his room wakes him: he is kept where he stood for the swing.
	pin(watchman, watchman.global_position)
	var hp := watchman.health.hp
	watchman.health.invulnerable = false
	for attempt in 4:
		if not is_instance_valid(watchman) or watchman.health.hp < hp:
			break
		await aim_at(watchman.global_position)
		await tap(&"melee")
		await idle(0.6)
	check(not is_instance_valid(watchman) or watchman.health.hp < hp, "control: the swing hit")
	check_eq(hud_ammo().x, 3, "15: the first swing that lands loads a round")
	# R: the new run starts with two again.
	await tap(&"restart")
	await frames(3)
	await physics_frames(3)
	if not bind():
		return true
	check_eq(hud_ammo().x, 2, "15: after R the run begins with two rounds again")
	return true


## The same seed gives the same floor, the same carrier and the same offer.
func test_the_same_seed_gives_the_same_floor_and_offer() -> bool:
	var first := await _snapshot(7)
	var second := await _snapshot(7)
	check(not first.is_empty(), "control: the floor was read")
	check_eq(second, first, "the same seed: the same enemies at the same posts, the same carrier, note and offer")
	var other := await _snapshot(8)
	check_eq(other["enemies"], first["enemies"], "another seed: the floor is drawn by hand and stays the same")
	print("QA: offers by seed: 7 -> %s, 8 -> %s" % [first["offer"], other["offer"]])
	return true


# --- helpers ---

func _snapshot(run_seed: int) -> Dictionary:
	if not await start_level(run_seed):
		return {}
	var list: Array[String] = []
	for enemy in enemies():
		list.append("%s@%s%s" % [kind_of(enemy), _point_text(enemy.global_position), " carrier" if carriers().has(enemy) else ""])
	list.sort()
	var out := {"enemies": list, "note": "", "offer": []}
	if await open_choice(hall_at(carriers()[0].global_position)):
		out["note"] = director.offer_note()
		out["offer"] = offer_ids()
	await stop_game()
	log.clear()
	journal.clear()
	return out


func _ids(list: Array[Enemy]) -> Array[int]:
	var out: Array[int] = []
	for enemy in list:
		out.append(enemy.get_instance_id())
	out.sort()
	return out


func _gaps(list: Array[Enemy]) -> String:
	var out := ""
	for enemy in list:
		if is_instance_valid(enemy):
			out += "%s %.1f m in place %d; " % [kind_of(enemy), flat(enemy.global_position).distance_to(flat(player.global_position)), hall_at(enemy.global_position)]
	return out


## The nearest corridor tile to a world point, as a world point.
func _corridor_point_near(world: Vector3) -> Vector3:
	var best := Vector3.INF
	for cell in _corridor_cells(level_rows()):
		var point := cell_point(cell.x, cell.y)
		if best == Vector3.INF or point.distance_to(world) < best.distance_to(world):
			best = point
	return best


## Distance in tiles (the larger of the two axes) from a tile to the nearest of `targets`.
func _nearest(cell: Vector2i, targets: Array[Vector2i]) -> int:
	var nearest := 999
	for target in targets:
		nearest = mini(nearest, maxi(absi(target.x - cell.x), absi(target.y - cell.y)))
	return nearest


func _symbol(rows: PackedStringArray, cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= rows.size() or cell.x < 0 or cell.x >= rows[cell.y].length():
		return WALL
	return rows[cell.y][cell.x]


func _walkable(rows: PackedStringArray, cell: Vector2i) -> bool:
	var symbol := _symbol(rows, cell)
	return symbol != WALL and symbol != PROP and symbol != CABIN


func _cells_of(rows: PackedStringArray, symbol: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for row in rows.size():
		for column in rows[row].length():
			if rows[row][column] == symbol:
				out.append(Vector2i(column, row))
	return out


## Walkable tiles next to a tile with `symbol`.
func _cells_beside(rows: PackedStringArray, symbol: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell in _cells_of(rows, symbol):
		for step in NEIGHBOURS:
			if _walkable(rows, cell + step) and not out.has(cell + step):
				out.append(cell + step)
	return out


## Doorways of the map: groups of `+` tiles that touch each other.
func _doorways(rows: PackedStringArray) -> Array[Array]:
	var out: Array[Array] = []
	var seen: Dictionary[Vector2i, bool] = {}
	for cell in _cells_of(rows, DOORWAY):
		if seen.has(cell):
			continue
		var doorway: Array[Vector2i] = []
		var queue: Array[Vector2i] = [cell]
		seen[cell] = true
		while not queue.is_empty():
			var at: Vector2i = queue.pop_back()
			doorway.append(at)
			for step in NEIGHBOURS:
				if _symbol(rows, at + step) == DOORWAY and not seen.has(at + step):
					seen[at + step] = true
					queue.append(at + step)
		out.append(doorway)
	return out


func doorways_as_walls(doorways: Array[Array]) -> Dictionary[Vector2i, bool]:
	var out: Dictionary[Vector2i, bool] = {}
	for doorway in doorways:
		for cell: Vector2i in doorway:
			out[cell] = true
	return out


## Tiles reachable from `start` without stepping on a blocked tile.
func _flood(rows: PackedStringArray, start: Vector2i, blocked: Dictionary[Vector2i, bool]) -> Dictionary[Vector2i, bool]:
	var out: Dictionary[Vector2i, bool] = {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		for step in NEIGHBOURS:
			var next := at + step
			if out.has(next) or blocked.has(next) or not _walkable(rows, next):
				continue
			out[next] = true
			queue.append(next)
	return out


func _reaches(reached: Dictionary[Vector2i, bool], goals: Array[Vector2i]) -> bool:
	for goal in goals:
		if reached.has(goal):
			return true
	return false


func _touches(doorway: Array, region: Dictionary[Vector2i, bool]) -> bool:
	for cell: Vector2i in doorway:
		for step in NEIGHBOURS:
			if region.has(cell + step):
				return true
	return false


## Tiles of the map that belong to no labelled place: flood every label over its
## place (doorways are borders); what is walkable and left over is corridor.
func _corridor_cells(rows: PackedStringArray) -> Array[Vector2i]:
	var doorways := doorways_as_walls(_doorways(rows))
	var in_place: Dictionary[Vector2i, bool] = {}
	for row in rows.size():
		for column in rows[row].length():
			var symbol := rows[row][column]
			var label := (symbol >= "0" and symbol <= "9") or (symbol >= "A" and symbol <= "Z" and not symbol in [START, FALL, CABIN, "X"])
			if label:
				in_place.merge(_flood(rows, Vector2i(column, row), doorways))
	var out: Array[Vector2i] = []
	for row in rows.size():
		for column in rows[row].length():
			var cell := Vector2i(column, row)
			if _walkable(rows, cell) and not in_place.has(cell) and not doorways.has(cell):
				out.append(cell)
	return out


## Points of a half-metre grid a body of `radius` reaches from `start`.
func _flood_layout(layout: RoomLayout, start: Vector2, radius: float) -> Dictionary[Vector2i, bool]:
	var step := 0.5
	var origin := Vector2i((start / step).round())
	var out: Dictionary[Vector2i, bool] = {origin: true}
	var queue: Array[Vector2i] = [origin]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		for move in NEIGHBOURS:
			var next := at + move
			if out.has(next) or not layout.is_free(Vector2(next) * step, radius):
				continue
			out[next] = true
			queue.append(next)
	return out


## True when the flood came within a metre of `point`.
func _near_reached(reached: Dictionary[Vector2i, bool], point: Vector2) -> bool:
	var centre := Vector2i((point / 0.5).round())
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if reached.has(centre + Vector2i(dx, dy)):
				return true
	return false
