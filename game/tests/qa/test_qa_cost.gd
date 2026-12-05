## Acceptance, rules 2.4 and 2.4a (task 2, A3, 8cd5f7a): the cost of a punch.
## 2.4a: after the third punch of a series the hero cannot dash or grab for 0.45 s
## (the pause of the series, the window to hit him); the strike out of a dash
## gives no such pause. 2.4: a creep whose attack a punch cut twice within 3 s is
## hard for 2 s - a punch no longer cuts it (the damage goes through), nor does
## the strike out of a dash.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 2.0)

func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, {&"psychosis/bonus_max": 0.0}.merged(knobs, true))
	no_hit_stop()
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)


func _teardown() -> void:
	await finish()


## Presses `action` again and again until `started` says it began or `until`
## comes; the time it began, or -1.
func _press_and_watch(action: StringName, started: Callable, until: float) -> float:
	while clock.now < until:
		Input.action_press(action)
		await physics_frames(1)
		if started.call():
			Input.action_release(action)
			return clock.now
		Input.action_release(action)
		await physics_frames(1)
		if started.call():
			return clock.now
	return -1.0


func test_after_the_third_punch_no_dash_for_0_45_s() -> bool:
	await _setup(3701, {&"brute/hp": 5000.0, &"brute/damage": 0.0})
	spawn(&"brute", HERO + Vector3(2.0, 0.0, 0.0))
	await physics_frames(2)
	for i in 3:
		await tap(&"punch")
		if i < 2:
			await game_seconds(0.3)
	check_eq(swings.size(), 3, "control: three punches swung")
	var third: float = swings[2] if swings.size() == 3 else clock.now
	await game_seconds(0.05)
	var dashed := await _press_and_watch(&"dash", func() -> bool: return player.is_dashing(), third + 1.0)
	check(dashed >= 0.0, "control: the dash comes at last")
	check(dashed >= third + 0.45 - TICK, "§2.4a no dash sooner than 0.45 s after the third punch: it came %.3f s after" % (dashed - third))
	await _teardown()
	# After the second punch there is no pause.
	await _setup(3702, {&"brute/hp": 5000.0, &"brute/damage": 0.0})
	spawn(&"brute", HERO + Vector3(2.0, 0.0, 0.0))
	await physics_frames(2)
	await tap(&"punch")
	await game_seconds(0.3)
	await tap(&"punch")
	var second: float = swings[1] if swings.size() == 2 else clock.now
	var free := await _press_and_watch(&"dash", func() -> bool: return player.is_dashing(), second + 1.0)
	check(free >= 0.0 and free - second < 0.2, "§2.4a after the second punch the dash comes at once: %.3f s" % (free - second))
	await _teardown()
	return true


func test_after_the_third_punch_no_grab_for_0_45_s() -> bool:
	await _setup(3703, {&"creep/hp": 500.0, &"creep/damage": 0.0})
	var bag := spawn(&"creep", HERO + Vector3(1.6, 0.0, 0.0))
	await physics_frames(2)
	for i in 3:
		await tap(&"punch")
		if i < 2:
			await game_seconds(0.3)
	var third: float = swings[2] if swings.size() == 3 else clock.now
	# The creep slid off: put it back in reach for the grab.
	bag.global_position = player.global_position + Vector3(1.3, 0.0, 0.0)
	await physics_frames(1)
	var grab := player.weapon_mount.get_node(^"Grab") as Grab
	await tap(&"grab")
	await physics_frames(2)
	check(not grab.is_holding(), "§2.4a no grab %.2f s after the third punch" % (clock.now - third))
	await game_seconds(maxf(third + 0.5 - clock.now, 0.0))
	bag.global_position = player.global_position + Vector3(1.3, 0.0, 0.0)
	await physics_frames(1)
	await tap(&"grab")
	await physics_frames(2)
	check(grab.is_holding(), "§2.4a after the 0.45 s the grab takes")
	await _teardown()
	return true


## The strike out of a dash gives no pause: a grab right after it takes.
func test_the_strike_out_of_a_dash_gives_no_pause() -> bool:
	await _setup(3704, {&"creep/hp": 500.0, &"creep/damage": 0.0})
	var bag := spawn(&"creep", HERO + Vector3(5.0, 0.0, 0.0))
	await physics_frames(2)
	Input.action_press(&"dash")
	for i in 30:
		await physics_frames(1)
		if i == 2:
			Input.action_release(&"dash")
		if player.is_dashing():
			await tap(&"punch")
			break
	Input.action_release(&"dash")
	# Till it lands (the dash 0.16 s, 0.2 s by rules 8g.13, then the lunge): a fixed
	# 0.25 s from the press was too short for the longer dash.
	var until := clock.now + 1.0
	while clock.now < until and hits_on(bag).is_empty():
		await physics_frames(1)
	check(not hits_on(bag).is_empty() and is_equal_approx(hits_on(bag)[0]["amount"], 15.0), "control: the strike out of the dash landed")
	bag.global_position = player.global_position + Vector3(1.3, 0.0, 0.0)
	aim(Vector3.RIGHT)
	await physics_frames(1)
	var grab := player.weapon_mount.get_node(^"Grab") as Grab
	await tap(&"grab")
	await physics_frames(2)
	check(grab.is_holding(), "§2.4a right after the strike out of a dash the grab takes")
	await _teardown()
	return true


## Punches and waits for the punch to land on `creep` (up to 0.4 s).
func _punch_lands(creep: Enemy) -> bool:
	var from := enemy_hits.size()
	await tap(&"punch")
	for i in 24:
		if not hits_on(creep, from).is_empty():
			return true
		await physics_frames(1)
	return not hits_on(creep, from).is_empty()


## Waits for the creep to wind up; false after `limit` s.
func _windup(creep: Creep, limit: float = 3.0) -> bool:
	var until := clock.now + limit
	while clock.now < until and creep.state != Creep.State.WINDUP:
		place_player(creep.global_position + Vector3.LEFT * 1.6)
		aim(Vector3.RIGHT)
		await physics_frames(1)
	return creep.state == Creep.State.WINDUP


func test_two_cuts_in_3_s_make_a_creep_hard_for_2_s() -> bool:
	await _setup(3705, {&"creep/hp": 500.0})
	var creep := spawn(&"creep", HERO + Vector3(1.8, 0.0, 0.0), true) as Creep
	# The first cut.
	check(await _windup(creep), "control: the creep winds up")
	check(await _punch_lands(creep), "control: the punch landed")
	check(creep.is_stunned(), "§2.4 a punch in the windup cuts the attack")
	check(not creep.is_poised(), "§2.4 one cut does not make it hard")
	var first := clock.now
	# The second, within 3 s.
	check(await _windup(creep), "control: it winds up again")
	check(await _punch_lands(creep), "control: the second punch landed")
	check(clock.now - first < 3.0, "control: the second cut %.2f s after the first" % (clock.now - first))
	check(creep.is_stunned(), "§2.4 the second punch cuts it too")
	check(creep.is_poised(), "§2.4 two cuts within 3 s: the creep is hard")
	var hard_at := clock.now
	# Hard: the next windup is not cut; the damage goes through and its attack lands.
	check(await _windup(creep), "control: it winds up, hard")
	check(await _punch_lands(creep), "§2.4 the punch at the hard creep lands (the damage goes through)")
	check(not creep.is_stunned(), "§2.4 hard, its attack is not cut")
	# The attack goes on: the windup runs into the lunge.
	var lunged := false
	for i in 36:
		if creep.state == Creep.State.LUNGE:
			lunged = true
			break
		await physics_frames(1)
	check(lunged, "§2.4 its attack goes on into the lunge")
	while creep.is_poised() and clock.now - hard_at < 4.0:
		await physics_frames(1)
	check_near(clock.now - hard_at, 2.0, "§2.4 hard for 2 s", 3.0 * TICK)
	# After the 2 s a punch cuts again.
	check(await _windup(creep), "control: it winds up after")
	check(await _punch_lands(creep), "control: the punch landed")
	check(creep.is_stunned(), "§2.4 after the 2 s a punch cuts it again")
	await _teardown()
	return true


## The window is 3 s: two cuts 2.5 s apart make a hard creep, 3.2 s apart none.
func test_two_cuts_2_5_s_apart_make_a_hard_creep_3_2_s_apart_none() -> bool:
	await _setup(3708, {&"creep/hp": 500.0})
	var near := spawn(&"creep", HERO + Vector3(1.8, 0.0, 0.0), true) as Creep
	check(await _windup(near), "control: the creep winds up")
	check(await _punch_lands(near), "control: the punch landed")
	var cut := clock.now
	place_player(Vector3(10.0, 0.0, 6.0))
	near.stun(2.0)
	await game_seconds(2.2)
	check(await _windup(near), "control: it winds up again")
	check(await _punch_lands(near), "control: the punch landed")
	check(clock.now - cut > 2.0 and clock.now - cut < 3.0, "control: the second cut %.2f s after the first" % (clock.now - cut))
	check(near.is_poised(), "§2.4 two cuts %.1f s apart, within 3 s: hard" % (clock.now - cut))
	await _teardown()
	return await _two_cuts_more_than_3_s_apart()


func _two_cuts_more_than_3_s_apart() -> bool:
	await _setup(3706, {&"creep/hp": 500.0})
	var creep := spawn(&"creep", HERO + Vector3(1.8, 0.0, 0.0), true) as Creep
	check(await _windup(creep), "control: the creep winds up")
	check(await _punch_lands(creep), "control: the punch landed")
	var first := clock.now
	# Away for 3.2 s: no windup meanwhile.
	place_player(Vector3(10.0, 0.0, 6.0))
	creep.stun(3.0)
	await game_seconds(3.2)
	check(await _windup(creep), "control: it winds up again")
	check(await _punch_lands(creep), "control: the punch landed")
	check(clock.now - first > 3.0, "control: the second cut %.2f s after the first" % (clock.now - first))
	check(not creep.is_poised(), "§2.4 two cuts more than 3 s apart: not hard")
	await _teardown()
	return true


## Hard, the creep is not cut by the strike out of a dash either.
func test_a_hard_creep_is_not_cut_by_the_strike_out_of_a_dash() -> bool:
	await _setup(3707, {&"creep/hp": 500.0})
	var creep := spawn(&"creep", HERO + Vector3(1.8, 0.0, 0.0), true) as Creep
	for i in 2:
		check(await _windup(creep), "control: windup %d" % (i + 1))
		check(await _punch_lands(creep), "control: punch %d landed" % (i + 1))
	check(creep.is_poised(), "control: the creep is hard")
	# Its next windup: the hero 5 m off along the attack, dashes in and strikes.
	var until := clock.now + 3.0
	while clock.now < until and creep.state != Creep.State.WINDUP:
		await physics_frames(1)
	check_eq(creep.state, Creep.State.WINDUP, "control: it winds up, hard")
	var toward := flat(player.global_position - creep.global_position).normalized()
	place_player(creep.global_position + toward * 5.0)
	aim(-toward)
	var from := enemy_hits.size()
	hold(move_action(-toward))
	Input.action_press(&"dash")
	for i in 30:
		await physics_frames(1)
		if i == 2:
			Input.action_release(&"dash")
		if player.is_dashing():
			await tap(&"punch")
			break
	release(move_action(-toward))
	Input.action_release(&"dash")
	# Till it lands (the dash 0.2 s by rules 8g.13, then the lunge), not a fixed 0.25 s.
	until = clock.now + 1.0
	while clock.now < until and hits_on(creep, from).is_empty():
		await physics_frames(1)
	var struck := hits_on(creep, from)
	check(not struck.is_empty(), "control: the strike out of the dash reached the creep")
	check(not creep.is_stunned(), "§2.4 a hard creep is not cut by the strike out of a dash")
	await _teardown()
	return true
