## Stage 9 acceptance: the hole (rule 10), the lift the snitch brings (rule 9),
## the finale (rule 16) and the run through all three floors, on the real run
## scene. Rules: docs/features/levels/design.md.
extends "res://tests/qa/level_case.gd"

const HOLE_FLOOR := 49
const LAST_FLOOR := 48
## Directions a slab is shot from, tried in this order.
const SIDES: Array[Vector3] = [
	Vector3(-1.0, 0.0, 0.0), Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.0, 0.0, 1.0),
]


# --- the hole ------------------------------------------------------------------------------

## Rule 10: the slab is floor until three bullets break it; a swing and a dash do
## nothing to it and load no round; the hole takes the player down at once, to the
## room that is awake, with the health he had.
func test_three_bullets_break_the_slab_and_the_hole_leads_down() -> bool:
	if not await start_level(7, HOLE_FLOOR):
		return true
	check_eq(hole_spots().size(), 1, "floor 49 has a weak slab")
	check(lift_spot() != null, "and a lift")
	var slab := exits.get_slabs()[0]
	kill_all()
	await idle(0.5)
	var kills := director.run.kills
	# The whole slab is floor: the player walks across it.
	await put_player(slab.global_position + Vector3(-2.5, 0.0, 0.0))
	press(&"move_right")
	check(await wait_for(func() -> bool: return player.global_position.x > slab.global_position.x + 2.0, ticks_for(2.0)),
		"10: the player walks across the whole slab (at %s)" % _point_text(player.global_position))
	release_all()
	await put_player(slab.global_position)
	await idle(1.0)
	check_eq(director.state, FIGHT, "10: standing on the whole slab is not an exit")
	check_eq(logged("taken"), 0, "10: nobody left")
	# A swing and a dash.
	loadout.set_ammo(4)
	await put_player(slab.global_position + Vector3(-1.2, 0.0, 0.0))
	check(await aim_at(slab.global_position), "control: aim at the slab")
	for swing in 3:
		await tap(&"melee")
		await idle(0.6)
	check_eq(int(slab.call(&"hits_taken")), 0, "10: a swing does not count")
	check_eq(hud_ammo().x, 4, "10: and loads no round")
	press(&"move_right")
	await physics_frames(2)
	await tap(&"dash")
	await idle(0.6)
	release_all()
	check_eq(int(slab.call(&"hits_taken")), 0, "10: a dash across it does not count")
	# Three bullets.
	var side := _clear_side(slab)
	await put_player(slab.global_position + side * 4.0)
	for shot in 3:
		check(not bool(slab.call(&"is_broken")), "10: %d bullets do not break the slab" % shot)
		check_eq(logged("slab"), 0, "10: no break is announced after %d bullets" % shot)
		check(await aim_at(slab.global_position), "control: aim at the slab")
		await tap(&"shoot")
		await idle(0.5)
		check_eq(int(slab.call(&"hits_taken")), shot + 1, "10: bullet %d counts" % (shot + 1))
	check(bool(slab.call(&"is_broken")), "10: the third bullet breaks the slab")
	check_eq(logged("slab"), 1, "10: the break is announced once (%s)" % [log])
	check_eq(hud_ammo().x, 1, "10: it cost three rounds")
	check_eq(director.run.kills, kills, "the slab is not counted as a kill")
	await idle(3.0)
	check_eq(director.state, FIGHT, "edge: the hole waits, the floor goes on")
	check_eq(plan().number, HOLE_FLOOR, "edge: on the same floor")
	check_eq(logged("slab"), 1, "the break is not announced again")
	# The fourth bullet flies over the hole.
	check(await aim_at(slab.global_position), "control: aim at the hole")
	await tap(&"shoot")
	await idle(0.3)
	check_eq(int(slab.call(&"hits_taken")), 3, "the hole takes no more bullets")
	# Down.
	player.health.invulnerable = false
	player_hit(1.0)
	await idle(1.2, false)
	player_hit(1.0)
	await idle(1.2, false)
	var health := hud_health()
	var ammo := hud_ammo()
	check_eq(health.x, health.y - 2, "control: the player has two wounds")
	if not await walk_to(slab.global_position, false):
		return true
	check(await wait_for(func() -> bool: return plan().number == LAST_FLOOR, 10, false), "10: a step into the hole is the way down, at once")
	check_eq(logged("taken:hole"), 1, "10: the exit is announced once, as the hole (%s)" % [log])
	check_eq(logged("called:") + logged("opened:"), 0, "10: no lift was needed")
	await physics_frames(3)
	var layout := arena.layout
	check(layout.hot_hall >= 0, "floor 48 has a place to fall into")
	var landing := arena.to_global(Vector3(layout.hot_spawn.x, 0.0, layout.hot_spawn.y))
	check(flat(player.global_position).distance_to(flat(landing)) < 0.6, "10: the player lands at the place of the fall (%s)" % _point_text(player.global_position))
	check_eq(awake_halls(), [layout.hot_hall] as Array[int], "10: the group of that room is awake and no other")
	check_eq(hud_health(), health, "11: the hole does not heal")
	check_eq(hud_ammo(), ammo, "the rounds come down with the player")
	check_eq(newcomers().size(), 0, "10: with nobody chasing, nobody jumps after the player")
	check_eq(exits.lift_state, IDLE, "the lift of the new floor waits to be called")
	return true


## Rule 10, the price of a fight on the slab: a bullet goes to the enemy on its
## line, not to the slab, and one swing at an enemy on the slab loads its round.
func test_the_slab_does_not_take_what_is_meant_for_an_enemy() -> bool:
	if not await start_level(7, HOLE_FLOOR):
		return true
	var slab := exits.get_slabs()[0]
	var keeper := await _one_sleeper(hall_named("Прачечная"))
	if keeper == null:
		return true
	keeper.health.set_max_hp(50.0)
	var side := _clear_side(slab)
	# The enemy stands behind the slab on the line of fire.
	pin(keeper, slab.global_position - side * 3.0)
	loadout.set_ammo(6)
	await put_player(slab.global_position + side * 4.0)
	check(await aim_at(slab.global_position), "control: aim at the slab, the enemy is behind it")
	var hp := keeper.health.hp
	await tap(&"shoot")
	await idle(0.4)
	check(keeper.health.hp < hp, "10: the bullet flies over the slab and hits the enemy behind it")
	check_eq(int(slab.call(&"hits_taken")), 0, "10: and does not count on the slab")
	# The enemy stands on the slab.
	pin(keeper, slab.global_position)
	await idle(0.3)
	hp = keeper.health.hp
	check(await aim_at(slab.global_position), "control: aim at the enemy on the slab")
	await tap(&"shoot")
	await idle(0.4)
	check(keeper.health.hp < hp, "10: an enemy on the slab takes the bullet")
	check_eq(int(slab.call(&"hits_taken")), 0, "10: the slab under it does not")
	# One swing at the enemy on the slab.
	await put_player(slab.global_position + side * 1.3)
	loadout.set_ammo(2)
	hp = keeper.health.hp
	for attempt in 3:
		if keeper.health.hp < hp:
			break
		await aim_at(slab.global_position)
		await tap(&"melee")
		await idle(0.6)
	check(keeper.health.hp < hp, "control: the swing hit the enemy")
	check_eq(hud_ammo().x, 3, "10: the swing loads the round for the enemy, nothing for the slab")
	check_eq(int(slab.call(&"hits_taken")), 0, "10: the swing did not count on the slab")
	check_eq(director.state, FIGHT, "the fight goes on")
	return true


## Edge: for enemies the slab and the hole are floor - they walk over both and
## the hole takes nobody but the player.
func test_enemies_walk_over_the_slab_and_the_hole() -> bool:
	if not await start_level(7, HOLE_FLOOR):
		return true
	var slab := exits.get_slabs()[0]
	var boiler := hall_at(slab.global_position)
	var runner: Enemy = null
	for enemy in group(boiler):
		if kind_of(enemy) == "Raider":
			runner = enemy
	check(runner != null, "control: the boiler room has a raider")
	await kill_all_but([runner])
	var side := _clear_side(slab)
	for broken in [false, true]:
		if broken:
			loadout.set_ammo(6)
			unpin(runner)
			put_enemy(runner, slab.global_position - side * 9.0)
			await put_player(slab.global_position + side * 4.0)
			pin(runner, slab.global_position + Vector3(side.z, 0.0, side.x) * 6.0)
			for shot in 3:
				await aim_at(slab.global_position)
				await tap(&"shoot")
				await idle(0.4)
			check(bool(slab.call(&"is_broken")), "control: the slab is broken")
			unpin(runner)
		# The enemy on one side of the slab, the player on the other.
		put_enemy(runner, slab.global_position - side * 3.5)
		await put_player(slab.global_position + side * 3.5)
		var crossed := false
		for tick in ticks_for(4.0):
			player.health.heal(99.0)
			await physics_frames(1)
			if not is_instance_valid(runner):
				break
			if flat(runner.global_position).distance_to(flat(slab.global_position)) < 0.7:
				crossed = true
		check(is_instance_valid(runner) and not runner.health.is_dead(), "edge: the raider is alive after crossing the %s" % ("hole" if broken else "slab"))
		check(crossed, "edge: the raider runs straight over the %s to the player" % ("hole" if broken else "slab"))
		check(is_instance_valid(runner) and flat(runner.global_position).distance_to(flat(player.global_position)) < 2.5,
			"edge: and reaches him")
		check_eq(director.state, FIGHT, "edge: an enemy on the %s ends nothing" % ("hole" if broken else "slab"))
		check_eq(logged("taken"), 0, "edge: nobody left the floor")
	return true


## Rule 10: the three nearest of those who chase the player jump after him and
## land beside him on the next floor.
func test_the_three_nearest_pursuers_follow_the_player_down() -> bool:
	if not await start_level(7, HOLE_FLOOR):
		return true
	var slab := exits.get_slabs()[0]
	var laundry := hall_named("Прачечная")
	var kitchen := hall_named("Общая кухня")
	var pack: Array[Enemy] = group(laundry) + group(kitchen)
	await kill_all_but(pack)
	check(is_asleep(laundry) and is_asleep(kitchen), "control: the two kept groups are asleep")
	if not await _break(slab):
		return true
	await put_player(slab.global_position + _clear_side(slab) * 5.0)
	await wake_group(laundry)
	await wake_group(kitchen)
	# Shooters near, raiders far: who jumped is told by the kind.
	var shooters: Array[Enemy] = []
	var raiders: Array[Enemy] = []
	for enemy in pack:
		if kind_of(enemy) == "Shooter":
			shooters.append(enemy)
		else:
			raiders.append(enemy)
	check(shooters.size() >= 3 and raiders.size() >= 3, "control: three shooters and three raiders (%d, %d)" % [shooters.size(), raiders.size()])
	var spots := _spots_around(slab.global_position, [2.0, 3.0, 4.0, 6.5, 7.5, 8.5])
	if spots.size() < 6:
		return true
	for index in 3:
		pin(shooters[index], spots[index])
		pin(raiders[index], spots[index + 3])
	await kill_all_but(shooters.slice(0, 3) + raiders.slice(0, 3))
	await idle(0.5)
	check_eq(enemies().size(), 6, "control: six awake enemies stand within 12 m of the slab")
	await put_player(slab.global_position)
	check(await wait_for(func() -> bool: return plan().number == LAST_FLOOR, 10), "control: the player fell to floor 48")
	await physics_frames(3)
	var came := newcomers()
	check_eq(came.size(), roundi(tuned(&"exit/followers")), "10: exit/followers enemies jumped after the player")
	check_eq(kinds_of(came), ["Shooter", "Shooter", "Shooter"] as Array[String], "10: the three that stood nearest")
	for enemy in came:
		var gap := flat(enemy.global_position).distance_to(flat(player.global_position))
		check(gap > 0.8 and gap < 6.0, "10: a follower lands beside the player, not in him (%.1f m)" % gap)
		check(arena.layout.is_free(flat(arena.to_local(enemy.global_position)), enemy.body_radius - WALL_SLACK), "10: on a free place (%s)" % _point_text(enemy.global_position))
		check(not enemy.is_dormant(), "10: awake")
		check_near(enemy.health.hp, enemy.health.max_hp, "a follower comes down whole")
	check_eq(enemies().size(), LevelDb.find(plan().level_id).enemy_count() - plan().lift_cargo.size() + came.size(), "the floor below has its own people and the followers")
	return true


## Rule 10: the snitch, a carrier, the manager, a sleeper and whoever is farther
## than exit/follow_distance do not jump; a heavy and a raider within reach do.
func test_who_does_not_jump_into_the_hole() -> bool:
	if not await start_level(7, HOLE_FLOOR):
		return true
	var slab := exits.get_slabs()[0]
	var boiler := hall_at(slab.global_position)
	var laundry := hall_named("Прачечная")
	var kitchen := hall_named("Общая кухня")
	var store := hall_named("Склад")
	var flat_one := hall_named("Кв. 4901")
	var carrier: Enemy = null
	for enemy in group(flat_one):
		if carriers().has(enemy):
			carrier = enemy
	var heavy: Enemy = null
	for enemy in group(store):
		if kind_of(enemy) == "Heavy" and not carriers().has(enemy):
			heavy = enemy
	var raiders: Array[Enemy] = []
	for enemy in group(kitchen):
		if kind_of(enemy) == "Raider":
			raiders.append(enemy)
	var sleeper := group(laundry)[0]
	check(carrier != null and heavy != null and raiders.size() >= 2 and snitch != null, "control: the floor has a carrier, a heavy, two raiders and a snitch")
	if carrier == null or heavy == null or raiders.size() < 2 or snitch == null:
		return true
	var kept: Array[Enemy] = [carrier, heavy, raiders[0], raiders[1], snitch]
	await kill_all_but(kept + group(laundry))
	check(is_asleep(laundry), "control: the laundry is asleep")
	if not await _break(slab):
		return true
	var side := _clear_side(slab)
	await put_player(slab.global_position + side * 5.0)
	# Everybody kept is awake by now: their groups died around them.
	var reach := tuned(&"exit/follow_distance")
	var near := _spots_around(slab.global_position, [3.0, 3.5, 4.0, 5.0, 4.5])
	if near.size() < 5:
		return true
	pin(snitch, near[0])
	pin(carrier, near[1])
	pin(sleeper, near[2])
	pin(heavy, near[3])
	# The manager comes by lift, the way the house sends people.
	var bosses: Array[StringName] = [RunPlanner.MINIBOSS]
	check_eq(exits.bring_lift(bosses), 1, "control: the manager steps out of the lift")
	var boss: Enemy = null
	for enemy in enemies():
		if kind_of(enemy) == "Miniboss":
			boss = enemy
	pin(boss, near[4])
	# Two raiders in the same room: one within reach, one beyond it.
	var room := halls()[boiler].rect
	var inside := _spot_at_range(slab.global_position, room, reach - 2.0, reach - 0.6)
	var beyond := _spot_at_range(slab.global_position, room, reach + 0.6, reach + 3.0)
	check(inside != Vector3.INF and beyond != Vector3.INF, "control: the boiler room has places within and beyond %.0f m of the slab" % reach)
	pin(raiders[0], inside)
	pin(raiders[1], beyond)
	await idle(0.5)
	check(sleeper.is_dormant(), "control: the sleeper is asleep")
	check(not heavy.is_dormant() and not raiders[0].is_dormant() and not raiders[1].is_dormant() and not carrier.is_dormant() and not snitch.is_dormant(),
		"control: the others are awake")
	await put_player(slab.global_position)
	check(await wait_for(func() -> bool: return plan().number == LAST_FLOOR, 10), "control: the player fell to floor 48")
	await physics_frames(3)
	var came := newcomers()
	check_eq(kinds_of(came), ["Heavy", "Raider"] as Array[String],
		"10: the heavy and the raider within reach jump; the snitch, the carrier, the manager, the sleeper and the raider beyond %.0f m do not" % reach)
	check_eq(exits.lift_state, IDLE, "the open lift of the floor above is not brought down")
	check_eq(exits.cargo_count(), plan().lift_cargo.size(), "the lift of floor 48 carries only its own people")
	return true


## The slab is broken, the player leaves by the lift: the way down is the usual
## one - the start of the floor, everybody asleep, the health of the lift.
func test_the_lift_after_a_broken_slab_is_the_usual_way_down() -> bool:
	# Not what this test measures: the lift is quicker than designed.
	presets[&"exit/lift_wait"] = 1.0
	if not await start_level(7, HOLE_FLOOR):
		return true
	var slab := exits.get_slabs()[0]
	kill_all()
	if not await _break(slab):
		return true
	player.health.invulnerable = false
	player_hit(1.0)
	await idle(1.2, false)
	var health := hud_health()
	if not await call_and_open():
		return true
	await put_player(door_point(IN_CABIN))
	check(await wait_for(func() -> bool: return plan().number == LAST_FLOOR, ticks_for(4.0), false), "control: the lift takes the player down")
	await physics_frames(3)
	check_eq(logged("taken:lift"), 1, "the exit is the lift")
	check_eq(hall_at(player.global_position), hall_of_kind(RoomHall.STAIRS), "the player starts where the lift lets him out")
	check(awake_halls().is_empty(), "nobody is awake on the new floor (%s)" % [awake_halls()])
	check_eq(hud_health().x, health.x + roundi(tuned(&"exit/lift_heal")), "11: the lift heals")
	check_eq(newcomers().size(), 0, "nobody followed")
	return true


# --- the lift the snitch brings ----------------------------------------------------------------

## Rule 9: a call that was not broken brings the lift - the doors open at once,
## the people stand in the cabin and go for the player; then the lift leaves.
func test_an_unbroken_call_brings_the_lift_with_people() -> bool:
	if not await start_level(7, HOLE_FLOOR):
		return true
	check(snitch != null, "control: floor 49 has a snitch")
	var spawn := player.global_position
	await isolate_snitch()
	check(await wait_for(func() -> bool: return heard("wave") == 1, ticks_for(40.0)), "control: the call ran to its end (%s)" % [hunt_log])
	kill_snitch()
	await physics_frames(2)
	var came := newcomers()
	var riding := _number_after("opened:")
	check_eq(logged("opened:"), 1, "9: the doors open when the call ends (%s)" % [log])
	check_eq(logged("called:"), 0, "9: nobody had to call the lift")
	check_eq(exits.lift_state, OPEN, "9: the lift is open")
	check(riding >= 1, "9: somebody rides in it (%d)" % riding)
	check_eq(came.size(), riding, "9: as many step out as rode")
	check_eq(_number_after("wave:"), riding, "9: as many as the call sent")
	check_eq(exits.cargo_count(), 0, "9: nobody is left in the lift")
	for enemy in came:
		check(on_threshold(enemy.global_position), "9: %s appears at the lift (%s from the doors)" % [kind_of(enemy), from_doors(enemy.global_position)])
		check(arena.layout.is_free(flat(arena.to_local(enemy.global_position)), enemy.body_radius - WALL_SLACK), "9: on a free place")
		check(not carriers().has(enemy), "5: who came by lift carries nothing")
		check(not enemy is Snitch, "the house sends no snitch")
	# They go for the player at the far end of the floor.
	await put_player(spawn)
	var reached := func() -> bool:
		for enemy in came:
			if is_instance_valid(enemy) and flat(enemy.global_position).distance_to(flat(player.global_position)) < 4.0:
				return true
		return false
	check(await wait_for(reached, ticks_for(60.0)), "9: the people from the lift come to the player across the floor")
	check_eq(logged("left"), 1, "9: the lift stood open its time and left (%s)" % [log])
	check_eq(exits.lift_state, IDLE, "9: it waits to be called")
	return true


## Rule 9: a broken call brings nothing.
func test_a_broken_call_brings_no_lift() -> bool:
	if not await start_level(7, HOLE_FLOOR):
		return true
	await isolate_snitch()
	if await wait_call(ticks_for(40.0)) == null:
		return true
	await idle(1.0)
	kill_snitch()
	await idle(tuned(&"hunt/call_duration") + 4.0)
	check_eq(heard("wave"), 0, "control: the call was broken (%s)" % [hunt_log])
	check_eq(logged("opened:") + logged("cargo:"), 0, "9: a broken call brings no lift and no people (%s)" % [log])
	check_eq(exits.lift_state, IDLE, "9: the lift waits to be called")
	check_eq(enemies().size(), 0, "9: nobody came")
	return true


## Edge: the call ends while the lift is on its way for the player - it arrives
## at once, with the people.
func test_the_call_cuts_the_wait_for_the_lift_short() -> bool:
	if not await start_level(7, HOLE_FLOOR):
		return true
	await isolate_snitch()
	if await wait_call(ticks_for(40.0)) == null:
		return true
	await put_player(door_point(1.5))
	check(await wait_lift(WAITING, 5), "control: the player calls the lift during the call of the snitch")
	var called_at := director.elapsed
	check(exits.wait_left() > tuned(&"hunt/call_duration") + 1.0, "control: the lift would come after the call ends")
	check(await wait_lift(OPEN, ticks_for(tuned(&"hunt/call_duration") + 1.0)), "edge: the lift arrives when the call ends (state %s)" % exits.lift_state)
	check(director.elapsed - called_at < tuned(&"hunt/call_duration") + 0.5, "edge: before its own wait is over (%.1f s after the player called)" % (director.elapsed - called_at))
	check_eq(heard("wave"), 1, "control: the call ran to its end")
	kill_snitch()
	await physics_frames(2)
	var came := newcomers()
	check(came.size() >= 1, "edge: with people (%d)" % came.size())
	for enemy in came:
		var gap := flat(enemy.global_position).distance_to(flat(player.global_position))
		check(gap > 0.8, "edge: nobody appears in the player who waits at the doors (%.2f m)" % gap)
	return true


## Edge: the call ends while the lift stands open - the people step out at once
## and the lift waits its full time again.
func test_people_step_out_of_an_open_lift_at_once() -> bool:
	# Not what this test measures: the lift is quicker than designed.
	presets[&"exit/lift_wait"] = 1.0
	if not await start_level(7, HOLE_FLOOR):
		return true
	var lift_hall := hall_at(door_point(1.5))
	kill_group(lift_hall)
	if not await call_and_open():
		return true
	# In the doorway the open time does not run: the lift stays open for the test.
	await put_player(door_point(0.5))
	await isolate_snitch()
	check(await wait_for(func() -> bool: return heard("wave") == 1, ticks_for(40.0)), "control: the call ran to its end (%s)" % [hunt_log])
	check_eq(logged("left"), 0, "control: the lift stood open all the time")
	kill_snitch()
	await physics_frames(2)
	var came := newcomers()
	check_eq(came.size(), _number_after("wave:"), "edge: the people of the call step out of the open lift at once")
	check_eq(exits.lift_state, OPEN, "edge: the lift is still open")
	for enemy in came:
		check(on_threshold(enemy.global_position), "edge: %s appears at the lift" % kind_of(enemy))
		var gap := flat(enemy.global_position).distance_to(flat(player.global_position))
		check(gap > 0.8, "edge: nobody appears in the player who stands in the doorway (%.2f m)" % gap)
	return true


## Rule 9 with rule 8: the player is in the cabin when the call ends - the people
## appear in front of the doors, not in him, and hold the doors.
func test_people_meet_the_player_who_is_in_the_cabin() -> bool:
	# Not what this test measures: the lift is quicker than designed.
	presets[&"exit/lift_wait"] = 1.0
	if not await start_level(7, HOLE_FLOOR):
		return true
	var laundry := hall_named("Прачечная")
	var holder := group(laundry)[0]
	var spared := group(laundry)
	spared.append(snitch)
	# Everybody but the snitch's group and the laundry: the snitch must stay asleep for now.
	var keep: Array[Enemy] = spared + group(snitch_hall())
	await kill_all_but(keep)
	if not await call_and_open():
		return true
	pin(holder, door_point(2.0, 2.6))
	await put_player(door_point(IN_CABIN))
	await idle(1.0)
	check(exits.blocked(), "control: a sleeper on the threshold keeps the player in the open cabin")
	await kill_all_but(spared)
	check(await wait_for(func() -> bool: return heard("wave") == 1, ticks_for(40.0)), "control: the call ran to its end (%s)" % [hunt_log])
	kill_snitch()
	await physics_frames(2)
	var came := newcomers()
	check(came.size() >= 1, "9: the people came (%d)" % came.size())
	for enemy in came:
		var gap := flat(enemy.global_position).distance_to(flat(player.global_position))
		check(gap > 0.8, "9: nobody appears in the player who stands in the cabin (%.2f m)" % gap)
		check(arena.layout.is_free(flat(arena.to_local(enemy.global_position)), enemy.body_radius - WALL_SLACK), "9: everybody on a free place")
	check_eq(director.state, FIGHT, "8: the floor goes on")
	check(exits.blocked(), "8: the doors are held")
	return true


## Rule 9: who stands near the lift the snitch brought may leave without waiting.
func test_the_lift_the_snitch_brought_takes_the_player() -> bool:
	if not await start_level(7, HOLE_FLOOR):
		return true
	await isolate_snitch()
	# Outside the lift hall: the player does not call the lift himself.
	await put_player(before_lift_hall())
	check(await wait_for(func() -> bool: return heard("wave") == 1, ticks_for(40.0)), "control: the call ran to its end (%s)" % [hunt_log])
	check_eq(logged("called:"), 0, "control: the player did not call the lift")
	check_eq(exits.lift_state, OPEN, "control: the lift the snitch brought is open")
	kill_all()
	await put_player(door_point(IN_CABIN))
	check(await wait_for(func() -> bool: return plan().number == LAST_FLOOR, ticks_for(tuned(&"exit/door_close") + 1.0)),
		"9: with the threshold cleared the lift the snitch brought takes the player down")
	check_eq(logged("called:"), 0, "9: he never called it (%s)" % [log])
	return true


## Rule 9: the house answers one call a floor - after it the snitch has nobody to call.
func test_the_house_answers_one_call_a_floor() -> bool:
	if not await start_level(7, HOLE_FLOOR):
		return true
	var spawn := player.global_position
	await isolate_snitch()
	check(await wait_for(func() -> bool: return heard("wave") == 1, ticks_for(40.0)), "control: the call ran to its end (%s)" % [hunt_log])
	var crew := newcomers()
	check_eq(kinds_of(crew), ["Raider", "Raider", "Raider", "Raider"] as Array[String], "9: floor 49 sends four raiders")
	var kept: Array[Enemy] = [snitch]
	await kill_all_but(kept)
	await put_player(spawn)
	await idle(30.0)
	check(snitch_alive(), "control: the snitch is alive all the time")
	check_eq(heard("wave"), 1, "9: no second call is answered in 30 s (%s)" % [hunt_log])
	check_eq(heard("call"), 1, "9: no second call begins")
	check_eq(logged("opened:"), 1, "9: the lift came once (%s)" % [log])
	check_eq(enemies().size(), 1, "9: nobody else came")
	return true


## hunt/enabled = 0: the snitch stands, the house sends no lift.
func test_no_lift_comes_while_the_hunt_is_off() -> bool:
	presets[&"hunt/enabled"] = 0.0
	if not await start_level(7, HOLE_FLOOR):
		return true
	await isolate_snitch()
	await idle(20.0)
	check_eq(heard("wave") + heard("call"), 0, "control: no call with the hunt off (%s)" % [hunt_log])
	check_eq(logged("opened:") + logged("cargo:"), 0, "no lift comes with the hunt off (%s)" % [log])
	check_eq(exits.lift_state, IDLE, "the lift waits to be called")
	return true


# --- the finale -----------------------------------------------------------------------------------

## Rule 16: the cargo lift of floor 48 takes longer and brings the manager with
## two men, whatever the player did before.
func test_the_cargo_lift_brings_the_manager() -> bool:
	if not await start_level(7, LAST_FLOOR):
		return true
	check(plan_wait() > tuned(&"exit/lift_wait"), "16: the cargo lift takes longer than exit/lift_wait (%.0f s)" % plan_wait())
	check_near(plan_wait(), 12.0, "16: twelve seconds")
	check_eq(exits.cargo_count(), 3, "16: three ride in it from the start")
	kill_all()
	await put_player(door_point(1.5))
	check(await wait_lift(WAITING, 5), "control: the lift is called")
	var called_at := director.elapsed
	check(log.has("called:%s" % plan_wait()), "16: the announced wait is the wait of the floor (%s)" % [log])
	check(await wait_lift(OPEN, ticks_for(plan_wait() + 0.5)), "16: the lift comes")
	check_near(director.elapsed - called_at, plan_wait(), "16: after its wait", 0.1)
	check_eq(logged("opened:3"), 1, "16: three ride in (%s)" % [log])
	await physics_frames(2)
	var came := newcomers()
	check_eq(kinds_of(came), ["Miniboss", "Raider", "Raider"] as Array[String], "16: the manager and two raiders")
	for enemy in came:
		check(from_doors(enemy.global_position).y < 0.0, "16: %s stands in the cabin when the doors open (%s)" % [kind_of(enemy), from_doors(enemy.global_position)])
		check(flat(enemy.global_position).distance_to(flat(player.global_position)) > 0.8, "nobody appears in the player")
		check(not carriers().has(enemy), "5: who came by lift carries nothing")
	# They come out to the player.
	await put_player(door_point(8.0))
	var out := func() -> bool:
		for enemy in came:
			if is_instance_valid(enemy) and from_doors(enemy.global_position).y < 1.0:
				return false
		return true
	check(await wait_for(out, ticks_for(8.0)), "16: all three come out of the cabin to the player")
	return true


## Rules 8 and 16: the manager on the threshold holds the doors; with the
## threshold clear the doors close and the run is won - the manager may be alive.
func test_a_clear_threshold_wins_the_run() -> bool:
	if not await start_level(7, LAST_FLOOR):
		return true
	kill_all()
	if not await call_and_open():
		return true
	await physics_frames(2)
	var boss: Enemy = null
	for enemy in newcomers():
		if kind_of(enemy) == "Miniboss":
			boss = enemy
	check(boss != null, "control: the manager came")
	if boss == null:
		return true
	await kill_all_but([boss])
	var kills := director.run.kills
	pin(boss, door_point(1.8))
	await put_player(door_point(IN_CABIN))
	await idle(tuned(&"exit/door_close") * 3.0)
	check_eq(director.state, FIGHT, "16: the manager on the threshold keeps the lift")
	check(exits.blocked(), "8: the doors are held")
	check(not end_screen_open(), "16: no end screen yet")
	# Led away, alive.
	pin(boss, door_point(9.0))
	check(await wait_for(func() -> bool: return director.state == VICTORY, ticks_for(tuned(&"exit/door_close") + 1.0)),
		"16: with the threshold clear the doors close and the run is won (state %s)" % director.state)
	check_eq(director.run.kills, kills, "16: the manager was not killed: the player escaped")
	check_eq(logged("taken:lift"), 1, "the exit is announced once")
	await frames(3)
	check(end_screen_open(), "16: the end screen is shown")
	check_eq(end_screen_stat("Этаж"), "48", "16: it names floor 48 (%s)" % end_screen_text().replace("\n", " | "))
	check_eq(end_screen_stat("Сид забега"), "7", "16: and the seed")
	return true


## Rule 16: the manager comes once. A lift that left and was called again is empty.
func test_the_manager_comes_only_once() -> bool:
	if not await start_level(7, LAST_FLOOR):
		return true
	kill_all()
	if not await call_and_open():
		return true
	await physics_frames(2)
	var came := newcomers()
	check_eq(came.size(), 3, "control: three came")
	var away := 0
	for enemy in came:
		pin(enemy, door_point(8.0 + away * 1.5, 5.0))
		away += 1
	await put_player(door_point(10.0, -5.0))
	check(await wait_for(func() -> bool: return logged("left") == 1, ticks_for(tuned(&"exit/lift_open_time") + 2.0)), "control: the lift leaves (%s)" % [log])
	check_eq(exits.cargo_count(), 0, "16: nobody rides in the lift any more")
	await put_player(door_point(1.5))
	check(await wait_lift(OPEN, ticks_for(plan_wait() + 1.0)), "control: the lift comes again")
	check_eq(logged("opened:0"), 1, "16: the second lift is empty (%s)" % [log])
	var bosses := 0
	for enemy in enemies():
		if kind_of(enemy) == "Miniboss":
			bosses += 1
	check_eq(bosses, 1, "16: there is one manager")
	check_eq(enemies().size(), 3, "16: nobody else came")
	return true


## Rules 9 and 16: on floor 48 the snitch's call brings the cargo lift before the
## player called it - with the manager, his men and the people of the call.
func test_the_snitch_brings_the_cargo_lift_with_the_manager() -> bool:
	if not await start_level(7, LAST_FLOOR):
		return true
	check(snitch != null, "control: floor 48 has a snitch")
	await isolate_snitch()
	check(await wait_for(func() -> bool: return heard("wave") == 1, ticks_for(40.0)), "control: the call ran to its end (%s)" % [hunt_log])
	kill_snitch()
	await physics_frames(2)
	var riding := _number_after("opened:")
	check_eq(logged("called:"), 0, "control: the player did not call the lift")
	check_eq(exits.lift_state, OPEN, "9: the cargo lift is open")
	check(riding >= 4, "16: the manager's three and the people of the call ride in together (%d, %s)" % [riding, log])
	check_eq(_number_after("wave:"), riding, "the hunt counts everybody who came")
	var kinds := kinds_of(newcomers())
	check_eq(kinds.count("Miniboss"), 1, "16: one manager (%s)" % [kinds])
	check(kinds.count("Raider") >= 2, "16: his two men (%s)" % [kinds])
	check_eq(newcomers().size(), riding, "everybody stepped out")
	check_eq(exits.cargo_count(), 0, "nobody is left in the lift")
	for enemy in newcomers():
		check(arena.layout.is_free(flat(arena.to_local(enemy.global_position)), enemy.body_radius - WALL_SLACK),
			"%s stands on a free place (%s from the doors)" % [kind_of(enemy), from_doors(enemy.global_position)])
	return true


## The last tick: the player dies around the tick the doors close on the last
## floor. Either the run is lost or it is won - one screen.
func test_death_at_the_last_tick_of_the_doors_gives_one_ending() -> bool:
	var outcomes := ""
	for lead: int in [1, 0, -1]:
		if not await start_level(7, LAST_FLOOR):
			return true
		kill_all()
		if not await call_and_open():
			return true
		await physics_frames(2)
		kill_all()
		await put_player(door_point(IN_CABIN))
		check(await wait_lift(CLOSING, 5), "control: the doors are closing")
		await wait_for(func() -> bool: return exits.close_left() <= float(maxi(lead, 0)) / 60.0 + 0.001 or exits.lift_state != CLOSING, ticks_for(3.0), false)
		if lead < 0:
			await physics_frames(-lead)
		player.health.invulnerable = false
		player.health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_CONTACT))
		await idle(1.0, false)
		await frames(3)
		var won := director.state == VICTORY
		var lost := director.state == DEAD
		outcomes += "%d: %s; " % [lead, "won" if won else ("lost" if lost else "NEITHER")]
		check(won != lost, "%d ticks before the doors close: the run is either won or lost (state %s)" % [lead, director.state])
		check(end_screen_open(), "an end screen is shown")
		if lost:
			check_eq(logged("taken"), 0, "a dead player did not leave the floor")
		await stop_game()
		log.clear()
	print("QA death at the doors: %s" % outcomes)
	return true


## R on the victory screen starts the run again from floor 50, with two rounds.
func test_restart_after_the_victory_begins_on_floor_50() -> bool:
	if not await start_level(7, LAST_FLOOR):
		return true
	kill_all()
	if not await call_and_open():
		return true
	await physics_frames(2)
	kill_all()
	await put_player(door_point(IN_CABIN))
	check(await wait_for(func() -> bool: return director.state == VICTORY, ticks_for(4.0)), "control: the run is won")
	await tap(&"restart")
	await frames(3)
	await physics_frames(3)
	if not bind():
		return true
	check_eq(director.state, FIGHT, "after R a run is being played")
	check_eq(plan().number, 50, "from floor 50")
	check(director.run.is_levels, "a run of levels")
	check_eq(hud_ammo().x, roundi(tuned(&"run/start_ammo")), "with the first rounds")
	check(not end_screen_open(), "the end screen is gone")
	check_eq(exits.lift_state, IDLE, "the lift waits to be called")
	return true


# --- the whole run ------------------------------------------------------------------------------------

## The player walks every floor from its start to its lift with the keys, with
## everybody alive and chasing; only those who hold the doors are killed.
func test_the_run_is_walked_through_three_lifts() -> bool:
	if not await start_level():
		return true
	check_eq(LevelDb.IDS.size(), 3, "the game has three levels")
	var report := ""
	for number: int in [50, 49, 48]:
		check_eq(plan().number, number, "the run is on floor %d" % number)
		check(awake_halls().is_empty(), "floor %d begins with everybody asleep (%s)" % [number, awake_halls()])
		var ammo := hud_ammo().x
		var started := director.elapsed
		walk_kills = 0
		var kills := await _leave_by_lift()
		if kills < 0:
			return true
		report += "floor %d: %.0f s, of %d enemies %d killed in the way and %d at the doors; " % [
			number, director.elapsed - started, LevelDb.find(LevelDb.IDS[50 - number]).enemy_count(), walk_kills, kills]
		if number > LAST_FLOOR:
			check_eq(plan().number, number - 1, "the lift of floor %d leads to floor %d" % [number, number - 1])
			check_eq(hud_ammo().x, ammo, "the rounds come along")
			check_eq(newcomers().size(), 0, "nobody of floor %d comes along" % number)
	check_eq(director.state, VICTORY, "the lift of floor 48 wins the run")
	check_eq(logged("taken:lift"), 3, "three lifts were taken (%s)" % [log])
	print("QA run by lift: %s" % report)
	return true


## The way through the hole: floor 49 from its stairs to the slab, floor 48 from
## the place of the fall to the cargo lift, with everybody alive.
func test_the_run_is_walked_through_the_hole() -> bool:
	# Floor 50 has no hole: its lift is walked in the test above.
	if not await start_level(7, HOLE_FLOOR):
		return true
	var slab := exits.get_slabs()[0]
	loadout.set_ammo(6)
	# The way to the slab is walked with everybody alive.
	walk_clears = true
	var walked := await walk_to(slab.global_position + _clear_side(slab) * 4.0)
	walk_clears = false
	if not walked:
		return true
	var broken := false
	for attempt in 8:
		# In a fight a bullet goes to whoever is on its line: those are killed first.
		for enemy in enemies():
			if not enemy.is_dormant() and flat(enemy.global_position).distance_to(flat(slab.global_position)) < 14.0:
				enemy.health.invulnerable = false
				kill(enemy)
		loadout.set_ammo(6)
		player.health.heal(99.0)
		await aim_at(slab.global_position)
		await tap(&"shoot")
		await idle(0.3)
		if bool(slab.call(&"is_broken")):
			broken = true
			break
	check(broken, "the slab is broken in the middle of the fight (%d hits)" % int(slab.call(&"hits_taken")))
	if not await walk_to(slab.global_position):
		return true
	check(await wait_for(func() -> bool: return plan().number == LAST_FLOOR, 30), "the hole leads to floor 48")
	check_eq(hall_at(player.global_position), arena.layout.hot_hall, "into the room that is awake")
	if await _leave_by_lift() < 0:
		return true
	check_eq(director.state, VICTORY, "the lift of floor 48 wins the run")
	check_eq(log.filter(func(entry: String) -> bool: return entry.begins_with("taken:")), ["taken:hole", "taken:lift"],
		"the run went through the hole and the cargo lift")
	return true


# --- helpers ---

## Walks to the lift of the floor, waits for it and walks in; those who stand in
## the cabin or on the threshold are killed until the doors close. Returns how
## many had to die, -1 when the player did not get away.
func _leave_by_lift() -> int:
	var number := plan().number
	var taken_before := logged("taken:")
	walk_clears = true
	var walked := await walk_to(door_point(1.5))
	walk_clears = false
	if not walked:
		return -1
	if not await wait_lift(OPEN, ticks_for(plan_wait() + 2.0)):
		failures.append("floor %d: the lift did not come (state %s, log %s)" % [number, exits.lift_state, log])
		return -1
	var killed := 0
	press(key_in())
	for tick in ticks_for(90.0):
		if logged("taken:") > taken_before:
			break
		player.health.heal(99.0)
		for enemy in enemies():
			if on_threshold(enemy.global_position):
				enemy.health.invulnerable = false
				if kill(enemy):
					killed += 1
		await physics_frames(1)
	release_all()
	if logged("taken:") == taken_before:
		failures.append("floor %d: the player did not get away in 90 s (lift %s, at %s from the doors, blocked %s, alive %d)" % [
			number, exits.lift_state, from_doors(player.global_position), exits.blocked(), enemies().size()])
		return -1
	await physics_frames(3)
	return killed


## A side of the slab the player can stand on, 4 m away, with no living enemy
## on the line through the slab.
func _clear_side(slab: Node3D) -> Vector3:
	for side in SIDES:
		var stand := slab.global_position + side * 4.0
		var local := arena.to_local(stand)
		if not arena.layout.is_free(Vector2(local.x, local.z), 0.6):
			continue
		var clear := true
		for enemy in enemies():
			var offset := flat(enemy.global_position) - flat(stand)
			var along := offset.dot(-flat(side))
			var across := absf(offset.dot(Vector2(side.z, -side.x)))
			if along > 0.0 and across < 1.2:
				clear = false
		if clear:
			return side
	failures.append("arrangement: no clear side to shoot the slab from")
	return SIDES[0]


## Breaks the slab with three real bullets.
func _break(slab: Node3D) -> bool:
	loadout.set_ammo(6)
	await put_player(slab.global_position + _clear_side(slab) * 4.0)
	for shot in 4:
		if bool(slab.call(&"is_broken")):
			break
		await aim_at(slab.global_position)
		await tap(&"shoot")
		await idle(0.4)
	if not bool(slab.call(&"is_broken")):
		failures.append("arrangement: three bullets did not break the slab (%d counted)" % int(slab.call(&"hits_taken")))
		return false
	return true


## Kills everybody but one enemy of the place `hall`, which stays asleep.
func _one_sleeper(hall: int) -> Enemy:
	var members := group(hall)
	if members.is_empty() or not is_asleep(hall):
		failures.append("arrangement: place %d has no sleeping group" % hall)
		return null
	await kill_all_but(members)
	return members[0]


## Free floor points at the given distances from `centre`, each in its own direction.
func _spots_around(centre: Vector3, distances: Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var step := 0
	for distance: float in distances:
		var found := false
		for attempt in 16:
			var angle := TAU * float(step) / 16.0
			step += 3
			var point := centre + Vector3(cos(angle), 0.0, sin(angle)) * distance
			var local := arena.to_local(point)
			if arena.layout.is_free(Vector2(local.x, local.z), 0.9) and hall_at(point) == hall_at(centre):
				out.append(point)
				found = true
				break
		if not found:
			failures.append("arrangement: no free place %.1f m from %s" % [distance, _point_text(centre)])
			return out
	return out


## A free point of `room` whose distance from `centre` is between the two bounds.
func _spot_at_range(centre: Vector3, room: Rect2, nearest: float, farthest: float) -> Vector3:
	var x := room.position.x + 1.0
	while x < room.end.x:
		var z := room.position.y + 1.0
		while z < room.end.y:
			var point := arena.to_global(Vector3(x, 0.0, z))
			var distance := flat(point).distance_to(flat(centre))
			if distance >= nearest and distance <= farthest and arena.layout.is_free(Vector2(x, z), 0.9):
				return point
			z += 0.5
		x += 0.5
	return Vector3.INF


## The number in the last log entry that begins with `prefix` ("opened:3" -> 3), -1 for none.
func _number_after(prefix: String) -> int:
	var found := -1
	for entry in log:
		if entry.begins_with(prefix):
			found = int(entry.get_slice(":", entry.get_slice_count(":") - 1))
	for entry in hunt_log:
		if entry.begins_with(prefix):
			found = int(entry.get_slice(":", entry.get_slice_count(":") - 1))
	return found
