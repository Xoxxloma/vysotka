## Stage 2 acceptance: hit-stop and pause never leave the game slowed or frozen.
## Real run scene; hits and key presses are real. Waits are in rendered frames,
## because game ticks crawl while time is slowed.
extends "res://tests/qa/run_case.gd"

const SEED := 271828
## Longer than the longest hit-stop (feel/hit_stop_max 0.2 s is 12 frames).
const SETTLE_FRAMES := 40


func _time_is_normal() -> bool:
	return is_equal_approx(Engine.time_scale, 1.0)


func _keep_alive(frame_count: int) -> void:
	for i in frame_count:
		player.health.heal(99.0)
		await frames(1)


func test_hit_stop_slows_time_and_gives_it_back() -> bool:
	if not await start_run(SEED):
		return true
	check(_time_is_normal(), "control: time is normal at the start")
	check(player_hit(1.0), "control: the player took a hit")
	check(Engine.time_scale < 1.0, "control: a hit on the player starts a hit-stop (time scale %s)" % Engine.time_scale)
	await _keep_alive(SETTLE_FRAMES)
	check(_time_is_normal(), "time is back to normal after the hit-stop")

	# A request far beyond the cap ends at the cap.
	Events.hit_stop_requested.emit(1000.0)
	check(Engine.time_scale < 1.0, "control: a requested hit-stop slows time")
	await _keep_alive(SETTLE_FRAMES)
	check(_time_is_normal(), "a hit-stop of 1000 s is cut at feel/hit_stop_max")

	# A burst of overlapping requests does not add up beyond the cap either.
	for i in 30:
		Events.hit_stop_requested.emit(0.15)
		player.health.heal(99.0)
		await frames(1)
	await _keep_alive(SETTLE_FRAMES)
	check(_time_is_normal(), "overlapping hit-stops end too")
	return true


func test_time_is_normal_after_a_whole_fight() -> bool:
	if not await start_run(SEED):
		return true
	# Fight for real for ten seconds: swing and shoot at whatever is near, take hits.
	var camera := tree.root.get_camera_3d()
	var slowed_frames := 0
	for frame in 600:
		player.health.heal(99.0)
		var nearest: Enemy = null
		for enemy in enemies():
			if nearest == null or enemy.global_position.distance_to(player.global_position) < nearest.global_position.distance_to(player.global_position):
				nearest = enemy
		if nearest != null:
			move_mouse(camera.unproject_position(nearest.global_position))
		if frame % 8 == 0:
			press(&"melee")
			press(&"shoot")
		if frame % 8 == 4:
			release(&"melee")
			release(&"shoot")
		await frames(1)
		if Engine.time_scale < 1.0:
			slowed_frames += 1
	release_all()
	check(slowed_frames > 0, "control: the fight had hit-stops (%d slowed frames)" % slowed_frames)
	check(slowed_frames < 300, "the fight was not slowed most of the time (%d of 600 frames)" % slowed_frames)
	for enemy in enemies():
		kill(enemy)
	await _keep_alive(SETTLE_FRAMES)
	check(_time_is_normal(), "time is normal after the fight")
	return true


func test_restart_and_scene_removal_during_a_hit_stop() -> bool:
	if not await start_run(SEED):
		return true
	Events.hit_stop_requested.emit(0.2)
	check(Engine.time_scale < 1.0, "control: time is slowed")
	await tap(&"restart", 1)
	await frames(4)
	check(_time_is_normal(), "a restart in the middle of a hit-stop gives time back")
	if not bind():
		return true
	check_eq(director.state, RunDirector.State.FIGHT, "the restarted run is fighting")

	Events.hit_stop_requested.emit(0.2)
	check(Engine.time_scale < 1.0, "control: time is slowed again")
	await stop_game()
	check(_time_is_normal(), "removing the scene in the middle of a hit-stop gives time back")
	return true


func test_death_during_a_hit_stop() -> bool:
	if not await start_run(SEED):
		return true
	check(player_hit(99.0), "control: the lethal hit landed")
	check(player.health.is_dead(), "control: the player is dead")
	await frames(SETTLE_FRAMES)
	check_eq(director.state, RunDirector.State.DEAD, "the run is over")
	check(_time_is_normal(), "time is normal on the death screen")
	await tap(&"restart")
	await frames(4)
	check(_time_is_normal(), "and after the restart from it")
	return true


# --- pause ---------------------------------------------------------------------

func test_pause_during_a_hit_stop() -> bool:
	if not await start_run(SEED):
		return true
	Events.hit_stop_requested.emit(0.2)
	check(Engine.time_scale < 1.0, "control: time is slowed")
	await tap(&"pause", 1)
	await frames(2)
	check(tree.paused, "Esc pauses the game during a hit-stop")
	var frozen_at := player.global_position
	var enemy_places: Array[Vector3] = []
	for enemy in enemies():
		enemy_places.append(enemy.global_position)
	press(&"move_right")
	await frames(SETTLE_FRAMES)
	release(&"move_right")
	check(_time_is_normal(), "the hit-stop ends while the game is paused")
	check(tree.paused, "the pause holds")
	check(player.global_position.distance_to(frozen_at) < 0.001, "the player does not move while paused")
	var index := 0
	var enemies_moved := false
	for enemy in enemies():
		if index < enemy_places.size() and enemy.global_position.distance_to(enemy_places[index]) > 0.001:
			enemies_moved = true
		index += 1
	check(not enemies_moved, "the enemies do not move while paused")

	await tap(&"pause", 1)
	await frames(2)
	check(not tree.paused, "Esc resumes the game")
	check(_time_is_normal(), "time is normal after the pause")
	check_eq(director.state, RunDirector.State.FIGHT, "the fight goes on")
	press(&"move_right")
	for i in 20:
		player.health.heal(99.0)
		await physics_frames(1)
	release_all()
	check(player.global_position.x > frozen_at.x + 0.5, "the move keys work after the pause")
	return true


func test_pause_during_the_implant_choice() -> bool:
	if not await start_run(SEED):
		return true
	await play_floor()
	check_eq(director.state, RunDirector.State.CHOOSING, "control: the implant choice is open")
	var offer := offer_ids()
	await tap(&"pause", 1)
	await frames(2)
	check(tree.paused, "Esc pauses the game during the choice")
	await tap(&"choose_1")
	await frames(4)
	check_eq(director.state, RunDirector.State.CHOOSING, "a number key does not pick an implant while paused")
	check(director.run.owned.is_empty(), "nothing was taken while paused")

	await tap(&"pause", 1)
	await frames(2)
	check(not tree.paused, "Esc resumes the game")
	check_eq(director.state, RunDirector.State.CHOOSING, "the choice is still open")
	check(choice_open(), "the choice panel is still shown")
	check_eq(offer_ids(), offer, "the offer did not change")
	if not await take_first_implant():
		return true
	check(director.run.owned.has(offer[0]), "choose_1 takes the first implant after the pause")
	check_eq(director.run.current().number, RunPlanner.FIRST_FLOOR - 1, "the next floor starts")
	check(player.control_enabled, "the player can move on the next floor")
	check(_time_is_normal(), "time is normal")
	return true


func test_restart_and_new_run_from_the_pause_leave_nothing_frozen() -> bool:
	if not await start_run(SEED):
		return true
	for action: StringName in [&"restart", &"new_run"]:
		var old_scene := main
		await tap(&"pause", 1)
		await frames(2)
		check(tree.paused, "control: the game is paused before %s" % action)
		await tap(action)
		await frames(6)
		check(not is_instance_valid(old_scene), "%s on the pause screen reloads the run" % action)
		check(not tree.paused, "%s from the pause does not leave the tree paused" % action)
		if not bind():
			return true
		if action == &"restart":
			check_eq(director.run.run_seed, SEED, "R from the pause repeats the seed")
		else:
			check(director.run.run_seed != SEED, "N from the pause starts another seed")
		check_eq(director.state, RunDirector.State.FIGHT, "the new run is fighting after %s" % action)
		check_eq(director.run.current().number, RunPlanner.FIRST_FLOOR, "from floor 50")
		var from := player.global_position
		press(&"move_right")
		for i in 20:
			player.health.heal(99.0)
			await physics_frames(1)
		release_all()
		check(player.global_position.x > from.x + 0.5, "the game is not frozen after %s" % action)
		check(_time_is_normal(), "time is normal after %s" % action)
	return true


func test_scene_removed_while_paused_unpauses_the_tree() -> bool:
	if not await start_run(SEED):
		return true
	await tap(&"pause", 1)
	await frames(2)
	check(tree.paused, "control: the game is paused")
	await stop_game()
	check(not tree.paused, "removing a paused scene unpauses the tree")
	return true
