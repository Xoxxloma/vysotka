## Stages 2 and 3 acceptance: things a careless or unlucky player does on the real
## run scene. Nothing here may break the run, hurt a player who cannot move, or
## leave the game slowed or frozen.
extends "res://tests/qa/run_case.gd"

const SEED := 271828


func test_implant_keys_do_nothing_during_a_fight() -> bool:
	if not await start_run(SEED):
		return true
	for action: StringName in [&"choose_1", &"choose_2", &"choose_3"]:
		await tap(action)
	await physics_frames(5)
	check_eq(director.state, RunDirector.State.FIGHT, "the number keys do not end a fight")
	check(director.run.owned.is_empty(), "and take no implant")
	check_eq(director.run.current().number, RunPlanner.FIRST_FLOOR, "the floor did not change")
	return true


## Random keys for a minute of frames: restarts, pauses, implant keys, the debug
## panel, attacks and movement in any order.
func test_random_keys_never_break_the_run() -> bool:
	if not await start_run(SEED):
		return true
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	var holds: Array[StringName] = [
		&"move_left", &"move_right", &"move_up", &"move_down", &"melee", &"shoot", &"dash",
	]
	var taps: Array[StringName] = [
		&"choose_1", &"choose_2", &"choose_3", &"debug_toggle", &"restart", &"new_run", &"pause",
	]
	var problem := ""
	var restarts := 0
	var floors_seen: Dictionary[int, bool] = {}
	var paused_frames := 0
	var scene_id := main.get_instance_id()
	for frame in 3600:
		if frame % 5 == 0:
			for action in holds:
				if rng.randf() < 0.4:
					press(action)
				else:
					release(action)
			move_mouse(Vector2(rng.randf_range(0.0, 1600.0), rng.randf_range(0.0, 900.0)))
		if rng.randf() < 0.02:
			var action := taps[rng.randi_range(0, taps.size() - 1)]
			press(action)
			release(action)
		# Do not sit in a pause forever.
		paused_frames = paused_frames + 1 if tree.paused else 0
		if paused_frames > 40:
			press(&"pause")
			release(&"pause")
		await frames(1)
		if not is_instance_valid(tree.current_scene):
			await frames(2)
		if not is_instance_valid(tree.current_scene):
			problem = "frame %d: there is no current scene" % frame
			break
		if tree.current_scene.get_instance_id() != scene_id:
			scene_id = tree.current_scene.get_instance_id()
			restarts += 1
			if not bind():
				problem = "frame %d: the restarted scene is incomplete" % frame
				break
		if director == null or director.run == null:
			continue
		floors_seen[director.run.current().number] = true
		# Keep the run going: the player cannot die, and now and then the floor is cleared.
		if not player.health.is_dead():
			player.health.heal(99.0)
		if frame % 240 == 120:
			for enemy in enemies():
				if enemy.is_active():
					kill(enemy)
		if problem == "":
			if tree.get_nodes_in_group(&"player").size() != 1:
				problem = "frame %d: %d players" % [frame, tree.get_nodes_in_group(&"player").size()]
			elif not player.global_position.is_finite() or not arena.get_bounds().grow(0.1).has_point(flat(player.global_position)):
				problem = "frame %d: the player is at %s, outside the room" % [frame, player.global_position]
			elif Engine.time_scale > 1.0:
				problem = "frame %d: time scale %s" % [frame, Engine.time_scale]
	_reset_input()
	if tree.paused:
		press(&"pause")
		release(&"pause")
	await frames(60)
	print("QA random keys: %d restarts, floors seen %s" % [restarts, floors_seen.keys()])
	check(problem == "", "random keys keep the run sane (%s)" % problem)
	check(restarts >= 3, "control: the run was restarted several times (%d)" % restarts)
	check(floors_seen.size() >= 2, "control: more than one floor was reached (%s)" % [floors_seen.keys()])
	check(not tree.paused, "the game is not left paused")
	check_near(Engine.time_scale, 1.0, "time runs at normal speed in the end")
	check(is_instance_valid(tree.current_scene), "a scene is running in the end")
	return true


## The implant cards can be clicked. A click that was already on its way from the
## fight must not pick a card: the cards take clicks only after a short guard.
func test_implant_is_picked_by_a_click_but_not_by_a_click_from_the_fight() -> bool:
	if not await start_run(SEED):
		return true
	await play_floor()
	check_eq(director.state, RunDirector.State.CHOOSING, "control: the implant choice is open")
	var offer := offer_ids()
	check(not overlay.choice.is_accepting_clicks(), "the cards do not take clicks in the first moment")
	var second := overlay.choice.get_card(1)
	move_mouse(second.get_global_rect().get_center())
	await frames(1)
	await tap(&"melee", 1)
	await frames(2)
	check_eq(director.state, RunDirector.State.CHOOSING, "a left click right after the fight does not pick a card")
	check(director.run.owned.is_empty(), "nothing was taken by it")
	for i in 60:
		if overlay.choice.is_accepting_clicks():
			break
		await frames(1)
	check(overlay.choice.is_accepting_clicks(), "the cards take clicks after the guard")
	move_mouse(second.get_global_rect().get_center())
	await frames(1)
	await tap(&"melee", 1)
	for i in 30:
		if director.state == RunDirector.State.FIGHT:
			break
		await frames(1)
	check_eq(director.state, RunDirector.State.FIGHT, "a click on a card takes it and starts the next floor")
	check(director.run.owned.has(offer[1]), "the clicked card is the one that was taken (`%s`)" % offer[1])
	check_eq(director.run.owned.size(), 1, "one implant was taken")
	# The click that took the card must not also be a swing on the new floor.
	var swings := [0]
	listen(melee.swing_started, func() -> void: swings[0] += 1)
	await physics_frames(10)
	check_eq(swings[0], 0, "the click that picked the card does not swing on the next floor")
	return true


# --- shots that outlive the floor ---------------------------------------------

func _projectiles() -> Array[EnemyProjectile]:
	var out: Array[EnemyProjectile] = []
	for node in tree.get_nodes_in_group(EnemyProjectile.GROUP):
		if node is EnemyProjectile and not node.is_queued_for_deletion():
			out.append(node)
	return out


## Pillar "damage is always deserved": once the floor is cleared and the player is
## frozen for the implant choice, a projectile that is still in the air must not hit.
func test_projectile_in_flight_does_not_hit_the_player_during_the_implant_choice() -> bool:
	return await _projectile_scenario(false)


## The same with one hp left: the run must not end on the choice screen.
func test_projectile_in_flight_does_not_kill_the_player_during_the_implant_choice() -> bool:
	return await _projectile_scenario(true)


func _projectile_scenario(last_hp: bool) -> bool:
	if not await start_run(SEED):
		return true
	# Go down to the first floor whose last wave has a shooter.
	var shooter: Shooter = null
	for step in RunPlanner.floor_count() - 1:
		var last_wave: Array = director.run.current().waves.back()
		if last_wave.has(RunPlanner.SHOOTER):
			break
		await play_floor()
		if director.state != RunDirector.State.CHOOSING or not await take_first_implant():
			failures.append("could not get to a floor with a shooter in its last wave")
			return true
	# Clear the floor down to one active shooter of the last wave.
	for tick in FLOOR_TICK_LIMIT:
		player.health.heal(99.0)
		var active: Array[Enemy] = []
		for enemy in enemies():
			if enemy.is_active():
				active.append(enemy)
		var whole_last_wave_is_up := waves.wave_index == waves.wave_count - 1 and active.size() == enemies().size()
		for enemy in active:
			if whole_last_wave_is_up and enemy is Shooter and shooter == null:
				shooter = enemy
			elif enemy != shooter:
				kill(enemy)
		if shooter != null and waves.alive_count() == 1:
			break
		await physics_frames(1)
	if shooter == null or waves.alive_count() != 1:
		failures.append("could not get the floor down to one shooter (floor %s, wave %d/%d, alive %d, shooter %s, state %s)" % [director.run.current().describe(), waves.wave_index + 1, waves.wave_count, waves.alive_count(), shooter, director.state])
		return true

	# Stand as far from the shooter as the room allows, in its sight, and wait for the shot.
	var best := player.global_position
	var best_distance := 0.0
	var bounds := arena.get_bounds().grow(-1.0)
	for ix in 12:
		for iz in 8:
			var point := Vector3(
				lerpf(bounds.position.x, bounds.end.x, ix / 11.0), 0.0,
				lerpf(bounds.position.y, bounds.end.y, iz / 7.0)
			)
			var local := arena.to_local(point)
			if not arena.layout.is_free(Vector2(local.x, local.z), BODY_RADIUS + 0.2):
				continue
			var distance := flat(point).distance_to(flat(shooter.global_position))
			if distance > best_distance and shooter.has_clear_line(point):
				best_distance = distance
				best = point
	await place_player(best.x, best.z)
	var fired := false
	for tick in 600:
		player.health.heal(99.0)
		if not _projectiles().is_empty():
			fired = true
			break
		# Stay where the shot is long: the shooter walks, the player follows the far spot.
		await physics_frames(1)
	check(fired, "control: the shooter fired")
	if not fired:
		return true
	var projectile := _projectiles()[0]
	var flight := flat(projectile.global_position).distance_to(flat(player.global_position))
	if last_hp:
		player.health.apply_hit(HitInfo.make(player.health.hp - 1.0, HitInfo.KIND_AREA))
		check_near(player.health.hp, 1.0, "control: the player has one hp left")
	kill(shooter)
	var hits_while_choosing := [0]
	var hits_before := [0]
	listen(Events.player_hit, func(_hit: HitInfo) -> void:
		if director.state == RunDirector.State.CHOOSING:
			hits_while_choosing[0] += 1
		else:
			hits_before[0] += 1)
	var chose_at := -1
	var projectile_alive_at_choice := false
	for tick in 240:
		await physics_frames(1)
		if director.state == RunDirector.State.CHOOSING and chose_at < 0:
			chose_at = tick
			projectile_alive_at_choice = not _projectiles().is_empty()
	check(chose_at >= 0, "control: the implant choice opened")
	check(not projectile_alive_at_choice, "enemy shots are removed when the floor is cleared (the shot had %.1f m to fly)" % flight)
	check(not player.control_enabled, "control: the player cannot move during the choice")
	check_eq(hits_while_choosing[0], 0, "a projectile still in the air does not hit the player who is choosing an implant")
	check(not player.health.is_dead(), "the player is alive on the choice screen")
	check(director.state != RunDirector.State.DEAD, "the run does not end on the choice screen (state %s)" % director.state)
	return true
