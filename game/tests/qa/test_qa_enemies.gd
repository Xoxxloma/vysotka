## Acceptance, rules section 7: the enemies.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 2.0)
const START_PSYCHOSIS := 9.0
## §8яз (task 42): a support with no company comes up to the hero and stands this far off him; the slack of its
## stop and the time it has for 5.5 m.
const LONE_CLOSE_UP := 1.5
const LONE_SLACK := 0.4
const LONE_COME_SEC := 5.0


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, knobs)
	no_hit_stop()
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)


## How long `enemy` stays in `state` once it gets there (the first time within `limit`).
func _state_time(enemy: Enemy, state: int, limit: float) -> float:
	var until := clock.now + limit
	# A state already under way is let pass: only a whole one is measured.
	while is_instance_valid(enemy) and enemy.get(&"state") == state and clock.now < until:
		await physics_frames(1)
	while is_instance_valid(enemy) and enemy.get(&"state") != state and clock.now < until:
		await physics_frames(1)
	var start := clock.now
	while is_instance_valid(enemy) and enemy.get(&"state") == state and clock.now < until:
		await physics_frames(1)
	return clock.now - start


func test_enemies_appear_under_a_0_7_s_mark_inactive_and_invulnerable() -> bool:
	await start_main(1801)
	no_hit_stop()
	var enemies := waves.get_enemies()
	check_eq(enemies.size(), 3, "control: three creeps in the first wave of 1·1")
	var first := enemies[0] as Enemy
	var at := first.global_position
	check(not first.is_active(), "§7 an enemy appears under a mark and does not act")
	check(not first.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE, player)), "§7 and cannot be hurt")
	check_near(first.health.hp, 30.0, "§7 its health is untouched")
	var appeared_at := -1.0
	while clock.now < 2.0:
		if first.is_active():
			appeared_at = clock.now
			break
		check(flat_distance(first.global_position, at) < 0.01, "§7 it does not move under its mark")
		await physics_frames(1)
	check_near(appeared_at, 0.7, "§7 the mark lasts 0.7 s", 2.0 * TICK)
	check(first.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE, player)), "§7 after the mark it can be hurt")
	await finish()
	return true


func test_no_damage_by_touch() -> bool:
	await _setup(1802)
	var creep := spawn(&"creep", HERO + Vector3(0.8, 0.0, 0.0))
	var brute := spawn(&"brute", HERO + Vector3(-1.05, 0.0, 0.0))
	await game_seconds(2.0)
	# Untouched: his health at its maximum (100, 120 since task 32 T1 - the rule is «nothing taken», not the number).
	check_near(player.health.hp, player.health.max_hp, "§7 standing body to body with enemies costs nothing")
	check(is_instance_valid(creep) and is_instance_valid(brute), "control: they are still there")
	await finish()
	return true


func test_creep_winds_up_0_4_s_from_2_m_lunges_for_8_and_rests_0_4_s() -> bool:
	await _setup(1803)
	var creep := spawn(&"creep", HERO + Vector3(6.0, 0.0, 0.0), true) as Creep
	check_near(creep.health.max_hp, 30.0, "§7 a creep has 30 health")
	var waited := 0
	while creep.state != Creep.State.WINDUP and waited < 180:
		await physics_frames(1)
		waited += 1
	var from_hero := flat_distance(creep.global_position, player.global_position)
	# Rules 7 (D-038): the windup begins 2 m from the hero.
	var reach: float = RULES[&"creep/attack_range"]
	check(from_hero <= reach + 0.05 and from_hero > reach - 0.5, "§7 the creep winds up from %s m: %.2f m" % [reach, from_hero])
	check(creep.telegraph.visible, "§7 its arc is drawn on the floor")
	var hp := player.health.hp
	var windup := clock.now
	# Its own limit: a state that never ends fails the test instead of hanging the gate.
	var _cap_80 := clock.now + 10.0
	while (creep.state == Creep.State.WINDUP) and clock.now < _cap_80:
		await physics_frames(1)
	check_near(clock.now - windup, RULES[&"creep/windup"], "§7 the windup lasts %s s" % RULES[&"creep/windup"], 2.0 * TICK)
	# Its own limit: a state that never ends fails the test instead of hanging the gate.
	var _cap_83 := clock.now + 10.0
	while (creep.state == Creep.State.LUNGE) and clock.now < _cap_83:
		await physics_frames(1)
	check_near(hp - player.health.hp, 8.0 / (1.0 + rules_bonus(START_PSYCHOSIS)), "§7 the lunge hits for 8 (less the psychosis defence)", 0.01)
	var rest := clock.now
	# Its own limit: a state that never ends fails the test instead of hanging the gate.
	var _cap_87 := clock.now + 10.0
	while (creep.state == Creep.State.RECOVERY) and clock.now < _cap_87:
		await physics_frames(1)
	check_near(clock.now - rest, RULES[&"creep/recovery"], "§7 then it stands %s s" % RULES[&"creep/recovery"], 2.0 * TICK)
	# The direction is fixed when the windup begins: a step aside makes it miss.
	await game_seconds(0.7)
	waited = 0
	while creep.state != Creep.State.WINDUP and waited < 180:
		await physics_frames(1)
		waited += 1
	var towards := flat(player.global_position - creep.global_position).normalized()
	var aside := Vector3(-towards.z, 0.0, towards.x)
	place_player(player.global_position + aside * 2.2)
	hp = player.health.hp
	# Its own limit: a state that never ends fails the test instead of hanging the gate.
	var _cap_100 := clock.now + 10.0
	while (creep.state == Creep.State.WINDUP or creep.state == Creep.State.LUNGE) and clock.now < _cap_100:
		await physics_frames(1)
	check_near(player.health.hp, hp, "§7 the lunge goes where the windup aimed: a hero who stepped aside is missed")
	await finish()
	return true


## Rules 7 (R-16, decided): the lunge is a dash of 2.4 m (12 m/s x 0.2 s) along the
## direction fixed when the windup begins; it hits in a 100° arc 1.6 m from where
## the creep is at that moment. Straight ahead it reaches 2.4 + 1.6 = 4.0 m from
## where the windup began. A hero beside the way is hit only while the creep is
## still behind him: 1.0 m aside the arc and the 1.6 m meet, 1.5 m aside never.
## The hero is put in place once the windup has fixed the direction.
func test_the_creep_lunges_2_4_m_and_strikes_1_6_m_from_where_it_is() -> bool:
	var cases: Array[Array] = [
		# Metres ahead along the attack, metres aside, hit.
		[9.0, 6.0, false], [3.6, 0.0, true], [4.4, 0.0, false], [2.0, 1.0, true], [2.0, 1.5, false],
	]
	for row: Array in cases:
		await _setup(1810, {&"creep/hp": 500.0})
		var creep := spawn(&"creep", HERO + Vector3(4.0, 0.0, 0.0), true) as Creep
		var waited := 0
		while creep.state != Creep.State.WINDUP and waited < 180:
			await physics_frames(1)
			waited += 1
		check_eq(creep.state, Creep.State.WINDUP, "control: the creep winds up")
		var start := creep.global_position
		var forward := flat(player.global_position - start).normalized()
		var side := Vector3(-forward.z, 0.0, forward.x)
		place_player(start + forward * float(row[0]) + side * float(row[1]))
		var hp := player.health.hp
		# Its own limit: a state that never ends fails the test instead of hanging the gate.
		var _cap_131 := clock.now + 10.0
		while (creep.state == Creep.State.WINDUP or creep.state == Creep.State.LUNGE) and clock.now < _cap_131:
			await physics_frames(1)
		var label := "§7 the hero %.1f m ahead, %.1f m aside" % [row[0], row[1]]
		if row[0] == 9.0:
			# Nobody in the way: the whole dash.
			check_near(flat_distance(creep.global_position, start), 2.4, "§7 the lunge carries the creep 2.4 m", 0.15)
			check(flat(creep.global_position - start).normalized().dot(forward) > 0.99, "§7 along the direction fixed at the start of the windup")
		else:
			check_eq(player.health.hp < hp, row[2], "%s is %s" % [label, "hit" if row[2] else "missed"])
		await finish()
	return true


## Rules 7 «Громила задания 60.9» p. 1 with task 60.12 (ad8aabd1, R-103): head on the brute steps in and grabs;
## its circle is for the hero behind it or at its side within 3 m. Its «Наскок» (3-6 m) and its charge (past 6 m)
## off here: the brute walks in. Before 60.12 it slammed head on, and these two tests waited for that.
const NO_LEAP := {&"brute/piston_range_max": 0.0, &"brute/charge_length": 0.0, &"brute/charge_min_range": 99.0, &"brute/leap_from": 99.0}
## The hero dashes at the walking brute from this near: through its body (the dash passes bodies, §8ял.4) and out
## at its back, nearer than its 3 m - the way into its back in a fight.
const DASH_FROM := 2.8


## The hero (real input: the aim at the brute, the dash key) dashes through the brute walking in at him, again
## after his dash's recharge if it turned to him first; true once it winds up its circle within `limit` s.
func _dash_behind(brute: Brute, limit: float = 8.0) -> bool:
	var until := clock.now + limit
	while clock.now < until and is_instance_valid(brute) and brute.state != Brute.State.TELEGRAPH:
		var near := flat_distance(brute.global_position, player.global_position) <= DASH_FROM
		if brute.state == Brute.State.CHASE and near and not player.is_dashing():
			aim_at(brute.global_position)
			await tap(&"dash")
		else:
			await physics_frames(1)
	return is_instance_valid(brute) and brute.state == Brute.State.TELEGRAPH


## §7 (task 68.6): the circle winds up `brute/telegraph` 0.65 s (was 0.8), 25 at 3.1 m, the pause 0.8 s; 3.3 m off misses.
func test_brute_slams_a_3_2_m_circle_after_0_65_s_for_25_and_rests_0_8_s() -> bool:
	await _setup(1804, NO_LEAP)
	var brute := spawn(&"brute", HERO + Vector3(5.0, 0.0, 0.0), true) as Brute
	check_near(brute.health.max_hp, 120.0, "§7 a brute has 120 health")
	check(await _dash_behind(brute), "§7/60.9 p. 1: the hero dashed through the walking brute into its back - it winds up its circle")
	var from_hero := flat_distance(brute.global_position, player.global_position)
	check(from_hero <= 3.05, "§7 the brute starts its slam from 3 m: %.2f m" % from_hero)
	check(brute.telegraph.visible, "§7 the circle is drawn on the floor")
	var centre := brute.slam_centre()
	var outward := flat(player.global_position - centre).normalized()
	place_player(centre + outward * 3.1)
	var hp := player.health.hp
	var telegraph := clock.now
	# Its own limit: a state that never ends fails the test instead of hanging the gate.
	var _cap_160 := clock.now + 10.0
	while (brute.state == Brute.State.TELEGRAPH) and clock.now < _cap_160:
		await physics_frames(1)
	check_near(clock.now - telegraph, RULES[&"brute/telegraph"], "§7 the windup lasts %s s" % RULES[&"brute/telegraph"], 2.0 * TICK)
	check_near(hp - player.health.hp, 25.0 / (1.0 + rules_bonus(START_PSYCHOSIS)), "§7 3.1 m from the centre the slam hits for 25 (less the defence)", 0.01)
	var rest := clock.now
	# Its own limit: a state that never ends fails the test instead of hanging the gate.
	var _cap_165 := clock.now + 10.0
	while (brute.state == Brute.State.RECOVERY) and clock.now < _cap_165:
		await physics_frames(1)
	check_near(clock.now - rest, RULES[&"brute/recovery"], "§7 then it rests %s s" % RULES[&"brute/recovery"], 2.0 * TICK)
	# The next slam (into its back again), the hero 3.3 m from its centre: outside the circle.
	check(await _dash_behind(brute), "§7/60.9 p. 1: into its back again - its circle again")
	centre = brute.slam_centre()
	outward = flat(player.global_position - centre).normalized()
	place_player(centre + outward * 3.3)
	# Well inside the windup (68.6: 0.65 s - the 0.7 s wait of before let the slam land before hp was read).
	await game_seconds(RULES[&"brute/telegraph"] * 0.4)
	check(brute.state == Brute.State.TELEGRAPH, "control: the second circle still winding up as hp is read")
	hp = player.health.hp
	# Its own limit: a state that never ends fails the test instead of hanging the gate.
	var _cap_178 := clock.now + 10.0
	while (brute.state == Brute.State.TELEGRAPH) and clock.now < _cap_178:
		await physics_frames(1)
	await physics_frames(2)
	check_near(player.health.hp, hp, "§7 3.3 m from the centre the slam misses")
	await finish()
	return true


func test_brute_is_not_staggered_by_punches_but_modules_stun_it() -> bool:
	await _setup(1805, NO_LEAP)
	var brute := spawn(&"brute", HERO + Vector3(4.0, 0.0, 0.0), true) as Brute
	check(await _dash_behind(brute), "control: the hero in its back - the brute winds up its circle")
	# Up close: the brute's slam started at 3 m, out of the fists' reach (it turned to him as it began).
	place_player(brute.global_position + flat(player.global_position - brute.global_position).normalized() * 1.6)
	await physics_frames(1)
	aim_at(brute.global_position)
	var hp := player.health.hp
	for i in 3:
		await tap(&"punch")
		await game_seconds(0.3)
	check_eq(hits_on(brute).size(), 3, "control: three punches landed")
	check(not brute.is_stunned(), "§7 punches do not stagger the brute")
	# Its own limit: a state that never ends fails the test instead of hanging the gate.
	var _cap_203 := clock.now + 10.0
	while (brute.state == Brute.State.TELEGRAPH) and clock.now < _cap_203:
		await physics_frames(1)
	await physics_frames(2)
	check(player.health.hp < hp, "§7 its slam goes on and lands")
	effects.cast(&"chain")
	check(brute.is_stunned(), "§7 a module stuns it")
	await finish()
	return true


## Rules 7 (D-039): the healer's health and no attack of its own; its aura and its place in
## the crowd's middle (§8як.18, 3544a65 - no longer 6-9 m off the hero): test_qa_aura28.
func test_support_has_35_health_and_never_attacks() -> bool:
	await _setup(1806, {&"creep/hp": 200.0})
	spawn(&"creep", Vector3(10.0, 0.0, -2.0))
	var support := spawn(&"support", HERO + Vector3(3.0, 0.0, 0.0), true)
	check_near(support.health.max_hp, RULES[&"support/hp"], "§7 a healer has 35 health")
	await game_seconds(3.5)
	check_near(player.health.hp, player.health.max_hp, "§7 the healer never attacks")
	await finish()
	return true


## Rules 7 with 8yaz as task 42 has them (673c39d9, the lead after the author's run 253900, room 9: «враги
## столкнулись в левом верхнем углу и не бегут на меня»): a support left with no company never backs away nor
## stands off by its door - it walks up to the hero and stands 1.5 m off him, facing him.
func test_support_left_alone_comes_up_to_the_hero() -> bool:
	await _setup(1808)
	# Nobody else in the room: the support 7 m off the hero, who stands.
	var support := spawn(&"support", HERO + Vector3(7.0, 0.0, 0.0), true)
	await physics_frames(2)
	var start := flat_distance(support.global_position, player.global_position)
	var farthest := start
	var came_at := -1.0
	var left := LONE_COME_SEC
	while left > 0.0 and is_instance_valid(support):
		var was := clock.now
		await physics_frames(1)
		left -= wait_step(was)
		var off := flat_distance(support.global_position, player.global_position)
		farthest = maxf(farthest, off)
		if came_at < 0.0 and off <= LONE_CLOSE_UP + LONE_SLACK:
			came_at = LONE_COME_SEC - left
	check(farthest <= start + 0.1, "§7/§8яз a support left alone never backs away: %.2f m, from %.2f" % [farthest, start])
	check(came_at >= 0.0, "§8яз (task 42) alone, it comes up to the hero from %.1f m within %.0f s (came at %.2f s)" % [start, LONE_COME_SEC, came_at])
	# Stood there a second: at 1.5 m, not on him, facing him.
	await game_seconds(1.0)
	var distance := flat_distance(support.global_position, player.global_position)
	check(absf(distance - LONE_CLOSE_UP) <= LONE_SLACK, "§8яз it stands 1.5 m off the hero: %.2f m" % distance)
	var to_hero := flat(player.global_position - support.global_position).normalized()
	check(support.facing.dot(to_hero) >= cos(deg_to_rad(20.0)), "§8яз facing him: %.0f° off" % rad_to_deg(acos(clampf(support.facing.dot(to_hero), -1.0, 1.0))))
	await finish()
	return true


## Rules 7 as task 6 changed them (D-043, 0e2d639): x1.2, no gold, the red of danger
## brighter.
func test_elite_has_double_health_size_1_2_no_gold_and_says_elite() -> bool:
	await _setup(1809)
	var roles: Dictionary[StringName, float] = {&"creep": RULES[&"creep/hp"], &"brute": RULES[&"brute/hp"], &"support": RULES[&"support/hp"]}
	var x := -8.0
	for role: StringName in roles:
		var before := captions.size()
		var elite := spawn(role, Vector3(x, 0.0, -1.0), false, true)
		x += 5.0
		await physics_frames(1)
		check(elite.is_elite, "control: the %s is an elite" % role)
		check_near(elite.health.max_hp, roles[role] * 2.0, "§7 an elite %s has twice the health" % role)
		check(elites_spawned.has(elite), "§7 an elite %s announces itself (the signal sound)" % role)
		check(has_caption("ЭЛИТА", &"", before), "§7 with the caption «ЭЛИТА»")
		var body := elite.flash_mesh.material_override as StandardMaterial3D
		var tone: Color = body.albedo_color if body != null else Color.BLACK
		check_near(elite.visual.scale.x, 1.2, "§7 (task 6) an elite is 1.2 times bigger", 0.001)
		check(not (tone.h >= 0.1 and tone.h <= 0.16 and tone.s >= 0.6 and tone.v >= 0.6), "§7 (task 6) no gold any more: %s" % tone)
		check(body != null and body.emission_enabled and (body.emission.h < 0.04 or body.emission.h > 0.96), "§7 (task 6) its body glows the red of danger: %s" % [body.emission if body != null else null])
		check(elite.visual.find_child("Augmentation", true, false) != null, "§7 with a glowing augmentation")
	# Same rules as its role: an elite brute is refused, an elite creep is taken.
	var grab := player.weapon_mount.get_node(^"Grab") as Grab
	place_player(Vector3(-3.0, 0.0, 1.0))
	aim(Vector3.LEFT)
	var elite_brute := spawn(&"brute", Vector3(-4.6, 0.0, 1.0), false, true)
	await physics_frames(2)
	await tap(&"grab")
	await physics_frames(1)
	check(not grab.is_holding(), "§7 an elite brute still cannot be grabbed")
	kill(elite_brute)
	await game_seconds(0.5)
	var elite_creep := spawn(&"creep", Vector3(-4.5, 0.0, 1.0), false, true)
	await physics_frames(2)
	await tap(&"grab")
	await physics_frames(1)
	check(grab.held_enemy() == elite_creep, "§7 an elite creep can be grabbed")
	await finish()
	return true
