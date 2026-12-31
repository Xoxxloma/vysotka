## Acceptance, rules section 4: the modules in a fight, fired from the game's drum (the loop, §8в;
## its F, §8ящ.2). §8в.12: no bonus of psychosis, so every number is the number of the table. The
## wave's, the chain's, the arson's and the heartburst's numbers are §3а's in the loop (§8д.21):
## test_qa_modules_3a's and «Синтез»'s (§8яб.2) own suites.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 2.0)
const EXACT := {
}


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, EXACT.merged(knobs, true))
	no_hit_stop()
	await stage()
	# The grey room (open_room): the scene measured on its floor, its block and its shaft.
	await open_room()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)


static func _ahead(distance: float, degrees: float) -> Vector3:
	return HERO + Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(degrees)) * distance


## Puts `id` in the drum as a reward lays it, unless it is there already (§8яяг.2: the run's drum holds the wave alone, in
## none of the places; §8б.9: a module goes into an empty place while there is one); its place.
func _lay(id: StringName) -> int:
	for place in drum.drum.places():
		if drum.drum.module_at(place) == id:
			return place
	var chamber := 0
	for slot in drum.drum.slots():
		if slot.is_empty():
			chamber = slot.place
			break
	drum.install(chamber, id)
	return chamber


## Puts `id` in the drum (_lay), turns the hammer to it and fires it with F. A live enemy must be in the room.
func _fire(id: StringName) -> void:
	var chamber := _lay(id)
	drum.drum.hammer = chamber
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	var shots := fired.size()
	await tap(&"drum_fire")
	var ok: bool = fired.size() == shots + 1 and fired[shots].outcome == Drum.OUT_MODULE and fired[shots].module == id
	check(ok, "control: F fired `%s`" % id)
	check(has_caption(TITLES[id], &"module"), "§3.5/§10.5 the caption names %s" % TITLES[id])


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
	# §8яш.1: a creep the ram pushes into a neighbour hits both with a body's blow of its own (tags
	# bump / bumped) - the ram's own blows apart.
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


func test_stimulator_heals_30() -> bool:
	await _setup(1608)
	spawn(&"creep", Vector3(10.0, 0.0, 5.0))
	# His maximum the rules' player/max_hp: 50 down, then +30.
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


## Rules 4: a blow the casing absorbs gives 0.6 s of invulnerability (player/casing_invuln): two blows of
## one instant take one charge; a blow 0.5 s later neither lands nor takes a charge; after 0.6 s the next
## blow takes the next charge.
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
	# Rules 4: a hit the casing absorbs gives the usual 0.6 s of invulnerability after a hit (rules 1.3):
	# two blows landing together take one charge.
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
	# Rules 4, under the table: modules hit through walls and obstacles, only the fists do not. Every module
	# that hits an area hits a creep behind the corner of a block (the grey room: the block at x 5..7,
	# z -2.5..-0.5; the hero west of it, the creep north of it).
	for id: StringName in [&"wave", &"chain", &"uppercut", &"arson"]:
		await start_main(1617, EXACT.merged({&"creep/hp": 500.0}))
		no_hit_stop()
		await stage()
		# The grey room (open_room): the scene measured on its floor, its block and its shaft.
		await open_room()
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
func test_the_push_of_the_ram_carries_as_far_as_its_speed() -> bool:
	await _setup(1618, {&"creep/hp": 500.0})
	var rammed := spawn(&"creep", HERO + Vector3(3.0, 0.0, 0.0))
	await physics_frames(2)
	var from := rammed.global_position
	await _fire(&"ram")
	await game_seconds(1.0)
	check_eq(hits_on(rammed).size(), 1, "control: the ram hit the creep")
	check_near(flat_distance(rammed.global_position, from), 10.0 * 10.0 / 60.0, "§4 the ram's 10 m/s carry a creep 1.67 m", 0.25)
	await finish()
	return true


func test_rage_doubles_the_fists_for_5_s_and_adds_6_psychosis() -> bool:
	await _setup(1611, {&"creep/hp": 1000.0})
	# A creep for the bag: the loop's brute wears its armour (§8в.13).
	var bag := spawn(&"creep", _ahead(1.5, 0.0))
	await physics_frames(2)
	_lay(&"rage")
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
	return true


func test_rewind_returns_to_where_the_hero_was_3_s_ago_with_that_health() -> bool:
	await _setup(1613)
	spawn(&"creep", Vector3(10.0, 0.0, 5.0))
	_lay(&"rewind")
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
	# Rules 4, the rewind: the health of that moment, but never below the health now.
	await _setup(1614)
	spawn(&"creep", Vector3(10.0, 0.0, 5.0))
	_lay(&"rewind")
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
	_lay(&"rewind")
	await _fire(&"rewind")
	check(flat_distance(player.global_position, entrance) < 0.3, "§4 rewind: history starts over in a new room; younger than 3 s it goes to the earliest point (the entrance)")
	await finish()
	return true
