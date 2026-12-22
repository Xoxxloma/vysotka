## Acceptance, rules section 1: the hero.
extends "res://tests/qa/qa_base.gd"

const CENTRE := Vector3(0.0, 0.0, 0.0)


func test_hero_has_120_health_and_walks_7_mps_in_eight_directions() -> bool:
	await start_main(1101)
	no_hit_stop()
	await stage()
	# Open floor round CENTRE whatever room the run opened.
	await open_room()
	# §1.1: 100; 120 since task 32 T1 (the author's balance, the Numbers table, §8в.15) - qa_base's RULES.
	check_near(player.health.max_hp, RULES[&"player/max_hp"], "§1.1 the hero has %d health" % int(RULES[&"player/max_hp"]))
	check_near(player.health.hp, RULES[&"player/max_hp"], "§1.1 and starts with all of it")
	var directions: Array[Array] = [
		[&"move_up"], [&"move_down"], [&"move_left"], [&"move_right"],
		[&"move_up", &"move_left"], [&"move_up", &"move_right"],
		[&"move_down", &"move_left"], [&"move_down", &"move_right"],
	]
	for keys: Array in directions:
		place_player(CENTRE)
		await physics_frames(2)
		var wanted := Vector3.ZERO
		for action: StringName in keys:
			hold(action)
			wanted += MOVES[action]
		wanted = wanted.normalized()
		await game_seconds(0.25)
		var from := player.global_position
		var start := clock.now
		await game_seconds(0.4)
		var moved := flat(player.global_position - from)
		var elapsed := clock.now - start
		for action: StringName in keys:
			release(action)
		check_near(moved.length() / elapsed, 7.0, "§1.1 speed %s is 7 m/s" % [keys], 0.1)
		check(moved.normalized().dot(wanted) > 0.999, "§1.1 %s moves along %s, moved %s" % [keys, wanted, moved])
		await physics_frames(10)
	await finish()
	return true


## Watches the dash from the press: returns {start, end, from, to} in game time.
func _dash(action_keys: Array[StringName]) -> Dictionary:
	for action in action_keys:
		hold(action)
	var from := player.global_position
	Input.action_press(&"dash")
	var start := -1.0
	var end := -1.0
	var at_start := from
	var to := from
	var invulnerable_all := true
	var before := from
	for i in 60:
		before = player.global_position
		var tick_start := clock.now
		await physics_frames(1)
		if player.is_dashing():
			if start < 0.0:
				start = tick_start
				at_start = before
			invulnerable_all = invulnerable_all and player.health.invulnerable
			# A hit in the middle of the dash goes nowhere.
			if not player.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_CONTACT)):
				pass
			else:
				invulnerable_all = false
		elif start >= 0.0:
			end = clock.now
			to = player.global_position
			break
		if i == 2:
			Input.action_release(&"dash")
	Input.action_release(&"dash")
	for action in action_keys:
		release(action)
	return {"start": start, "end": end, "from": at_start, "to": to, "invulnerable": invulnerable_all}


func test_dash_is_3_5_m_in_0_16_s_invulnerable_one_charge_back_in_0_6_s() -> bool:
	await start_main(1102)
	no_hit_stop()
	await stage()
	# Standing: along the aim.
	place_player(CENTRE)
	aim(Vector3.RIGHT)
	await physics_frames(3)
	var hp := player.health.hp
	var standing := await _dash([])
	check(standing["start"] >= 0.0 and standing["end"] >= 0.0, "§1.2 Space starts a dash")
	var moved: Vector3 = flat(standing["to"] - standing["from"])
	check_near(moved.length(), 3.5, "§1.2 a standing dash covers 3.5 m", 0.15)
	check(moved.normalized().dot(Vector3.RIGHT) > 0.99, "§1.2 a standing dash goes along the aim: %s" % moved)
	# Rules 8g.13 (task 12): 0.2 s (was 0.16).
	check_near(standing["end"] - standing["start"], 0.2, "§1.2/§8g.13 the dash lasts 0.2 s", 2.0 * TICK)
	check(standing["invulnerable"], "§1.2 the hero is invulnerable the whole dash")
	check_near(player.health.hp, hp, "§1.2 hits during the dash take nothing")
	# One charge: pressed again at once, nothing; it comes back 0.6 s after the dash.
	var dashes_at: PackedFloat64Array = []
	var ended: float = standing["end"]
	for i in 60:
		if i % 2 == 0:
			Input.action_press(&"dash")
		else:
			Input.action_release(&"dash")
		await physics_frames(1)
		if player.is_dashing():
			dashes_at.append(clock.now)
			break
	Input.action_release(&"dash")
	check_eq(dashes_at.size(), 1, "§1.2 the charge comes back")
	if dashes_at.size() == 1:
		var waited := dashes_at[0] - ended
		check(waited >= 0.6 - TICK, "§1.2 no second dash before 0.6 s, came after %.3f s" % waited)
		check(waited <= 0.6 + 3.0 * TICK, "§1.2 the dash is back 0.6 s after the last one, came after %.3f s" % waited)
	await physics_frames(30)
	# Moving: along the movement, whatever the aim.
	place_player(Vector3(0.0, 0.0, -3.0))
	aim(Vector3.RIGHT)
	await game_seconds(0.8)
	var moving := await _dash([&"move_down"])
	var moving_moved: Vector3 = flat(moving["to"] - moving["from"])
	check(moving_moved.normalized().dot(Vector3.BACK) > 0.99, "§1.2 a moving dash goes along the movement: %s" % moving_moved)
	check(moving_moved.length() > 3.4, "§1.2 a moving dash covers 3.5 m at least: %.2f" % moving_moved.length())
	await finish()
	return true


## Rules 1.3 (D-039): no invulnerability after a hit taken - the blows of a crowd
## add up; the hero is invulnerable only in a dash.
func test_the_blows_of_a_crowd_add_up_only_the_dash_is_invulnerable() -> bool:
	await start_main(1103)
	no_hit_stop()
	await stage()
	place_player(CENTRE)
	await physics_frames(2)
	var psychosis := drum.psychosis_total()
	var one := 8.0 / (1.0 + rules_bonus(psychosis))
	var hp := player.health.hp
	check(player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_CONTACT)), "§1.3 a hit lands")
	# Section 5.4: what the hero takes is divided by 1 + bonus.
	check_near(hp - player.health.hp, one, "§1.3/§5.4 the hit takes 8 / (1 + bonus)", 0.01)
	check(player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_CONTACT)), "§1.3 (D-039) a second hit at once lands too")
	check(player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_CONTACT)), "§1.3 and a third, in the same instant")
	check_near(hp - player.health.hp, 3.0 * one, "§1.3 the three blows add up", 0.01)
	await game_seconds(0.3)
	check(player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_CONTACT)), "§1.3 a hit 0.3 s later lands")
	check_near(hp - player.health.hp, 4.0 * one, "§1.3 four blows in all", 0.01)
	# The dash: invulnerable while it lasts.
	hp = player.health.hp
	aim(Vector3.RIGHT)
	Input.action_press(&"dash")
	await physics_frames(2)
	Input.action_release(&"dash")
	check(player.is_dashing(), "control: the hero dashes")
	check(not player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_CONTACT)), "§1.2/§1.3 in a dash a hit does not land")
	check_near(player.health.hp, hp, "§1.3 the dash is the only invulnerability")
	while player.is_dashing():
		await physics_frames(1)
	await physics_frames(1)
	check(player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_CONTACT)), "§1.3 after the dash a hit lands at once")
	await finish()
	return true
