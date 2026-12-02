## Acceptance, rules section 1.6 (D-038): the strike out of a dash. LMB during a
## dash or no later than 0.15 s after it ends: a lunge of 1.5 m and a blow in a 110°
## arc of 2.2 m - 15 damage, knockback 12 m/s like the third punch of a series; then
## a pause of 0.45 s and the series starts over. It breaks a creep's windup like any
## punch. The lunge went along the dash; rules 8g.11 (task 12, 78ea5df) turn it to the
## aim: the dash now carries the hero through a creep, and a lunge on would strike the
## air behind it. LMB does not cut the dash (R-54, 6fe838d): the whole 3.5 m, then
## the lunge.
##
## Switched on game-developer's code (piece A of task 12): the lunge to the aim once
## fists.gd holds AIM_LUNGE; the old rule till then.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-6.0, 0.0, 2.0)
## psychosis/bonus_max 0: the numbers of the rules exactly; the bonus is checked once.
const EXACT := {&"psychosis/bonus_max": 0.0, &"creep/hp": 500.0}
## The line of game-developer's lunge to the aim (rules 8g.11).
const AIM_LUNGE := "_dash_strike_direction = aim_direction()"


## Rules 8g.11 are in the code: the lunge goes to the aim.
func _lunge_to_aim() -> bool:
	return code_holds(AIM_LUNGE)


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, knobs)
	no_hit_stop()
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(3)


## Dashes - along `move` when it is given (the key pressed in the same tick as the
## dash), along the aim when it is &"" - and presses the punch `delay` s after the
## dash ended (a negative delay: during the dash). Returns {from, dash_end_at,
## lunge}: where the dash began, where it ended and how far the hero went after it.
func _dash_and_punch(move: StringName, delay: float) -> Dictionary:
	var from := player.global_position
	if move != &"":
		hold(move)
	Input.action_press(&"dash")
	var dash_end_at := Vector3.INF
	var pressed := false
	for i in 90:
		var was := player.is_dashing()
		await physics_frames(1)
		if i == 2:
			Input.action_release(&"dash")
		if delay < 0.0 and player.is_dashing() and not pressed:
			await tap(&"punch")
			pressed = true
		if was and not player.is_dashing():
			dash_end_at = player.global_position
			if move != &"":
				release(move)
			if delay >= 0.0:
				await game_seconds(delay)
				await tap(&"punch")
				pressed = true
			break
	if move != &"":
		release(move)
	Input.action_release(&"dash")
	await physics_frames(12)
	var lunge := flat_distance(player.global_position, dash_end_at) if dash_end_at.is_finite() else -1.0
	return {"from": from, "dash_end_at": dash_end_at, "lunge": lunge}


func test_a_punch_in_the_dash_lunges_1_5_m_and_strikes_for_15() -> bool:
	await _setup(2801, EXACT)
	# The dash (3.5 m) and the lunge (1.5 m) take the hero from x -6 to x -1; a
	# creep at x 0.5 is 1.5 m in front of him then.
	var bag := spawn(&"creep", Vector3(0.5, 0.0, 2.0))
	await physics_frames(2)
	var bag_from := bag.global_position
	var played := await _dash_and_punch(&"", -1.0)
	var moved := flat(player.global_position - played["from"])
	check_near(played["lunge"], 1.5, "§1.6 after the dash the hero lunges 1.5 m", 0.15)
	check_near(moved.length(), 3.5 + 1.5, "§1.6 the dash (3.5 m) and the lunge carry the hero 5 m", 0.25)
	check(moved.normalized().dot(Vector3.RIGHT) > 0.99, "§1.6 the lunge goes the way of the dash")
	var hits := hits_on(bag)
	check_eq(hits.size(), 1, "§1.6 the strike lands once")
	if hits.size() == 1:
		check_near(hits[0]["amount"], 15.0, "§1.6 for 15", 0.001)
		check_eq(hits[0]["kind"], HitInfo.KIND_MELEE, "§1.6/§12.5 it is a blow of the fists")
		check_near(hits[0]["knockback"], 12.0, "§1.6 knocking back at 12 m/s like the third punch")
	await game_seconds(0.6)
	check_near(flat_distance(bag.global_position, bag_from), 12.0 * 12.0 / 60.0, "§1.6 the creep slides as a push of 12 m/s does (2.4 m)", 0.3)
	await finish()
	return true


func test_the_window_is_0_15_s_after_the_dash() -> bool:
	# The standing dash ends at x -2.5; a creep 1.8 m further is in reach of a punch.
	for row: Array in [[0.1, true], [0.25, false]]:
		await _setup(2802, EXACT)
		var bag := spawn(&"creep", Vector3(-0.7, 0.0, 2.0))
		await physics_frames(2)
		var played := await _dash_and_punch(&"", float(row[0]))
		var hits := hits_on(bag)
		var amounts := hits.map(func(h: Dictionary) -> float: return h["amount"])
		var label := "§1.6 LMB %.2f s after the dash" % row[0]
		if row[1]:
			check(hits.size() == 1 and is_equal_approx(hits[0]["amount"], 15.0), "%s strikes out of the dash (15): %s" % [label, amounts])
			check(played["lunge"] > 0.8, "%s lunges toward the creep (stopped by its body): %.2f m" % [label, played["lunge"]])
		else:
			check(hits.size() == 1 and is_equal_approx(hits[0]["amount"], 10.0), "%s is an ordinary punch (10): %s" % [label, amounts])
			# After a dash the hero coasts a few decimetres; a lunge would be 1 m here.
			check(played["lunge"] < 0.55, "%s does not lunge: %.2f m" % [label, played["lunge"]])
		await finish()
	return true


func test_after_the_strike_a_pause_of_0_45_s_and_the_series_starts_over() -> bool:
	await _setup(2803, EXACT.merged({&"brute/hp": 5000.0}))
	var bag := spawn(&"brute", Vector3(0.6, 0.0, 2.0))
	await physics_frames(2)
	var from := enemy_hits.size()
	await _dash_and_punch(&"", -1.0)
	var first := hits_on(bag, from)
	check(first.size() == 1 and is_equal_approx(first[0]["amount"], 15.0), "control: the strike out of the dash landed")
	if first.is_empty():
		await finish()
		return true
	var struck_at: float = first[0]["t"]
	# The key hammered every other tick: the next punch comes after the pause.
	from = enemy_hits.size()
	var until := clock.now + 2.0
	var tick := 0
	while clock.now < until:
		if tick % 2 == 0:
			Input.action_press(&"punch")
		else:
			Input.action_release(&"punch")
		tick += 1
		await physics_frames(1)
	release(&"punch")
	await physics_frames(8)
	var next := hits_on(bag, from)
	check(next.size() >= 3, "control: the hammered key punched on: %d" % next.size())
	if next.size() >= 3:
		var gap: float = next[0]["t"] - struck_at
		check(gap >= 0.45 - TICK, "§1.6 no punch sooner than 0.45 s after the strike: %.3f s" % gap)
		check_eq([next[0]["amount"], next[1]["amount"], next[2]["amount"]], [10.0, 10.0, 15.0], "§1.6 the series starts over: 10, 10, 15")
	await finish()
	return true


func test_the_strike_faces_the_way_of_the_dash_with_a_110_deg_arc_of_2_2_m() -> bool:
	# The aim points up (-Z) while the hero dashes right. Before rules 8g the lunge
	# and its arc went right: the hero stood at x -1, z 2 after them. By 8g.11 they go
	# to the aim: the dash ends at x -2.5, the lunge takes him up to z 0.5. The reach
	# is to the body (§2.1): a creep (0.4 m) with its centre 2.6 m away is in, 2.8 m out.
	var to_aim := _lunge_to_aim()
	var way := Vector3.FORWARD if to_aim else Vector3.RIGHT
	var lunge_end := Vector3(-2.5, 0.0, 0.5) if to_aim else Vector3(-1.0, 0.0, 2.0)
	var rule_name := "§8g.11 to the aim" if to_aim else "§1.6 the way of the dash"
	var cases: Array[Array] = [
		# Point relative to where the lunge ends, along RIGHT for the way; expected hit.
		[Vector3(2.0, 0.0, 0.0), true], [Vector3(1.2, 0.0, -1.4), true],
		[Vector3(0.9, 0.0, -1.8), false], [Vector3(0.0, 0.0, -2.0), false], [Vector3(2.8, 0.0, 0.0), false],
	]
	for row: Array in cases:
		await _setup(2804, EXACT)
		aim(Vector3.FORWARD)
		# The case's offset turned from RIGHT to the way of the lunge.
		var offset: Vector3 = (row[0] as Vector3).rotated(Vector3.UP, Vector3.RIGHT.signed_angle_to(way, Vector3.UP))
		var target := spawn(&"creep", lunge_end + offset)
		await physics_frames(2)
		var played := await _dash_and_punch(&"move_right", -1.0)
		var degrees := rad_to_deg(way.angle_to(offset))
		check_eq(not hits_on(target).is_empty(), row[1], "%s: a creep %.1f m from the end of the lunge, %.0f° off it, is %s" % [rule_name, offset.length(), degrees, "hit" if row[1] else "missed"])
		if to_aim and row[1]:
			var went := flat(player.global_position - (played["dash_end_at"] as Vector3))
			check(went.length() > 0.5 and went.normalized().dot(Vector3.FORWARD) > 0.95, "§8g.11 the lunge goes to the aim, not on along the dash: %s" % went)
		await finish()
	return true


## 8g.11: through a creep and the aim back - the lunge strikes the creep behind.
func test_through_a_creep_and_the_aim_back_strikes_it() -> bool:
	if not awaits_text(AIM_LUNGE, "rules 8g.11: the lunge to the aim"):
		return true
	await _setup(2807, EXACT)
	# The creep 1.5 m into the dash's way; the hero aims back (left) and dashes right.
	var creep := spawn(&"creep", HERO + Vector3(1.5, 0.0, 0.0))
	await physics_frames(2)
	aim(Vector3.LEFT)
	var played := await _dash_and_punch(&"move_right", -1.0)
	var dash_end: Vector3 = played["dash_end_at"]
	var from: Vector3 = played["from"]
	check(dash_end.is_finite() and dash_end.x - from.x > 3.3, "§8g.9 the dash carried him through the creep: %.2f m" % (dash_end.x - from.x))
	var hits := hits_on(creep)
	check(hits.size() == 1 and is_equal_approx(hits[0]["amount"], 15.0), "§8g.11 the strike out of the dash hits the creep behind (15): %s" % [hits.map(func(h: Dictionary) -> float: return h["amount"])])
	check(player.global_position.x < dash_end.x - 0.5, "§8g.11 the lunge went back to the aim: from x %.2f to %.2f" % [dash_end.x, player.global_position.x])
	await finish()
	return true


func test_the_strike_breaks_a_creep_windup() -> bool:
	await _setup(2805, {&"creep/hp": 500.0})
	var creep := spawn(&"creep", Vector3(-3.0, 0.0, 2.0), true) as Creep
	var waited := 0
	while creep.state != Creep.State.WINDUP and waited < 180:
		await physics_frames(1)
		waited += 1
	check_eq(creep.state, Creep.State.WINDUP, "control: the creep winds up")
	# The hero is put 6 m away along the attack and dashes in: 3.5 + 1.5 m bring him in reach.
	var toward := flat(player.global_position - creep.global_position).normalized()
	place_player(creep.global_position + toward * 6.0)
	aim(-toward)
	var hp := player.health.hp
	await _dash_and_punch(move_action(-toward), -1.0)
	check(not hits_on(creep).is_empty(), "§1.6 the strike reaches the creep during its windup")
	check(creep.is_stunned(), "§1.6/§2.4 the strike breaks the windup: the creep is stunned")
	await game_seconds(0.5)
	check_near(player.health.hp, hp, "§1.6 the broken attack never lands")
	await finish()
	return true


func test_the_strike_takes_the_psychosis_bonus() -> bool:
	# Rules 1.5: every damage of the hero; psychosis 9 at the start: x 1.045.
	await _setup(2806, {&"creep/hp": 500.0})
	var bag := spawn(&"creep", Vector3(0.5, 0.0, 2.0))
	await physics_frames(2)
	await _dash_and_punch(&"", -1.0)
	var hits := hits_on(bag)
	check(hits.size() == 1 and is_equal_approx(hits[0]["amount"], 15.0 * (1.0 + rules_bonus(9.0))), "§1.5/§1.6 the strike is 15 x (1 + the bonus of psychosis 9): %s" % [hits.map(func(h: Dictionary) -> float: return h["amount"])])
	await finish()
	return true
