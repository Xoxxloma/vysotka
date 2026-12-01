## Acceptance, rules 7 «Громила задания 4» (D-041, 1f58d9b, QA R-30). It walks 6.0
## m/s (`brute/speed`). The grab of the hero: him closer than 1.6 m
## (`brute/grab_range`) and within 60° in front; a windup of 0.7 s
## (`brute/grab_windup`); caught, held 0.5 s and thrown down for 0.25 of his
## greatest health (`brute/grab_damage_frac`); a dash out of the zone in the
## windup - a miss; a punch does not cut the windup, the stun module (3a) does.
## The piston's rebar stuck 1 s (`brute/piston_stuck`). The close circle off
## (`brute/slam_close` 0): behind and beside it is safe. Wave set 3: test_qa_stream.
## Until the code holds `brute/grab_windup`, each test says PENDING.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 0.75)
## Max health 200: the grab takes 50. The brute's own blow does 0, its charge and
## piston are off, so any loss is the grab's.
const CALM := {
	&"drum/preset": 1.0, &"brute/slam_close": 0.0, &"psychosis/bonus_max": 0.0, &"brute/hp": 5000.0, &"brute/damage": 0.0, &"brute/piston_damage": 0.0,
	&"brute/charge_length": 0.0, &"brute/piston_range_max": 0.0, &"env/count_max": 0.0, &"player/max_hp": 200.0,
}


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, CALM.merged(knobs, true))
	no_hit_stop()
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)


## The brute's state by name (-1 when it has none such): the states of task 4
## may not be in the code this file compiles against.
static func state_of(name: String) -> int:
	return int(Brute.State.get(name, -1))


## A brute that hunts the hero from `ahead` m to his right, facing him; it cannot
## walk when `still`.
func _brute_ahead(ahead: float, still: bool) -> Brute:
	if still:
		knob(&"brute/speed", 0.0)
	var brute := spawn(&"brute", HERO + Vector3(ahead, 0.0, 0.0), true) as Brute
	brute.face(Vector3.LEFT)
	return brute


## Waits up to `limit` s for the brute to wind up its grab; the time it began, or -1.
func _grab_windup(brute: Brute, limit: float = 2.0) -> float:
	var until := clock.now + limit
	while clock.now < until:
		if brute.state == state_of("GRAB_WINDUP"):
			return clock.now
		await physics_frames(1)
	return -1.0


func test_the_brute_walks_6_mps() -> bool:
	if not awaits("brute/grab_windup", "rules 7 D-041: the brute's speed of 6"):
		return true
	await _setup(4801)
	var brute := spawn(&"brute", HERO + Vector3(12.0, 0.0, 0.0), true)
	await game_seconds(0.4)
	var from := brute.global_position
	await game_seconds(0.5)
	check_near(flat_distance(brute.global_position, from) / 0.5, 6.0, "§7 D-041: the brute walks 6 m/s", 0.3)
	await finish()
	return true


## In front within 1.6 m: a windup of 0.7 s, held 0.5 s, then a quarter of the
## hero's greatest health.
func test_the_brute_grabs_the_hero_in_front_for_a_quarter_of_his_health() -> bool:
	if not awaits("brute/grab_windup", "rules 7 D-041: the brute's grab"):
		return true
	check(state_of("GRAB_WINDUP") >= 0, "control: the brute has a state of the grab's windup")
	await _setup(4802)
	var brute := _brute_ahead(1.3, true)
	var hp := player.health.hp
	var began := await _grab_windup(brute)
	check(began > 0.0, "§7 D-041: the hero 1.3 m in front - the brute winds up its grab")
	var lost_at := -1.0
	var until := clock.now + 3.0
	while clock.now < until and lost_at < 0.0:
		await physics_frames(1)
		if player.health.hp < hp - 0.001:
			lost_at = clock.now
	check(lost_at > 0.0, "§7 D-041: and throws him down")
	check_near(hp - player.health.hp, 0.25 * player.health.max_hp, "§7 D-041: for 0.25 of his greatest health (50 of 200)", 0.01)
	if began > 0.0 and lost_at > 0.0:
		check_near(lost_at - began, 0.7 + 0.5, "§7 D-041: 0.7 s of windup and 0.5 s held", 3.0 * TICK)
	await finish()
	# 2.0 m in front, out of its 1.6 m: no grab.
	await _setup(4803)
	brute = _brute_ahead(2.0, true)
	hp = player.health.hp
	check(await _grab_windup(brute, 2.0) < 0.0, "§7 D-041: the hero 2.0 m off - no windup of a grab")
	check_near(player.health.hp, hp, "§7 D-041: and no loss")
	await finish()
	return true


## A dash out of the zone in the windup: a miss. A punch does not cut it; the
## stun module does.
func test_a_dash_or_the_stun_gets_the_hero_out_and_a_punch_does_not() -> bool:
	if not awaits("brute/grab_windup", "rules 7 D-041: getting out of the brute's grab"):
		return true
	for way in ["dash", "punch", "stun"]:
		if way == "stun" and not awaits_text("&\"module/stun/", "rules 7 D-041: the stun cuts the grab"):
			continue
		await _setup(4804)
		var brute := _brute_ahead(1.3, true)
		var hp := player.health.hp
		var began := await _grab_windup(brute)
		check(began > 0.0, "control (%s): the brute winds up its grab" % way)
		await game_seconds(0.2)
		match way:
			"dash":
				hold(&"move_left")
				Input.action_press(&"dash")
				var until := clock.now + 0.2
				while not player.is_dashing() and clock.now < until:
					await physics_frames(1)
				Input.action_release(&"dash")
				await game_seconds(0.3)
				release(&"move_left")
			"punch":
				await tap(&"punch")
			"stun":
				aim(Vector3.RIGHT)
				effects.cast(&"stun")
				await physics_frames(2)
				# Cut, not paused: a stunned brute stands, and a windup kept under the
				# stun would land after it.
				check(brute.state != state_of("GRAB_WINDUP") and brute.state != state_of("GRAB_HOLD"), "§7 D-041: the stun cuts the grab's windup, not pauses it")
		await game_seconds(1.5)
		if way == "punch":
			check_near(hp - player.health.hp, 50.0, "§7 D-041: a punch in the windup does not cut the grab", 0.01)
		else:
			check_near(player.health.hp, hp, "§7 D-041: %s in the windup - the grab misses" % way)
		await finish()
	return true


## The piston's rebar stuck 1 s.
func test_the_piston_sticks_1_s() -> bool:
	if not awaits("brute/piston_stuck", "rules 7 D-041: the piston stuck 1 s"):
		return true
	await _setup(4805, {&"brute/piston_range_max": 7.0, &"brute/speed": 0.0})
	var brute := spawn(&"brute", HERO + Vector3(5.0, 0.0, 0.0), true) as Brute
	var jammed_state := state_of("JAMMED")
	check(jammed_state >= 0, "control: the brute has a state of the stuck piston")
	var until := clock.now + 4.0
	while clock.now < until and brute.state != jammed_state:
		await physics_frames(1)
	check_eq(brute.state, jammed_state, "control: the piston struck")
	var jammed := clock.now
	while brute.state == jammed_state and clock.now - jammed < 3.0:
		await physics_frames(1)
	check_near(clock.now - jammed, 1.0, "§7 D-041: the rebar stuck 1 s", 2.0 * TICK)
	await finish()
	return true


## The close circle off by default: 2.5 m off (out of the grab's 1.6 m, in the
## old circle's 3 m, short of the piston's 3 m) the brute does not strike.
func test_the_close_circle_is_off() -> bool:
	if not awaits("brute/slam_close", "rules 7 D-041: the close circle off"):
		return true
	check_near(Tuning.default_of(&"brute/slam_close"), 0.0, "§7.6 D-041: brute/slam_close is 0 by default")
	await _setup(4806, {&"brute/damage": 25.0, &"brute/piston_range_max": 7.0})
	var brute := _brute_ahead(2.5, true)
	var hp := player.health.hp
	var telegraphed := false
	var until := clock.now + 2.5
	while clock.now < until:
		await physics_frames(1)
		telegraphed = telegraphed or brute.state == Brute.State.TELEGRAPH
	check(not telegraphed, "§7.6 D-041: the brute 2.5 m off winds up no circle")
	check_near(player.health.hp, hp, "§7.6 D-041: and the hero loses nothing")
	await finish()
	return true
