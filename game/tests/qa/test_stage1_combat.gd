## Stage 1 acceptance: melee, gun and the ammo rule in the real main scene,
## driven by mouse and key events.
## Rules: docs/features/combat-core/design.md (numbers in the labels are rule numbers).
extends "res://tests/qa/stage1_case.gd"

## Distance from which a swing reaches a dummy and its neighbours stay out of reach.
const MELEE_STANDOFF := 1.5


func _gun_ready_ticks() -> int:
	return ticks_for(tuned(&"gun/cooldown")) + 1


func _melee_ready_ticks() -> int:
	return ticks_for(tuned(&"melee/cooldown")) + 1


## One click of the shoot button, then enough time for the next one.
func _shoot() -> void:
	await tap(&"shoot")
	await physics_frames(_gun_ready_ticks())


## One click of the melee button, then enough time for the hit and the next swing.
func _swing() -> void:
	await tap(&"melee")
	await physics_frames(_melee_ready_ticks())


func _stand_in_front_of(dummy: Dummy) -> bool:
	await place_player(dummy.global_position.x, dummy.global_position.z + MELEE_STANDOFF)
	return await aim_at(dummy.global_position)


func test_run_starts_with_a_full_magazine() -> bool:
	if not await start_game():
		return true
	var maximum := roundi(tuned(&"gun/ammo_max"))
	check_eq(gun.ammo, maximum, "rule 4: the run starts with a full magazine")
	check_eq(gun.max_ammo(), maximum, "the gun reads its maximum from Tuning")
	await frames(2)
	var status := hud.get_node(^"Status") as Label
	check(status.text.contains("AMMO %d/%d" % [maximum, maximum]), "HUD shows the magazine, got `%s`" % status.text)
	check_eq(dummies.size(), 3, "three dummies stand in the room")
	for dummy in dummies:
		check_near(dummy.health.hp, tuned(&"dummy/hp"), "dummy at %s starts at full hp" % dummy.global_position)
	return true


func test_shot_hits_the_first_enemy_on_the_line_and_nobody_else() -> bool:
	if not await start_game():
		return true
	# From here the middle dummy stands right behind the east one.
	var near := dummies[2]
	var far := dummies[1]
	var line := (near.global_position - far.global_position).normalized()
	var stand := near.global_position + line * 4.0
	await place_player(stand.x, stand.z)
	if not await aim_at(near.global_position):
		return true
	var fired := [0]
	listen(gun.fired, func(_from: Vector3, _to: Vector3) -> void: fired[0] += 1)
	var player_hp := player.health.hp
	await _shoot()
	check_eq(fired[0], 1, "one click, one shot")
	check_eq(gun.ammo, roundi(tuned(&"gun/ammo_max")) - 1, "rule 3: the shot costs one round")
	check_near(near.health.hp, tuned(&"dummy/hp") - tuned(&"gun/damage"), "rule 2: the first enemy on the line takes gun/damage")
	check_near(far.health.hp, tuned(&"dummy/hp"), "rule 2: the enemy behind it is not hit")
	check_near(dummies[0].health.hp, tuned(&"dummy/hp"), "an enemy off the line is not hit")
	check_near(player.health.hp, player_hp, "the shooter is not hurt")

	# Once the first dummy is dead it no longer stops bullets.
	for i in 3:
		await _shoot()
	check(near.health.is_dead(), "control: the near dummy is dead after four shots")
	await _shoot()
	check_near(far.health.hp, tuned(&"dummy/hp") - tuned(&"gun/damage"), "a dead dummy does not stop the bullet")
	return true


func test_obstacle_blocks_the_shot() -> bool:
	if not await start_game():
		return true
	var target := dummies[2]
	var obstacle := arena.layout.obstacles[1]
	# The line from here to the east dummy crosses the east obstacle.
	await place_player(9.0, 0.5)
	if not await aim_at(target.global_position):
		return true
	var from := flat(player.global_position)
	var to := flat(target.global_position)
	var crosses := false
	for i in 101:
		if obstacle.has_point(from.lerp(to, i / 100.0)):
			crosses = true
	check(crosses, "control: the obstacle really is between the player and the dummy")
	await _shoot()
	check_eq(gun.ammo, roundi(tuned(&"gun/ammo_max")) - 1, "rule 3: a blocked shot still costs a round")
	check_near(target.health.hp, tuned(&"dummy/hp"), "rule 2: the obstacle stops the shot")
	return true


func test_empty_gun_clicks_and_does_no_damage() -> bool:
	if not await start_game():
		return true
	if not await burn_ammo_down_to(0):
		return true
	var target := dummies[1]
	if not await aim_at(target.global_position):
		return true
	var fired := [0]
	var dry := [0]
	var reported: Array[int] = []
	listen(gun.fired, func(_from: Vector3, _to: Vector3) -> void: fired[0] += 1)
	listen(gun.dry_fired, func() -> void: dry[0] += 1)
	listen(Events.ammo_changed, func(current: int, _maximum: int) -> void: reported.append(current))
	await _shoot()
	check_eq(fired[0], 0, "rule 3: no shot at zero rounds")
	check_eq(dry[0], 1, "rule 3: the player gets one `empty` signal per click")
	check_eq(gun.ammo, 0, "the counter does not go below zero")
	check(reported.is_empty(), "no ammo change is announced by an empty click")
	check_near(target.health.hp, tuned(&"dummy/hp"), "an empty click deals no damage")
	return true


func test_melee_hit_damages_pushes_once_and_returns_a_round() -> bool:
	if not await start_game():
		return true
	if not await burn_ammo_down_to(3):
		return true
	var target := dummies[1]
	if not await _stand_in_front_of(target):
		return true
	var enemy_hits := [0]
	listen(Events.enemy_hit, func(_enemy: Node3D, _hit: HitInfo) -> void: enemy_hits[0] += 1)
	var before := target.global_position
	var player_hp := player.health.hp
	await _swing()
	await physics_frames(30)
	check_near(target.health.hp, tuned(&"dummy/hp") - tuned(&"melee/damage"), "rule 1: the swing deals melee/damage once")
	check_eq(enemy_hits[0], 1, "rule 1: one enemy_hit event for one swing")
	check_eq(gun.ammo, 3 + roundi(tuned(&"gun/ammo_per_melee_hit")), "rule 5: a landed swing returns ammo_per_melee_hit")
	check_near(dummies[0].health.hp, tuned(&"dummy/hp"), "a dummy out of reach is not hit")
	check_near(player.health.hp, player_hp, "the attacker is not hurt")

	# Knockback is applied once by the victim: v^2 / (2 * friction), not twice that.
	var pushed := target.global_position - before
	var speed := tuned(&"melee/knockback")
	var expected := speed * speed / (2.0 * tuned(&"enemy/knockback_friction"))
	check(pushed.z < 0.0 and absf(pushed.x) < 0.05, "rule 1: the dummy is pushed away from the player")
	check(pushed.length() > expected * 0.8 and pushed.length() < expected * 1.4, "the push is applied once (moved %s m, one push is about %s m)" % [pushed.length(), expected])
	return true


func test_full_magazine_does_not_overflow() -> bool:
	if not await start_game():
		return true
	var maximum := roundi(tuned(&"gun/ammo_max"))
	var over := [false]
	listen(Events.ammo_changed, func(current: int, top: int) -> void:
		if current > top or current < 0:
			over[0] = true)
	var target := dummies[1]
	if not await _stand_in_front_of(target):
		return true
	await _swing()
	check_near(target.health.hp, tuned(&"dummy/hp") - tuned(&"melee/damage"), "control: the swing landed")
	check_eq(gun.ammo, maximum, "rule 6: a hit at full magazine does not exceed the maximum")
	check(not over[0], "rule 6: no ammo_changed event ever reports more than the maximum")
	return true


func test_melee_kill_gives_the_bonus_round() -> bool:
	if not await start_game():
		return true
	if not await burn_ammo_down_to(0):
		return true
	var target := dummies[1]
	if not await _stand_in_front_of(target):
		return true
	# Walk into the dummy so the knockback does not carry it out of reach.
	press(&"move_up")
	var ammo_after_hits: Array[int] = []
	var hp := target.health.hp
	for i in 12:
		if target.health.is_dead():
			break
		if not await aim_at(target.global_position):
			break
		await _swing()
		if target.health.hp < hp:
			hp = target.health.hp
			ammo_after_hits.append(gun.ammo)
	release_all()
	var per_hit := roundi(tuned(&"gun/ammo_per_melee_hit"))
	var per_kill := roundi(tuned(&"gun/ammo_per_melee_kill"))
	var hits := ceili(tuned(&"dummy/hp") / tuned(&"melee/damage"))
	var expected: Array[int] = []
	for i in hits:
		expected.append(per_hit * (i + 1))
	expected[hits - 1] += per_kill
	check(target.health.is_dead(), "the dummy died from melee")
	check_eq(ammo_after_hits, expected, "rule 5: each hit returns a round, the killing hit returns the bonus too")
	return true


func test_kill_with_the_gun_gives_no_rounds() -> bool:
	if not await start_game():
		return true
	var target := dummies[1]
	if not await aim_at(target.global_position):
		return true
	var died := [0]
	listen(Events.enemy_died, func(enemy: Node3D, _hit: HitInfo) -> void:
		if enemy == target:
			died[0] += 1)
	var shots := ceili(tuned(&"dummy/hp") / tuned(&"gun/damage"))
	var maximum := roundi(tuned(&"gun/ammo_max"))
	for i in shots:
		await _shoot()
		check_eq(gun.ammo, maximum - (i + 1), "rule 7: shot %d only spends ammo" % (i + 1))
	check(target.health.is_dead(), "the dummy died from the gun")
	check_eq(died[0], 1, "enemy_died was emitted once")
	await physics_frames(30)
	check_eq(gun.ammo, maximum - shots, "rule 7: a kill with the gun returns nothing")
	return true


func test_ammo_never_comes_back_with_time() -> bool:
	if not await start_game():
		return true
	if not await burn_ammo_down_to(2):
		return true
	var changes := [0]
	listen(Events.ammo_changed, func(_current: int, _maximum: int) -> void: changes[0] += 1)
	# Six seconds of game time: standing, running, dashing, bumping into a dummy, toggling the HUD.
	await physics_frames(120)
	press(&"move_left")
	await physics_frames(60)
	await tap(&"dash")
	await physics_frames(60)
	release_all()
	await place_player(dummies[1].global_position.x, dummies[1].global_position.z + 1.2)
	press(&"move_up")
	await physics_frames(60)
	await tap(&"dash")
	release_all()
	await tap(&"debug_toggle")
	await physics_frames(30)
	await tap(&"debug_toggle")
	await physics_frames(30)
	check_eq(gun.ammo, 2, "rule 7: ammo does not come back with time, movement, dashes or the HUD")
	check_eq(changes[0], 0, "rule 7: no ammo change was announced at all")
	return true


func test_swings_that_deal_no_damage_give_nothing() -> bool:
	if not await start_game():
		return true
	if not await burn_ammo_down_to(3):
		return true
	var landed := [0]
	listen(melee.hit_landed, func(_hurtbox: Hurtbox, _hit: HitInfo) -> void: landed[0] += 1)
	var swings := [0]
	listen(melee.swing_started, func() -> void: swings[0] += 1)

	# Into the air.
	await _swing()
	check_eq(swings[0], 1, "control: the swing in the air happened")
	check_eq(gun.ammo, 3, "rule 5: a swing in the air returns nothing")

	# Into a wall.
	var bounds := arena.get_bounds()
	await place_player(9.0, bounds.position.y + 1.0)
	if not await aim_at(Vector3(9.0, 0.0, bounds.position.y)):
		return true
	await _swing()
	check_eq(swings[0], 2, "control: the swing at the wall happened")
	check_eq(gun.ammo, 3, "rule 5: a swing at a wall returns nothing")

	# Into an invulnerable enemy.
	var target := dummies[1]
	target.health.invulnerable = true
	if not await _stand_in_front_of(target):
		return true
	await _swing()
	check_eq(swings[0], 3, "control: the swing at the invulnerable dummy happened")
	check_near(target.health.hp, tuned(&"dummy/hp"), "an invulnerable dummy takes no damage")
	check_eq(gun.ammo, 3, "rule 9: a swing at an invulnerable enemy returns nothing")
	check_eq(landed[0], 0, "no hit was reported as landed so far")

	target.health.invulnerable = false
	await _swing()
	check_eq(gun.ammo, 4, "control: the same swing at a vulnerable dummy does return a round")
	return true


func test_one_swing_over_three_enemies_pays_for_each_up_to_the_maximum() -> bool:
	if not await start_game():
		return true
	if not await burn_ammo_down_to(2):
		return true
	var centre := dummies[1].global_position
	dummies[0].global_position = centre + Vector3(-1.0, 0.0, 0.0)
	dummies[2].global_position = centre + Vector3(1.0, 0.0, 0.0)
	await physics_frames(2)
	if not await _stand_in_front_of(dummies[1]):
		return true
	await _swing()
	for dummy in dummies:
		check_near(dummy.health.hp, tuned(&"dummy/hp") - tuned(&"melee/damage"), "rule 1: every dummy in the arc is hit once")
	check_eq(gun.ammo, 2 + 3 * roundi(tuned(&"gun/ammo_per_melee_hit")), "edge case: one swing over three enemies pays for each")
	await _swing()
	check_eq(gun.ammo, roundi(tuned(&"gun/ammo_max")), "edge case: but never above the maximum")
	return true


func test_melee_cooldown_and_buffer() -> bool:
	if not await start_game():
		return true
	var tick := [0]
	var swing_ticks: Array[int] = []
	listen(melee.swing_started, func() -> void: swing_ticks.append(tick[0]))
	var cooldown_ticks := ticks_for(tuned(&"melee/cooldown"))
	var buffer_ticks := ticks_for(tuned(&"melee/buffer"))
	var early_at := 4
	var late_at := 60 + cooldown_ticks - buffer_ticks + 2
	check(early_at + buffer_ticks + 3 < cooldown_ticks, "control: the early click is outside the buffer window")
	for i in 60 + cooldown_ticks + 20:
		tick[0] = i
		# First swing, then a click far too early; later a swing and a click just before it is ready.
		if i == 0 or i == early_at or i == 60 or i == late_at:
			press(&"melee")
		if i == 2 or i == early_at + 2 or i == 62 or i == late_at + 2:
			release(&"melee")
		await physics_frames(1)
	check_eq(swing_ticks.size(), 3, "rule 8: four clicks give three swings, the far-too-early one is lost (%s)" % [swing_ticks])
	if swing_ticks.size() == 3:
		var gap := swing_ticks[2] - swing_ticks[1]
		check(gap >= cooldown_ticks, "rule 8: the buffered swing waits out melee/cooldown (gap %d ticks)" % gap)
		check(gap <= cooldown_ticks + 2, "rule 8: and comes out as soon as it is over (gap %d ticks)" % gap)
	return true


func test_gun_cooldown_limits_the_rate_of_fire() -> bool:
	if not await start_game():
		return true
	var fired := [0]
	listen(gun.fired, func(_from: Vector3, _to: Vector3) -> void: fired[0] += 1)
	if not await aim_at(Vector3(0.0, 0.0, arena.get_bounds().end.y)):
		return true
	var window := 45
	for i in window:
		# Click as fast as a person can not: every third tick.
		if i % 3 == 0:
			press(&"shoot")
		if i % 3 == 2:
			release(&"shoot")
		await physics_frames(1)
	release_all()
	var cooldown_ticks := ticks_for(tuned(&"gun/cooldown"))
	var most := window / cooldown_ticks + 1
	check(fired[0] <= most, "rule 8: no more than %d shots in %d ticks, got %d" % [most, window, fired[0]])
	check(fired[0] >= most - 1, "control: fast clicking does fire at the cooldown rate, got %d" % fired[0])
	check_eq(gun.ammo, roundi(tuned(&"gun/ammo_max")) - fired[0], "every shot cost exactly one round")
	return true


func test_gun_and_melee_cooldowns_are_independent() -> bool:
	if not await start_game():
		return true
	var target := dummies[1]
	if not await _stand_in_front_of(target):
		return true
	press(&"melee")
	press(&"shoot")
	await physics_frames(2)
	release_all()
	await physics_frames(ticks_for(tuned(&"melee/windup")) + 4)
	var expected := tuned(&"dummy/hp") - tuned(&"melee/damage") - tuned(&"gun/damage")
	check_near(target.health.hp, expected, "rule 8: a swing and a shot pressed together both come out")
	return true


func test_point_blank_shot_hits() -> bool:
	if not await start_game():
		return true
	var target := dummies[1]
	await place_player(target.global_position.x, target.global_position.z + 1.0)
	if not await aim_at(target.global_position):
		return true
	press(&"move_up")
	await physics_frames(30)
	var gap := flat(player.global_position).distance_to(flat(target.global_position))
	check(gap < BODY_RADIUS * 2.0 + 0.05, "control: the player is pressed against the dummy (gap %s)" % gap)
	await _shoot()
	release_all()
	check_near(target.health.hp, tuned(&"dummy/hp") - tuned(&"gun/damage"), "edge case: a point-blank shot hits the enemy")
	return true


## Rule 2 says walls stop shots; the same holds for swings.
func test_swing_does_not_reach_through_an_obstacle() -> bool:
	if not await start_game():
		return true
	var obstacle := arena.layout.obstacles[1]
	var target := dummies[2]
	# The dummy stands north of the obstacle, the player west of it, 2.1 m apart around the corner.
	target.global_position = Vector3(obstacle.position.x + 1.0, 0.0, obstacle.position.y - 0.5)
	await physics_frames(2)
	await place_player(obstacle.position.x - 0.5, obstacle.position.y + 1.0)
	if not await aim_at(target.global_position):
		return true
	var gap := flat(player.global_position).distance_to(flat(target.global_position))
	check(gap < tuned(&"melee/range"), "control: the dummy is within melee/range (%s m)" % gap)
	await tap(&"melee")
	await physics_frames(20)
	check_near(target.health.hp, tuned(&"dummy/hp"), "a swing does not hit through the corner of an obstacle")
	check_eq(gun.ammo, roundi(tuned(&"gun/ammo_max")), "and returns no ammo")
	return true


## Edge case: the player dies during the windup.
func test_swing_of_a_player_who_died_in_the_windup_deals_no_damage() -> bool:
	if not await start_game():
		return true
	var target := dummies[1]
	await place_player(target.global_position.x, target.global_position.z + 1.5)
	if not await aim_at(target.global_position):
		return true
	# A long windup makes the moment easy to hit; the rule does not depend on its length.
	hud.get_spin_box(&"melee/windup").value = 0.2
	var swings := [0]
	listen(melee.swing_started, func() -> void: swings[0] += 1)
	press(&"melee")
	for i in 6:
		await physics_frames(1)
		if swings[0] > 0:
			break
	release(&"melee")
	check_eq(swings[0], 1, "control: the swing started")
	check_near(target.health.hp, tuned(&"dummy/hp"), "control: the hit has not landed yet")
	check(player_hit(99.0), "control: the player took a lethal hit")
	check(player.health.is_dead(), "control: the player is dead")
	await physics_frames(40)
	check_near(target.health.hp, tuned(&"dummy/hp"), "edge case: the swing of a dead player deals no damage")
	check_eq(gun.ammo, roundi(tuned(&"gun/ammo_max")), "and returns no ammo")
	return true


## A scripted random fight. The magazine is checked against a ledger kept from the
## outside: it may only go down by shots and up by melee hits that dealt damage.
func test_random_fight_keeps_the_ammo_ledger() -> bool:
	if not await start_game():
		return true
	var maximum := roundi(tuned(&"gun/ammo_max"))
	var per_hit := roundi(tuned(&"gun/ammo_per_melee_hit"))
	var per_kill := roundi(tuned(&"gun/ammo_per_melee_kill"))
	var ledger := [gun.ammo]
	var shots := [0]
	var hits := [0]
	var kills := [0]
	listen(gun.fired, func(_from: Vector3, _to: Vector3) -> void:
		shots[0] += 1
		ledger[0] -= 1)
	listen(melee.hit_landed, func(hurtbox: Hurtbox, _hit: HitInfo) -> void:
		hits[0] += 1
		var gain := per_hit
		if hurtbox.health.is_dead():
			kills[0] += 1
			gain += per_kill
		ledger[0] = mini(ledger[0] + gain, maximum))

	var rng := RandomNumberGenerator.new()
	rng.seed = 5041
	var camera := tree.root.get_camera_3d()
	var player_hp := player.health.hp
	var problem := ""
	var target := dummies[0]
	for tick in 3600:
		if tick % 90 == 0:
			target = dummies[rng.randi_range(0, 2)]
		if tick % 6 == 0:
			# Mostly chase the chosen dummy and look at it, sometimes do something else.
			var to_target := target.global_position - player.global_position
			var chase := rng.randf() < 0.8
			_hold(&"move_left", (to_target.x < -0.3) if chase else rng.randf() < 0.3)
			_hold(&"move_right", (to_target.x > 0.3) if chase else rng.randf() < 0.3)
			_hold(&"move_up", (to_target.z < -0.3) if chase else rng.randf() < 0.3)
			_hold(&"move_down", (to_target.z > 0.3) if chase else rng.randf() < 0.3)
			if rng.randf() < 0.85:
				move_mouse(camera.unproject_position(target.global_position))
			else:
				move_mouse(Vector2(rng.randf_range(0.0, 1600.0), rng.randf_range(0.0, 900.0)))
			_hold(&"melee", rng.randf() < 0.5)
			_hold(&"shoot", rng.randf() < 0.12)
			_hold(&"dash", rng.randf() < 0.1)
		await physics_frames(1)
		if problem != "":
			continue
		if gun.ammo != ledger[0]:
			problem = "tick %d: magazine %d, ledger %d" % [tick, gun.ammo, ledger[0]]
		elif gun.ammo < 0 or gun.ammo > maximum:
			problem = "tick %d: magazine %d is out of range" % [tick, gun.ammo]
		elif not is_equal_approx(player.health.hp, player_hp):
			problem = "tick %d: the player lost hp without an attacker" % tick
		elif not is_inside_room(player.global_position):
			problem = "tick %d: the player left the room at %s" % [tick, player.global_position]
		else:
			for dummy in dummies:
				if not dummy.health.is_dead() and not is_inside_room(dummy.global_position):
					problem = "tick %d: a dummy left the room at %s" % [tick, dummy.global_position]
	release_all()
	check(problem == "", "the fight keeps every invariant (%s)" % problem)
	check(hits[0] >= 20 and shots[0] >= 10 and kills[0] >= 2, "control: the fight was a real one (%d hits, %d shots, %d melee kills)" % [hits[0], shots[0], kills[0]])
	return true


func _hold(action: StringName, down: bool) -> void:
	if down:
		press(action)
	else:
		release(action)
