## Stages 2 and 3 acceptance: the run can be lost, the death screen tells what
## happened, and R / N start the right run. Real main scene, no help for the player.
## Rules: docs/features/run/design.md (rules 8, 9 and the edge cases).
extends "res://tests/qa/run_case.gd"

const SEED := 161803
## Game ticks a player who does nothing may survive before the test gives up (3 minutes).
const DEATH_TICK_LIMIT := 10800


func _first_wave_text() -> String:
	var parts: Array[String] = []
	for enemy in enemies():
		parts.append("%s@%s" % [kind_of(enemy), _point_text(enemy.global_position)])
	return ", ".join(parts)


func _wait_for_death() -> bool:
	for tick in DEATH_TICK_LIMIT:
		if director.state == RunDirector.State.DEAD:
			return true
		await physics_frames(1)
	failures.append("a player who does nothing was still alive after %d ticks (hp %s, floor %d, wave %d/%d, alive %d)" % [
		DEATH_TICK_LIMIT, player.health.hp, director.run.current().number, waves.wave_index + 1, waves.wave_count, waves.alive_count(),
	])
	return false


func test_standing_player_dies_and_the_death_screen_tells_why() -> bool:
	if not await start_run(SEED):
		return true
	var killer_names: Array[String] = []
	listen(Events.player_died, func(hit: HitInfo) -> void:
		if is_instance_valid(hit.source):
			killer_names.append(String(hit.source.get(&"display_name"))))
	var deaths := [0]
	listen(Events.player_died, func(_hit: HitInfo) -> void: deaths[0] += 1)
	if not await _wait_for_death():
		return true
	check(player.health.is_dead(), "the player is dead")
	check_eq(deaths[0], 1, "player_died was emitted once")
	check_eq(director.run.current().number, RunPlanner.FIRST_FLOOR, "the player died on floor 50")
	check(end_screen_open(), "rule 8: the death screen is shown")
	check(not choice_open(), "and nothing else is in its way")
	var text := end_screen_text()
	check(text.contains("ТЫ УБИТ"), "it says the player was killed, got `%s`" % text)
	check_eq(end_screen_stat("Этаж"), str(RunPlanner.FIRST_FLOOR), "rule 8: it names the floor")
	check_eq(end_screen_stat("Сид забега"), str(SEED), "rule 8: it names the seed")
	check_eq(killer_names.size(), 1, "control: the lethal hit had an attacker")
	if killer_names.size() == 1:
		check(not killer_names[0].is_empty(), "the attacker has a display name")
		check_eq(end_screen_stat("Убил"), killer_names[0], "rule 8: it names the killer")
	var lines := text.split("\n")
	check(lines.has("R") and lines.has("N"), "it offers the same seed (R) and a new run (N)")
	check_eq(hud_health().x, 0, "the HUD shows no health left")

	# Edge case: once the player is dead the enemies stop and nothing more happens.
	check(not loadout.enabled or not player.control_enabled, "the dead player cannot act")
	var places: Array[Vector3] = []
	await physics_frames(60)
	for enemy in enemies():
		places.append(enemy.global_position)
	await physics_frames(60)
	var moved := 0.0
	var index := 0
	for enemy in enemies():
		if index < places.size():
			moved = maxf(moved, enemy.global_position.distance_to(places[index]))
		index += 1
	check(moved < 0.05, "edge case: the enemies stand still after the player died (moved %s m)" % moved)
	check_eq(director.state, RunDirector.State.DEAD, "the run stays dead")
	check_eq(deaths[0], 1, "the player does not die twice")
	await frames(30)
	check_near(Engine.time_scale, 1.0, "time runs at normal speed on the death screen")
	return true


func test_r_repeats_the_seed_and_n_starts_another() -> bool:
	if not await start_run(SEED):
		return true
	var first_room := director.run.current().describe()
	var first_wave := _first_wave_text()
	check(not first_wave.is_empty(), "control: the first wave is on the floor")
	var first_scene := main

	if not await _wait_for_death():
		return true
	await tap(&"restart")
	await frames(4)
	check(not is_instance_valid(first_scene), "R removed the old scene")
	if not bind():
		return true
	check_eq(director.run.run_seed, SEED, "rule 8: R repeats the same seed")
	check_eq(director.state, RunDirector.State.FIGHT, "the new run is fighting")
	check_eq(director.run.current().number, RunPlanner.FIRST_FLOOR, "it starts on floor 50")
	check_eq(director.run.current().describe(), first_room, "with the same first room and waves")
	check_eq(_first_wave_text(), first_wave, "and the same enemies at the same spawn points")
	check_near(player.health.hp, player.health.max_hp, "the new player is at full hp")
	check(not end_screen_open(), "the death screen is gone")
	check_eq(tree.get_nodes_in_group(&"player").size(), 1, "there is one player")

	# Rule 9: R in the middle of a fight also repeats the seed.
	await physics_frames(30)
	await tap(&"restart")
	await frames(4)
	if not bind():
		return true
	check_eq(director.run.run_seed, SEED, "rule 9: R during the run repeats the same seed")
	check_eq(_first_wave_text(), first_wave, "rule 9: with the same first wave")

	await tap(&"new_run")
	await frames(4)
	if not bind():
		return true
	check(director.run.run_seed != SEED, "rule 8: N starts a run with another seed (%d)" % director.run.run_seed)
	check(director.run.run_seed >= 100000 and director.run.run_seed <= 999999, "the new seed has six digits")
	check_eq(director.run.current().number, RunPlanner.FIRST_FLOOR, "the new run starts on floor 50")
	return true


func test_restart_keeps_tuning_and_drops_implants() -> bool:
	if not await start_run(SEED):
		return true
	var speed_row := hud.get_spin_box(&"player/speed")
	if speed_row == null:
		failures.append("the debug HUD has no row for player/speed")
		return true
	speed_row.value = 6.5
	await play_floor()
	if director.state != RunDirector.State.CHOOSING:
		failures.append("floor 50 did not end with the implant choice")
		return true
	var picked := offer_ids()[0]
	var implant := ImplantDb.find(picked)
	if not await take_first_implant():
		return true
	check(director.run.owned.has(picked), "control: an implant was taken")
	var modified: Array[StringName] = []
	for modifier in implant.modifiers:
		modified.append(modifier["key"])
		check(Tuning.has_modifiers(modifier["key"]), "control: `%s` is modified by the implant" % modifier["key"])

	# Edge case: restart during the next floor (R), then again from the death screen.
	await tap(&"restart")
	await frames(4)
	if not bind():
		return true
	check(director.run.owned.is_empty(), "rule 9: the restarted run has no implants")
	for key in modified:
		check(not Tuning.has_modifiers(key), "the implant's modifier of `%s` is gone after the restart" % key)
		check_near(Tuning.f(key, 0.0), Tuning.base(key, 0.0), "`%s` is back to its base value" % key)
	check_near(Tuning.base(&"player/speed", 0.0), 6.5, "edge case: the value set in the debug HUD survives the restart")
	check_near(tuned(&"player/speed"), 6.5, "and is the value the game uses")

	if not await _wait_for_death():
		return true
	check_near(Tuning.base(&"player/speed", 0.0), 6.5, "edge case: the value set in the debug HUD survives death")
	await tap(&"restart")
	await frames(4)
	if not bind():
		return true
	check_near(tuned(&"player/speed"), 6.5, "and the restart from the death screen")
	return true


func test_restart_during_the_implant_choice() -> bool:
	if not await start_run(SEED):
		return true
	await play_floor()
	check_eq(director.state, RunDirector.State.CHOOSING, "control: the implant choice is open")
	await tap(&"restart")
	await frames(4)
	if not bind():
		return true
	check_eq(director.run.run_seed, SEED, "edge case: restart during the choice repeats the seed")
	check_eq(director.run.current().number, RunPlanner.FIRST_FLOOR, "from floor 50")
	check(director.run.owned.is_empty(), "without implants")
	check_eq(director.state, RunDirector.State.FIGHT, "and the fight is on")
	check(not choice_open(), "the choice panel is gone")
	check(player.control_enabled, "the player can move")
	return true


## Stage 2 criterion: a room with all three archetypes can be lost.
func test_floor_with_all_three_archetypes_kills_a_standing_player() -> bool:
	if not await start_run(SEED):
		return true
	# The debug entry of the game (command line floor=NN): a floor that has a heavy.
	var floor_number := 44
	director.begin(SEED, floor_number)
	await physics_frames(2)
	var kinds: Dictionary[String, bool] = {}
	var attackers: Dictionary[String, bool] = {}
	listen(Events.player_hit, func(hit: HitInfo) -> void:
		if is_instance_valid(hit.source):
			attackers[kind_of(hit.source)] = true)
	for tick in DEATH_TICK_LIMIT:
		if director.state == RunDirector.State.DEAD:
			break
		for enemy in enemies():
			kinds[kind_of(enemy)] = true
		await physics_frames(1)
	check_eq(director.state, RunDirector.State.DEAD, "a player who does nothing dies on floor %d" % floor_number)
	check(kinds.has("Raider") and kinds.has("Shooter"), "control: raiders and shooters were on the floor (%s)" % [kinds.keys()])
	check(not attackers.is_empty(), "the damage came from enemy attacks (%s)" % [attackers.keys()])
	check_eq(end_screen_stat("Этаж"), str(floor_number), "the death screen names the floor")
	check(is_inside_room(player.global_position), "rule 5: the dead player was not pushed out of the room")
	return true


## Edge case: the player and the last enemy die at the same moment - it is a death.
func test_player_and_last_enemy_dying_together_is_a_death() -> bool:
	for player_first: bool in [true, false]:
		if not await start_run(SEED):
			return true
		# Leave one enemy of the last wave alive.
		var last: Enemy = null
		for tick in FLOOR_TICK_LIMIT:
			player.health.heal(99.0)
			var active: Array[Enemy] = []
			for enemy in enemies():
				if enemy.is_active():
					active.append(enemy)
			if waves.wave_index == waves.wave_count - 1 and active.size() == enemies().size() and not active.is_empty():
				for index in range(1, active.size()):
					kill(active[index])
				last = active[0]
				break
			for enemy in active:
				kill(enemy)
			await physics_frames(1)
		if last == null:
			failures.append("could not get the floor down to one enemy")
			return true
		await physics_frames(2)
		check_eq(waves.alive_count(), 1, "control: one enemy is left")
		if player_first:
			player_hit(99.0)
			kill(last)
		else:
			kill(last)
			player_hit(99.0)
		check(player.health.is_dead(), "control: the player is dead")
		await physics_frames(ticks_for(tuned(&"wave/clear_beat")) * 3)
		var order := "player first" if player_first else "enemy first"
		check_eq(director.state, RunDirector.State.DEAD, "edge case (%s): it counts as the player's death" % order)
		check(end_screen_open() and end_screen_text().contains("ТЫ УБИТ"), "edge case (%s): the death screen is shown" % order)
		check(not choice_open(), "edge case (%s): and the implant choice is not" % order)
		check(director.current_offer().is_empty(), "edge case (%s): no implants are offered" % order)
		await stop_game()
	return true


## Implants show in the game HUD and are gone, with their numbers, after R and N.
func test_implants_show_in_the_hud_and_are_dropped_by_r_and_n() -> bool:
	if not await start_run(SEED):
		return true
	var ids: Array[StringName] = [&"extended_mag", &"subdermal", &"second_wind", &"blade_dash"]
	for restart_action: StringName in [&"restart", &"new_run"]:
		await frames(2)
		check_eq(hud_health(), Vector2i(6, 6), "%s: the HUD starts at 6 of 6 hp" % restart_action)
		check_eq(hud_ammo(), Vector2i(6, 6), "%s: 6 of 6 rounds" % restart_action)
		var dash_bar := overlay.hud.get_dash_bar()
		check_eq(Vector2i(dash_bar.current, dash_bar.maximum), Vector2i(1, 1), "%s: and one dash" % restart_action)
		for id in ids:
			check(director.run.take(id), "control: `%s` was taken" % id)
		await physics_frames(3)
		await frames(2)
		check_eq(hud_health(), Vector2i(8, 8), "with the implants the HUD shows 8 of 8 hp")
		check_eq(hud_ammo(), Vector2i(6, 9), "6 of 9 rounds")
		check_eq(Vector2i(dash_bar.current, dash_bar.maximum), Vector2i(2, 2), "and two dashes")
		check(Tuning.has_modifiers(&"dash/damage"), "control: the dash implant is in Tuning")

		await tap(restart_action)
		await frames(4)
		if not bind():
			return true
		check(director.run.owned.is_empty(), "%s: the new run has no implants" % restart_action)
		for key: StringName in [&"gun/ammo_max", &"player/max_hp", &"player/dash_charges", &"dash/damage"]:
			check(not Tuning.has_modifiers(key), "%s: `%s` is not modified any more" % [restart_action, key])
		check_near(player.health.max_hp, 6.0, "%s: six hp at most" % restart_action)
		check_eq(gun.max_ammo(), 6, "%s: six rounds at most" % restart_action)
		check_eq(player.get_max_dash_charges(), 1, "%s: one dash charge" % restart_action)
	await frames(2)
	check_eq(hud_health(), Vector2i(6, 6), "after N the HUD is back to 6 of 6 hp")
	check_eq(hud_ammo(), Vector2i(6, 6), "6 of 6 rounds")
	var bar := overlay.hud.get_dash_bar()
	check_eq(Vector2i(bar.current, bar.maximum), Vector2i(1, 1), "and one dash")
	return true
