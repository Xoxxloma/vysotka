## Stage 8 acceptance: the snitch and the hunt on a big floor, rule by rule, on
## the real run scene.
## Rules: docs/features/hunt/design.md (numbers in the labels are rule numbers).
extends "res://tests/qa/snitch_case.gd"

const PLAN_SEEDS := 60
const HALLS_LINE := "залы %d из %d"


# --- rules 1 and 14: where a snitch can be ------------------------------------------

func test_the_plan_puts_one_snitch_on_floor_49_and_on_half_of_the_later_floors() -> bool:
	var later := 0
	var later_with := 0
	for run_seed in range(4000, 4000 + PLAN_SEEDS):
		for floor_plan in RunPlanner.plan(run_seed, 1.0, true):
			var label := "seed %d floor %d" % [run_seed, floor_plan.number]
			var count := 0
			for index in floor_plan.groups.size():
				var here := floor_plan.groups[index].count(RunPlanner.SNITCH)
				count += here
				if here > 0:
					check(index != floor_plan.start_hall, "1: no snitch in the start hall (%s)" % label)
			for wave: Array in floor_plan.waves:
				check(not wave.has(RunPlanner.SNITCH), "1: no snitch on the boss floor (%s)" % label)
			check(count <= 1, "1: one snitch a floor at most (%d, %s)" % [count, label])
			if floor_plan.number == RunPlanner.FIRST_FLOOR:
				check_eq(count, 0, "1: no snitch on floor 50 (%s)" % label)
			elif floor_plan.number == RunPlanner.FIRST_FLOOR - 1:
				check_eq(count, 1, "1: floor 49 always has a snitch (%s)" % label)
			elif not floor_plan.is_boss:
				later += 1
				later_with += count
		# Rule 14: the first design has no snitch at all.
		for floor_plan in RunPlanner.plan(run_seed, 1.0, false):
			for wave: Array in floor_plan.waves:
				check(not wave.has(RunPlanner.SNITCH), "14: no snitch on an arena (seed %d floor %d)" % [run_seed, floor_plan.number])
			check_eq(floor_plan.groups.size(), 0, "14: an arena has no hall groups (seed %d)" % run_seed)
	var share := float(later_with) / float(later)
	check(share > 0.42 and share < 0.58, "1: a snitch on about half of the floors below 49 (%d of %d)" % [later_with, later])
	# Rule 10: the house never sends a snitch.
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for draw in 400:
		var ids := RunPlanner.reinforcement(rng, 1 + draw % 8, 2 + draw % 12)
		check(not ids.has(RunPlanner.SNITCH), "10: no snitch among reinforcements (%s)" % [ids])

	# The same on the scene.
	if not await start_run(SNITCH_SEED):
		return true
	check(find_snitch() == null, "1: no snitch on floor 50 of the run")
	check_eq(speakers().size(), 4, "4: a floor without a snitch has a loudspeaker in every hall")
	director.begin(SNITCH_SEED, SNITCH_FLOOR)
	await physics_frames(3)
	var found := 0
	for enemy in enemies():
		if enemy is Snitch:
			found += 1
	check_eq(found, 1, "1: one snitch on floor 49 of the run")
	check(find_snitch() != null and hall_at(snitch.global_position) != start_hall(), "1: and not in the start hall")
	director.begin(SNITCH_SEED, RunPlanner.LAST_FLOOR)
	await physics_frames(3)
	check(find_snitch() == null, "1: no snitch on the boss floor of the run")
	return true


# --- rules 2 and 4: asleep in its group; a loudspeaker in every hall ---------------------

func test_the_snitch_sleeps_with_its_group_and_can_be_told_apart() -> bool:
	if not await start_snitch_floor():
		return true
	var home := snitch_hall()
	check(group(home).has(snitch), "2: the snitch belongs to the group of its hall")
	check_eq(hall_at(snitch.global_position), home, "2: and stands in that hall")
	check(snitch.is_dormant(), "2: it sleeps with the group")
	check(is_asleep(home), "2: the whole group sleeps")
	check(snitch.visible, "2: it can be seen")
	check((snitch.get_node(^"Visual/Rod") as Node3D).visible, "2: its antenna shows while it sleeps")
	check((snitch.get_node(^"Visual/Tip") as Node3D).visible, "2: and the tip of the antenna")
	for enemy in group(home):
		if enemy != snitch:
			check(body_height(snitch) < body_height(enemy) - 0.2, "2: it is shorter than %s (%.1f m against %.1f m)" % [kind_of(enemy), body_height(snitch), body_height(enemy)])
	check_near(snitch.health.hp, tuned(&"snitch/hp"), "numbers: snitch/hp", 0.001)
	check(tuned(&"snitch/hp") <= tuned(&"gun/damage") and tuned(&"snitch/hp") <= tuned(&"melee/damage"), "numbers: one bullet or one swing kills it")
	check(tuned(&"snitch/speed") < tuned(&"player/speed"), "3: it is slower than the player")

	var all := speakers()
	check_eq(all.size(), 3, "4: three loudspeakers on a floor with a snitch")
	var by_hall: Dictionary[int, int] = {}
	var half := arena.layout.size * 0.5
	for speaker in all:
		var local := arena.to_local(speaker.global_position)
		var point := Vector2(local.x, local.z)
		var normal := arena.layout.inward_normal(point)
		check(normal != Vector2.ZERO, "4: loudspeaker at %s is on an outer wall" % _point_text(speaker.global_position))
		check(point.y < half.y - RoomLayout.EDGE_EPS, "4: not on the wall nearest to the camera (%s)" % _point_text(speaker.global_position))
		var hall := hall_at(speaker.global_position + inward(speaker) * 1.0)
		by_hall[hall] = int(by_hall.get(hall, 0)) + 1
		check_eq(speaker_noise(speaker), "", "5: a loudspeaker is silent until a snitch reaches it")
	for index in halls().size():
		if index == home:
			check_eq(int(by_hall.get(index, 0)), 0, "4: no loudspeaker in the hall of the snitch: it has to run to another hall (%s)" % [by_hall])
		else:
			check_eq(int(by_hall.get(index, 0)), 1, "4: one loudspeaker in hall %d (%s)" % [index, by_hall])

	var post := snitch.global_position
	await wait_for(func() -> bool: return false, ticks_for(5.0))
	check(snitch.is_dormant(), "2: it sleeps on while nobody wakes its hall")
	check(snitch.global_position.distance_to(post) < 0.01, "2: and does not move")
	check_eq(hunt_log.size(), 0, "2: nothing of the hunt happens while it sleeps (%s)" % [hunt_log])
	check(not overlay.hud.get_hunt_meter().visible, "2: no hunt line on the HUD")
	return true


# --- rules 3 and 5: the run and the call ----------------------------------------------------

func test_the_woken_snitch_runs_to_a_loudspeaker_far_enough_and_calls() -> bool:
	for run_seed: int in [42, 7, 1001]:
		hunt_log.clear()
		if not await start_snitch_floor(run_seed, SNITCH_FLOOR):
			return true
		var label := "seed %d" % run_seed
		var from := snitch.global_position
		# Route of the snitch to the front of every loudspeaker, by its own route grid.
		var lengths: Dictionary[int, float] = {}
		for speaker in speakers():
			lengths[speaker_index(speaker)] = _route_length(from, speaker.global_position + inward(speaker) * Snitch.POST_FORWARD)
		await isolate_snitch()
		check(not snitch.is_dormant(), "3: the snitch wakes with its group (%s)" % label)
		check(await wait_for(func() -> bool: return heard("run") > 0, 90), "3: it sets off when the alert mark is over (%s)" % label)
		if heard("run") == 0:
			return true
		var target := int(hunt_log[0].get_slice(":", 1))
		var min_run := tuned(&"snitch/min_run")
		check(lengths[target] >= min_run - 1.5, "3: the loudspeaker it picks is at least snitch/min_run away by route (%.1f m, %s)" % [lengths[target], label])
		for index: int in lengths:
			check(not (lengths[index] >= min_run + 1.5 and lengths[index] < lengths[target] - 1.5), "3: no loudspeaker far enough is clearly nearer than the one it picked (%s, %s)" % [lengths, label])
		var chosen := speakers()[target]
		check(hall_at(chosen.global_position + inward(chosen) * 1.0) != snitch_hall(), "3: it runs to another hall (%s)" % label)
		var started := director.elapsed
		var travelled := 0.0
		var last := snitch.global_position
		var fastest := 0.0
		for tick in 1800:
			if calling() != null or not snitch_alive():
				break
			player.health.heal(99.0)
			await physics_frames(1)
			var step := flat(snitch.global_position).distance_to(flat(last))
			fastest = maxf(fastest, step * Engine.physics_ticks_per_second)
			travelled += step
			last = snitch.global_position
		var took := director.elapsed - started
		check(calling() == chosen, "5: the loudspeaker it reached starts the call (%s, hunt log %s)" % [label, hunt_log])
		check(fastest <= tuned(&"snitch/speed") + 0.2, "3: it never runs faster than snitch/speed (%.1f m/s, %s)" % [fastest, label])
		check(travelled / maxf(took, 0.01) > tuned(&"snitch/speed") * 0.8, "3: it runs without dawdling (%.1f m in %.1f s, %s)" % [travelled, took, label])
		check(took > 2.5 and took < 12.0, "3: the run is long enough to be seen and short enough to matter (%.1f s, %s)" % [took, label])
		var offset := flat(snitch.global_position) - flat(chosen.global_position)
		var along := absf(Vector2(offset.x, offset.y).dot(Vector2(inward(chosen).x, inward(chosen).z)))
		var aside := sqrt(maxf(offset.length_squared() - along * along, 0.0))
		check(aside > 0.7, "5: it stands to the side of the loudspeaker, not in front of it (%.2f m aside, %s)" % [aside, label])
		check(offset.length() < HuntDirector.CALLER_REACH, "6: within reach of the loudspeaker (%.2f m, %s)" % [offset.length(), label])
		check_eq(hunt_log, ["run:%d" % target, "call:%d" % target] as Array[String], "5: one run, one call (%s)" % label)
		check((chosen.get_node(^"Bar") as Node3D).visible, "5: the countdown is shown on the loudspeaker (%s)" % label)
		check(audio.is_call_sounding(), "5: and heard (%s)" % label)
		await stop_game()
	return true


# --- rules 9 and 10: the call that runs out -------------------------------------------------------

func test_a_call_that_runs_out_brings_a_wave_and_the_snitch_goes_on_to_the_next_loudspeaker() -> bool:
	if not await start_snitch_floor():
		return true
	await isolate_snitch()
	var known: Dictionary[int, bool] = {snitch.get_instance_id(): true}
	var first := await wait_call()
	if first == null:
		return true
	var called_at := director.elapsed
	check_eq(hunt.next_wave_budget(), roundi(tuned(&"hunt/wave_budget")), "9: the first wave has the base budget")
	check(await wait_for(func() -> bool: return heard("wave") > 0, 400), "9: the call runs out and a wave comes")
	check_near(director.elapsed - called_at, tuned(&"hunt/call_duration"), "9: after hunt/call_duration", 0.1)
	var arrived := _new_ids(known)
	check(arrived.size() >= 1, "9: somebody came (%s)" % [arrived])
	check(RunPlanner.cost_of(arrived) <= roundi(tuned(&"hunt/wave_budget")), "10: within the budget of the wave (%s)" % [arrived])
	check(not arrived.has(RunPlanner.SNITCH), "10: no snitch among them")
	for id in arrived:
		check(RunPlanner.UNLOCK_AT[id] <= RunPlanner.FIRST_FLOOR - SNITCH_FLOOR, "10: %s is allowed on floor 49" % id)
	check_eq(hunt.calls_completed, 1, "9: the call is counted")
	check_eq(hunt.next_wave_budget(), roundi(tuned(&"hunt/wave_budget") + tuned(&"hunt/wave_growth")), "9: the next wave on this floor is bigger")
	check_eq(speaker_noise(first), "", "9: the loudspeaker is silent again")
	check_eq(director.state, FIGHT, "10: the floor is not cleared")

	# The snitch rests, then runs to another loudspeaker.
	var wave_at := director.elapsed
	var rest_place := snitch.global_position
	var runs := heard("run")
	check(await wait_for(func() -> bool: return heard("run") > runs, 400), "9: the snitch sets off again")
	check_near(director.elapsed - wave_at, tuned(&"snitch/rest"), "9: after snitch/rest", 0.15)
	check(flat(snitch.global_position).distance_to(flat(rest_place)) < 0.5, "9: it rested where it stood")
	var next_index := int(hunt_log.back().get_slice(":", 1))
	check(next_index != speaker_index(first), "9: to another loudspeaker")
	var second := await wait_call()
	if second == null:
		return true
	check(second != first, "9: the second call comes from that other loudspeaker")
	check(await wait_for(func() -> bool: return heard("wave") > 1, 400), "9: the second call runs out too")
	var more := _new_ids(known)
	check(RunPlanner.cost_of(more) <= roundi(tuned(&"hunt/wave_budget") + tuned(&"hunt/wave_growth")), "9: the second wave has the bigger budget (%s)" % [more])
	check(RunPlanner.cost_of(more) > RunPlanner.cost_of(arrived) or more.size() > arrived.size(), "9: and is bigger than the first (%s after %s)" % [more, arrived])
	return true


# --- rule 6: the call needs its caller -----------------------------------------------------------

func test_killing_the_snitch_at_the_loudspeaker_ends_the_call_for_good() -> bool:
	presets[&"hunt/call_duration"] = 30.0
	if not await start_snitch_floor():
		return true
	if not await burn_ammo_down_to(4):
		return true
	# The sleepers of one hall stay: the floor is not over when the snitch dies.
	await isolate_snitch(spare_hall())
	var speaker := await wait_call()
	if speaker == null:
		return true
	# Next to the snitch, on the side away from the loudspeaker: the kill is a swing.
	var beside := snitch.global_position + inward(speaker) * 1.4
	await place_player(beside.x, beside.z)
	if not await aim_at(snitch.global_position):
		return true
	check(speaker.is_calling() and snitch_alive(), "control: the call is running and the snitch stands at it")
	check_eq(player_hits.size(), 0, "11: the snitch does not attack a player who stands next to it")
	var ammo := gun.ammo
	await tap(&"melee")
	await physics_frames(ticks_for(tuned(&"melee/windup")) + 4)
	check(not snitch_alive(), "11: one swing kills the snitch")
	check_eq(gun.ammo, ammo + roundi(tuned(&"gun/ammo_per_melee_hit") + tuned(&"gun/ammo_per_melee_kill")), "11: the kill returns rounds as any melee kill does")
	check(not speaker.is_calling(), "6: with the snitch dead the call is cut")
	check_eq(speaker_noise(speaker), "", "6: the loudspeaker is silent")
	check_eq(heard("stopped"), 1, "6: the cut is announced once")
	await frames(2)
	check(not overlay.hud.get_hunt_meter().visible, "6: the hunt line leaves the HUD")
	check(not audio.is_call_sounding(), "6: the beeps stop")
	var entries := hunt_log.size()
	await wait_for(func() -> bool: return false, ticks_for(8.0))
	check_eq(heard("wave"), 0, "6: no reinforcements come")
	check_eq(hunt_log.size(), entries, "8: killing the snitch is final: nothing more of the hunt on this floor (%s)" % [hunt_log])
	check_eq(director.state, FIGHT, "control: the floor goes on with the sleepers that were left")
	check(is_asleep(spare_hall()), "control: and they still sleep")
	return true


## Edge case: a snitch killed on the run never called; the loudspeakers stay silent.
func test_a_snitch_killed_on_the_run_never_calls() -> bool:
	if not await start_snitch_floor():
		return true
	var others := enemies().size() - 1
	check(await wake_snitch_group(), "control: the group of the snitch wakes")
	check(await wait_for(func() -> bool: return heard("run") > 0, 90), "control: the snitch sets off")
	await wait_for(func() -> bool: return false, 60)
	check_eq(snitch.state, Snitch.State.RUN, "control: it is on the run")
	check(kill_snitch(), "control: the snitch is killed")
	await frames(2)
	check(not overlay.hud.get_hunt_meter().visible, "the line СТУКАЧ БЕЖИТ leaves the HUD with its death")
	check(not overlay.hud.get_runner_pointer().is_tracking(), "and the arrow to it")
	await wait_for(func() -> bool: return false, ticks_for(10.0))
	check_eq(heard("call"), 0, "a snitch killed on the run never called")
	check_eq(heard("run"), 1, "nobody else runs for it")
	for speaker in speakers():
		check_eq(speaker_noise(speaker), "", "the loudspeakers stay silent")
	check_eq(enemies().size(), others, "nobody came")
	check_eq(director.state, FIGHT, "control: the floor goes on with the rest")
	return true


## Edge case: pushed away from the loudspeaker, the snitch drops the call, comes
## back and asks again at the same one.
func test_a_snitch_pushed_away_drops_the_call_and_comes_back_to_the_same_loudspeaker() -> bool:
	presets[&"hunt/call_duration"] = 30.0
	if not await start_snitch_floor():
		return true
	await isolate_snitch()
	var speaker := await wait_call()
	if speaker == null:
		return true
	var index := speaker_index(speaker)
	await physics_frames(20)
	var post := snitch.global_position
	# A small push: still at the loudspeaker.
	snitch.apply_knockback(inward(speaker) * 7.0)
	var pushed := 0.0
	for tick in 40:
		await physics_frames(1)
		pushed = maxf(pushed, flat(snitch.global_position).distance_to(flat(post)))
	check(pushed > Snitch.POST_RADIUS and pushed < 1.2, "control: the small push moved the snitch %.2f m" % pushed)
	check(speaker.is_calling(), "6: a small push does not cut the call")
	check(await wait_for(func() -> bool: return flat(snitch.global_position).distance_to(flat(post)) < 0.3, 120), "6: the snitch walks back to its place")
	check_eq(heard("stopped"), 0, "6: nothing was announced")

	# A big push: out of reach.
	snitch.apply_knockback(inward(speaker) * 20.0)
	var far := 0.0
	for tick in 60:
		await physics_frames(1)
		far = maxf(far, flat(snitch.global_position).distance_to(flat(speaker.global_position)))
		if heard("stopped") > 0:
			break
	check(far > HuntDirector.CALLER_REACH, "control: the big push took the snitch %.2f m from the loudspeaker" % far)
	check_eq(heard("stopped"), 1, "6: pushed out of reach, the snitch loses the call")
	check_eq(speaker_noise(speaker), "", "6: the loudspeaker falls silent")
	check(snitch_alive(), "control: the snitch is alive")
	var again := await wait_call(600)
	check(again == speaker, "6: it comes back and calls again from the same loudspeaker")
	check_eq(heard("run"), 1, "6: it did not set off to another one (%s)" % [hunt_log])
	check_eq(heard("wave"), 0, "6: no reinforcements came for the dropped call")
	check_eq(hunt_log.back(), "call:%d" % index, "6: the second call is the last thing that happened (%s)" % [hunt_log])
	return true


# --- rules 7 and 8: the bullet in the loudspeaker ---------------------------------------------------

func test_a_bullet_in_the_calling_loudspeaker_stuns_the_snitch_and_sends_it_elsewhere() -> bool:
	presets[&"hunt/call_duration"] = 30.0
	if not await start_snitch_floor():
		return true
	await isolate_snitch()
	var speaker := await wait_call()
	if speaker == null:
		return true
	var stand := in_front_of(speaker)
	await place_player(stand.x, stand.z)
	if not await aim_at(mouth(speaker)):
		return true
	var hp := snitch.health.hp
	var ammo := gun.ammo
	await tap(&"shoot")
	await physics_frames(3)
	check_eq(gun.ammo, ammo - 1, "control: one round is fired")
	check_eq(heard("stopped"), 1, "7: a bullet in the calling loudspeaker cuts the call")
	check(not speaker.is_calling(), "7: the loudspeaker falls silent")
	check_near(snitch.health.hp, hp, "5: a shot from straight ahead passes the snitch, who stands to the side", 0.001)
	check_eq(snitch.state, Snitch.State.WAIT, "8: the snitch is stunned")
	var stunned_at := director.elapsed
	var place := snitch.global_position
	var runs := heard("run")
	check(await wait_for(func() -> bool: return heard("run") > runs, 300), "8: after the stun it sets off again")
	check_near(director.elapsed - stunned_at, tuned(&"snitch/stun"), "8: the stun lasts snitch/stun", 0.15)
	check(flat(snitch.global_position).distance_to(flat(place)) < 0.6, "8: it did not move while stunned")
	var next_index := int(hunt_log.back().get_slice(":", 1))
	check(next_index != speaker_index(speaker), "8: it runs to another loudspeaker")
	check_eq(heard("wave"), 0, "7: nobody came for the cut call")
	check_eq(hunt.next_wave_budget(), roundi(tuned(&"hunt/wave_budget")), "7: a cut call does not make the next wave bigger")
	var second := await wait_call()
	check(second != null and second != speaker, "8: a bullet only delays the call: it starts again elsewhere")
	return true


## Rule 7 and an edge case: the snitch on the line of fire shields the loudspeaker;
## a round of the piercer goes through it. The snitch is made tough for this test,
## otherwise the bullet would simply kill it.
func test_the_snitch_on_the_line_shields_the_loudspeaker_and_the_piercer_goes_through() -> bool:
	presets[&"hunt/call_duration"] = 60.0
	presets[&"snitch/hp"] = 30.0
	if not await start_snitch_floor():
		return true
	await isolate_snitch()
	var speaker := await wait_call()
	if speaker == null:
		return true
	# On the line from the loudspeaker through the snitch, beyond the snitch.
	var snitch_floor := Vector3(snitch.global_position.x, 0.0, snitch.global_position.z)
	var line := (snitch_floor - mouth(speaker)).normalized()
	var stand := Vector3.INF
	for reach: float in [4.0, 3.0, 5.0, 2.5]:
		var point := mouth(speaker) + line * (reach + snitch_floor.distance_to(mouth(speaker)))
		var local := arena.to_local(point)
		if arena.layout.is_free(Vector2(local.x, local.z), 0.5):
			stand = point
			break
	if stand == Vector3.INF:
		failures.append("arrangement: no free floor behind the snitch on the line to the loudspeaker")
		return true
	await place_player(stand.x, stand.z)
	if not await aim_at(mouth(speaker)):
		return true
	var hp := snitch.health.hp
	await tap(&"shoot")
	await physics_frames(3)
	check(snitch.health.hp < hp, "7: the bullet hits the snitch on the line (hp %.0f -> %.0f)" % [hp, snitch.health.hp])
	check(speaker.is_calling(), "7: and does not reach the loudspeaker behind it")
	check_eq(heard("stopped"), 0, "7: the call goes on")

	ImplantDb.find(&"piercer").apply()
	await physics_frames(ticks_for(tuned(&"gun/cooldown")) + 3)
	if not await aim_at(mouth(speaker)):
		return true
	hp = snitch.health.hp
	await tap(&"shoot")
	await physics_frames(3)
	check(snitch.health.hp < hp, "7: the piercing round hits the snitch")
	check_eq(heard("stopped"), 1, "7: and goes on into the loudspeaker: the call is cut")
	return true


# --- rule 11: the snitch is an enemy of the floor --------------------------------------------------

## The hunt is switched off, the snitch is the last one alive and stands at a
## loudspeaker across the floor. The floor must not hang and the HUD must lead to it.
func test_the_floor_waits_for_a_snitch_who_stands_far_away_with_the_hunt_off() -> bool:
	presets[&"hunt/enabled"] = 0.0
	if not await start_snitch_floor():
		return true
	if not await burn_ammo_down_to(4):
		return true
	var post := snitch.global_position
	await isolate_snitch()
	await wait_for(func() -> bool: return false, ticks_for(10.0))
	check(not snitch.is_dormant(), "control: the group of the snitch was woken")
	check_eq(hunt_log.size(), 0, "13: with the hunt off the snitch does not run and nothing is announced (%s)" % [hunt_log])
	check(flat(snitch.global_position).distance_to(flat(post)) < 0.5, "13: it stands at its post")
	check_eq(audio.play_count(&"hunt_runner"), 0, "13: no signal sounds")
	check(not overlay.hud.get_hunt_meter().visible, "13: no hunt line on the HUD")
	check_eq(heard("call") + heard("wave"), 0, "13: with the hunt off no loudspeaker calls (%s)" % [hunt_log])
	for speaker in speakers():
		check_eq(speaker_noise(speaker), "", "13: the loudspeakers are silent")
	check_eq(director.state, FIGHT, "11: the floor is not cleared while the snitch lives")
	check_eq(waves.alive_count(), 1, "control: the snitch is the last one alive")
	check_eq(overlay.hud.get_wave_text(), HALLS_LINE % [3, 4], "11: its hall is not counted as cleared")
	check_eq(player_hits.size(), 0, "11: the snitch never attacks")

	# From the far corner of the floor: something on the HUD has to point at it.
	var away := _far_corner_from(snitch.global_position)
	await place_player(away.x, away.z)
	await wait_for(func() -> bool: return false, ticks_for(EnemyPointer.SHOW_DELAY) + 20)
	await frames(2)
	var runner_arrow := overlay.hud.get_runner_pointer()
	var enemy_arrow := overlay.hud.get_enemy_pointer()
	check(enemy_arrow.is_arrow_visible() and enemy_arrow.get_pointed() == snitch, "11: the arrow to the enemies points at the snitch from across the floor")
	check(not runner_arrow.is_tracking(), "13: with the hunt off there is no arrow of the hunt")

	var beside := _free_spot_beside(snitch.global_position)
	await place_player(beside.x, beside.z)
	if not await aim_at(snitch.global_position):
		return true
	var ammo := gun.ammo
	await tap(&"melee")
	await physics_frames(ticks_for(tuned(&"melee/windup")) + 4)
	check(not snitch_alive(), "11: one swing kills it")
	check(gun.ammo > ammo, "11: and returns a round")
	check(await wait_for(func() -> bool: return director.state == CHOOSING, 200), "11: with the snitch dead the floor is cleared")
	await frames(2)
	check(not overlay.hud.get_hunt_meter().visible, "no hunt line over the implant choice")
	check(not runner_arrow.is_arrow_visible() and not enemy_arrow.is_arrow_visible(), "no arrow over the implant choice")
	return true


# --- rule 12: what ends a call -----------------------------------------------------------------------

func test_death_and_the_end_of_the_floor_cut_the_call_without_a_wave() -> bool:
	if not await start_snitch_floor():
		return true
	await isolate_snitch()
	var speaker := await wait_call()
	if speaker == null:
		return true
	await physics_frames(30)
	player.health.apply_hit(HitInfo.make(9999.0, HitInfo.KIND_AREA))
	await physics_frames(3)
	await frames(2)
	check_eq(director.state, RunDirector.State.DEAD, "control: the player is dead")
	check_eq(speaker_noise(speaker), "", "12: death cuts the call")
	check_eq(hunt_log.back(), "off", "12: the end of the hunt is announced")
	check(not overlay.hud.get_hunt_meter().visible, "12: no hunt line on the death screen")
	check(not audio.is_call_sounding(), "12: no beeps on the death screen")
	var place := snitch.global_position
	await physics_frames(ticks_for(tuned(&"hunt/call_duration")) + 120)
	check_eq(heard("wave"), 0, "12: nobody is called to a dead player")
	check_eq(heard("call"), 1, "12: no new call after the death")
	check(snitch.global_position.distance_to(place) < 0.05, "12: the snitch stands where the death found it")

	# The same floor again: everybody is killed during the call.
	await tap(&"restart")
	await frames(6)
	if not bind():
		return true
	director.begin(SNITCH_SEED, SNITCH_FLOOR)
	await physics_frames(3)
	hunt_log.clear()
	find_snitch()
	await isolate_snitch()
	speaker = await wait_call()
	if speaker == null:
		return true
	await physics_frames(30)
	kill_snitch()
	check(await wait_for(func() -> bool: return director.state == CHOOSING, 200), "12: with everybody dead the floor is cleared")
	await frames(2)
	check_eq(speaker_noise(speaker), "", "12: the end of the floor cuts the call")
	check(not overlay.hud.get_hunt_meter().visible, "12: no hunt line over the implant choice")
	await physics_frames(ticks_for(tuned(&"hunt/call_duration")) + 60)
	check_eq(heard("wave"), 0, "12: nobody comes while the player chooses")
	check_eq(waves.alive_count(), 0, "12: the floor is empty")
	if not await take_first_implant():
		return true
	hunt_log.clear()
	await physics_frames(120)
	check_eq(heard("call") + heard("wave"), 0, "12: the next floor starts with no call (%s)" % [hunt_log])
	return true


# --- rule 13: the switch ---------------------------------------------------------------------------------

## Rule 13 and an edge case: with the hunt off the floor has no running snitch.
## It stands where the switch found it and goes on when the hunt is back.
func test_the_switch_stops_the_snitch_where_it_is_and_lets_it_go_on() -> bool:
	presets[&"hunt/enabled"] = 0.0
	if not await start_snitch_floor():
		return true
	var post := snitch.global_position
	await isolate_snitch()
	await wait_for(func() -> bool: return false, ticks_for(6.0))
	check_eq(hunt_log.size(), 0, "13: switched off from the start, nothing of the hunt happens (%s)" % [hunt_log])
	check(flat(snitch.global_position).distance_to(flat(post)) < 0.5, "13: the snitch stands at its post")
	check_eq(waves.alive_count(), 1, "13: nobody comes")

	# A later SET wins: the knob is on.
	Tuning.add_modifier(&"qa:on", &"hunt/enabled", Tuning.Op.SET, 1.0)
	check(await wait_for(func() -> bool: return heard("run") == 1, 60), "13: switched on, the snitch sets off (%s)" % [hunt_log])

	# Off on the run.
	await wait_for(func() -> bool: return false, 60)
	Tuning.add_modifier(&"qa:off", &"hunt/enabled", Tuning.Op.SET, 0.0)
	await wait_for(func() -> bool: return false, 20)
	var place := snitch.global_position
	var entries := hunt_log.size()
	await wait_for(func() -> bool: return false, ticks_for(3.0))
	check(flat(snitch.global_position).distance_to(flat(place)) < 0.3, "13: switched off on the run, the snitch stands where it was")
	check(flat(snitch.global_position).distance_to(flat(post)) > 3.0, "control: and that is not its post")
	check_eq(hunt_log.size(), entries, "13: and nothing is announced (%s)" % [hunt_log])
	Tuning.remove_modifiers(&"qa:off")
	check(await wait_for(func() -> bool: return heard("run") == 2, 60), "13: switched on, it sets off again (%s)" % [hunt_log])
	var speaker := await wait_call()
	if speaker == null:
		return true

	# Off during the call, then on: it asks again at the same loudspeaker.
	await physics_frames(30)
	Tuning.add_modifier(&"qa:off", &"hunt/enabled", Tuning.Op.SET, 0.0)
	await physics_frames(3)
	check_eq(speaker_noise(speaker), "", "13: switched off during a call, the call is cut")
	await wait_for(func() -> bool: return false, ticks_for(tuned(&"hunt/call_duration")) + 60)
	check_eq(heard("wave"), 0, "13: nobody comes for the cut call")
	check_eq(heard("call"), 1, "13: no call while switched off")
	check(snitch_alive() and flat(snitch.global_position).distance_to(flat(speaker.global_position)) < HuntDirector.CALLER_REACH, "13: the snitch stays at the loudspeaker")
	Tuning.remove_modifiers(&"qa:off")
	var again := await wait_call(ticks_for(tuned(&"snitch/retry") + Snitch.ANSWER_SEC) + 60)
	check(again == speaker, "13: switched on, the snitch at the loudspeaker asks again and gets its call there (was Q8-1; %s)" % [hunt_log])
	check_eq(heard("run"), 2, "13: without running anywhere")
	return true


# --- one seed, one snitch ------------------------------------------------------------------------------------

func test_one_seed_gives_the_same_snitch_the_same_loudspeaker_and_the_same_wave() -> bool:
	var records: Array[String] = []
	if not await start_snitch_floor():
		return true
	for pass_index in 2:
		var record := "hall %d at %s" % [snitch_hall(), _point_text(snitch.global_position)]
		await isolate_snitch()
		var known: Dictionary[int, bool] = {snitch.get_instance_id(): true}
		if not await wait_for(func() -> bool: return heard("wave") > 0, 1800):
			failures.append("no wave came in 30 s (%s)" % [hunt_log])
			return true
		var ids := _new_ids(known)
		record += ", %s, came %s" % [",".join(PackedStringArray(hunt_log)), ids]
		records.append(record)
		if pass_index == 0:
			await tap(&"restart")
			await frames(6)
			if not bind():
				return true
			director.begin(SNITCH_SEED, SNITCH_FLOOR)
			await physics_frames(3)
			hunt_log.clear()
			find_snitch()
	check_eq(records[1], records[0], "one seed: the same hall, the same place, the same loudspeaker and the same wave")
	return true


# --- helpers ---------------------------------------------------------------------------------------------------

func _route_length(from: Vector3, to: Vector3) -> float:
	var route := snitch.nav.find_path(from, to)
	if route.is_empty():
		return INF
	var length := 0.0
	var last := flat(from)
	for point in route:
		length += last.distance_to(flat(point))
		last = flat(point)
	return length


## Planner ids of the enemies that are not in `known` yet; adds them to it.
func _new_ids(known: Dictionary[int, bool]) -> Array[StringName]:
	var out: Array[StringName] = []
	for enemy in enemies():
		if not known.has(enemy.get_instance_id()):
			known[enemy.get_instance_id()] = true
			out.append(StringName(kind_of(enemy).to_lower()))
	out.sort()
	return out


## A free floor point in the corner of the floor farthest from `point`.
func _far_corner_from(point: Vector3) -> Vector3:
	var bounds := arena.get_bounds()
	var best := Vector3.ZERO
	var best_distance := -1.0
	for corner: Vector2 in [bounds.position + Vector2(3.0, 3.0), Vector2(bounds.end.x - 3.0, bounds.position.y + 3.0), bounds.end - Vector2(3.0, 3.0), Vector2(bounds.position.x + 3.0, bounds.end.y - 3.0)]:
		for step in 6:
			var candidate := corner + (Vector2.ZERO - corner).normalized() * float(step)
			if arena.layout.is_free(candidate, 0.6):
				var world := Vector3(candidate.x, 0.0, candidate.y)
				if world.distance_to(point) > best_distance:
					best_distance = world.distance_to(point)
					best = world
				break
	return best


## A free floor point 1.4 m from `point`.
func _free_spot_beside(point: Vector3) -> Vector3:
	for step in 8:
		var angle := TAU * step / 8.0
		var candidate := point + Vector3(cos(angle), 0.0, sin(angle)) * 1.4
		var local := arena.to_local(candidate)
		if arena.layout.is_free(Vector2(local.x, local.z), 0.5):
			return candidate
	return point
