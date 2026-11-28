## Stage 3 acceptance: the run from floor 50 to 41 on the real main scene.
## Rules: docs/features/run/design.md and docs/features/implants/design.md.
extends "res://tests/qa/run_case.gd"

const SEED_A := 271828
const SEED_B := 314159

## Traces of finished runs by seed, shared by the tests of this file so a run is
## not played more often than needed.
var _traces: Dictionary[int, Array] = {}


## Plays a whole run with `run_seed` and returns one record per floor. Checks the
## rules that must hold on every floor on the way.
func _play_run(run_seed: int, strict: bool) -> Array:
	var trace: Array = []
	if not await start_run(run_seed):
		return trace
	check_eq(director.run.run_seed, run_seed, "the run uses the pending seed")
	var owned_before: Array[StringName] = []
	for step in RunPlanner.floor_count():
		var floor_number := RunPlanner.FIRST_FLOOR - step
		if strict:
			check_eq(director.run.current().number, floor_number, "floors go down one by one")
			check(floor_text().begins_with("ЭТАЖ %d" % floor_number), "the HUD names floor %d, got `%s`" % [floor_number, floor_text()])
			check_eq(hud_health(), Vector2i(ceili(player.health.hp), ceili(player.health.max_hp)), "floor %d: the HUD shows the health of the player" % floor_number)
			check_eq(hud_ammo(), Vector2i(gun.ammo, gun.max_ammo()), "floor %d: the HUD shows the magazine" % floor_number)
			check(is_inside_room(player.global_position), "floor %d: the player starts inside the room" % floor_number)
			check_eq(tree.get_nodes_in_group(&"player").size(), 1, "floor %d: there is one player" % floor_number)
		var hp_at_start := player.health.hp
		var ammo_at_start := gun.ammo
		var record: Dictionary = await play_floor()
		if strict:
			check_near(player.health.hp, hp_at_start, "floor %d: an untouched player keeps its hp" % floor_number)
			check_eq(gun.ammo, ammo_at_start, "floor %d: an unused gun keeps its ammo" % floor_number)
			check((record["spawn_problems"] as Array).is_empty(), "floor %d: every enemy appears on free floor away from the player %s" % [floor_number, record["spawn_problems"]])
			var planned := director.run.current().enemy_count()
			check(record["kills"] >= planned, "floor %d: every planned enemy came and died (%d of %d)" % [floor_number, record["kills"], planned])
		if floor_number == RunPlanner.LAST_FLOOR:
			record["offer"] = []
			trace.append(record)
			break
		if director.state != RunDirector.State.CHOOSING:
			failures.append("floor %d ended in state %s, expected the implant choice" % [floor_number, director.state])
			return trace
		var offer := offer_ids()
		record["offer"] = offer.map(func(id: StringName) -> String: return String(id))
		trace.append(record)
		if strict:
			check_eq(offer.size(), 3, "floor %d: three implants are offered" % floor_number)
			var distinct: Dictionary[StringName, bool] = {}
			for id in offer:
				distinct[id] = true
				check(not owned_before.has(id), "floor %d: `%s` is not offered again after it was taken" % [floor_number, id])
			check_eq(distinct.size(), offer.size(), "floor %d: the offered implants are different" % floor_number)
			check(choice_open(), "floor %d: the choice panel is shown" % floor_number)
			check_eq(overlay.choice.card_count(), offer.size(), "floor %d: one card per offered implant" % floor_number)
			for index in offer.size():
				check(overlay.choice.get_card_text(index).contains(ImplantDb.find(offer[index]).title), "floor %d: card %d names its implant" % [floor_number, index + 1])
			check(not player.control_enabled, "floor %d: the player stands still while choosing" % floor_number)
		# Rule 6: hp and ammo cross the stairs as they are; rule 7 of implants: more max hp heals by the same amount.
		var hp := player.health.hp
		var max_hp := player.health.max_hp
		var ammo := gun.ammo
		var picked := offer[0]
		if not await take_first_implant():
			return trace
		owned_before.append(picked)
		if strict:
			check(director.run.owned.has(picked), "floor %d: choose_1 took the first implant `%s`" % [floor_number, picked])
			check_eq(director.run.owned.size(), step + 1, "floor %d: one implant per floor" % floor_number)
			check_near(player.health.hp, hp + (player.health.max_hp - max_hp), "floor %d -> %d: hp is carried over" % [floor_number, floor_number - 1])
			check_eq(gun.ammo, mini(ammo, gun.max_ammo()), "floor %d -> %d: ammo is carried over" % [floor_number, floor_number - 1])
			var implant := ImplantDb.find(picked)
			for modifier in implant.modifiers:
				var key: StringName = modifier["key"]
				check(Tuning.has_modifiers(key), "implant `%s`: its modifier of `%s` is in Tuning" % [picked, key])
			check(not choice_open(), "the choice panel closes after the pick")
	return trace


func _trace_of(run_seed: int) -> Array:
	if not _traces.has(run_seed):
		_traces[run_seed] = await _play_run(run_seed, false)
		await stop_game()
	return _traces[run_seed]


func test_run_plays_from_floor_50_to_victory() -> bool:
	var nodes_before := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var orphans_before := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var trace := await _play_run(SEED_A, true)
	_traces[SEED_A] = trace
	check_eq(trace.size(), RunPlanner.floor_count(), "ten floors were played")
	check_eq(director.state, RunDirector.State.VICTORY, "rule 7: clearing floor 41 wins the run")
	if director.state != RunDirector.State.VICTORY:
		return true
	var text := end_screen_text()
	check(end_screen_open(), "the victory screen is shown")
	check(text.contains("ПОБЕДА"), "it says victory, got `%s`" % text)
	check_eq(end_screen_stat("Сид забега"), str(SEED_A), "it names the seed")
	check(not end_screen_stat("Время боя").is_empty(), "it shows the time")
	check_eq(end_screen_stat("Этаж"), str(RunPlanner.LAST_FLOOR), "it names floor 41")
	for id: StringName in director.run.owned:
		check(text.contains(ImplantDb.find(id).title), "it lists the implant `%s`" % id)
	var summary := director.summary()
	check_eq(summary["floor"], RunPlanner.LAST_FLOOR, "the summary ends on floor 41")
	check_eq((summary["implants"] as Array).size(), RunPlanner.floor_count() - 1, "nine implants were taken")
	check(not player.health.is_dead(), "the player is alive")
	await frames(30)
	check_near(Engine.time_scale, 1.0, "time runs at normal speed on the victory screen")

	# Nothing of the run is left behind once the scene is gone.
	await stop_game()
	check_near(Engine.time_scale, 1.0, "time runs at normal speed after the scene is removed")
	check_eq(Performance.get_monitor(Performance.OBJECT_NODE_COUNT), nodes_before, "no node of the run outlives its scene")
	check_eq(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), orphans_before, "no orphan node is left")
	check_eq(tree.get_nodes_in_group(&"enemies").size(), 0, "no enemy is left")
	check_eq(tree.get_nodes_in_group(&"enemy_projectiles").size(), 0, "no projectile is left")
	return true


func test_same_seed_gives_the_same_run_twice() -> bool:
	var first: Array = await _trace_of(SEED_A)
	_traces.erase(SEED_A)
	var second: Array = await _trace_of(SEED_A)
	check_eq(first.size(), RunPlanner.floor_count(), "control: the first run has ten floors")
	check_eq(second.size(), RunPlanner.floor_count(), "control: the second run has ten floors")
	for index in mini(first.size(), second.size()):
		var a: Dictionary = first[index]
		var b: Dictionary = second[index]
		var floor_number: int = a["number"]
		check_eq(b["room"], a["room"], "floor %d: same room and waves" % floor_number)
		check_eq(b["obstacles"], a["obstacles"], "floor %d: same obstacles" % floor_number)
		check_eq(b["player_spawn"], a["player_spawn"], "floor %d: same player spawn" % floor_number)
		check_eq(var_to_str(b["waves"]), var_to_str(a["waves"]), "floor %d: same enemies at the same spawn points" % floor_number)
		check_eq(var_to_str(b["offer"]), var_to_str(a["offer"]), "floor %d: same implant offer" % floor_number)
	return true


func test_different_seeds_give_different_runs() -> bool:
	var first: Array = await _trace_of(SEED_A)
	var other: Array = await _trace_of(SEED_B)
	check_eq(other.size(), RunPlanner.floor_count(), "control: the other run has ten floors")
	var rooms_differ := 0
	var spawns_differ := 0
	var offers_differ := 0
	for index in mini(first.size(), other.size()):
		var a: Dictionary = first[index]
		var b: Dictionary = other[index]
		if a["room"] != b["room"]:
			rooms_differ += 1
		if var_to_str(a["waves"]) != var_to_str(b["waves"]):
			spawns_differ += 1
		if var_to_str(a["offer"]) != var_to_str(b["offer"]):
			offers_differ += 1
	check(rooms_differ >= 3, "another seed gives other rooms or waves (%d of 10 floors differ)" % rooms_differ)
	check(spawns_differ >= 3, "another seed gives other spawns (%d of 10 floors differ)" % spawns_differ)
	check(offers_differ >= 3, "another seed gives other implant offers (%d of 9 differ)" % offers_differ)
	return true


func test_run_rules_from_the_plan() -> bool:
	var trace: Array = await _trace_of(SEED_A)
	if trace.size() != RunPlanner.floor_count():
		failures.append("the run was not played to the end")
		return true
	var previous_room := ""
	var cost_of: Dictionary[String, int] = {"Raider": 1, "Shooter": 2, "Heavy": 4}
	var wave_counts: Dictionary[int, int] = {50: 2, 49: 2, 48: 2, 47: 3, 46: 3, 45: 3, 44: 3, 43: 3, 42: 3, 41: 1}
	for record: Dictionary in trace:
		var floor_number: int = record["number"]
		var room: String = (record["room"] as String).get_slice(" ", 1)
		check(room != previous_room, "rule 4: floor %d does not repeat the room of the floor above (%s)" % [floor_number, room])
		previous_room = room
		var kinds: Dictionary[String, int] = {}
		var cost := 0
		var spawned_waves: Array = record["waves"]
		check_eq(spawned_waves.size(), wave_counts[floor_number], "floor %d: the number of waves that really came" % floor_number)
		for wave: Array in spawned_waves:
			check(wave.size() <= RunPlanner.MAX_PER_WAVE, "floor %d: at most %d enemies in a wave" % [floor_number, RunPlanner.MAX_PER_WAVE])
			var shooters := 0
			for entry: String in wave:
				var kind := entry.get_slice("@", 0)
				kinds[kind] = kinds.get(kind, 0) + 1
				cost += cost_of.get(kind, 0)
				if kind == "Shooter":
					shooters += 1
			check(shooters <= RunPlanner.MAX_SHOOTERS_PER_WAVE, "floor %d: at most %d shooters in a wave" % [floor_number, RunPlanner.MAX_SHOOTERS_PER_WAVE])
		if floor_number > RunPlanner.LAST_FLOOR:
			check_eq(cost, record["budget"], "rule 10: the enemies that came on floor %d cost its budget" % floor_number)
			check_eq(record["budget"], RunPlanner.BUDGETS[RunPlanner.FIRST_FLOOR - floor_number], "floor %d has the budget of the planner's table" % floor_number)
		if floor_number <= 45 and floor_number > RunPlanner.LAST_FLOOR and not spawned_waves.is_empty():
			var last_wave: Array = spawned_waves.back()
			check(not last_wave.is_empty() and (last_wave[0] as String).begins_with("Heavy@"), "rule 10: from floor 45 the last wave starts with a heavy (floor %d: %s)" % [floor_number, last_wave])
		if floor_number == RunPlanner.LAST_FLOOR:
			print("QA floor 41 enemies: ", spawned_waves)
		if floor_number == RunPlanner.FIRST_FLOOR:
			check(room == "open", "rule 4: floor 50 is the open room, got `%s`" % room)
			check(not kinds.has("Shooter") and not kinds.has("Heavy"), "rule 10: floor 50 has raiders only, got %s" % [kinds])
		if floor_number > 47:
			check(not kinds.has("Heavy"), "rule 10: no heavy above floor 47 (floor %d has %s)" % [floor_number, kinds])
		if floor_number > 49:
			check(not kinds.has("Shooter"), "rule 10: no shooter above floor 49")
		if floor_number == RunPlanner.LAST_FLOOR:
			check(room == String(RoomTemplates.BOSS_ID), "rule 7: floor 41 is the boss arena, got `%s`" % room)
	return true
