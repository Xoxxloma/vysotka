## Acceptance, rules 7 (D-040; code 1d65112): the shooter's fire bottle. The
## shooter takes turns - the fire bottle and the burst (`shooter/attack_mode` 1;
## 0 rivets only, 2 the bottle only). The bottle: a windup of 0.6 s, thrown in an
## arc at where the hero stands or will be in 0.5 s; a circle of 1.5 m on the
## floor, 1.0 s of flight; on landing 10 to everybody in the circle and a puddle
## of fire for 5 s - 4 every 0.5 s to everybody in it, its own too.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 0.75)
const EXACT := {&"psychosis/bonus_max": 0.0, &"creep/hp": 500.0, &"creep/damage": 0.0, &"env/count_max": 0.0, &"player/max_hp": 1000.0}


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, EXACT.merged(knobs, true))
	no_hit_stop()
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)


func _bottles() -> Array[Node]:
	return main.get_tree().get_nodes_in_group(FireBottle.GROUP)


func _puddles() -> Array[Node]:
	return main.get_tree().get_nodes_in_group(FirePuddle.GROUP)


## The next bottle thrown within `limit` s, or null.
func _next_bottle(limit: float) -> FireBottle:
	var known := _bottles()
	var until := clock.now + limit
	while clock.now < until:
		await physics_frames(1)
		for bottle in _bottles():
			if not known.has(bottle):
				return bottle as FireBottle
	return null


func test_mode_1_takes_turns_rivets_first() -> bool:
	await _setup(4301, {&"shooter/rivet_damage": 0.0})
	var shooter := spawn(&"shooter", HERO + Vector3(9.0, 0.0, 0.0), true) as Shooter
	var order: Array[String] = []
	var known_bottles := 0
	var was_burst := false
	var until := clock.now + 14.0
	while clock.now < until and order.size() < 3:
		place_player(HERO)
		await physics_frames(1)
		var bursting := shooter.state == Shooter.State.BURST
		if bursting and not was_burst:
			order.append("rivets")
		was_burst = bursting
		if _bottles().size() > known_bottles:
			order.append("bottle")
		known_bottles = _bottles().size()
	check_eq(order, ["rivets", "bottle", "rivets"] as Array[String], "§7 (mode 1) the shooter takes turns, rivets first")
	await finish()
	await _setup(4302, {&"shooter/attack_mode": 0.0, &"shooter/rivet_damage": 0.0})
	spawn(&"shooter", HERO + Vector3(9.0, 0.0, 0.0), true)
	var thrown := await _next_bottle(10.0)
	check(thrown == null, "§7 mode 0: rivets only, no bottle")
	await finish()
	return true


## The bottle: a windup of 0.6 s; at a hero standing still it lands where he
## stands, 1.0 s later, 10 to him; the circle 1.5 m.
func test_a_0_6_s_windup_1_s_of_flight_10_in_a_circle_of_1_5_m() -> bool:
	await _setup(4303, {&"shooter/attack_mode": 2.0})
	var shooter := spawn(&"shooter", HERO + Vector3(9.0, 0.0, 0.0), true) as Shooter
	var until := clock.now + 6.0
	while clock.now < until and not shooter.is_winding_up():
		place_player(HERO)
		await physics_frames(1)
	check(shooter.is_winding_up(), "control: the shooter winds up a bottle")
	var wound := clock.now
	var bottle := await _next_bottle(2.0)
	check(bottle != null, "control: it throws")
	if bottle == null:
		await finish()
		return true
	var thrown := clock.now
	check_near(thrown - wound, 0.6, "§7 after a windup of 0.6 s", 2.0 * TICK)
	check(flat_distance(bottle.landing, player.global_position) < 0.1, "§7 at a hero standing still: where he stands")
	check_near(bottle.radius, 1.5, "§7 a circle of 1.5 m on the floor", 0.001)
	var hp := player.health.hp
	var known := _puddles()
	while clock.now - thrown < 1.5:
		await physics_frames(1)
		if _puddles().size() > known.size():
			break
	check_near(clock.now - thrown, 1.0, "§7 it flies 1.0 s", 2.0 * TICK)
	await physics_frames(1)
	check_near(hp - player.health.hp, 10.0, "§7 on landing 10 to the hero in the circle", 0.001)
	await finish()
	# The circle's edge: a creep 1.2 m off the landing is hit, 2.0 m off is not.
	await _setup(4304, {&"shooter/attack_mode": 2.0})
	spawn(&"shooter", HERO + Vector3(9.0, 0.0, 0.0), true)
	bottle = await _next_bottle(6.0)
	if bottle != null:
		var near := spawn(&"creep", bottle.landing + Vector3(0.0, 0.0, 1.2))
		var far := spawn(&"creep", bottle.landing + Vector3(0.0, 0.0, -2.0))
		place_player(bottle.landing + Vector3(4.0, 0.0, 0.0))
		await game_seconds(1.1)
		check(hits_on(near).filter(func(h: Dictionary) -> bool: return h["tag"] == &"bottle").size() == 1, "§7 a creep 1.2 m off the landing is hit (its own too)")
		check(hits_on(far).filter(func(h: Dictionary) -> bool: return h["tag"] == &"bottle").is_empty(), "§7 a creep 2.0 m off is not")
	await finish()
	return true


## At a running hero: where he will be in 0.5 s.
func test_at_a_running_hero_where_he_will_be_in_0_5_s() -> bool:
	await _setup(4305, {&"shooter/attack_mode": 2.0, &"shooter/bottle_damage": 0.0, &"shooter/puddle_damage": 0.0})
	place_player(Vector3(-9.0, 0.0, LANE_Z))
	var shooter := spawn(&"shooter", Vector3(-4.0, 0.0, LANE_Z - 6.5), true) as Shooter
	var until := clock.now + 6.0
	while clock.now < until and not shooter.is_winding_up():
		place_player(Vector3(-9.0, 0.0, LANE_Z))
		await physics_frames(1)
	hold(&"move_right")
	var bottle := await _next_bottle(2.0)
	var at_throw := player.global_position
	var velocity := player.velocity
	release(&"move_right")
	check(bottle != null and velocity.length() > 4.0, "control: a bottle thrown at the hero running at %.1f m/s" % velocity.length())
	if bottle != null:
		var ahead := flat(at_throw + velocity * 0.5)
		check(flat_distance(bottle.landing, ahead) < 0.6, "§7 at where he will be in 0.5 s: %s, %s expected" % [bottle.landing, ahead])
	await finish()
	return true

const LANE_Z := 0.75


## The puddle: 5 s, 4 every 0.5 s to everybody in it - the hero, a creep, the
## shooter itself.
func test_the_puddle_burns_4_every_0_5_s_for_5_s_its_own_too() -> bool:
	await _setup(4306, {&"shooter/attack_mode": 2.0, &"shooter/bottle_damage": 0.0, &"shooter/hp": 5000.0})
	var shooter := spawn(&"shooter", HERO + Vector3(9.0, 0.0, 0.0), true) as Shooter
	var bottle := await _next_bottle(6.0)
	check(bottle != null, "control: a bottle")
	if bottle == null:
		await finish()
		return true
	var spot := bottle.landing
	var creep := spawn(&"creep", spot + Vector3(0.6, 0.0, 0.0))
	var known := _puddles()
	# Its own limit: a state that never ends fails the test instead of hanging the gate.
	var _cap_151 := clock.now + 10.0
	while (_puddles().size() == known.size()) and clock.now < _cap_151:
		place_player(spot)
		await physics_frames(1)
	var landed := clock.now
	shooter.global_position = spot + Vector3(-0.6, 0.0, 0.0)
	shooter.stun(6.0)
	var hp := player.health.hp
	var times: Array[float] = []
	var last := hp
	while clock.now - landed < 5.6:
		place_player(spot)
		await physics_frames(1)
		if player.health.hp < last - 0.001:
			times.append(snappedf(clock.now - landed, 0.01))
		last = player.health.hp
	check_eq(times.size(), 10, "§7 the puddle burns 10 times in its 5 s: %s" % [times])
	if not times.is_empty():
		check_near(times[0], 0.5, "§7 the first after 0.5 s", 2.0 * TICK)
		check_near(times[times.size() - 1], 5.0, "§7 the last at 5 s", 2.0 * TICK)
	check_near(hp - player.health.hp, 40.0, "§7 4 a time to the hero", 0.001)
	var fire := func(enemy: Enemy) -> int: return hits_on(enemy).filter(func(h: Dictionary) -> bool: return h["tag"] == &"fire").size()
	check_eq(fire.call(creep), 10, "§7 its own burn in it too: the creep")
	check_eq(fire.call(shooter), 10, "§7 and the shooter itself")
	check(_puddles().is_empty(), "§7 after 5 s the fire is out")
	await finish()
	return true
