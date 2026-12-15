## Acceptance, rules section 4: the ten modules in a fight, fired from the drum.
## psychosis/bonus_max is 0 here, so every number is the number of the table;
## the bonus itself is checked in test_qa_psychosis.gd.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 2.0)
const EXACT := {
	&"psychosis/bonus_max": 0.0,
	&"drum/mode": 1.0,
	&"drum/misfire_per_strong": 0.0,
}


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, EXACT.merged(knobs, true))
	no_hit_stop()
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)


static func _ahead(distance: float, degrees: float) -> Vector3:
	return HERO + Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(degrees)) * distance


## Puts `id` in the drum (chamber 1 unless it is there already), turns the hammer
## to it and fires it with F. A live enemy must be in the room.
func _fire(id: StringName) -> void:
	var chamber := -1
	for i in Drum.MODULE_CHAMBERS:
		if drum.drum.module_at(i) == id:
			chamber = i
	if chamber < 0:
		chamber = 0
		drum.install(0, id)
	drum.drum.hammer = chamber
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	var shots := fired.size()
	await tap(&"drum_fire")
	var ok: bool = fired.size() == shots + 1 and fired[shots]["outcome"] == Drum.OUT_MODULE and fired[shots]["module"] == id
	check(ok, "control: F fired `%s`" % id)
	check(has_caption(TITLES[id], &"module"), "§3.5/§10.5 the caption names %s" % TITLES[id])


func test_wave_hurts_everyone_within_4_5_m_and_throws_them_at_14_mps() -> bool:
	# The damage knob is set to the rules' number here; its default is test_qa_numbers' business.
	var damage: float = RULES[&"mod/wave_damage"]
	await _setup(1601, {&"creep/hp": 200.0, &"mod/wave_damage": damage})
	var east := spawn(&"creep", _ahead(4.3, 0.0))
	# South-east, with 3.3 m of floor behind it: the wave is measured alone, not a
	# slam into the wall (rules 2.15) that a creep due south would get from it.
	var south := spawn(&"creep", _ahead(4.3, -30.0))
	var west := spawn(&"creep", _ahead(4.7, 180.0))
	var brute := spawn(&"brute", _ahead(3.0, 90.0))
	await physics_frames(2)
	var east_from := east.global_position
	var brute_from := brute.global_position
	await _fire(&"wave")
	await game_seconds(0.6)
	for victim: Enemy in [east, south, brute]:
		check_near(damage_on(victim), damage, "§4 wave: %s within 4.5 m takes %d" % [victim.role, damage], 0.001)
		var hits := hits_on(victim)
		check(hits.size() == 1 and hits[0]["kind"] == HitInfo.KIND_DRUM, "§4 wave: one drum hit")
		check(hits.size() == 1 and is_equal_approx(hits[0]["knockback"], 14.0), "§4 wave: pushes at 14 m/s")
	check(hits_on(west).is_empty(), "§4 wave: a creep 4.7 m away is untouched")
	# 14^2 / 60 = 3.27 m for a creep; the brute 3.5 m/s, 0.2 m.
	check_near(flat_distance(east.global_position, east_from), 3.27, "§4 wave: a creep is thrown about 3.3 m away", 0.25)
	check(flat(east.global_position - east_from).normalized().dot(Vector3.RIGHT) > 0.95, "§4 wave: away from the hero")
	check_near(flat_distance(brute.global_position, brute_from), 0.2, "§4/§7 wave: the brute is pushed four times weaker", 0.08)
	await finish()
	return true


func test_ram_flies_7_m_in_0_27_s_invulnerable_and_hits_the_1_6_m_lane_for_30() -> bool:
	await _setup(1602, {&"creep/hp": 200.0})
	var in_lane := spawn(&"creep", HERO + Vector3(2.5, 0.0, 0.5))
	var other_side := spawn(&"creep", HERO + Vector3(5.5, 0.0, -0.7))
	var aside := spawn(&"creep", HERO + Vector3(4.0, 0.0, 1.0))
	var beyond := spawn(&"creep", HERO + Vector3(8.6, 0.0, 0.0))
	await physics_frames(2)
	var from := player.global_position
	var hp := player.health.hp
	await _fire(&"ram")
	var start := clock.now - TICK
	var invulnerable := true
	var flying_ticks := 0
	while player.is_launching() and flying_ticks < 60:
		invulnerable = invulnerable and not player.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_CONTACT))
		await physics_frames(1)
		flying_ticks += 1
	var lasted := clock.now - start
	check_near(lasted, 0.27, "§4 ram: the flight lasts 0.27 s", 2.0 * TICK)
	var moved := flat(player.global_position - from)
	check_near(moved.length(), 7.0, "§4 ram: 7 m", 0.2)
	check(moved.normalized().dot(Vector3.RIGHT) > 0.99, "§4 ram: along the aim")
	check(invulnerable, "§4 ram: the hero is invulnerable in flight")
	check_near(player.health.hp, hp, "§4 ram: nothing hurts him on the way")
	await game_seconds(0.1)
	# §8яш.1 (task 64.10): a creep the ram pushes into a neighbour hits both with a body's
	# blow of its own (tags bump / bumped) - the ram's own blows apart.
	var own := func(enemy: Enemy) -> Array[Dictionary]:
		return hits_on(enemy).filter(func(h: Dictionary) -> bool: return h["tag"] != &"bump" and h["tag"] != &"bumped")
	for victim: Enemy in [in_lane, other_side]:
		var hits: Array = own.call(victim)
		check(hits.size() == 1 and is_equal_approx(hits[0]["amount"], 30.0), "§4 ram: a creep within 0.8 m of the path takes 30: %s" % [hits.map(func(h: Dictionary) -> float: return h["amount"])])
		check(hits.size() == 1 and is_equal_approx(hits[0]["knockback"], 10.0), "§4 ram: once, pushed at 10 m/s")
	check((own.call(aside) as Array).is_empty(), "§4 ram: a creep 1 m from the path is untouched by the ram (lane 1.6 m)")
	check(hits_on(beyond).is_empty(), "§4 ram: a creep past the 7 m is untouched")
	await finish()
	return true


func test_uppercut_hits_a_120_deg_arc_of_3_m_for_15_and_leaves_them_helpless_1_s() -> bool:
	await _setup(1603)
	var front := spawn(&"creep", _ahead(2.8, 0.0))
	var edge := spawn(&"creep", _ahead(2.8, 55.0))
	var outside := spawn(&"creep", _ahead(2.8, -65.0))
	var far := spawn(&"creep", _ahead(3.4, -25.0))
	var brute := spawn(&"brute", _ahead(1.8, -30.0))
	await physics_frames(2)
	await _fire(&"uppercut")
	var cast_at := clock.now - TICK
	for victim: Enemy in [front, edge, brute]:
		check_near(damage_on(victim), 15.0, "§4 uppercut: a %s in the arc takes 15" % victim.role, 0.001)
		check(victim.is_stunned(), "§4 uppercut: and is helpless (the brute too)")
	for victim: Enemy in [outside, far]:
		check(hits_on(victim).is_empty(), "§4 uppercut: outside the 120 deg / 3 m arc nobody is touched")
	while front.is_stunned() and clock.now - cast_at < 2.0:
		await physics_frames(1)
	check_near(clock.now - cast_at, 1.0, "§4 uppercut: helpless for 1 s", 3.0 * TICK)
	check(not brute.is_stunned(), "§4 uppercut: the brute gets up after 1 s too")
	await finish()
	# Helpless means the attack that began is dropped (rules 4, under the table).
	await _setup(1604)
	var slammer := spawn(&"brute", _ahead(2.5, 0.0), true)
	var waited := 0
	while slammer.state != Brute.State.TELEGRAPH and waited < 60:
		await physics_frames(1)
		waited += 1
	check_eq(slammer.state, Brute.State.TELEGRAPH, "control: the brute starts its slam")
	var hp := player.health.hp
	await _fire(&"uppercut")
	await game_seconds(1.0)
	check_near(player.health.hp, hp, "§4 uppercut: the brute's slam in progress never lands")
	await finish()
	return true


func test_chain_hits_up_to_4_enemies_first_within_7_m_then_jumps_of_5_m() -> bool:
	# The damage knob is set to the rules' number here; its default is test_qa_numbers' business.
	var damage: float = RULES[&"mod/chain_damage"]
	await start_main(1605, EXACT.merged({&"creep/hp": 200.0, &"mod/chain_damage": damage}))
	no_hit_stop()
	await stage()
	place_player(Vector3(-10.0, 0.0, 2.0))
	aim(Vector3.RIGHT)
	var links: Array[Enemy] = [
		spawn(&"creep", Vector3(-3.5, 0.0, 2.0)),
		spawn(&"creep", Vector3(1.0, 0.0, 2.0)),
		spawn(&"creep", Vector3(5.5, 0.0, 2.0)),
		spawn(&"creep", Vector3(10.0, 0.0, 2.0)),
	]
	var fifth := spawn(&"creep", Vector3(10.0, 0.0, 6.0))
	await physics_frames(2)
	await _fire(&"chain")
	var cast_at := clock.now - TICK
	for i in links.size():
		check_near(damage_on(links[i]), damage, "§4 chain: link %d takes %d" % [i + 1, damage], 0.001)
		check(links[i].is_stunned(), "§4 chain: link %d is stunned" % (i + 1))
	check(hits_on(fifth).is_empty(), "§4 chain: no more than 4 targets")
	var order: Array[int] = []
	for entry in enemy_hits:
		var index := links.find(entry["enemy"])
		if index >= 0:
			order.append(index)
	check_eq(order, [0, 1, 2, 3] as Array[int], "§4 chain: the nearest first, then the nearest to it, and so on")
	while links[0].is_stunned() and clock.now - cast_at < 1.0:
		await physics_frames(1)
	check_near(clock.now - cast_at, 0.3, "§4 chain: stunned 0.3 s", 3.0 * TICK)
	await finish()
	# Reach: the first target 7.5 m away is out; a jump of 5.5 m is out.
	await start_main(1606, EXACT.merged({&"creep/hp": 200.0, &"mod/chain_damage": damage}))
	no_hit_stop()
	await stage()
	place_player(Vector3(-10.0, 0.0, 2.0))
	var too_far := spawn(&"creep", Vector3(-2.5, 0.0, 2.0))
	await physics_frames(2)
	await _fire(&"chain")
	check(hits_on(too_far).is_empty(), "§4 chain: the first target must be within 7 m")
	too_far.global_position = Vector3(-3.5, 0.0, 2.0)
	var jump_too_far := spawn(&"creep", Vector3(2.0, 0.0, 2.0))
	await physics_frames(2)
	await _fire(&"chain")
	check_near(damage_on(too_far), damage, "§4 chain: a target 6.5 m away is hit", 0.001)
	check(hits_on(jump_too_far).is_empty(), "§4 chain: a jump of 5.5 m does not happen")
	await finish()
	return true


func test_arson_burns_a_5_by_3_m_strip_3_s_for_3_every_0_25_s_but_not_the_hero() -> bool:
	await _setup(1607)
	var inside := spawn(&"brute", _ahead(2.5, 0.0))
	var aside := spawn(&"creep", HERO + Vector3(2.5, 0.0, 1.8))
	var past := spawn(&"creep", HERO + Vector3(5.6, 0.0, 0.0))
	await physics_frames(2)
	var hp := player.health.hp
	await _fire(&"arson")
	# The strip stays where it was laid: the hero walks off it.
	await game_seconds(0.5)
	place_player(HERO + Vector3(0.0, 0.0, -4.0))
	await game_seconds(3.0)
	var hits := hits_on(inside)
	check_eq(hits.size(), 12, "§4 arson: 3 s of burning, a tick every 0.25 s: 12 ticks")
	check_near(damage_on(inside), 36.0, "§4 arson: 3 damage a tick, 36 in all", 0.001)
	for i in range(1, hits.size()):
		check_near(hits[i]["t"] - hits[i - 1]["t"], 0.25, "§4 arson: ticks 0.25 s apart", 1.5 * TICK)
	check(hits_on(aside).is_empty(), "§4 arson: 1.8 m to the side of the strip (3 m wide) does not burn")
	check(hits_on(past).is_empty(), "§4 arson: 5.6 m ahead (5 m long) does not burn")
	check_near(player.health.hp, hp, "§4 arson: the hero standing in his fire is not burned")
	await finish()
	return true


func test_stimulator_heals_30() -> bool:
	await _setup(1608)
	spawn(&"creep", Vector3(10.0, 0.0, 5.0))
	# His maximum the rules' player/max_hp (120 since task 32 T1): 50 down, then +30.
	var top := player.health.max_hp
	player.health.apply_hit(HitInfo.make(50.0, HitInfo.KIND_AREA))
	await game_seconds(0.7)
	await _fire(&"stim")
	check_near(player.health.hp, top - 50.0 + 30.0, "§4 stimulator: %d - 50 + 30" % int(top))
	player.health.heal(5.0)
	await _fire(&"stim")
	check_near(player.health.hp, top, "§4 stimulator: never above the maximum")
	await finish()
	return true


func test_casing_absorbs_the_next_2_hits_whole_and_a_repeat_tops_it_up_to_2() -> bool:
	await _setup(1609)
	spawn(&"creep", Vector3(10.0, 0.0, 5.0))
	await _fire(&"casing")
	check_eq(player.get_casing(), 2, "§4 casing: 2 charges")
	var hp := player.health.hp
	player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_AREA))
	await game_seconds(0.7)
	check_near(player.health.hp, hp, "§4 casing: the first hit is absorbed whole")
	check_eq(player.get_casing(), 1, "§4 casing: one charge left")
	await _fire(&"casing")
	check_eq(player.get_casing(), 2, "§4 casing: a repeat tops it up to 2, not 3")
	for i in 2:
		player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_AREA))
		await game_seconds(0.7)
	check_near(player.health.hp, hp, "§4 casing: two more hits absorbed")
	check_eq(player.get_casing(), 0, "§4 casing: spent")
	player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_AREA))
	check_near(player.health.hp, hp - 25.0, "§4 casing: the next hit lands")
	# No time limit.
	await _fire(&"casing")
	await game_seconds(12.0)
	check_eq(player.get_casing(), 2, "§4 casing: the charges have no time limit")
	await finish()
	return true


## Rules 4 (D-039, b7c0868): a blow the casing absorbs gives 0.6 s of
## invulnerability (player/casing_invuln): two blows of one instant take one
## charge; a blow 0.5 s later neither lands nor takes a charge; after 0.6 s the
## next blow takes the next charge.
func test_an_absorbed_blow_gives_0_6_s_two_blows_of_one_instant_take_one_charge() -> bool:
	await _setup(1610)
	spawn(&"creep", Vector3(10.0, 0.0, 5.0))
	await _fire(&"casing")
	check_eq(player.get_casing(), 2, "control: 2 charges")
	var hp := player.health.hp
	player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_AREA))
	player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_AREA))
	check_eq(player.get_casing(), 1, "§4 two blows of one instant take one charge")
	check_near(player.health.hp, hp, "§4 and neither lands")
	await game_seconds(0.5)
	player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_AREA))
	check_eq(player.get_casing(), 1, "§4 a blow 0.5 s after the absorbed one takes no charge")
	check_near(player.health.hp, hp, "§4 and does not land")
	await game_seconds(0.1 + 2.0 * TICK)
	player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_AREA))
	check_eq(player.get_casing(), 0, "§4 after 0.6 s the next blow takes the next charge")
	check_near(player.health.hp, hp, "§4 absorbed whole")
	await game_seconds(0.7)
	player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_AREA))
	player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_AREA))
	check_near(hp - player.health.hp, 50.0, "§1.3/§4 with the casing spent, two blows of one instant both land")
	await finish()
	return true


func test_casing_two_hits_at_once_spend_one_charge() -> bool:
	# R-7 (decided): rules 4, a hit the casing absorbs gives the usual 0.6 s of
	# invulnerability after a hit (rules 1.3): two blows landing together take one charge.
	await _setup(1616)
	spawn(&"creep", Vector3(10.0, 0.0, 5.0))
	await _fire(&"casing")
	player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_CONTACT))
	player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_CONTACT))
	check_eq(player.get_casing(), 1, "§4 two blows in one tick spend one charge")
	check_near(player.health.hp, player.health.max_hp, "§4 and neither hurts")
	await finish()
	return true


func test_modules_reach_through_walls() -> bool:
	# Rules 4, under the table (question R-8 of the first pass, decided): modules
	# hit through walls and obstacles, only the fists do not. Every module that
	# hits an area hits a creep behind the corner of a block (room 1·1: the block
	# at x 5..7, z -2.5..-0.5; the hero west of it, the creep north of it).
	for id: StringName in [&"wave", &"heartburst", &"chain", &"uppercut", &"arson"]:
		await start_main(1617, EXACT.merged({&"creep/hp": 500.0}))
		no_hit_stop()
		await stage()
		place_player(Vector3(4.55, 0.0, -2.0))
		var hidden := spawn(&"creep", Vector3(5.6, 0.0, -3.0))
		await physics_frames(2)
		aim_at(hidden.global_position)
		await physics_frames(1)
		await _fire(id)
		await game_seconds(0.6)
		check(not hits_on(hidden).is_empty(), "§4 %s reaches a creep behind the corner of a block" % TITLES[id])
		await finish()
	return true


## The pushes of the modules are real speeds: a creep standing free slides
## v² / (2 x 30) (Numbers: enemy/knockback_friction) - the ram's 10 m/s 1.67 m,
## the heartburst's 16 m/s 4.27 m.
func test_the_pushes_of_the_ram_and_the_heartburst_carry_as_far_as_their_speeds() -> bool:
	await _setup(1618, {&"creep/hp": 500.0})
	var rammed := spawn(&"creep", HERO + Vector3(3.0, 0.0, 0.0))
	await physics_frames(2)
	var from := rammed.global_position
	await _fire(&"ram")
	await game_seconds(1.0)
	check_eq(hits_on(rammed).size(), 1, "control: the ram hit the creep")
	check_near(flat_distance(rammed.global_position, from), 10.0 * 10.0 / 60.0, "§4 the ram's 10 m/s carry a creep 1.67 m", 0.25)
	await finish()
	await _setup(1619, {&"creep/hp": 500.0})
	var blasted := spawn(&"creep", HERO + Vector3(-3.0, 0.0, 0.0))
	await physics_frames(2)
	from = blasted.global_position
	drum.install(0, &"heartburst")
	await _fire(&"heartburst")
	await game_seconds(1.0)
	check_eq(hits_on(blasted).size(), 1, "control: the heartburst hit the creep")
	check_near(flat_distance(blasted.global_position, from), 16.0 * 16.0 / 60.0, "§4 the heartburst's 16 m/s carry a creep 4.27 m", 0.3)
	check(flat(blasted.global_position - from).normalized().dot(Vector3.LEFT) > 0.95, "§4 away from the hero")
	await finish()
	return true


func test_heartburst_hits_7_m_for_60_throws_at_16_mps_and_adds_10_psychosis() -> bool:
	await _setup(1610)
	var near := spawn(&"brute", _ahead(6.8, 0.0))
	var far := spawn(&"brute", _ahead(7.4, 180.0))
	await physics_frames(2)
	drum.install(0, &"heartburst")
	var accumulated := drum.psychosis_accumulated()
	await _fire(&"heartburst")
	check_near(damage_on(near), 60.0, "§4 heartburst: 60 within 7 m", 0.001)
	check(hits_on(near).size() == 1 and is_equal_approx(hits_on(near)[0]["knockback"], 16.0), "§4 heartburst: pushes at 16 m/s")
	check(hits_on(far).is_empty(), "§4 heartburst: 7.4 m away is untouched")
	check_near(drum.psychosis_accumulated() - accumulated, 10.0, "§4/§5.3 heartburst: +10 accumulated psychosis")
	await finish()
	return true


func test_rage_doubles_the_fists_for_5_s_and_adds_6_psychosis() -> bool:
	await _setup(1611, {&"brute/hp": 1000.0})
	var bag := spawn(&"brute", _ahead(1.5, 0.0))
	await physics_frames(2)
	drum.install(0, &"rage")
	var accumulated := drum.psychosis_accumulated()
	await _fire(&"rage")
	var cast_at := clock.now - TICK
	check_near(drum.psychosis_accumulated() - accumulated, 6.0, "§4/§5.3 rage: +6 accumulated psychosis")
	await tap(&"punch")
	await physics_frames(6)
	check_near(damage_on(bag), 20.0, "§4 rage: a punch deals 2 x 10", 0.001)
	await game_seconds(4.75 - (clock.now - cast_at))
	var from := enemy_hits.size()
	await tap(&"punch")
	await physics_frames(4)
	check(clock.now - cast_at < 5.0, "control: the punch landed inside the 5 s")
	check_near(damage_on(bag, from), 20.0, "§4 rage: still doubled at 4.9 s", 0.001)
	await game_seconds(5.3 - (clock.now - cast_at))
	from = enemy_hits.size()
	await tap(&"punch")
	await physics_frames(6)
	check_near(damage_on(bag, from), 10.0, "§4 rage: after 5 s the punches are back to 10", 0.001)
	await finish()
	# Only the fists: a throw during the rage is the usual 25.
	await _setup(1612, {&"creep/hp": 200.0})
	var thrown := spawn(&"creep", _ahead(1.5, 0.0))
	await physics_frames(2)
	drum.install(0, &"rage")
	await _fire(&"rage")
	await tap(&"grab")
	await physics_frames(1)
	await tap(&"grab")
	while thrown.is_thrown():
		await physics_frames(1)
	check_near(damage_on(thrown), 25.0, "§4 rage: a throw is not doubled", 0.001)
	await finish()
	return true


func test_rewind_returns_to_where_the_hero_was_3_s_ago_with_that_health() -> bool:
	await _setup(1613)
	spawn(&"creep", Vector3(10.0, 0.0, 5.0))
	drum.install(0, &"rewind")
	await game_seconds(3.5)
	var then_at := player.global_position
	var then_hp := player.health.hp
	var t0 := clock.now
	await game_seconds(0.5)
	place_player(HERO + Vector3(0.0, 0.0, 4.0))
	await game_seconds(0.5)
	player.health.apply_hit(HitInfo.make(30.0, HitInfo.KIND_AREA))
	await game_seconds(3.0 - (clock.now - t0) - 2.0 * TICK)
	await _fire(&"rewind")
	check(flat_distance(player.global_position, then_at) < 0.2, "§4 rewind: the hero is back where he was 3 s ago")
	check_near(player.health.hp, then_hp, "§4 rewind: with the health of that moment (100)")
	await finish()
	return true


func test_rewind_after_healing_keeps_the_higher_health() -> bool:
	# Rules 4, the rewind (Q-1 of the first pass, decided): the health of that
	# moment, but never below the health now.
	await _setup(1614)
	spawn(&"creep", Vector3(10.0, 0.0, 5.0))
	drum.install(0, &"rewind")
	# 50 health then (his maximum less what it takes), 80 now after a heal of 30.
	player.health.apply_hit(HitInfo.make(player.health.max_hp - 50.0, HitInfo.KIND_AREA))
	await game_seconds(3.5)
	var t0 := clock.now
	var then_hp := player.health.hp
	await game_seconds(0.5)
	player.health.heal(30.0)
	await game_seconds(3.0 - (clock.now - t0) - 2.0 * TICK)
	await _fire(&"rewind")
	check_near(then_hp, 50.0, "control: 50 health 3 s before the rewind")
	check_near(player.health.hp, 80.0, "§4 rewind: the health is not lowered below the 80 of now")
	await finish()
	return true


func test_rewind_never_leads_out_of_the_room_entered() -> bool:
	await start_main(1615, EXACT.merged({&"wave/spawn_telegraph": 0.0}))
	no_hit_stop()
	await clear_room()
	check_eq(director.state, RunDirector.State.CLEARED, "control: 1·1 is cleared")
	var walked := await walk_through(Door.KIND_NEXT)
	check(walked, "control: through the door")
	check_eq(director.run.room, 2, "control: in 1·2")
	var entrance := arena.get_player_spawn()
	await physics_frames(2)
	place_player(entrance + Vector3(3.0, 0.0, -3.0))
	await game_seconds(1.0)
	drum.install(0, &"rewind")
	await _fire(&"rewind")
	check(flat_distance(player.global_position, entrance) < 0.3, "§4 rewind: history starts over in a new room; younger than 3 s it goes to the earliest point (the entrance)")
	await finish()
	return true
