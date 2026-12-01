## Acceptance, rules 7 (D-040, the brute's charge across the room; code 2ba0553):
## from beyond 7 m with a clear line, no more often than once in 6 s, the brute
## hunches for 1 s, then runs straight at where the hero stood when it began,
## 12 m/s, up to 14 m; it knocks down everybody on its way, its own too (20, a
## push of 10 m/s, they lie 1 s; the one hit flashes, dust where it was hit);
## into a wall or a column, it is stunned 1.75 s. A module stuns it.
## The lane: z 0.75 of room 1·1, free between the blocks.
extends "res://tests/qa/qa_base.gd"

const LANE := 0.75
const EXACT := {&"psychosis/bonus_max": 0.0, &"brute/hp": 5000.0, &"creep/hp": 500.0, &"brute/damage": 0.0, &"env/count_max": 0.0}


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, EXACT.merged(knobs, true))
	no_hit_stop()
	await stage()
	await physics_frames(2)


func _until(brute: Brute, wanted: Brute.State, limit: float) -> bool:
	var until := clock.now + limit
	while clock.now < until and brute.state != wanted:
		await physics_frames(1)
	return brute.state == wanted


func test_a_1_s_hunch_then_12_mps_for_14_m_at_where_the_hero_stood() -> bool:
	await _setup(4201)
	place_player(Vector3(0.0, 0.0, LANE))
	var brute := spawn(&"brute", Vector3(10.0, 0.0, LANE), true) as Brute
	check(await _until(brute, Brute.State.CHARGE_WINDUP, 2.0), "§7 10 m off, the brute hunches for a charge")
	var began := clock.now
	var from := brute.global_position
	var stood := player.global_position
	check(not brute.charge_outline().is_empty(), "§7 its path shows on the floor")
	# The hero steps aside: the charge goes at where he stood.
	place_player(stood + Vector3(0.0, 0.0, 3.5))
	var hp := player.health.hp
	check(await _until(brute, Brute.State.CHARGE, 2.0), "control: it charges")
	check_near(clock.now - began, 1.0, "§7 after a hunch of 1 s", 2.0 * TICK)
	await game_seconds(0.1)
	var a := brute.global_position
	await game_seconds(0.25)
	check_near(flat_distance(brute.global_position, a) / 0.25, 12.0, "§7 it runs 12 m/s", 0.6)
	# Its own limit (14 m at 12 m/s is 1.2 s): a charge that never ends fails here
	# instead of hanging the gate.
	var charge_until := clock.now + 3.0
	while brute.state == Brute.State.CHARGE and clock.now < charge_until:
		place_player(stood + Vector3(0.0, 0.0, 3.5))
		await physics_frames(1)
	check(brute.state != Brute.State.CHARGE, "§7 the charge ends within 3 s")
	var run := flat(brute.global_position - from)
	check_near(run.length(), 14.0, "§7 for 14 m", 0.6)
	check(run.normalized().dot(flat(stood - from).normalized()) > 0.99, "§7 straight at where the hero stood when it began")
	check_near(player.health.hp, hp, "§7 the hero who stepped aside is not hit")
	await finish()
	return true


## On its way: the hero takes 20 and a push of 10 m/s; a creep takes the same,
## lies 1 s, and dust rises where it was hit.
func test_it_knocks_down_everybody_on_its_way_its_own_too() -> bool:
	await _setup(4202)
	place_player(Vector3(0.0, 0.0, LANE))
	var brute := spawn(&"brute", Vector3(10.0, 0.0, LANE), true) as Brute
	check(await _until(brute, Brute.State.CHARGE_WINDUP, 2.0), "control: the brute hunches")
	var creep := spawn(&"creep", Vector3(5.0, 0.0, LANE + 0.3))
	var hp := player.health.hp
	var hero_hits := player_hits.size()
	check(await _until(brute, Brute.State.CHARGE, 2.0), "control: it charges")
	var down_at := -1.0
	var dust := 0
	var until := clock.now + 2.0
	while clock.now < until and brute.state == Brute.State.CHARGE:
		await physics_frames(1)
		if down_at < 0.0 and not hits_on(creep).is_empty():
			down_at = clock.now
			for found in waves.get_children():
				if found is DustCloud:
					dust += 1
	var hits := hits_on(creep).filter(func(h: Dictionary) -> bool: return h["tag"] == Brute.CHARGE_TAG)
	check_eq(hits.size(), 1, "§7 its own on the way is hit, once")
	if hits.size() == 1:
		check_near(hits[0]["amount"], 20.0, "§7 for 20", 0.001)
		check_near(hits[0]["knockback"], 10.0, "§7 pushed at 10 m/s")
	check(dust > 0, "§7 dust where it was hit")
	check(creep.is_stunned(), "§7 it lies")
	while creep.is_stunned() and down_at >= 0.0 and clock.now - down_at < 3.0:
		await physics_frames(1)
	if down_at >= 0.0:
		check_near(clock.now - down_at, 1.0, "§7 for 1 s", 3.0 * TICK)
	check_near(hp - player.health.hp, 20.0, "§7 the hero on its way takes 20", 0.001)
	check(not player.is_stunned(), "§7 (R-28, 901096d) the hero is not knocked down")
	if player_hits.size() > hero_hits:
		check_near(player_hits[hero_hits].knockback, 10.0, "§7 and a push of 10 m/s")
	await finish()
	return true


## Into a wall: stunned 1.75 s. The hero 10 m off by the west wall steps aside;
## the brute runs 12 m into the wall (x -12).
func test_into_a_wall_it_is_stunned_1_75_s() -> bool:
	await _setup(4203)
	place_player(Vector3(-10.0, 0.0, LANE))
	var brute := spawn(&"brute", Vector3(0.0, 0.0, LANE), true) as Brute
	check(await _until(brute, Brute.State.CHARGE_WINDUP, 2.0), "control: the brute hunches")
	place_player(Vector3(-10.0, 0.0, LANE + 4.0))
	check(await _until(brute, Brute.State.CHARGE, 2.0), "control: it charges")
	var until := clock.now + 2.0
	while clock.now < until and brute.state == Brute.State.CHARGE:
		await physics_frames(1)
	var crashed := clock.now
	check(brute.global_position.x < -10.5, "control: it ran into the west wall: x %.2f" % brute.global_position.x)
	check(brute.is_stunned(), "§7 into the wall, it is stunned")
	while brute.is_stunned() and clock.now - crashed < 3.0:
		await physics_frames(1)
	check_near(clock.now - crashed, 1.75, "§7 for 1.75 s", 3.0 * TICK)
	await finish()
	return true


## No more often than once in 6 s; not from nearer than 7 m.
func test_no_more_often_than_once_in_6_s_and_not_from_nearer_than_7_m() -> bool:
	await _setup(4204)
	place_player(Vector3(0.0, 0.0, LANE))
	var brute := spawn(&"brute", Vector3(10.0, 0.0, LANE), true) as Brute
	check(await _until(brute, Brute.State.CHARGE_WINDUP, 2.0), "control: the first charge")
	var first := clock.now
	place_player(Vector3(0.0, 0.0, LANE + 4.0))
	var second := -1.0
	var until := clock.now + 9.0
	while clock.now < until:
		# The hero keeps 9 m off along the lane, the way clear.
		var at := brute.global_position + Vector3(9.0 if brute.global_position.x < 0.0 else -9.0, 0.0, 0.0)
		place_player(Vector3(at.x, 0.0, LANE))
		await physics_frames(1)
		if brute.state == Brute.State.CHARGE_WINDUP and clock.now - first > 1.5:
			second = clock.now
			break
	check(second > 0.0, "control: a second charge comes")
	check(second - first >= 6.0 - TICK, "§7 no more often than once in 6 s: the next %.2f s after" % (second - first))
	await finish()
	# 6.5 m off: no charge - with the piston off too, so the piston (3-7 m) does
	# not answer for it.
	await _setup(4205, {&"brute/piston_range_max": 0.0})
	place_player(Vector3(0.0, 0.0, LANE))
	var near := spawn(&"brute", Vector3(6.5, 0.0, LANE), true) as Brute
	var charged := false
	for i in 60:
		place_player(Vector3(0.0, 0.0, LANE))
		await physics_frames(1)
		if near.state == Brute.State.CHARGE_WINDUP:
			charged = true
	check(not charged, "§7 6.5 m off, no charge")
	await finish()
	return true


## A module stuns it: the hunch is dropped, no charge follows.
func test_a_module_drops_the_charge() -> bool:
	await _setup(4206)
	place_player(Vector3(0.0, 0.0, LANE))
	var brute := spawn(&"brute", Vector3(10.0, 0.0, LANE), true) as Brute
	check(await _until(brute, Brute.State.CHARGE_WINDUP, 2.0), "control: the brute hunches")
	# Into the chain's reach (7 m) and stun it.
	place_player(brute.global_position + Vector3(-5.0, 0.0, 0.0))
	await physics_frames(1)
	effects.cast(&"chain")
	await physics_frames(1)
	check(brute.is_stunned(), "control: the chain stunned it")
	var charged := false
	for i in 60:
		await physics_frames(1)
		if brute.state == Brute.State.CHARGE:
			charged = true
	check(not charged, "§7 the stun drops the charge")
	await finish()
	return true
