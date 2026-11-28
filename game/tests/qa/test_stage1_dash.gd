## Stage 1 acceptance: the dash in the real main scene, driven by key events.
## Rules: docs/features/movement/design.md (numbers in the labels are rule numbers).
extends "res://tests/qa/stage1_case.gd"

const TickProbe := preload("res://tests/qa/tick_probe.gd")
const MAX_WAIT_TICKS := 240


## Presses dash and waits until the dash has started and ended. Returns how many
## tick boundaries saw the player dashing, or -1 when no dash happened.
func _dash() -> int:
	press(&"dash")
	var seen := 0
	for i in MAX_WAIT_TICKS:
		await physics_frames(1)
		if i == 1:
			release(&"dash")
		if player.is_dashing():
			seen += 1
		elif seen > 0:
			return seen
	release(&"dash")
	return -1


func test_dash_without_input_goes_along_the_aim() -> bool:
	if not await start_game():
		return true
	await place_player(2.0, 2.0)
	if not await aim_at(Vector3(-6.0, 0.0, 2.0)):
		return true
	var from := player.global_position
	check(await _dash() > 0, "rule 3: a dash happened")
	var moved := player.global_position - from
	check(moved.normalized().dot(Vector3.LEFT) > 0.999, "rule 3: no move input, the dash follows the aim (west)")
	var expected := tuned(&"player/dash_speed") * tuned(&"player/dash_duration")
	check_near(moved.length(), expected, "dash distance is dash_speed x dash_duration", 0.05)
	return true


func test_dash_with_input_goes_along_the_input_and_keeps_its_direction() -> bool:
	if not await start_game():
		return true
	await place_player(2.0, 2.0)
	if not await aim_at(Vector3(-6.0, 0.0, 2.0)):
		return true
	press(&"move_up")
	await physics_frames(20)
	var from := player.global_position
	press(&"dash")
	var steered := false
	var dash_seen := false
	for i in 30:
		await physics_frames(1)
		if player.is_dashing():
			dash_seen = true
			if not steered:
				# Rule 5: steering during the dash must not bend it.
				release(&"move_up")
				press(&"move_right")
				steered = true
		elif dash_seen:
			break
	release(&"dash")
	var moved := player.global_position - from
	check(dash_seen, "a dash happened")
	check(moved.z < -3.0, "rule 3: the dash follows the move input (north), not the aim")
	check_near(moved.x, 0.0, "rule 5: turning the input during the dash does not bend it", 0.02)
	release_all()
	return true


## An attacker that acts after the player in the same physics tick, the way
## enemies do in the game.
func test_dash_is_invulnerable_from_its_first_tick() -> bool:
	if not await start_game():
		return true
	await place_player(-6.0, 2.0)
	press(&"move_right")
	await physics_frames(20)

	var dash_step := tuned(&"player/dash_speed") / Engine.physics_ticks_per_second
	var run_step := tuned(&"player/speed") / Engine.physics_ticks_per_second
	check(dash_step > run_step * 2.0, "control: dash ticks are distinguishable from run ticks")
	var hp_before := player.health.hp
	var last := [player.global_position]
	var tried := [false]
	# One entry per full-speed dash tick: [invulnerable after the player moved, did the one real hit land].
	var dash_ticks: Array[Array] = []
	var probe := TickProbe.new()
	probe.on_tick = func() -> void:
		var moved := player.global_position.distance_to(last[0])
		last[0] = player.global_position
		if moved < dash_step * 0.95:
			return
		var landed := false
		if not tried[0]:
			# A real attack in the very first tick the dash moved the player.
			tried[0] = true
			landed = player_hit(1.0)
		dash_ticks.append([player.health.invulnerable, landed])
	add_node(probe)

	await tap(&"dash")
	await physics_frames(ticks_for(tuned(&"player/dash_duration")) + 6)
	probe.on_tick = Callable()

	var full_ticks := floori(tuned(&"player/dash_duration") * Engine.physics_ticks_per_second + 0.0001)
	check_eq(dash_ticks.size(), full_ticks, "the dash moved at full dash speed for its whole ticks")
	check(tried[0], "control: the attack in the first dash tick was made")
	var vulnerable_ticks := 0
	for entry in dash_ticks:
		if not entry[0]:
			vulnerable_ticks += 1
	check(not dash_ticks.is_empty() and not dash_ticks[0][1], "rule 4: an attack in the very first dash tick is ignored")
	check_eq(vulnerable_ticks, 0, "rule 4: the player is invulnerable in every full dash tick")
	check_near(player.health.hp, hp_before, "rule 4: no hp was lost during the dash")
	check(not player.health.invulnerable, "invulnerability ends with the dash")
	check(player_hit(1.0), "control: the same attack lands once the dash is over")
	check_near(player.health.hp, hp_before - 1.0, "control: and it costs hp")
	release_all()
	return true


func test_dash_cooldown_starts_at_the_end_and_early_press_is_lost() -> bool:
	if not await start_game():
		return true
	await place_player(-8.0, 3.0)
	if not await aim_at(Vector3(8.0, 0.0, 3.0)):
		return true
	check(await _dash() > 0, "first dash happened")
	# Now at the first tick boundary after the dash ended.
	var cooldown_ticks := ticks_for(tuned(&"player/dash_cooldown"))
	var buffer_ticks := ticks_for(tuned(&"player/dash_buffer"))
	var early_at := 8
	check(early_at + buffer_ticks + 3 < cooldown_ticks, "control: the early press is outside the buffer window")
	var dashed_at := -1
	for i in range(1, cooldown_ticks + 30):
		if i == early_at:
			press(&"dash")
		if i == early_at + 2:
			release(&"dash")
		await physics_frames(1)
		if player.is_dashing() and dashed_at < 0:
			dashed_at = i
	check_eq(dashed_at, -1, "rules 6, 7: a press long before the cooldown ends is lost, not queued")
	return true


func test_dash_press_inside_the_buffer_fires_right_after_the_cooldown() -> bool:
	if not await start_game():
		return true
	await place_player(-8.0, 3.0)
	if not await aim_at(Vector3(8.0, 0.0, 3.0)):
		return true
	check(await _dash() > 0, "first dash happened")
	var cooldown_ticks := ticks_for(tuned(&"player/dash_cooldown"))
	var buffer_ticks := ticks_for(tuned(&"player/dash_buffer"))
	var press_at := cooldown_ticks - buffer_ticks + 2
	var dashed_at := -1
	for i in range(1, cooldown_ticks + 30):
		if i == press_at:
			press(&"dash")
		if i == press_at + 2:
			release(&"dash")
		await physics_frames(1)
		if player.is_dashing() and dashed_at < 0:
			dashed_at = i
	check(dashed_at > 0, "rule 7: a press shortly before the cooldown ends is remembered")
	check(dashed_at >= cooldown_ticks - 1, "rule 6: the second dash did not start before the cooldown ended (tick %d of %d)" % [dashed_at, cooldown_ticks])
	check(dashed_at <= cooldown_ticks + 2, "rule 7: it started as soon as the cooldown ended (tick %d of %d)" % [dashed_at, cooldown_ticks])
	return true


func test_holding_dash_gives_one_dash() -> bool:
	if not await start_game():
		return true
	await place_player(-8.0, 3.0)
	if not await aim_at(Vector3(8.0, 0.0, 3.0)):
		return true
	press(&"dash")
	var starts := 0
	var was_dashing := false
	for i in ticks_for(tuned(&"player/dash_cooldown")) * 3:
		await physics_frames(1)
		if player.is_dashing() and not was_dashing:
			starts += 1
		was_dashing = player.is_dashing()
	release(&"dash")
	check_eq(starts, 1, "holding the dash key gives one dash, not a chain")
	return true


func test_dash_into_a_wall_keeps_full_invulnerability_time() -> bool:
	if not await start_game():
		return true
	var bounds := arena.get_bounds()
	await place_player(bounds.position.x + BODY_RADIUS + 0.2, 3.0)
	press(&"move_left")
	await physics_frames(20)
	var seen := await _dash()
	check(seen >= ticks_for(tuned(&"player/dash_duration")) - 1, "edge case: a dash into a wall lasts its full time (%d ticks)" % seen)
	check_near(player.global_position.x, bounds.position.x + BODY_RADIUS, "the player rests against the wall", WALL_SLACK)
	# The i-frames may cover the tick the dash ends in; one tick later they are over.
	await physics_frames(1)
	check(not player.health.invulnerable, "invulnerability ended after the wall dash")
	check(player_hit(1.0), "a hit after the wall dash lands")
	release_all()
	return true


## Rule 8 (and combat rule 8): an attack pressed during the dash waits for its end.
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
	check(dash_end_tick > 6, "control: the attacks were pressed while the dash was running")
	check_eq(during_dash[0], 0, "rule 8: no attack comes out while the dash is running")
	check_eq(shot_ticks.size(), 1, "rule 8: the shot pressed during the dash is not lost")
	check_eq(swing_ticks.size(), 1, "rule 8: the swing pressed during the dash is not lost")
	if shot_ticks.size() == 1 and swing_ticks.size() == 1:
		check(shot_ticks[0] >= dash_end_tick and shot_ticks[0] <= dash_end_tick + 2, "rule 8: the shot comes out right after the dash")
		check(swing_ticks[0] >= dash_end_tick and swing_ticks[0] <= dash_end_tick + 2, "rule 8: the swing comes out right after the dash")
	return true


## Edge case: damage that arrives in the last tick of the dash is ignored, even from
## an attacker that acts after the player in that tick.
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
	check(tried[0], "control: an attack was made in the tick where the dash ends")
	check(last_tick_step[0] > run_step * 1.2, "control: the player still moved faster than a run in that tick")
	check(not landed[0], "edge case: a hit in the last tick of the dash is ignored")
	return true


## Movement design, rule 9 and its open question: in M1 enemy bodies are solid for
## the dash. Whatever the angle, the player never ends up inside the enemy.
func test_dash_never_overlaps_an_enemy_body() -> bool:
	if not await start_game():
		return true
	var dummy := dummies[1]
	for offset: float in [0.0, 0.15, 0.3, 0.6]:
		await place_player(dummy.global_position.x + offset, dummy.global_position.z + 2.0)
		if not await aim_at(Vector3(dummy.global_position.x + offset, 0.0, dummy.global_position.z - 3.0)):
			return true
		press(&"dash")
		var smallest_gap := INF
		for i in 20:
			await physics_frames(1)
			if i == 1:
				release(&"dash")
			smallest_gap = minf(smallest_gap, flat(player.global_position).distance_to(flat(dummy.global_position)))
		check(smallest_gap >= BODY_RADIUS * 2.0 - WALL_SLACK, "offset %s: the dash never overlaps the dummy (smallest gap %s)" % [offset, smallest_gap])
		check(not player.health.invulnerable, "offset %s: invulnerability ended" % offset)
		await physics_frames(ticks_for(tuned(&"player/dash_cooldown")))
	return true
