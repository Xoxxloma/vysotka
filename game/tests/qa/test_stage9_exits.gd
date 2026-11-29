## Stage 9 acceptance: the lift (rules 1, 6, 7, 8, 11 of docs/features/levels/design.md)
## on the real run scene, floor 50. Timings are measured in game ticks.
extends "res://tests/qa/level_case.gd"

## Ticks a measured time may differ from the designed one.
const TICK_SLACK := 2
## The rules, in metres: the doorway is 4 m wide, the threshold reaches 2.5 m in
## front of the doors and a metre to either side, the lift is called from 3 m.
const DOORWAY_M := 4.0
const THRESHOLD_M := 2.5
const THRESHOLD_SIDE_M := 1.0
const CALL_M := 3.0


## Rule 1: killing everybody does not end the floor; the lift does.
func test_the_floor_ends_in_the_lift_and_not_with_the_last_enemy() -> bool:
	# Not what this test measures: the lift is quicker than designed.
	presets[&"exit/lift_wait"] = 1.0
	if not await start_level():
		return true
	var floors_before := logged("floor:")
	check(kill_all() > 0, "control: the floor had enemies")
	await idle(5.0)
	check_eq(enemies().size(), 0, "control: nobody is alive")
	check_eq(director.state, FIGHT, "1: the floor goes on with everybody dead")
	check(waves.is_running(), "1: the fight is not over")
	check(not choice_open() and not end_screen_open(), "1: no implant choice and no end screen")
	check_eq(logged("taken"), 0, "1: nobody left the floor")
	check_eq(exits.lift_state, IDLE, "the lift waits to be called")
	if not await call_and_open():
		return true
	await put_player(door_point(IN_CABIN))
	check(await wait_for(func() -> bool: return director.state != FIGHT or logged("floor:") > floors_before, ticks_for(4.0)),
		"1: the doors close behind the player and the floor is over (lift %s)" % exits.lift_state)
	check_eq(logged("taken:lift"), 1, "1: the exit is announced once, as the lift (%s)" % [log])
	if plan().number == 50 and LevelDb.IDS.size() > 1:
		check_eq(director.state, FIGHT, "the next floor is being played")
	elif LevelDb.IDS.size() == 1:
		check_eq(director.state, VICTORY, "the last level ends the run with a victory")
	return true


## Rule 6: the lift is called by coming to the doors, once; it comes after
## exit/lift_wait whether the player waits or not, and with everybody dead.
func test_the_lift_comes_after_the_wait_whatever_the_player_does() -> bool:
	if not await start_level():
		return true
	kill_all()
	await idle(1.0)
	check_eq(exits.lift_state, IDLE, "control: nobody called the lift yet")
	check(not lift().call(&"is_open"), "control: the doors are shut")
	var wait := plan_wait()
	check_near(wait, tuned(&"exit/lift_wait"), "floor 50 uses exit/lift_wait")
	var spawn := player.global_position
	await put_player(door_point(1.5))
	check(await wait_lift(WAITING, 5), "6: the player at the doors calls the lift")
	var called_at := director.elapsed
	check_eq(logged("called:"), 1, "6: the call is announced once (%s)" % [log])
	check(log.has("called:%s" % wait), "6: the announced wait is exit/lift_wait (%s)" % [log])
	check_near(exits.wait_left(), wait, "6: the count starts from the full wait", 0.1)
	# The player walks away to the other end of the floor.
	await put_player(spawn)
	await idle(3.0)
	check_eq(exits.lift_state, WAITING, "6: the count goes on with the player away")
	check_near(exits.wait_left(), wait - (director.elapsed - called_at), "6: and at the same pace", 0.05)
	# Coming back does not start the count again.
	await put_player(door_point(1.5))
	await idle(0.5)
	await put_player(spawn)
	check_eq(logged("called:"), 1, "6: coming to the doors again does not call the lift again")
	check(await wait_lift(OPEN, ticks_for(wait)), "6: the doors open (state %s)" % exits.lift_state)
	check_near(director.elapsed - called_at, wait, "6: exactly exit/lift_wait after the call", float(TICK_SLACK) / 60.0)
	check(lift().call(&"is_open"), "6: the lift shows open doors")
	check_eq(logged("opened:0"), 1, "6: the opening is announced once, nobody rides (%s)" % [log])
	check_eq(enemies().size(), 0, "edge: with everybody dead the lift comes as usual")
	return true


## Rule 6: until the lift has come its doors are a wall, for a walk and for a dash.
func test_the_doors_are_a_wall_until_the_lift_has_come() -> bool:
	# Not what this test measures: the lift is quicker than designed.
	presets[&"exit/lift_wait"] = 3.5
	if not await start_level():
		return true
	kill_all()
	await put_player(door_point(0.6))
	check(await wait_lift(WAITING, 5), "control: the lift is called")
	var deepest := INF
	press(key_in())
	for tick in ticks_for(1.5):
		await physics_frames(1)
		deepest = minf(deepest, from_doors(player.global_position).y)
	await aim_at(door_point(-1.5))
	await tap(&"dash")
	for tick in ticks_for(1.0):
		await physics_frames(1)
		deepest = minf(deepest, from_doors(player.global_position).y)
	release_all()
	check(deepest > 0.3, "6: neither a walk nor a dash gets through the shut doors (came to %.2f m)" % deepest)
	check_eq(director.state, FIGHT, "the floor goes on")
	check(await wait_lift(OPEN, ticks_for(plan_wait())), "control: the lift comes")
	press(key_in())
	check(await wait_for(func() -> bool: return from_doors(player.global_position).y < -0.7, ticks_for(1.5)),
		"6: the open doors let the player in (at %.2f m)" % from_doors(player.global_position).y)
	release_all()
	return true


## Rule 6: the player who walks into the lift hall calls the lift, and the group
## of the hall wakes in the same moment. A lift that left is called again at
## once while he is in the hall.
func test_walking_into_the_lift_hall_calls_the_lift() -> bool:
	presets[&"exit/lift_wait"] = 1.0
	presets[&"exit/lift_open_time"] = 2.0
	for number: int in [50, 49]:
		if not await start_level(7, number):
			return true
		var hall := hall_of_kind(RoomHall.LIFT)
		await kill_all_but(group(hall))
		check(group(hall).size() >= 3, "control: floor %d: the lift hall has its group (%d)" % [number, group(hall).size()])
		await put_player(before_lift_hall())
		await idle(1.5)
		check(hall_at(player.global_position) != hall, "control: floor %d: the player stands outside the lift hall" % number)
		check_eq(exits.lift_state, IDLE, "6: floor %d: outside the hall the lift is not called" % number)
		check(is_asleep(hall), "6: floor %d: and the hall sleeps" % number)
		var inside := lift_hall_point()
		check(from_doors(inside).length() > CALL_M + 3.0, "control: a place in the hall far from the doors")
		await put_player(inside)
		check_eq(exits.lift_state, WAITING, "6: floor %d: walking into the lift hall calls the lift" % number)
		check(not is_asleep(hall), "6: floor %d: and wakes its group in the same moment" % number)
		check_eq(logged("called:"), 1, "6: floor %d: one call (%s)" % [number, log])
		kill_group(hall)
		check(await wait_for(func() -> bool: return logged("left") == 1, ticks_for(6.0)), "control: floor %d: the lift came and left" % number)
		check(await wait_lift(WAITING, 5), "6: floor %d: with the player still in the hall the lift is called again at once" % number)
		await stop_game()
		log.clear()
		journal.clear()
	return true


## Rule 6: the cargo lift of floor 48 is called at its doors only - the player
## begins the finale. Walking into the hall wakes its group and calls nothing.
func test_the_cargo_lift_is_called_at_its_doors_only() -> bool:
	if not await start_level(7, 48):
		return true
	var hall := hall_of_kind(RoomHall.LIFT)
	await put_player(lift_hall_point())
	await idle(1.0)
	check(not is_asleep(hall), "6: floor 48: walking into the cargo hall wakes its group")
	kill_all()
	await idle(3.0)
	check_eq(exits.lift_state, IDLE, "6: floor 48: the cargo lift is not called from the hall")
	check_eq(logged("called:"), 0, "6: no call was announced (%s)" % [log])
	# Beside the doors, out of the 4 x 3 m in front of them.
	await put_player(door_point(1.5, 4.5))
	await idle(1.0)
	check_eq(exits.lift_state, IDLE, "6: beside the doors is not at the doors")
	# A bullet across the doors.
	loadout.set_ammo(3)
	check(await aim_at(door_point(1.5, -4.5)), "control: aim across the doors")
	await tap(&"shoot")
	await idle(1.0)
	check_eq(hud_ammo().x, 2, "control: a round was fired")
	check_eq(exits.lift_state, IDLE, "6: a bullet flying past the doors does not call the lift")
	await put_player(door_point(1.5))
	check(await wait_lift(WAITING, 5), "6: the player at the doors calls it")
	return true


## Rule 6: only the player calls the lift - an enemy in the hall and at the doors does not.
func test_an_enemy_at_the_doors_does_not_call_the_lift() -> bool:
	if not await start_level():
		return true
	var sleeper := await lone_sleeper()
	if sleeper == null:
		return true
	pin(sleeper, lift_hall_point())
	await idle(1.0)
	pin(sleeper, door_point(1.5))
	await idle(2.0)
	check_eq(exits.lift_state, IDLE, "6: an enemy in the lift hall and at the doors does not call the lift")
	check_eq(logged("called:"), 0, "6: no call was announced")
	return true


## Rule 4: calling the lift wakes nobody.
func test_calling_the_lift_wakes_nobody() -> bool:
	# Not what this test measures: the lift is quicker than designed.
	presets[&"exit/lift_wait"] = 1.0
	presets[&"exit/lift_open_time"] = 2.0
	if not await start_level():
		return true
	var lift_hall := hall_at(door_point(1.5))
	# The group of the lift hall itself wakes when the player walks in: it is killed first.
	kill_group(lift_hall)
	await idle(0.5)
	journal.clear()
	var asleep_before := 0
	for hall in halls().size():
		if hall != lift_hall and garrison_of(hall) >= 0 and is_asleep(hall):
			asleep_before += 1
	check(asleep_before >= 3, "control: the other groups are asleep (%d)" % asleep_before)
	if not await call_and_open():
		return true
	await idle(tuned(&"exit/lift_open_time") + 1.0)
	var asleep_after := 0
	for hall in halls().size():
		if hall != lift_hall and garrison_of(hall) >= 0 and is_asleep(hall):
			asleep_after += 1
	check_eq(asleep_after, asleep_before, "4: the call, the arrival and the departure of the lift wake nobody (%s)" % [journal])
	return true


## Rule 7: the doors stay open for exit/lift_open_time; then the lift leaves, the
## doors are a wall again and the lift has to be called again, with the full wait.
func test_the_lift_leaves_without_the_player_and_is_called_again() -> bool:
	# Not what this test measures: the lift is quicker than designed.
	presets[&"exit/lift_wait"] = 2.0
	if not await start_level():
		return true
	kill_all()
	var spawn := player.global_position
	if not await call_and_open():
		return true
	var opened_at := director.elapsed
	await put_player(spawn)
	check(await wait_lift(IDLE, ticks_for(tuned(&"exit/lift_open_time") + 1.0)), "7: the lift leaves (state %s)" % exits.lift_state)
	check_near(director.elapsed - opened_at, tuned(&"exit/lift_open_time"), "7: after exit/lift_open_time", float(TICK_SLACK + 3) / 60.0)
	check_eq(logged("left"), 1, "7: the departure is announced once (%s)" % [log])
	check(not lift().call(&"is_open"), "7: the doors are shut")
	await idle(3.0)
	check_eq(exits.lift_state, IDLE, "7: the lift does not come back by itself")
	check_eq(logged("called:"), 1, "7: and is not called by itself")
	# The shut doors are a wall again.
	await put_player(door_point(4.0))
	press(key_in())
	await idle(1.0)
	release_all()
	check(from_doors(player.global_position).y > 0.3, "7: the shut doors stop the player (at %.2f m)" % from_doors(player.global_position).y)
	check(await wait_lift(WAITING, 5), "7: coming to the doors calls the lift again")
	check_eq(logged("called:%s" % plan_wait()), 2, "7: the second call is announced with the full wait (%s)" % [log])
	check(exits.wait_left() > plan_wait() - 1.5, "7: the wait started over (%.2f s left)" % exits.wait_left())
	check(await wait_lift(OPEN, ticks_for(plan_wait() + 0.5)), "7: and the lift comes again")
	return true


## Rule 7: a player who never left the doors gets the lift called again at once.
func test_the_player_at_the_doors_gets_the_lift_called_again() -> bool:
	# Not what this test measures: the lift is quicker than designed.
	presets[&"exit/lift_wait"] = 1.0
	presets[&"exit/lift_open_time"] = 2.0
	if not await start_level():
		return true
	kill_all()
	if not await call_and_open():
		return true
	# Stays in front of the doors, not in the cabin.
	check(await wait_for(func() -> bool: return logged("left") == 1, ticks_for(tuned(&"exit/lift_open_time") + 1.0)),
		"control: the lift leaves a player who did not step in")
	check(await wait_lift(WAITING, 5), "7: standing at the doors calls it again without a step away (state %s)" % exits.lift_state)
	check_eq(logged("called:"), 2, "7: the second call is announced")
	return true


## Rule 7: with the player in the cabin the lift stays, however long an enemy holds the doors.
func test_the_lift_waits_for_the_player_in_the_cabin() -> bool:
	# Not what this test measures: the lift is quicker than designed.
	presets[&"exit/lift_wait"] = 1.0
	presets[&"exit/lift_open_time"] = 2.0
	if not await start_level():
		return true
	var sleeper := await lone_sleeper()
	if sleeper == null:
		return true
	if not await call_and_open():
		return true
	pin(sleeper, door_point(1.5))
	await put_player(door_point(IN_CABIN))
	await idle(tuned(&"exit/lift_open_time") * 2.0)
	check_eq(exits.lift_state, OPEN, "7: the lift stays twice its open time with the player inside")
	check(exits.blocked(), "8: the enemy on the threshold holds the doors")
	check_eq(logged("left"), 0, "7: it did not leave")
	check_eq(director.state, FIGHT, "8: the floor goes on")
	# The threshold is cleared: the doors close.
	unpin(sleeper)
	check(kill(sleeper), "control: the enemy on the threshold is killed")
	check(await wait_for(func() -> bool: return logged("taken:lift") == 1, ticks_for(tuned(&"exit/door_close") + 0.5)),
		"8: with the threshold clear the doors close (state %s)" % exits.lift_state)
	return true


## Rule 8: the doors close exit/door_close after the player stepped in with the threshold clear.
func test_the_doors_close_behind_the_player() -> bool:
	# Not what this test measures: the lift is quicker than designed.
	presets[&"exit/lift_wait"] = 1.0
	if not await start_level():
		return true
	kill_all()
	if not await call_and_open():
		return true
	await put_player(door_point(IN_CABIN))
	var entered_at := director.elapsed
	check(await wait_lift(CLOSING, 3), "8: the doors start closing (state %s)" % exits.lift_state)
	check_near(exits.close_left(), tuned(&"exit/door_close"), "8: from the full exit/door_close", 0.1)
	check(await wait_for(func() -> bool: return logged("taken:lift") == 1, ticks_for(tuned(&"exit/door_close") + 0.5)), "8: the floor is over")
	# The run clock stops with the floor, so the time is read from the last tick of it.
	check_near(director.elapsed - entered_at, tuned(&"exit/door_close"), "8: after exit/door_close", float(TICK_SLACK + 3) / 60.0)
	return true


## Rule 8: any enemy in the cabin or on the threshold (2.5 m in front of the doors,
## a metre to either side of the doorway) holds the doors, asleep or not.
func test_an_enemy_on_the_threshold_holds_the_doors() -> bool:
	# Not what this test measures: the lift is quicker than designed.
	presets[&"exit/lift_wait"] = 1.0
	if not await start_level():
		return true
	var sleeper := await lone_sleeper()
	if sleeper == null:
		return true
	if not await call_and_open():
		return true
	await put_player(door_point(IN_CABIN, -1.2))
	var half := DOORWAY_M * 0.5
	var holding: Dictionary[String, Vector3] = {
		"in front of the doors": door_point(1.0),
		"at the far edge of the threshold": door_point(2.3),
		"a metre to the side of the doorway": door_point(1.0, half + 0.8),
		"a metre to the other side": door_point(1.0, -half - 0.8),
		"in the cabin with the player": door_point(-1.0, 1.2),
	}
	for label in holding:
		pin(sleeper, holding[label])
		await idle(tuned(&"exit/door_close") * 2.0)
		check(sleeper.is_dormant(), "control: the enemy is still asleep")
		check(director.state == FIGHT and exits.blocked(), "8: a sleeping enemy %s holds the doors (state %s)" % [label, exits.lift_state])
	# Beyond the threshold nobody holds anything.
	pin(sleeper, door_point(THRESHOLD_M + 0.6))
	check(await wait_for(func() -> bool: return logged("taken:lift") == 1, ticks_for(tuned(&"exit/door_close") + 0.5)),
		"8: an enemy 3.1 m in front of the doors does not hold them (state %s)" % exits.lift_state)
	return true


## Rule 8: an enemy beside the threshold does not hold the doors; neither does a dead one.
func test_an_enemy_beside_the_threshold_does_not_hold_the_doors() -> bool:
	# Not what this test measures: the lift is quicker than designed.
	presets[&"exit/lift_wait"] = 1.0
	if not await start_level():
		return true
	var sleeper := await lone_sleeper()
	if sleeper == null:
		return true
	if not await call_and_open():
		return true
	var half := DOORWAY_M * 0.5
	pin(sleeper, door_point(1.0, half + THRESHOLD_SIDE_M + 0.6))
	await put_player(door_point(IN_CABIN))
	check(await wait_for(func() -> bool: return logged("taken:lift") == 1, ticks_for(tuned(&"exit/door_close") + 0.5)),
		"8: an enemy 1.6 m to the side of the doorway does not hold the doors (state %s)" % exits.lift_state)
	return true


## Rule 8: the doors close as soon as the enemy on the threshold is dead - a corpse holds nothing.
func test_a_dead_enemy_on_the_threshold_holds_nothing() -> bool:
	# Not what this test measures: the lift is quicker than designed.
	presets[&"exit/lift_wait"] = 1.0
	if not await start_level():
		return true
	var sleeper := await lone_sleeper()
	if sleeper == null:
		return true
	if not await call_and_open():
		return true
	pin(sleeper, door_point(1.2))
	await put_player(door_point(IN_CABIN))
	await idle(1.0)
	check(exits.blocked(), "control: the living enemy holds the doors")
	unpin(sleeper)
	kill(sleeper)
	var killed_at := director.elapsed
	check(await wait_for(func() -> bool: return logged("taken:lift") == 1, ticks_for(tuned(&"exit/door_close") + 0.5)), "8: the doors close over the dead enemy")
	check_near(director.elapsed - killed_at, tuned(&"exit/door_close"), "8: exit/door_close after it died", float(TICK_SLACK + 3) / 60.0)
	return true


## Rule 8: an enemy stepping on the threshold, or the player stepping out, while
## the doors are closing starts the count over.
func test_the_closing_starts_over_when_it_is_interrupted() -> bool:
	# Not what this test measures: the lift is quicker than designed.
	presets[&"exit/lift_wait"] = 1.0
	if not await start_level():
		return true
	var sleeper := await lone_sleeper()
	if sleeper == null:
		return true
	if not await call_and_open():
		return true
	var away := sleeper.global_position
	await put_player(door_point(IN_CABIN))
	check(await wait_lift(CLOSING, 3), "control: the doors are closing")
	await idle(tuned(&"exit/door_close") - 0.5)
	check_eq(exits.lift_state, CLOSING, "control: still closing")
	pin(sleeper, door_point(1.5))
	await idle(1.0)
	check_eq(exits.lift_state, OPEN, "8: an enemy on the threshold stops the closing")
	check_eq(director.state, FIGHT, "8: the floor goes on")
	unpin(sleeper)
	put_enemy(sleeper, away)
	check(await wait_lift(CLOSING, 3), "8: the threshold is clear, the doors close again")
	check_near(exits.close_left(), tuned(&"exit/door_close"), "8: from the full time", 0.1)
	# The player steps out while they close.
	await idle(tuned(&"exit/door_close") - 0.5)
	await put_player(door_point(1.0))
	await idle(0.7)
	check_eq(director.state, FIGHT, "edge: the player stepped out, the floor goes on")
	check_eq(exits.lift_state, OPEN, "edge: the doors are open again")
	check_eq(logged("taken"), 0, "edge: nobody left")
	await put_player(door_point(IN_CABIN))
	check(await wait_lift(CLOSING, 3), "edge: back in the cabin the doors close")
	check_near(exits.close_left(), tuned(&"exit/door_close"), "edge: the count was reset", 0.1)
	return true


## Rule 8, the last tick: an enemy that steps on the threshold around the tick the
## doors close either stops them or is too late - never both.
func test_an_enemy_at_the_last_tick_of_the_closing_gives_one_outcome() -> bool:
	# Not what this test measures: the lift is quicker than designed.
	presets[&"exit/lift_wait"] = 1.0
	var outcomes := ""
	for lead: int in [2, 0, -1]:
		if not await start_level():
			return true
		var sleeper := await lone_sleeper()
		if sleeper == null:
			return true
		if not await call_and_open():
			return true
		await put_player(door_point(IN_CABIN))
		check(await wait_lift(CLOSING, 3), "control: the doors are closing")
		await wait_for(func() -> bool: return exits.close_left() <= float(maxi(lead, 0)) / 60.0 + 0.001 or exits.lift_state != CLOSING, ticks_for(3.0))
		if lead < 0:
			await physics_frames(-lead)
		# After the doors have closed the floor is another one and the enemy is gone with it.
		if is_instance_valid(sleeper) and logged("taken") == 0:
			pin(sleeper, door_point(1.5))
		await idle(1.0)
		var gone := logged("taken:lift") == 1
		var held := director.state == FIGHT and exits.lift_state == OPEN and exits.blocked()
		outcomes += "%d: %s; " % [lead, "gone" if gone else ("held" if held else "NEITHER")]
		check(gone != held, "8: %d ticks before the doors close the enemy either holds them or is late (gone %s, held %s, lift %s, run %s)" % [
			lead, gone, held, exits.lift_state, director.state])
		if lead >= 2:
			check(held, "8: two ticks before the end the enemy still holds the doors")
		check(logged("taken") <= 1, "the exit is announced at most once")
		await stop_game()
		log.clear()
		pins.clear()
	print("QA closing sweep: %s" % outcomes)
	return true


## Was Q9-1. Rule 7: a player who walks in as the open time runs out is either
## taken down at once or with the next lift - never shut in a lift that has left.
func test_a_late_player_is_never_shut_in_the_lift() -> bool:
	# Not what this test measures: the lift is quicker than designed.
	presets[&"exit/lift_wait"] = 1.0
	presets[&"exit/lift_open_time"] = 2.0
	var outcomes := ""
	for lead in range(2, 30, 5):
		if not await start_level():
			return true
		kill_all()
		if not await call_and_open():
			return true
		# Beyond the doorway: there the open time runs.
		await put_player(door_point(2.6))
		await wait_for(func() -> bool: return exits.open_left() <= float(lead) / 60.0, ticks_for(tuned(&"exit/lift_open_time") + 1.0))
		var started := director.elapsed
		# The player keeps walking into the doors, whatever they do.
		press(key_in())
		var gone := await wait_for(func() -> bool: return logged("taken:lift") == 1, ticks_for(plan_wait() + tuned(&"exit/door_close") + 4.0))
		release_all()
		outcomes += "%d: %s; " % [lead, ("at once" if logged("left") == 0 else "with the next lift") if gone else "SHUT IN"]
		check(gone, "7: walking in %d ticks before the lift leaves, the player leaves the floor (lift %s, run %s, %.1f s later, log %s)" % [
			lead, exits.lift_state, director.state, director.elapsed - started, log])
		check(logged("left") <= 1, "7: the lift left at most once")
		await stop_game()
		log.clear()
	print("QA late entry sweep: %s" % outcomes)
	return true


## Rule 7: the open time does not run out on a player who stands in the doorway,
## and the doors do not shut on him.
func test_the_doors_do_not_shut_on_a_player_in_the_doorway() -> bool:
	# Not what this test measures: the lift is quicker than designed.
	presets[&"exit/lift_wait"] = 1.0
	presets[&"exit/lift_open_time"] = 2.0
	for depth: float in [0.6, -0.3, -0.65]:
		if not await start_level():
			return true
		kill_all()
		if not await call_and_open():
			return true
		await put_player(door_point(depth))
		await idle(tuned(&"exit/lift_open_time") * 2.0)
		if logged("taken") > 0:
			# Deep enough to count as being in the cabin: the doors closed behind him.
			check(depth < 0.0, "7: only a player behind the door line is taken away (stood at %.2f m)" % depth)
		else:
			check_eq(logged("left"), 0, "7: the lift does not leave a player who stands in the doorway at %.2f m" % depth)
			check(lift().call(&"is_open"), "7: the doors stay open at %.2f m" % depth)
			check_near(from_doors(player.global_position).y, depth, "7: nothing pushes him at %.2f m" % depth, 0.05)
		await stop_game()
		log.clear()
	return true


## Rule 11: the lift gives back exit/lift_heal of health, not above the maximum.
func test_the_lift_heals() -> bool:
	# Not what this test measures: the lift is quicker than designed.
	presets[&"exit/lift_wait"] = 1.0
	for wounds in [3, 0]:
		if not await start_level():
			return true
		kill_all()
		if not await call_and_open():
			return true
		for hit in wounds:
			player.health.invulnerable = false
			player_hit(1.0)
			await idle(1.2, false)
		var before := hud_health()
		check_eq(before.x, before.y - wounds, "control: the player has %d wounds (%s)" % [wounds, before])
		await put_player(door_point(IN_CABIN))
		check(await wait_for(func() -> bool: return logged("taken:lift") == 1, ticks_for(4.0), false), "control: the lift takes the player")
		await frames(3)
		var expected := mini(before.x + roundi(tuned(&"exit/lift_heal")), before.y)
		check_eq(hud_health().x, expected, "11: %d of %d health before the lift, exit/lift_heal more after, not above the maximum" % [before.x, before.y])
		await stop_game()
		log.clear()
	return true


## Pause holds the wait, the open doors and the closing.
func test_pause_holds_the_lift() -> bool:
	# Not what this test measures: the lift is quicker than designed.
	presets[&"exit/lift_wait"] = 3.5
	if not await start_level():
		return true
	kill_all()
	await put_player(door_point(1.5))
	check(await wait_lift(WAITING, 5), "control: the lift is called")
	await idle(1.0)
	check(await _paused_value_stands_still(func() -> float: return exits.wait_left()), "pause holds the wait")
	check(await wait_lift(OPEN, ticks_for(plan_wait())), "control: the lift comes")
	await put_player(door_point(6.0))
	await idle(1.0)
	check(await _paused_value_stands_still(func() -> float: return exits.open_left()), "pause holds the open doors")
	await put_player(door_point(IN_CABIN))
	check(await wait_lift(CLOSING, 3), "control: the doors are closing")
	await idle(0.5)
	check(await _paused_value_stands_still(func() -> float: return exits.close_left()), "pause holds the closing")
	check(await wait_for(func() -> bool: return logged("taken:lift") == 1, ticks_for(2.0)), "after the pause the doors close")
	return true


## R during the wait: the new run has a lift that nobody called.
func test_restart_forgets_the_called_lift() -> bool:
	# Not what this test measures: the lift is quicker than designed.
	presets[&"exit/lift_wait"] = 4.0
	if not await start_level():
		return true
	kill_all()
	await put_player(door_point(1.5))
	check(await wait_lift(WAITING, 5), "control: the lift is called")
	await idle(2.0)
	var old_scene := main
	await tap(&"restart")
	await frames(3)
	await physics_frames(3)
	check(main != old_scene or not is_instance_valid(old_scene) or tree.current_scene != old_scene, "control: R reloads the scene")
	if not bind():
		return true
	log.clear()
	check_eq(exits.lift_state, IDLE, "after R nobody has called the lift")
	check_eq(plan().number, 50, "after R the run is on floor 50")
	await idle(plan_wait() + 1.0)
	check_eq(exits.lift_state, IDLE, "and it does not come by itself")
	check_eq(logged("opened") + logged("called") + logged("left"), 0, "no lift event after R (%s)" % [log])
	check(not lift().call(&"is_open"), "the doors are shut")
	return true


## Edge: the player died - the called lift does not come, the house says nothing.
func test_the_lift_does_not_come_for_a_dead_player() -> bool:
	# Not what this test measures: the lift is quicker than designed.
	presets[&"exit/lift_wait"] = 3.0
	presets[&"exit/lift_open_time"] = 2.0
	if not await start_level():
		return true
	kill_all()
	await put_player(door_point(1.5))
	check(await wait_lift(WAITING, 5), "control: the lift is called")
	await idle(1.0, false)
	log.clear()
	player.health.invulnerable = false
	player.health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_CONTACT))
	await idle(0.2, false)
	check_eq(director.state, DEAD, "control: the player is dead")
	await idle(plan_wait() + tuned(&"exit/lift_open_time") + 2.0, false)
	check(not lift().call(&"is_open"), "edge: the doors do not open for a dead player")
	check_eq(logged("opened") + logged("left") + logged("taken") + logged("said"), 0, "edge: no lift event and no line of the house after the death (%s)" % [log])
	return true


# --- helpers ---

## Pauses for two seconds and tells whether `value` kept still; unpauses.
func _paused_value_stands_still(value: Callable) -> bool:
	var before: float = value.call()
	await tap(&"pause")
	if not tree.paused:
		failures.append("Esc did not pause the game")
		return false
	for tick in ticks_for(2.0):
		await physics_frames(1)
	var during: float = value.call()
	await tap(&"pause")
	await physics_frames(2)
	if tree.paused:
		failures.append("Esc did not resume the game")
		tree.paused = false
		return false
	return before > 0.0 and absf(during - before) < 0.02
