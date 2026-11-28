## Stage 6 acceptance: the hunt on the real run scene, rule by rule.
## Rules: docs/features/hunt/design.md (numbers in the labels are rule numbers).
extends "res://tests/qa/hunt_case.gd"

const SEED := 271828
const FIGHT := RunDirector.State.FIGHT
const CHOOSING := RunDirector.State.CHOOSING


# --- rules 1 and 2: the meter ---------------------------------------------------

func test_the_meter_rises_with_time_and_ignores_what_the_player_does() -> bool:
	const FILL := 30.0
	if not await start_hunt(SEED, FILL, 5.0):
		return true
	check_eq(hunt.state, HuntDirector.State.RISING, "1: the hunt runs on floor 50")
	# The floor clock and the meter start together and take the same time steps.
	check_near(hunt.level, director.elapsed / FILL, "1: the level follows the time on the floor", 0.005)
	await physics_frames(90)
	check(hunt.level > 0.04, "1: the meter rises while enemies live (level %.3f)" % hunt.level)
	check_near(hunt.level, director.elapsed / FILL, "1: and it rises by the clock", 0.005)

	if not await burn_ammo_down_to(3):
		return true
	check_near(hunt.level, director.elapsed / FILL, "2: three shots do not move the meter", 0.005)
	for swing in 2:
		await tap(&"melee")
		await physics_frames(ticks_for(tuned(&"melee/cooldown")) + 2)
	check_near(hunt.level, director.elapsed / FILL, "2: swings do not move the meter", 0.005)
	await tap(&"dash")
	await physics_frames(30)
	check_near(hunt.level, director.elapsed / FILL, "2: a dash does not move the meter", 0.005)

	var first := enemies()[0]
	first.health.invulnerable = false
	check(kill(first), "control: one enemy is killed")
	await physics_frames(10)
	check_near(hunt.level, director.elapsed / FILL, "2: a kill does not move the meter", 0.005)

	check(kill_all() > 0, "control: the rest of the first wave is killed")
	await physics_frames(10)
	check_eq(waves.wave_index, 1, "control: the second wave is on the floor")
	check_near(hunt.level, director.elapsed / FILL, "1: the meter goes on through the change of waves", 0.005)

	kill_all()
	await physics_frames(2)
	var frozen := hunt.level
	await physics_frames(20)
	check_eq(director.state, FIGHT, "control: the clear beat is still running")
	check_near(hunt.level, frozen, "1: with nobody left alive the meter stands still", 0.0001)
	check_eq(said("call"), 0, "control: no loudspeaker called in this test")
	return true


## The numbers of the design note, untouched: only the enemies are kept quiet.
func test_with_the_designed_numbers_the_call_comes_at_14_s_and_the_wave_at_17_s() -> bool:
	presets[&"wave/spawn_telegraph"] = QUIET_TELEGRAPH
	watch_hunt()
	if not await start_run(SEED):
		return true
	check_near(tuned(&"hunt/enabled"), 1.0, "numbers: the hunt is on by default", 0.0001)
	check_near(tuned(&"hunt/fill_time"), 14.0, "numbers: hunt/fill_time", 0.0001)
	check_near(tuned(&"hunt/call_duration"), 3.0, "numbers: hunt/call_duration", 0.0001)
	check_near(tuned(&"hunt/wave_budget"), 2.0, "numbers: hunt/wave_budget", 0.0001)
	check_near(tuned(&"hunt/wave_growth"), 1.0, "numbers: hunt/wave_growth", 0.0001)
	var alive := waves.alive_count()
	if await wait_call(1000) == null:
		return true
	check_near(director.elapsed, 14.0, "the first call comes 14 s into the floor", 0.05)
	check_eq(waves.alive_count(), alive, "nobody came before it")
	if not await wait_call_end(300):
		return true
	check_near(director.elapsed, 17.0, "the wave comes 3 s later", 0.05)
	check_eq(waves.alive_count(), alive + 2, "two raiders on floor 50")
	check_eq(journal.size(), 2, "one call and one wave were announced (%s)" % [journal])
	check_eq(hunt.next_wave_budget(), 3, "the next wave on this floor is bigger by one")
	return true


# --- rules 3 and 4: loudspeakers and the call -----------------------------------

func test_a_full_meter_makes_one_of_two_wall_speakers_call() -> bool:
	const FILL := 1.0
	const CALL := 2.0
	if not await start_hunt(SEED, FILL, CALL):
		return true
	var all := speakers()
	check_eq(all.size(), 2, "3: two loudspeakers in the room")
	check_eq(loudspeakers_in_tree().size(), 2, "3: and no other loudspeaker in the scene")
	for speaker in all:
		check_eq(await _wall_problem(speaker), "", "3: loudspeaker at %s" % _point_text(speaker.global_position))
		check_eq(speaker_noise(speaker), "", "4: a loudspeaker is quiet before the meter is full")
	if all.size() != 2:
		return true
	check(calling() == null, "4: nobody calls while the meter fills")

	var speaker := await wait_call(200)
	if speaker == null:
		return true
	check_near(director.elapsed, FILL, "4: the call starts when hunt/fill_time has passed", 0.05)
	check_eq(journal, ["call:%d" % speaker_index(speaker)] as Array[String], "4: one call is announced")
	check(speaker.is_calling(), "4: the announced loudspeaker counts down")
	check((speaker.get_node(^"Bar") as Node3D).visible, "4: its countdown bar is shown")
	check((speaker.get_node(^"Light") as Node3D).visible, "4: its light is on")
	check_eq(speaker_noise(other_speaker(speaker)), "", "4: the other loudspeaker stays quiet")
	check_eq(hunt.state, HuntDirector.State.CALLING, "4: the hunt is in the call")
	var progress := speaker.call_progress()
	await physics_frames(30)
	check_near(speaker.call_progress(), progress + 30.0 / (CALL * 60.0), "4: the countdown runs by the clock", 0.02)
	check_near(hunt.level, 1.0, "4: the meter stays full during the call", 0.0001)
	check_eq(said("call"), 1, "4: the call is announced once")
	return true


## Plays two whole runs, which together go through every room of the pool, and
## looks at the loudspeakers of every floor.
func test_every_regular_floor_has_two_speakers_a_bullet_can_reach() -> bool:
	watch_hunt()
	var rooms: Dictionary[String, bool] = {}
	for run_seed: int in [SEED, 5001]:
		if not await start_run(run_seed):
			return true
		for step in RunPlanner.floor_count():
			var plan := director.run.current()
			var label := "seed %d floor %s" % [run_seed, plan.describe()]
			await physics_frames(3)
			if plan.is_boss:
				check_eq(loudspeakers_in_tree().size(), 0, "boss floor has no loudspeakers (%s)" % label)
				check_eq(hunt.state, HuntDirector.State.OFF, "boss floor has no hunt (%s)" % label)
				break
			rooms[String(plan.template_id)] = true
			check_eq(speakers().size(), 2, "3: two loudspeakers (%s)" % label)
			check_eq(loudspeakers_in_tree().size(), 2, "3: the loudspeakers of the floor above are gone (%s)" % label)
			for speaker in speakers():
				check_eq(await _wall_problem(speaker), "", "3: %s, loudspeaker at %s" % [label, _point_text(speaker.global_position)])
			check_eq(hunt.state, HuntDirector.State.RISING, "1: the hunt runs (%s)" % label)
			for enemy in enemies():
				check(not enemy is Snitch, "an arena of the first design has no snitch (%s)" % label)
			await play_floor()
			if director.state != CHOOSING:
				failures.append("%s did not end with an implant choice (state %s)" % [label, director.state])
				return true
			if not await take_first_implant():
				return true
	# When the planner changes, pick seeds that walk through every room again.
	check_eq(rooms.size(), RoomTemplates.IDS.size(), "control: the two runs went through every room of the pool (%s)" % [rooms.keys()])
	check_eq(said("call"), 0, "control: floors played in seconds see no call")
	return true


# --- rule 5: the shot that stops a call ------------------------------------------

func test_a_bullet_in_the_calling_speaker_stops_the_call() -> bool:
	if not await start_hunt(SEED, 1.0, 9.0):
		return true
	var speaker := await wait_call(200)
	if speaker == null or not await stand_in_front_of(speaker):
		return true
	var alive := waves.alive_count()
	var ammo := gun.ammo
	check(await shoot_at(mouth(speaker)), "control: one round is fired")
	check(not speaker.is_calling(), "5: the bullet silences the calling loudspeaker")
	check_eq(speaker_noise(speaker), "", "5: its countdown is gone")
	check_eq(said("stopped"), 1, "5: the stop is announced once")
	check_eq(hunt.calls_interrupted, 1, "5: the stopped call is counted")
	check_eq(hunt.calls_completed, 0, "5: it is not counted as a call that ran out")
	check_eq(hunt.state, HuntDirector.State.RISING, "5: the meter starts over")
	check(hunt.level < 0.15, "5: from zero (level %.2f)" % hunt.level)
	check_eq(gun.ammo, ammo - 1, "5: the stop costs one round")
	check_eq(hunt.next_wave_budget(), roundi(tuned(&"hunt/wave_budget")), "5: a stopped call does not make the next wave bigger")

	var second := await wait_call(200)
	check(second != null, "5: the hunt goes on and a loudspeaker calls again")
	check_eq(said("wave"), 0, "5: nobody came for the stopped call")
	check_eq(waves.alive_count(), alive, "5: the floor has the enemies it had")
	return true


# --- rule 6: only a bullet, only during a call ---------------------------------

func test_a_bullet_outside_a_call_does_nothing_to_a_speaker() -> bool:
	if not await start_hunt(SEED, 60.0, 5.0):
		return true
	for speaker in speakers():
		if not await stand_in_front_of(speaker):
			return true
		var level := hunt.level
		var ammo := gun.ammo
		check(await shoot_at(mouth(speaker)), "control: one round is fired")
		check_eq(gun.ammo, ammo - 1, "6: the round is simply spent")
		check_eq(journal.size(), 0, "6: a bullet in a silent loudspeaker announces nothing")
		check_eq(speaker_noise(speaker), "", "6: the loudspeaker stays quiet")
		check(hunt.level > level and hunt.level < level + 0.1, "6: the meter goes on as before")
		check_eq(hunt.state, HuntDirector.State.RISING, "6: the hunt goes on")
	return true


func test_melee_and_dash_do_nothing_to_a_calling_speaker() -> bool:
	if not await start_hunt(SEED, 1.0, 60.0):
		return true
	var speaker := await wait_call(200)
	if speaker == null:
		return true
	var silent := other_speaker(speaker)
	# A bullet in the loudspeaker that is not calling.
	if not await stand_in_front_of(silent):
		return true
	check(await shoot_at(mouth(silent)), "control: one round is fired")
	check(speaker.is_calling(), "6: a bullet in the other loudspeaker does not stop the call")
	check_eq(said("stopped"), 0, "6: and announces nothing")

	var ammo := gun.ammo
	check(ammo < gun.max_ammo(), "control: the magazine has room for a returned round")
	var close := speaker.global_position + inward(speaker) * 1.3
	await place_player(close.x, close.z)
	if not await aim_at(mouth(speaker)):
		return true
	for swing in 2:
		await tap(&"melee")
		await physics_frames(ticks_for(tuned(&"melee/cooldown")) + 3)
	check_eq(gun.ammo, ammo, "6: a swing at the loudspeaker returns no round")
	check(speaker.is_calling(), "6: a swing does not stop the call")
	check_near(Engine.time_scale, 1.0, "6: a swing at the loudspeaker is not a hit (no hit-stop)", 0.001)

	await _dash_into(speaker)
	check_eq(gun.ammo, ammo, "6: a dash into the loudspeaker returns no round")
	check(speaker.is_calling(), "6: a dash does not stop the call")

	var blade := ImplantDb.find(&"blade_dash")
	blade.apply()
	await place_player(close.x, close.z)
	await physics_frames(ticks_for(tuned(&"player/dash_cooldown")) + 2)
	await _dash_into(speaker)
	check_eq(gun.ammo, ammo, "6: the blade dash through the loudspeaker returns no round")
	check(speaker.is_calling(), "6: the blade dash does not stop the call")
	check_eq(said("stopped") + said("wave") + said("off"), 0, "6: nothing was announced")

	# Control: the same loudspeaker does hear a bullet.
	if not await stand_in_front_of(speaker):
		return true
	check(await shoot_at(mouth(speaker)), "control: one round is fired")
	check_eq(said("stopped"), 1, "control: a bullet stops this very call")
	return true


## Rule 6: a bullet outside a call does nothing to a loudspeaker, and a silent
## loudspeaker does nothing to a bullet (was Q6-1). The player
## stands with the back to the wall under a silent loudspeaker and shoots into the room.
func test_a_silent_speaker_does_not_swallow_the_shots_of_a_player_under_it() -> bool:
	if not await start_hunt(SEED, 600.0, 5.0):
		return true
	var speaker := speakers()[0]
	var into := inward(speaker)
	var at := speaker.global_position + into * 0.5
	await place_player(at.x, at.z)
	var target := player.global_position + into * 6.0
	var enemy := enemies()[0]
	enemy.global_position = Vector3(target.x, enemy.global_position.y, target.z)
	enemy.reset_physics_interpolation()
	enemy.health.invulnerable = false
	if not await aim_at(target):
		return true
	var hp := enemy.health.hp
	var flights: Array[float] = []
	listen(gun.fired, func(from: Vector3, to: Vector3) -> void: flights.append(from.distance_to(to)))
	check(await fire(), "control: one round is fired")
	check(enemy.health.hp < hp, "6: the shot reaches the enemy 6 m in front of the player (hp %.0f -> %.0f)" % [hp, enemy.health.hp])
	check(not flights.is_empty() and flights[0] > 5.0, "6: the bullet flies into the room (it flew %.2f m)" % (flights[0] if not flights.is_empty() else -1.0))
	return true


## Was Q6-1. An enemy stands at the wall beyond a silent loudspeaker,
## the player shoots at it along the wall.
func test_a_silent_speaker_does_not_shield_an_enemy_at_the_wall() -> bool:
	if not await start_hunt(SEED, 600.0, 5.0):
		return true
	var speaker := speakers()[0]
	var into := inward(speaker)
	var side := Vector3(-into.z, 0.0, into.x)
	var enemy := enemies()[0]
	var enemy_at := speaker.global_position + into * 0.5 - side * 1.2
	enemy.global_position = Vector3(enemy_at.x, enemy.global_position.y, enemy_at.z)
	enemy.reset_physics_interpolation()
	enemy.health.invulnerable = false
	var at := speaker.global_position + into * 0.5 + side * 4.0
	await place_player(at.x, at.z)
	if not await aim_at(enemy.global_position):
		return true
	var hp := enemy.health.hp
	check(await fire(), "control: one round is fired")
	check(enemy.health.hp < hp, "6: the shot along the wall reaches the enemy beyond the silent loudspeaker (hp %.0f -> %.0f)" % [hp, enemy.health.hp])
	return true


## Was Q6-1. Rule 5 asks for a bullet in the loudspeaker. The player
## stands under the calling loudspeaker and shoots away from it.
func test_a_shot_fired_away_from_a_calling_speaker_does_not_stop_it() -> bool:
	if not await start_hunt(SEED, 0.5, 60.0):
		return true
	var speaker := await wait_call(200)
	if speaker == null:
		return true
	var into := inward(speaker)
	var at := speaker.global_position + into * 0.5
	await place_player(at.x, at.z)
	if not await aim_at(player.global_position + into * 6.0):
		return true
	check(await fire(), "control: one round is fired")
	check(speaker.is_calling(), "5: a shot fired away from the loudspeaker does not stop its call")
	check_eq(said("stopped"), 0, "5: and no stop is announced")
	return true


# --- rule 7: the line of fire ------------------------------------------------------

func test_an_enemy_on_the_line_shields_the_speaker_and_the_piercer_goes_through() -> bool:
	if not await start_hunt(SEED, 1.0, 60.0):
		return true
	var speaker := await wait_call(200)
	if speaker == null or not await stand_in_front_of(speaker):
		return true
	if not await aim_at(mouth(speaker)):
		return true
	var shield := await _put_enemy_on_the_line(speaker)
	if shield == null:
		return true
	var hp := shield.health.hp
	check(await fire(), "control: one round is fired")
	check(shield.health.hp < hp, "7: the bullet hits the enemy on the line (hp %.0f -> %.0f)" % [hp, shield.health.hp])
	check(speaker.is_calling(), "7: and does not reach the loudspeaker behind it")
	check_eq(said("stopped"), 0, "7: the call is not stopped")

	ImplantDb.find(&"piercer").apply()
	await physics_frames(ticks_for(tuned(&"gun/cooldown")) + 2)
	shield = await _put_enemy_on_the_line(speaker)
	if shield == null:
		return true
	hp = shield.health.hp
	check(await fire(), "control: one round is fired")
	# A raider killed by the second round is already freed.
	check(not is_instance_valid(shield) or shield.health.hp < hp, "7: the piercing bullet hits the enemy")
	check(not speaker.is_calling(), "7: and goes on into the loudspeaker")
	check_eq(said("stopped"), 1, "7: the call is stopped")
	return true


# --- rules 8, 9, 10: reinforcements ----------------------------------------------

func test_a_call_that_runs_out_brings_a_wave_and_the_next_one_is_bigger() -> bool:
	const CALL := 0.5
	if not await start_hunt(SEED, 0.5, CALL):
		return true
	var known: Dictionary[int, bool] = {}
	new_enemies(known)
	var floor_line := floor_text()
	var base := roundi(tuned(&"hunt/wave_budget"))
	var growth := roundi(tuned(&"hunt/wave_growth"))
	for round_index in 3:
		var speaker := await wait_call(200)
		if speaker == null:
			return true
		var called_at := director.elapsed
		var alive := waves.alive_count()
		check_eq(hunt.next_wave_budget(), base + growth * round_index, "8: budget of wave %d" % (round_index + 1))
		if not await wait_call_end(200):
			return true
		check_near(director.elapsed - called_at, CALL, "8: the wave comes when hunt/call_duration has passed", 0.05)
		var arrived := new_enemies(known)
		var budget := base + growth * round_index
		check_eq(arrived.size(), budget, "8/9: wave %d is %d raiders on floor 50 (%s)" % [round_index + 1, budget, arrived])
		check_eq(waves.alive_count(), alive + arrived.size(), "10: they are counted as enemies of the floor")
		check_eq(journal.back(), "wave:%d:%d" % [speaker_index(speaker), arrived.size()], "8: the wave is announced with its size")
		check_eq(hunt.calls_completed, round_index + 1, "8: the call is counted")
		check_eq(hunt.state, HuntDirector.State.RISING, "8: the meter starts over")
		check(hunt.level < 0.1, "8: from zero (level %.2f)" % hunt.level)
		check_eq(speaker_noise(speaker), "", "8: the loudspeaker is quiet again")
		for enemy in enemies():
			if known[enemy.get_instance_id()] and arrived.has("%s@%s" % [kind_of(enemy), _point_text(enemy.global_position)]):
				check_eq(kind_of(enemy), "Raider", "9: only raiders on floor 50")
				check_eq(_spawn_problem(enemy), "", "10: %s appears in a sound place" % kind_of(enemy))
				check(_near_a_spawn_point(enemy), "10: %s appears at a spawn point of the room" % kind_of(enemy))
				check(not enemy.is_active(), "10: it starts under a spawn mark")
	check_eq(waves.wave_index, 0, "10: reinforcements are not a wave of the floor")
	check_eq(floor_text(), floor_line, "10: the floor line does not change")
	check_eq(said("stopped") + said("off"), 0, "control: nothing else was announced")
	return true


## Floor 44 has all three archetypes. A big budget shows the caps of a wave.
func test_reinforcements_are_built_like_a_wave() -> bool:
	presets[&"hunt/wave_budget"] = 14.0
	presets[&"hunt/wave_growth"] = 0.0
	for floor_number: int in [50, 49, 44]:
		journal.clear()
		if not await start_hunt(SEED, 0.3, 0.3):
			return true
		# The debug entry of the game (command line floor=NN).
		director.begin(SEED, floor_number)
		await physics_frames(3)
		var index := RunPlanner.FIRST_FLOOR - floor_number
		var known: Dictionary[int, bool] = {}
		new_enemies(known)
		var kinds_seen: Dictionary[StringName, bool] = {}
		for round_index in 6:
			if await wait_call(200) == null or not await wait_call_end(200):
				return true
			var ids: Array[StringName] = []
			for enemy in enemies():
				if not known.has(enemy.get_instance_id()):
					known[enemy.get_instance_id()] = true
					ids.append(planner_id(enemy))
					kinds_seen[planner_id(enemy)] = true
			var label := "floor %d wave %d %s" % [floor_number, round_index + 1, ids]
			check(not ids.is_empty(), "8: somebody comes (%s)" % label)
			check(ids.size() <= RunPlanner.MAX_PER_WAVE, "9: no more than a wave holds (%s)" % label)
			check(RunPlanner.cost_of(ids) <= 14, "9: within the budget (%s)" % label)
			check(ids.count(RunPlanner.HEAVY) <= 1, "9: one heavy at most (%s)" % label)
			check(ids.count(RunPlanner.SHOOTER) <= RunPlanner.MAX_SHOOTERS_PER_WAVE, "9: shooters capped (%s)" % label)
			for id in ids:
				check(RunPlanner.UNLOCK_AT.has(id) and index >= RunPlanner.UNLOCK_AT[id], "9: %s is allowed on this floor (%s)" % [id, label])
		if floor_number == 44:
			check_eq(kinds_seen.size(), 3, "control: six waves on floor 44 show all three archetypes (%s)" % [kinds_seen.keys()])
		await stop_game()
	return true


func test_reinforcements_come_under_a_spawn_mark_and_then_fight() -> bool:
	# Real telegraphs here: the enemies of the floor are active and hunt the player.
	if not await start_hunt(SEED, 0.5, 0.5, false):
		return true
	var known: Dictionary[int, bool] = {}
	new_enemies(known)
	if not await wait_for(func() -> bool: return said("wave") > 0, 300, true):
		failures.append("no reinforcements in 300 ticks")
		return true
	var came: Array[Enemy] = []
	for enemy in enemies():
		if not known.has(enemy.get_instance_id()):
			came.append(enemy)
	check_eq(came.size(), 2, "8: the first wave of reinforcements is two enemies")
	for enemy in came:
		check(not enemy.is_active(), "10: a reinforcement starts inactive")
		check(enemy.health.invulnerable, "10: and cannot be hurt under its mark")
		check(enemy.get_node_or_null(^"SpawnMark") != null, "10: the spawn mark is on the floor")
	var telegraph := tuned(&"wave/spawn_telegraph")
	var waited := 0.0
	while waited < telegraph - 0.1:
		player.health.heal(99.0)
		await physics_frames(1)
		waited += get_tick_seconds()
	for enemy in came:
		check(is_instance_valid(enemy) and not enemy.is_active(), "10: still under the mark just before wave/spawn_telegraph ends")
	for tick in 30:
		player.health.heal(99.0)
		await physics_frames(1)
	for enemy in came:
		check(is_instance_valid(enemy) and enemy.is_active(), "10: active after the telegraph")
	return true


func test_the_floor_is_not_cleared_while_reinforcements_live() -> bool:
	if not await start_hunt(SEED, 0.5, 0.5):
		return true
	var killed := kill_all()
	await physics_frames(3)
	check_eq(waves.wave_index, 1, "control: the last wave of floor 50 is on")
	var known: Dictionary[int, bool] = {}
	new_enemies(known)
	if not await wait_for(func() -> bool: return said("wave") > 0, 300):
		failures.append("no reinforcements in 300 ticks")
		return true
	# Kill the wave of the floor, leave the reinforcements.
	for enemy in enemies():
		if known.has(enemy.get_instance_id()):
			enemy.health.invulnerable = false
			if kill(enemy):
				killed += 1
	check(waves.alive_count() > 0, "control: reinforcements are alive")
	await physics_frames(ticks_for(tuned(&"wave/clear_beat")) * 3)
	check_eq(director.state, FIGHT, "10: the floor is not cleared while reinforcements live")
	check(not choice_open(), "10: no implant choice yet")
	check(said("wave") >= 2, "1: the hunt goes on against reinforcements alone (%s)" % [journal])

	killed += kill_all()
	if not await wait_for(func() -> bool: return director.state != FIGHT, 200):
		failures.append("the floor did not clear after the reinforcements died")
		return true
	check_eq(director.state, CHOOSING, "10: with them dead the floor is cleared")
	check_eq(waves.alive_count(), 0, "10: nobody is left")
	check_eq(director.run.kills, killed, "reinforcements are counted in the kills of the run")
	return true


func test_reinforcements_do_not_stop_the_wave_timeout() -> bool:
	const TIMEOUT := 2.0
	presets[&"wave/timeout"] = TIMEOUT
	if not await start_hunt(SEED, 0.5, 0.5):
		return true
	var first_wave := waves.alive_count()
	if not await wait_for(func() -> bool: return waves.wave_index == 1, 400):
		failures.append("the second wave did not start (alive %d)" % waves.alive_count())
		return true
	check_near(director.elapsed, TIMEOUT, "wave/timeout runs from the start of the wave, reinforcements do not restart it", 0.06)
	check(said("wave") >= 1, "control: reinforcements came before the timeout (%s)" % [journal])
	check(waves.alive_count() > first_wave + 2, "the first wave, its reinforcements and the second wave are on the floor together")
	# The last wave has no timeout: the floor ends when everybody is dead.
	await physics_frames(ticks_for(TIMEOUT) + 30)
	check_eq(director.state, FIGHT, "the last wave waits for its enemies")
	kill_all()
	check(await wait_for(func() -> bool: return director.state == CHOOSING, 200), "the floor clears when all of them are dead")
	return true


# --- rule 11: what ends a call ----------------------------------------------------

func test_clearing_the_floor_during_a_call_brings_nobody() -> bool:
	# The call has 2.5 s to go when the floor is cleared: it would end on the choice screen.
	return await _clear_during_a_call(3.0, 30)


func test_clearing_the_floor_in_the_last_moments_of_a_call_brings_nobody() -> bool:
	# The call has 0.3 s to go: it runs out inside the clear beat.
	return await _clear_during_a_call(1.0, 42)


## Edge case: the last enemy is killed during the countdown, the call is cut at once (was Q6-2).
func test_the_call_is_cut_when_the_last_enemy_dies() -> bool:
	if not await start_hunt(SEED, 0.5, 3.0):
		return true
	kill_all()
	await physics_frames(3)
	var speaker := await wait_call(200)
	if speaker == null:
		return true
	await physics_frames(30)
	kill_all()
	await physics_frames(3)
	await frames(1)
	check_eq(waves.alive_count(), 0, "control: nobody is left on the floor")
	check_eq(speaker_noise(speaker), "", "the loudspeaker stops calling when the last enemy dies")
	check(not overlay.hud.get_hunt_meter().is_calling(), "the countdown leaves the HUD")
	check(not audio.is_call_sounding(), "the beeps stop")
	return true


func test_the_next_floor_starts_the_hunt_from_zero() -> bool:
	const FILL := 0.5
	if not await start_hunt(SEED, FILL, 0.5):
		return true
	if not await wait_for(func() -> bool: return said("wave") > 0, 300):
		failures.append("no reinforcements in 300 ticks")
		return true
	check_eq(hunt.calls_completed, 1, "control: one call ran out on floor 50")
	var old := speakers()
	# Clear the floor in the middle of the next call.
	if await wait_call(200) == null:
		return true
	if not await _kill_until_cleared():
		return true
	if not await take_first_implant():
		return true
	var arrived_at := director.elapsed
	check_eq(director.run.current().number, RunPlanner.FIRST_FLOOR - 1, "control: floor 49")
	check_eq(hunt.calls_completed, 0, "11: the count of calls starts over")
	check_eq(hunt.calls_interrupted, 0, "11: the count of stopped calls starts over")
	check_eq(hunt.next_wave_budget(), roundi(tuned(&"hunt/wave_budget")), "11: the first wave of the new floor is the small one")
	check_eq(hunt.state, HuntDirector.State.RISING, "11: the hunt runs on the new floor")
	check(hunt.level < 0.15, "11: the meter starts from zero (level %.2f)" % hunt.level)
	check(calling() == null, "11: nobody calls at the start of the floor")
	await frames(2)
	for speaker in old:
		check(not is_instance_valid(speaker), "11: the loudspeakers of the floor above are removed")
	check_eq(speakers().size(), 2, "3: the new room has its two loudspeakers")
	check_eq(loudspeakers_in_tree().size(), 2, "3: and no others")
	var first_wave := waves.alive_count()
	journal.clear()
	var speaker := await wait_call(200)
	if speaker == null:
		return true
	check(director.elapsed - arrived_at > FILL - 0.15, "11: the first call of the new floor takes the whole fill time")
	check_eq(waves.alive_count(), first_wave, "11: nobody came for the call cut short on the floor above")
	check_eq(journal, ["call:%d" % speaker_index(speaker)] as Array[String], "11: the new floor announces only its own call")
	return true


func test_death_during_a_call_brings_nobody() -> bool:
	if not await start_hunt(SEED, 0.5, 3.0):
		return true
	var speaker := await wait_call(200)
	if speaker == null:
		return true
	await physics_frames(30)
	var alive := waves.alive_count()
	player.health.apply_hit(HitInfo.make(9999.0, HitInfo.KIND_AREA))
	await physics_frames(2)
	check_eq(director.state, RunDirector.State.DEAD, "control: the player is dead")
	check_eq(speaker_noise(speaker), "", "11: death cuts the call")
	check_eq(hunt.state, HuntDirector.State.OFF, "11: the hunt is over")
	check_near(hunt.level, 0.0, "11: the meter is empty", 0.0001)
	check_eq(journal.back(), "off", "11: the end of the hunt is announced")
	await physics_frames(ticks_for(3.0) + 30)
	check_eq(said("wave"), 0, "11: nobody is called to a dead player")
	check_eq(waves.alive_count(), alive, "11: the floor has the enemies it had")
	check_eq(said("call"), 1, "11: no new call after death")
	check(end_screen_open(), "control: the death screen is shown")
	return true


# --- the boss floor -----------------------------------------------------------------

func test_no_hunt_on_the_boss_floor() -> bool:
	if not await start_hunt(SEED, 0.3, 0.3):
		return true
	# The debug entry of the game (command line floor=41).
	director.begin(SEED, RunPlanner.LAST_FLOOR)
	await frames(3)
	journal.clear()
	check(director.run.current().is_boss, "control: the boss floor")
	check_eq(hunt.state, HuntDirector.State.OFF, "no hunt on the boss floor")
	check_eq(speakers().size(), 0, "no loudspeakers of the hunt")
	check_eq(loudspeakers_in_tree().size(), 0, "no loudspeaker in the scene at all")
	var alive := waves.alive_count()
	check(alive > 0, "control: the boss and its adds are on the floor")
	await physics_frames(240)
	check_near(hunt.level, 0.0, "the meter never moves", 0.0001)
	check_eq(journal.size(), 0, "the hunt announces nothing (%s)" % [journal])
	check_eq(waves.alive_count(), alive, "nobody comes")
	return true


func test_coming_down_to_the_boss_floor_ends_the_hunt() -> bool:
	if not await start_hunt(SEED, 0.4, 0.4):
		return true
	director.begin(SEED, RunPlanner.LAST_FLOOR + 1)
	await physics_frames(3)
	if not await wait_for(func() -> bool: return said("wave") > 0, 300):
		failures.append("no reinforcements on floor 42 in 300 ticks")
		return true
	if await wait_call(200) == null:
		return true
	if not await _kill_until_cleared():
		return true
	if not await take_first_implant():
		return true
	await frames(3)
	journal.clear()
	check(director.run.current().is_boss, "control: the boss floor")
	check_eq(hunt.state, HuntDirector.State.OFF, "no hunt after coming down to the boss")
	check_eq(loudspeakers_in_tree().size(), 0, "the loudspeakers of floor 42 are gone")
	var alive := waves.alive_count()
	await physics_frames(180)
	check_eq(journal.size(), 0, "the hunt announces nothing on the boss floor (%s)" % [journal])
	check_eq(waves.alive_count(), alive, "nobody comes")
	check_near(hunt.level, 0.0, "the meter is empty", 0.0001)
	return true


# --- rule 12: the switch --------------------------------------------------------------

func test_switched_off_from_the_start_the_hunt_never_calls() -> bool:
	const FILL := 0.5
	presets[&"hunt/enabled"] = 0.0
	if not await start_hunt(SEED, FILL, 0.5):
		return true
	var alive := waves.alive_count()
	await physics_frames(240)
	check_near(hunt.level, 0.0, "12: switched off, the meter never moves", 0.0001)
	check_eq(said("call") + said("wave"), 0, "12: no call and no reinforcements (%s)" % [journal])
	check_eq(waves.alive_count(), alive, "12: nobody comes")
	for speaker in speakers():
		check_eq(speaker_noise(speaker), "", "12: the loudspeakers are quiet")
	# A later SET wins: the knob is back on.
	Tuning.add_modifier(&"qa:on", &"hunt/enabled", Tuning.Op.SET, 1.0)
	var on_at := director.elapsed
	if await wait_call(200) == null:
		return true
	check_near(director.elapsed - on_at, FILL, "12: switched on, the meter starts from zero", 0.06)
	return true


func test_switching_the_hunt_off_in_a_fight_drops_the_meter_and_the_call() -> bool:
	const FILL := 2.0
	const CALL := 3.0
	if not await start_hunt(SEED, FILL, CALL):
		return true
	await wait_for(func() -> bool: return hunt.level >= 0.5, 200)
	check(hunt.level >= 0.5 and calling() == null, "control: the meter is half full")
	# The same call the debug panel makes.
	Tuning.set_value(&"hunt/enabled", 0.0)
	await physics_frames(2)
	check_near(hunt.level, 0.0, "12: switched off, the meter is emptied", 0.0001)
	check_eq(journal, ["off"] as Array[String], "12: the stop is announced once")
	await physics_frames(ticks_for(FILL + CALL))
	check_eq(said("call"), 0, "12: no call while switched off")
	check_eq(said("off"), 1, "12: the stop is not announced again and again")

	Tuning.set_value(&"hunt/enabled", 1.0)
	var on_at := director.elapsed
	var speaker := await wait_call(300)
	if speaker == null:
		return true
	check_near(director.elapsed - on_at, FILL, "12: switched on, the meter starts from zero", 0.06)

	await physics_frames(30)
	var alive := waves.alive_count()
	Tuning.set_value(&"hunt/enabled", 0.0)
	await physics_frames(2)
	check_eq(speaker_noise(speaker), "", "12: switched off during a call, the call is cut")
	check(calling() == null, "12: nobody is calling")
	check_near(hunt.level, 0.0, "12: the meter is emptied", 0.0001)
	await physics_frames(ticks_for(CALL) + 30)
	check_eq(said("wave"), 0, "12: nobody comes for the cut call")
	check_eq(waves.alive_count(), alive, "12: the floor has the enemies it had")

	Tuning.set_value(&"hunt/enabled", 1.0)
	on_at = director.elapsed
	if await wait_call(300) == null:
		return true
	check_near(director.elapsed - on_at, FILL, "12: switched on again, the meter starts from zero", 0.06)
	return true


# --- one seed, one hunt -----------------------------------------------------------------

func test_one_seed_gives_the_same_calls_and_the_same_reinforcements() -> bool:
	# Floor 46: shooters and heavies can come, so the make-up of a wave can differ.
	const FLOOR := 46
	presets[&"hunt/wave_budget"] = 5.0
	if not await start_hunt(SEED, 0.3, 0.3):
		return true
	director.begin(SEED, FLOOR)
	await physics_frames(3)
	var first := await _record_missed_calls(5)
	# R: the same seed again.
	await tap(&"restart")
	await frames(6)
	if not bind():
		return true
	check_eq(director.run.run_seed, SEED, "control: R repeats the seed")
	director.begin(SEED, FLOOR)
	await physics_frames(3)
	var second := await _record_missed_calls(5)
	check_eq(first.size(), 5, "control: five calls were recorded")
	check_eq(second, first, "one seed: the same loudspeakers call and the same enemies come to the same places")
	var callers: Dictionary[String, bool] = {}
	for line in first:
		callers[line.get_slice("|", 0)] = true
	check_eq(callers.size(), 2, "control: both loudspeakers got to call in five calls (%s)" % [first])

	await stop_game()
	if not await start_hunt(SEED + 1, 0.3, 0.3):
		return true
	director.begin(SEED + 1, FLOOR)
	await physics_frames(3)
	var other := await _record_missed_calls(5)
	check(other != first, "another seed gives another hunt")
	return true


## Was observation N-1: which loudspeaker calls is set by the seed, not by whether
## the player stops the calls or lets them run out.
func test_the_order_of_calling_speakers_does_not_depend_on_the_player() -> bool:
	var orders: Array[Array] = []
	for stop_them: bool in [false, true]:
		journal.clear()
		if not await start_hunt(SEED, 0.3, 0.3):
			return true
		var order: Array[int] = []
		for round_index in 6:
			var speaker := await wait_call(300)
			if speaker == null:
				return true
			order.append(speaker_index(speaker))
			if stop_them:
				# What a bullet does, without the aiming.
				check(speaker.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_BULLET)), "control: the bullet is taken")
			if not await wait_call_end(300):
				return true
		check_eq(said("stopped"), 6 if stop_them else 0, "control: stopped calls (%s)" % [journal])
		check_eq(said("wave"), 0 if stop_them else 6, "control: missed calls (%s)" % [journal])
		orders.append(order)
		await stop_game()
	check_eq(orders[1], orders[0], "4: the same loudspeakers call whether the calls are stopped or missed")
	check(orders[0].has(0) and orders[0].has(1), "control: both loudspeakers got to call (%s)" % [orders[0]])
	return true


# --- helpers --------------------------------------------------------------------------

func get_tick_seconds() -> float:
	return Engine.time_scale / float(Engine.physics_ticks_per_second)


## What is wrong with the place of a loudspeaker, or "" when it is fine: on a wall,
## not on the wall nearest to the camera, facing the room, and, while it calls,
## open to a bullet from the floor in front of it. Takes a few ticks.
func _wall_problem(speaker: Loudspeaker) -> String:
	var local := arena.to_local(speaker.global_position)
	var point := Vector2(local.x, local.z)
	var layout := arena.layout
	var normal := layout.inward_normal(point)
	if normal == Vector2.ZERO:
		return "not on a wall"
	if point.y >= layout.size.y * 0.5 - RoomLayout.EDGE_EPS:
		return "on the wall nearest to the camera"
	var into := inward(speaker)
	if Vector2(into.x, into.z).distance_to(normal) > 0.01:
		return "does not face the room"
	var stand := free_point_in_front(speaker)
	if stand == Vector3.INF:
		return "no free floor in front of it"
	# A loudspeaker takes bullets only while it calls, so the line is looked at
	# during a call of its own. The hunt did not start it and does not hear its end.
	var was_calling := speaker.is_calling()
	if not was_calling:
		speaker.start_call(600.0)
		await physics_frames(2)
	var from := Vector3(stand.x, WeaponBase.ATTACK_HEIGHT, stand.z)
	var to := speaker.global_position
	to.y = WeaponBase.ATTACK_HEIGHT
	var query := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD | Layers.ENEMY_HURTBOX)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var exclude: Array[RID] = []
	for enemy in enemies():
		exclude.append(enemy.hurtbox.get_rid())
	query.exclude = exclude
	var result := arena.get_world_3d().direct_space_state.intersect_ray(query)
	if not was_calling:
		speaker.cancel_call()
		await physics_frames(1)
	if result.get("collider") != speaker.hurtbox:
		return "a bullet from the floor in front of it meets %s first" % [result.get("collider")]
	return ""


func _near_a_spawn_point(enemy: Enemy) -> bool:
	var reach := tuned(&"wave/spawn_spread") * 2.0 + 0.01
	for point in arena.get_enemy_spawns():
		if flat(point).distance_to(flat(enemy.global_position)) <= reach:
			return true
	return false


## Dashes from 1.3 m in front of the loudspeaker straight into its wall.
func _dash_into(speaker: Loudspeaker) -> void:
	var into := inward(speaker)
	var action: StringName = &"move_up"
	if into.x > 0.5:
		action = &"move_left"
	elif into.x < -0.5:
		action = &"move_right"
	elif into.z < -0.5:
		action = &"move_down"
	press(action)
	await physics_frames(2)
	await tap(&"dash")
	await physics_frames(ticks_for(tuned(&"player/dash_duration")) + 6)
	release(action)
	await physics_frames(2)


## Moves a living enemy between the player and the loudspeaker and lets bullets hurt it.
func _put_enemy_on_the_line(speaker: Loudspeaker) -> Enemy:
	for enemy in enemies():
		if enemy.health.is_dead():
			continue
		var middle := (player.global_position + mouth(speaker)) * 0.5
		enemy.global_position = Vector3(middle.x, enemy.global_position.y, middle.z)
		enemy.reset_physics_interpolation()
		enemy.health.invulnerable = false
		await physics_frames(3)
		return enemy
	failures.append("arrangement: no living enemy to put on the line of fire")
	return null


## Kills whatever is on the floor, wave after wave, until the fight is over.
func _kill_until_cleared() -> bool:
	for tick in 600:
		if director.state != FIGHT:
			return true
		kill_all()
		await physics_frames(1)
	failures.append("the floor did not clear in 600 ticks of killing everybody")
	return false


## Kills the last enemies `ticks_into_call` ticks after a call of `call_sec` began
## and follows the floor to the implant choice and past the end of the call.
func _clear_during_a_call(call_sec: float, ticks_into_call: int) -> bool:
	if not await start_hunt(SEED, 0.5, call_sec):
		return true
	kill_all()
	await physics_frames(3)
	check_eq(waves.wave_index, waves.wave_count - 1, "control: the last wave is on the floor")
	var speaker := await wait_call(200)
	if speaker == null:
		return true
	await physics_frames(ticks_into_call)
	check(speaker.is_calling(), "control: the call is still running")
	check(kill_all() > 0, "control: the last enemies are killed")
	var seen_alive := 0
	for tick in 200:
		if director.state != FIGHT:
			break
		await physics_frames(1)
		seen_alive = maxi(seen_alive, waves.alive_count())
	check_eq(director.state, CHOOSING, "11: the floor is cleared")
	check_eq(seen_alive, 0, "11: nobody came between the last kill and the choice")
	check_eq(said("wave"), 0, "11: no reinforcements are announced")
	await frames(2)
	check(choice_open(), "control: the implant choice is open")
	for each in speakers():
		check_eq(speaker_noise(each), "", "11: nothing calls on the choice screen")
	check_eq(hunt.state, HuntDirector.State.OFF, "11: the hunt is over")
	check_near(hunt.level, 0.0, "11: the meter is empty", 0.0001)
	check(said("off") >= 1, "11: the end of the hunt is announced")
	check(not overlay.hud.get_hunt_meter().visible, "11: no hunt line hangs over the choice")
	check(not overlay.hud.get_hunt_pointer().is_arrow_visible(), "11: no arrow hangs over the choice")
	check(not audio.is_call_sounding(), "11: no call sounds on the choice screen")
	var beeps := audio.play_count(&"hunt_beep")
	await physics_frames(ticks_for(call_sec) + 30)
	check_eq(waves.alive_count(), 0, "11: nobody comes while the player chooses")
	check_eq(tree.get_nodes_in_group(Enemy.GROUP).size(), 0, "11: no enemy is on the floor at all")
	check_eq(said("wave"), 0, "11: and no reinforcements are announced later")
	check_eq(audio.play_count(&"hunt_beep"), beeps, "11: no beep while the player chooses")
	check_eq(audio.play_count(&"hunt_arrive"), 0, "11: the cut call never sounds as an arrival")
	check_eq(director.state, CHOOSING, "control: the choice is still open")
	return true


## Lets `count` calls run out. One line per call: "<speaker>|<enemies that came>".
func _record_missed_calls(count: int) -> Array[String]:
	var lines: Array[String] = []
	var known: Dictionary[int, bool] = {}
	new_enemies(known)
	for round_index in count:
		var speaker := await wait_call(300)
		if speaker == null:
			return lines
		var index := speaker_index(speaker)
		if not await wait_call_end(300):
			return lines
		lines.append("%d|%s" % [index, ",".join(PackedStringArray(new_enemies(known)))])
	return lines
