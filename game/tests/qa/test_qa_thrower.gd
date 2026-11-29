## Acceptance, rules 7 (D-038, rules 1f398e7): the thrower. Health 40, 4.5 m/s.
## Keeps 6-10 m from the hero: walks in from beyond 10 m to 8, backs off from
## nearer than 5 m to 6. Every 3 s, the first 3 s after its spawn mark ends, a
## bottle along an arc at where the hero stands at the throw: a circle of 1.5 m
## grows on the floor for 1.0 s; on landing 10 to everybody in it and a puddle of
## fire for 2 s: 4 every 0.5 s to everybody in it. The puddle gives no
## invulnerability, spends no casing, is not stopped by invulnerability, and is
## divided by the psychosis bonus. The bottle lands even if its thrower died, is
## stunned or held. Thrown, the thrower drops its crate: a puddle where it fell.
## Bottle and puddle hit enemies only with `enemy/friendly_fire` = 1.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-6.0, 0.0, 2.0)
## psychosis/bonus_max 0: the hero takes the numbers of the rules exactly.
const EXACT := {&"psychosis/bonus_max": 0.0}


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


## Waits for `bottle` to land; returns the puddle it left, or null.
func _landing_of(_bottle: Variant, limit: float = 2.0) -> FirePuddle:
	var known := _puddles()
	var until := clock.now + limit
	while clock.now < until:
		await physics_frames(1)
		for puddle in _puddles():
			if not known.has(puddle):
				return puddle as FirePuddle
	return null


## The hero's health every tick for `seconds`: [[t, drop], ...] for each loss.
func _losses(seconds: float) -> Array[Array]:
	var out: Array[Array] = []
	var last := player.health.hp
	var until := clock.now + seconds
	while clock.now < until:
		await physics_frames(1)
		var hp := player.health.hp
		if hp < last - 0.0001:
			out.append([clock.now, last - hp])
		last = hp
	return out


func test_health_40_speed_4_5_it_walks_in_from_beyond_10_m_to_8() -> bool:
	# No bottles here: the walk alone.
	await _setup(3201, {&"thrower/interval": 1000.0})
	var thrower := spawn(&"thrower", HERO + Vector3(16.0, 0.0, 0.0), true) as Thrower
	await physics_frames(2)
	check_near(hp_of(thrower), 40.0, "§7 the thrower has 40 health")
	await game_seconds(0.3)
	var from := thrower.global_position
	await game_seconds(0.5)
	check_near(flat_distance(thrower.global_position, from) / 0.5, 4.5, "§7 it walks 4.5 m/s", 0.25)
	var until := clock.now + 4.0
	while thrower.move_state != Thrower.Move.STAND and clock.now < until:
		await physics_frames(1)
	await physics_frames(5)
	check_near(flat_distance(thrower.global_position, player.global_position), 8.0, "§7 walking in from beyond 10 m, it stops at 8 m", 0.3)
	await finish()
	return true


func test_nearer_than_5_m_it_backs_off_to_6_and_from_6_to_10_it_stands() -> bool:
	await _setup(3202, {&"thrower/interval": 1000.0})
	var thrower := spawn(&"thrower", HERO + Vector3(4.0, 0.0, 0.0), true) as Thrower
	await game_seconds(0.3)
	check(flat_distance(thrower.global_position, player.global_position) > 4.3, "§7 4 m from the hero, it backs away")
	var until := clock.now + 3.0
	while thrower.move_state != Thrower.Move.STAND and clock.now < until:
		await physics_frames(1)
	await physics_frames(5)
	check_near(flat_distance(thrower.global_position, player.global_position), 6.0, "§7 it backs off to 6 m", 0.3)
	await finish()
	for distance: float in [7.0, 9.5]:
		await _setup(3203, {&"thrower/interval": 1000.0})
		var standing := spawn(&"thrower", HERO + Vector3(distance, 0.0, 0.0), true) as Thrower
		await physics_frames(2)
		var at := standing.global_position
		await game_seconds(1.0)
		check(flat_distance(standing.global_position, at) < 0.05, "§7 %.1f m from the hero, it stands" % distance)
		await finish()
	return true


func test_the_first_bottle_3_s_after_the_mark_then_every_3_s_at_where_the_hero_stands() -> bool:
	await _setup(3204)
	var thrower := spawn(&"thrower", HERO + Vector3(8.0, 0.0, 0.0), true) as Thrower
	thrower.spawn_in(1.0)
	var marked_at := clock.now
	var first := await _next_bottle(6.0)
	check(first != null, "control: a bottle is thrown")
	if first == null:
		await finish()
		return true
	var thrown_at := clock.now
	check_near(thrown_at - marked_at, 1.0 + 3.0, "§7 the first bottle comes 3 s after the spawn mark (1 s) ends", 3.0 * TICK)
	check(flat_distance(first.landing, player.global_position) < 0.05, "§7 at where the hero stands at the throw")
	# The hero steps 3 m aside: the bottle lands where he stood, he is not hit.
	var stood := player.global_position
	place_player(HERO + Vector3(0.0, 0.0, 3.0))
	var hp := player.health.hp
	var puddle := await _landing_of(first)
	check(puddle != null, "control: the bottle landed")
	if puddle != null:
		check_near(clock.now - thrown_at, 1.0, "§7 the bottle flies 1.0 s", 2.0 * TICK)
		check(flat_distance(puddle.centre, stood) < 0.05, "§7 the fire is where the hero stood")
	check_near(player.health.hp, hp, "§7 the hero who stepped away is not hit")
	var second := await _next_bottle(3.5)
	check(second != null, "control: a second bottle")
	if second != null:
		check_near(clock.now - thrown_at, 3.0, "§7 a bottle every 3 s", 2.0 * TICK)
		check(flat_distance(second.landing, player.global_position) < 0.05, "§7 again at where the hero stands now")
	await finish()
	return true


func test_the_landing_hits_10_and_the_puddle_burns_4_every_0_5_s_for_2_s() -> bool:
	await _setup(3205)
	spawn(&"thrower", HERO + Vector3(8.0, 0.0, 0.0), true)
	var bottle := await _next_bottle(4.0)
	check(bottle != null, "control: a bottle is thrown")
	if bottle == null:
		await finish()
		return true
	# The hero stays on the spot: the landing, then the puddle.
	var thrown_at := clock.now
	var losses := await _losses(3.2)
	var times: Array[float] = []
	var amounts: Array[float] = []
	for loss in losses:
		times.append(snappedf(loss[0] - thrown_at - 1.0, 0.01))
		amounts.append(snappedf(loss[1], 0.001))
	check_eq(amounts, [10.0, 4.0, 4.0, 4.0, 4.0] as Array[float], "§7 the landing 10, then the puddle 4 four times: %s at %s s after the landing" % [amounts, times])
	if times.size() == 5:
		check_near(times[0], 0.0, "§7 the 10 lands with the bottle, 1.0 s after the throw", 2.0 * TICK)
		for i in 4:
			check_near(times[i + 1], 0.5 * (i + 1), "§7 the puddle's tick %d at %.1f s" % [i + 1, 0.5 * (i + 1)], 2.0 * TICK)
		# The hero's invulnerability after the bottle's 10 covers 0.5 s: the fire passes it.
		check(times[1] < 0.6, "§7 the first tick lands while the hero is invulnerable after the 10 (0.5 s)")
	check(_puddles().is_empty(), "§7 after 2 s the fire is out")
	await finish()
	return true


## The circle is 1.5 m: a hero 1.1 m off the landing is hit, 2.2 m off is not.
func test_the_bottle_hits_everybody_in_its_1_5_m_circle() -> bool:
	for row: Array in [[1.1, true], [2.2, false]]:
		await _setup(3206)
		spawn(&"thrower", HERO + Vector3(0.0, 0.0, -8.0), true)
		var bottle := await _next_bottle(4.0)
		check(bottle != null, "control: a bottle is thrown")
		if bottle == null:
			await finish()
			return true
		place_player(bottle.landing + Vector3(float(row[0]), 0.0, 0.0))
		var hp := player.health.hp
		await _landing_of(bottle)
		await physics_frames(2)
		check_eq(hp - player.health.hp > 9.9, row[1], "§7 a hero %.1f m from the landing is %s" % [row[0], "hit for 10" if row[1] else "not hit"])
		await finish()
	return true


## The puddle spends no casing and is divided by the psychosis bonus.
func test_the_puddle_spends_no_casing_and_is_divided_by_psychosis() -> bool:
	await _setup(3207, {&"psychosis/bonus_max": 0.5})
	spawn(&"thrower", HERO + Vector3(8.0, 0.0, 0.0), true)
	var bottle := await _next_bottle(4.0)
	check(bottle != null, "control: a bottle is thrown")
	if bottle == null:
		await finish()
		return true
	await _landing_of(bottle)
	await physics_frames(1)
	player.set_casing(1)
	var bonus := rules_bonus(drum.psychosis_total())
	var losses := await _losses(2.2)
	check_eq(losses.size(), 4, "control: four ticks of the puddle")
	for loss in losses:
		check_near(loss[1], 4.0 / (1.0 + bonus), "§7/§5 a tick is 4 / (1 + the bonus of psychosis %.0f)" % drum.psychosis_total(), 0.001)
	check_eq(player.get_casing(), 1, "§7 the puddle does not spend the casing's charge")
	await finish()
	return true


func test_the_bottle_lands_after_its_thrower_dies_is_stunned_or_held() -> bool:
	for fate: String in ["dies", "is stunned", "is held"]:
		await _setup(3208, {&"thrower/hp": 80.0})
		var thrower := spawn(&"thrower", HERO + Vector3(8.0, 0.0, 0.0), true) as Thrower
		var bottle := await _next_bottle(4.0)
		check(bottle != null, "control: a bottle is thrown")
		if bottle == null:
			await finish()
			return true
		var landing := bottle.landing
		match fate:
			"dies":
				kill(thrower)
			"is stunned":
				# The chain reaches its first target up to 7 m.
				place_player(thrower.global_position + Vector3.LEFT * 5.0)
				await physics_frames(1)
				effects.cast(&"chain")
				await physics_frames(1)
				check(thrower.is_stunned(), "control: the chain stunned the thrower")
			"is held":
				place_player(thrower.global_position + Vector3.LEFT * 1.2)
				aim(Vector3.RIGHT)
				await physics_frames(1)
				await tap(&"grab")
				await physics_frames(1)
				check(thrower.is_held(), "control: the thrower is held")
		var puddle := await _landing_of(bottle)
		check(puddle != null and flat_distance(puddle.centre, landing) < 0.05, "§7 the bottle lands even when its thrower %s" % fate)
		await finish()
	return true


## Thrown, the thrower drops its crate where it falls: a puddle there, it burns
## in it, and it goes on throwing. (Health raised: 40 - 25 leaves 15, and four
## ticks of its own fire are 16.)
func test_thrown_it_drops_its_crate_burns_and_throws_on() -> bool:
	await _setup(3209, {&"thrower/hp": 200.0})
	var thrower := spawn(&"thrower", HERO + Vector3(1.3, 0.0, 0.0), true) as Thrower
	var grab := player.weapon_mount.get_node(^"Grab") as Grab
	await tap(&"grab")
	await physics_frames(1)
	check(grab.held_enemy() == thrower, "control: the thrower is held")
	var known := _puddles()
	await tap(&"grab")
	var puddle: FirePuddle = null
	for i in 90:
		await physics_frames(1)
		for found in _puddles():
			if not known.has(found):
				puddle = found
		if puddle != null:
			break
	check(puddle != null, "§7 thrown, the thrower drops its crate: a puddle")
	if puddle != null:
		check(flat_distance(puddle.centre, thrower.global_position) < 0.3, "§7 where it fell")
	await game_seconds(2.2)
	var fire := hits_on(thrower).filter(func(h: Dictionary) -> bool: return h["tag"] == FirePuddle.FIRE_TAG)
	check(fire.size() >= 1, "§7 it burns in its own puddle: %d ticks" % fire.size())
	check(not hits_on(thrower).filter(func(h: Dictionary) -> bool: return is_equal_approx(h["amount"], 25.0)).is_empty(), "§2.11 thrown, it takes its 25")
	var next := await _next_bottle(4.0)
	check(next != null, "§7 and it goes on throwing")
	await finish()
	return true


func test_the_bottle_and_the_puddle_hit_enemies_only_with_friendly_fire() -> bool:
	for fire: float in [1.0, 0.0]:
		await _setup(3210, {&"enemy/friendly_fire": fire, &"creep/hp": 500.0})
		spawn(&"thrower", HERO + Vector3(8.0, 0.0, 0.0), true)
		var bottle := await _next_bottle(4.0)
		check(bottle != null, "control: a bottle is thrown")
		if bottle == null:
			await finish()
			return true
		var creep := spawn(&"creep", bottle.landing + Vector3(0.0, 0.0, 0.8))
		place_player(HERO + Vector3(0.0, 0.0, 4.0))
		await _landing_of(bottle)
		await game_seconds(2.2)
		var amounts := hits_on(creep).map(func(h: Dictionary) -> float: return h["amount"])
		if fire > 0.0:
			check_eq(amounts, [10.0, 4.0, 4.0, 4.0, 4.0], "§7/§7.4 with friendly fire a creep under the bottle takes 10 and the puddle's 4 x 4")
		else:
			check_eq(amounts, [], "§7 with friendly fire 0 the creep is untouched")
		await finish()
	return true


## With the health of the rules (40): thrown, 25 leaves 15, and it stays in its
## puddle for all four ticks (16). The rule says it burns in its puddle and throws on.
func test_thrown_at_40_health_it_lives_to_throw_on() -> bool:
	await _setup(3211)
	var thrower := spawn(&"thrower", HERO + Vector3(1.3, 0.0, 0.0), true) as Thrower
	var grab := player.weapon_mount.get_node(^"Grab") as Grab
	await tap(&"grab")
	await physics_frames(1)
	check(grab.held_enemy() == thrower, "control: the thrower is held")
	await tap(&"grab")
	await game_seconds(2.6)
	var fire := hits_on(thrower).filter(func(h: Dictionary) -> bool: return h["tag"] == FirePuddle.FIRE_TAG)
	check_eq(fire.size(), 4, "control: it burned for all four ticks of its puddle")
	# ДЕФЕКТ Q-6: по правилу §7 брошенный метатель «горит в своей луже и бросает
	# дальше»; с 40 здоровья 25 + 4 x 4 = 41 - он сгорает и больше не бросает.
	check(not is_instance_valid(thrower) or thrower.health.is_dead(), "ДЕФЕКТ Q-6: §7 thrown with 40 health it should live to throw on; it burns to death in its own fire")
	await finish()
	return true
