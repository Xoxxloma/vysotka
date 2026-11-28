## Stage 1 rules the game does not meet yet (QA, held). Each test states what the
## design says and is red today, so this file is NOT named test_*.gd and the runner
## skips it. Defects: docs/qa/stage1-acceptance.md.
##
## To run it, copy it next to itself as test_stage1_held.gd and run
##   tools\check.ps1 -Filter stage1_held
## When a defect is fixed, move its test into the matching test_stage1_*.gd file.
extends "res://tests/qa/stage1_case.gd"

const TickProbe := preload("res://tests/qa/tick_probe.gd")


## movement/design.md rule 8.
func test_attack_pressed_during_the_dash_comes_out_right_after_it() -> bool:
	if not await start_game():
		return true
	await place_player(-8.0, 3.0)
	if not await aim_at(Vector3(8.0, 0.0, 3.0)):
		return true
	var tick := [0]
	var shot_ticks: Array[int] = []
	var swing_ticks: Array[int] = []
	var during_dash := [0]
	listen(gun.fired, func(_from: Vector3, _to: Vector3) -> void:
		shot_ticks.append(tick[0])
		if player.is_dashing():
			during_dash[0] += 1)
	listen(melee.swing_started, func() -> void:
		swing_ticks.append(tick[0])
		if player.is_dashing():
			during_dash[0] += 1)
	var dash_end_tick := -1
	var was_dashing := false
	for i in 40:
		tick[0] = i
		if i == 0:
			press(&"dash")
		if i == 2:
			release(&"dash")
		if i == 4:
			press(&"shoot")
			press(&"melee")
		if i == 6:
			release(&"shoot")
			release(&"melee")
		await physics_frames(1)
		if was_dashing and not player.is_dashing() and dash_end_tick < 0:
			dash_end_tick = i
		was_dashing = player.is_dashing()
	print("QA rule 8: dash ended in tick %d, shots %s, swings %s, attacks during the dash %d" % [dash_end_tick, shot_ticks, swing_ticks, during_dash[0]])
	check(dash_end_tick > 6, "control: the attacks were pressed while the dash was running")
	check_eq(during_dash[0], 0, "rule 8: no attack comes out while the dash is running")
	check_eq(shot_ticks.size(), 1, "rule 8: the shot pressed during the dash is not lost")
	check_eq(swing_ticks.size(), 1, "rule 8: the swing pressed during the dash is not lost")
	if shot_ticks.size() == 1 and swing_ticks.size() == 1:
		check(shot_ticks[0] >= dash_end_tick and shot_ticks[0] <= dash_end_tick + 2, "rule 8: the shot comes out right after the dash")
		check(swing_ticks[0] >= dash_end_tick and swing_ticks[0] <= dash_end_tick + 2, "rule 8: the swing comes out right after the dash")
	return true


## combat-core/design.md edge case: the player dies during the windup.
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


## movement/design.md edge case: damage that arrives in the last frame of the dash is ignored.
func test_hit_in_the_last_dash_tick_is_ignored() -> bool:
	if not await start_game():
		return true
	await place_player(-6.0, 2.0)
	press(&"move_right")
	await physics_frames(20)
	var dash_step := tuned(&"player/dash_speed") / Engine.physics_ticks_per_second
	var run_step := tuned(&"player/speed") / Engine.physics_ticks_per_second
	var last := [player.global_position]
	var full_ticks := [0]
	var tried := [false]
	var landed := [false]
	var last_tick_step := [0.0]
	var probe := TickProbe.new()
	probe.on_tick = func() -> void:
		var moved := player.global_position.distance_to(last[0])
		last[0] = player.global_position
		if moved >= dash_step * 0.95:
			full_ticks[0] += 1
		elif full_ticks[0] > 0 and not tried[0]:
			# The tick right after the full-speed ones: the dash spends its remainder here.
			tried[0] = true
			last_tick_step[0] = moved
			landed[0] = player_hit(1.0)
	add_node(probe)
	await tap(&"dash")
	await physics_frames(20)
	probe.on_tick = Callable()
	release_all()
	print("QA last dash tick: %d full ticks, then a tick of %s m (run tick %s m, dash tick %s m), hit landed: %s" % [full_ticks[0], last_tick_step[0], run_step, dash_step, landed[0]])
	check(tried[0], "control: an attack was made in the tick where the dash ends")
	check(last_tick_step[0] > run_step * 1.2, "control: the player still moved faster than a run in that tick")
	check(not landed[0], "edge case: a hit in the last tick of the dash is ignored")
	return true
