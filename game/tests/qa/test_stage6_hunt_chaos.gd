## Stage 6 acceptance: attempts to break the hunt on the real run scene. Things
## that happen in the same tick, a pause, a restart and a death in the middle of
## a call, an empty magazine, a floor flooded with reinforcements.
## Rules: docs/features/hunt/design.md.
extends "res://tests/qa/hunt_case.gd"

const SEED := 271828
const FIGHT := RunDirector.State.FIGHT
const CHOOSING := RunDirector.State.CHOOSING
## A call of this length ends in the 30th tick after the tick it started in.
const SHORT_CALL := 0.5
const SHORT_CALL_TICKS := 30


## The trigger is pulled around the last tick of the call. Whatever the tick, the
## call ends one way: stopped, or run out with a wave. Never both, never neither.
func test_a_shot_around_the_last_tick_of_a_call_gives_one_outcome() -> bool:
	# Long fill: the aim is set before the call starts.
	if not await start_hunt(SEED, 6.0, SHORT_CALL):
		return true
	var outcomes: Array[String] = []
	for wait_ticks: int in [26, 27, 28, 29, 30, 31]:
		journal.clear()
		# One seed: the first call of the floor always comes from the same loudspeaker.
		var expected := speakers()[_first_caller()]
		if not await stand_in_front_of(expected) or not await aim_at(mouth(expected)):
			return true
		var speaker := await wait_call(500)
		if speaker == null:
			return true
		check(speaker == expected, "control: the loudspeaker the player aims at is the one that calls")
		var alive := waves.alive_count()
		var ammo := gun.ammo
		await physics_frames(wait_ticks)
		await tap(&"shoot")
		await physics_frames(10)
		var stopped := said("stopped")
		var came := said("wave")
		var label := "trigger %d ticks into a %d-tick call" % [wait_ticks, SHORT_CALL_TICKS]
		check_eq(stopped + came, 1, "the call ends exactly one way (%s: %s)" % [label, journal])
		check_eq(gun.ammo, ammo - 1, "the round is spent either way (%s)" % label)
		check_eq(hunt.calls_interrupted, stopped, "stopped calls are counted as announced (%s)" % label)
		check_eq(hunt.calls_completed, came, "missed calls are counted as announced (%s)" % label)
		if stopped == 1:
			check_eq(waves.alive_count(), alive, "a stopped call brings nobody (%s)" % label)
		else:
			check(waves.alive_count() > alive, "a missed call brings a wave (%s)" % label)
		check(calling() == null, "the call is over (%s)" % label)
		check_eq(speaker_noise(speaker), "", "the loudspeaker is quiet (%s)" % label)
		outcomes.append("stop" if stopped == 1 else "wave")
		await tap(&"restart")
		await frames(6)
		if not bind():
			return true
	check(outcomes.has("stop") and outcomes.has("wave"), "control: the sweep crosses the end of the call (%s)" % [outcomes])
	var first_wave := outcomes.find("wave")
	check(not outcomes.slice(first_wave).has("stop"), "a later shot never stops what an earlier one could not (%s)" % [outcomes])
	return true


## The last enemy of the floor dies around the tick the reinforcements arrive.
## Either nobody comes and the floor is cleared, or the wave comes and the floor
## waits for it. The choice never opens over living enemies and the floor never hangs.
func test_the_last_enemy_dying_as_the_call_ends_never_strands_the_floor() -> bool:
	if not await start_hunt(SEED, 0.5, SHORT_CALL):
		return true
	var outcomes: Array[String] = []
	for wait_ticks: int in [27, 28, 29, 30, 31, 32]:
		journal.clear()
		kill_all()
		await physics_frames(3)
		check_eq(waves.wave_index, waves.wave_count - 1, "control: the last wave is on the floor")
		if await wait_call(200) == null:
			return true
		await physics_frames(wait_ticks)
		kill_all()
		var label := "last kill %d ticks into a %d-tick call" % [wait_ticks, SHORT_CALL_TICKS]
		var came := false
		for tick in 400:
			if director.state != FIGHT:
				break
			if waves.alive_count() > 0:
				came = true
				kill_all()
			await physics_frames(1)
		check_eq(director.state, CHOOSING, "the floor is cleared in the end (%s)" % label)
		check_eq(waves.alive_count(), 0, "nobody is alive when the choice opens (%s)" % label)
		check_eq(_living_enemies(), 0, "no enemy stands on the floor under the choice (%s)" % label)
		await physics_frames(90)
		check_eq(_living_enemies(), 0, "and nobody comes while the player chooses (%s)" % label)
		check_eq(director.state, CHOOSING, "the choice stays open (%s)" % label)
		check(calling() == null, "nothing calls on the choice screen (%s)" % label)
		outcomes.append("wave" if came else "none")
		await tap(&"restart")
		await frames(6)
		if not bind():
			return true
	check(outcomes.has("none"), "control: an early kill ends the floor with nobody coming (%s)" % [outcomes])
	return true


func test_a_pause_during_a_call_freezes_the_countdown() -> bool:
	const CALL := 2.0
	if not await start_hunt(SEED, 0.5, CALL):
		return true
	var speaker := await wait_call(200)
	if speaker == null:
		return true
	var called_at := director.elapsed
	await physics_frames(20)
	await tap(&"pause", 1)
	await frames(2)
	check(tree.paused, "control: the game is paused")
	var progress := speaker.call_progress()
	var meter := overlay.hud.get_hunt_meter()
	var shown := meter.time_left()
	var beeps := audio.play_count(&"hunt_beep")
	var ammo := gun.ammo
	await frames(ticks_for(CALL) * 2)
	await tap(&"shoot")
	await frames(10)
	check(tree.paused, "control: still paused")
	check(speaker.is_calling(), "the call survives the pause")
	check_near(speaker.call_progress(), progress, "the countdown stands still in a pause", 0.0001)
	check_near(meter.time_left(), shown, "the countdown on the HUD stands still too", 0.0001)
	check_eq(audio.play_count(&"hunt_beep"), beeps, "no beeps in a pause")
	check_eq(said("wave") + said("stopped"), 0, "nothing happens to the call in a pause")
	check_eq(gun.ammo, ammo, "the gun does not fire in a pause")

	await tap(&"pause", 1)
	await frames(2)
	check(not tree.paused, "control: the game goes on")
	if not await wait_call_end(300):
		return true
	check_eq(said("wave"), 1, "after the pause the call runs out and the wave comes once")
	check_near(director.elapsed - called_at, CALL, "the call took its hunt/call_duration of game time", 0.08)
	return true


## R, N and R from the pause screen in the middle of a call.
func test_a_restart_during_a_call_starts_a_clean_hunt() -> bool:
	const FILL := 0.5
	if not await start_hunt(SEED, FILL, 3.0):
		return true
	for way: String in ["restart", "new_run", "restart from the pause"]:
		if await wait_call(300) == null:
			return true
		await physics_frames(20)
		var old_scene := main
		if way == "restart from the pause":
			await tap(&"pause", 1)
			await frames(2)
			check(tree.paused, "control: paused during the call")
			await tap(&"restart")
		else:
			await tap(StringName(way))
		await frames(6)
		check(not is_instance_valid(old_scene), "control: %s reloads the run" % way)
		if not bind():
			return true
		journal.clear()
		check(not tree.paused, "%s: the new run is not paused" % way)
		check_near(Engine.time_scale, 1.0, "%s: time is normal" % way, 0.001)
		check_eq(hunt.state, HuntDirector.State.RISING, "%s: the hunt of the new run is filling" % way)
		check_near(hunt.level, director.elapsed / FILL, "%s: the meter starts from zero with the new run" % way, 0.02)
		check(calling() == null, "%s: nobody calls" % way)
		check_eq(loudspeakers_in_tree().size(), 2, "%s: only the two loudspeakers of the new room exist" % way)
		for speaker in speakers():
			check_eq(speaker_noise(speaker), "", "%s: the loudspeakers are quiet" % way)
		check(not overlay.hud.get_hunt_meter().is_calling(), "%s: the HUD shows no call" % way)
		check(not overlay.hud.get_hunt_pointer().is_tracking(), "%s: the HUD points at no loudspeaker" % way)
		check(not audio.is_call_sounding(), "%s: no call is sounding" % way)
		var alive := waves.alive_count()
		var speaker := await wait_call(300)
		if speaker == null:
			return true
		check_near(director.elapsed, FILL, "%s: the first call of the new run comes after the whole fill time" % way, 0.06)
		check_eq(journal, ["call:%d" % speaker_index(speaker)] as Array[String], "%s: nothing of the old call is announced" % way)
		check_eq(waves.alive_count(), alive, "%s: nobody came for the old call" % way)
	return true


## The player dies around the tick the call ends. After the death nothing more happens.
func test_death_around_the_last_tick_of_a_call_ends_the_hunt() -> bool:
	if not await start_hunt(SEED, 0.5, SHORT_CALL):
		return true
	for wait_ticks: int in [28, 29, 30, 31]:
		journal.clear()
		var speaker := await wait_call(200)
		if speaker == null:
			return true
		await physics_frames(wait_ticks)
		var label := "death %d ticks into a %d-tick call" % [wait_ticks, SHORT_CALL_TICKS]
		var waves_before_death := said("wave")
		player.health.apply_hit(HitInfo.make(9999.0, HitInfo.KIND_AREA))
		await physics_frames(2)
		check_eq(director.state, RunDirector.State.DEAD, "control: the player is dead (%s)" % label)
		var alive := waves.alive_count()
		var calls := said("call")
		await physics_frames(120)
		check_eq(said("wave"), waves_before_death, "no wave is called to a dead player (%s: %s)" % [label, journal])
		check_eq(said("call"), calls, "no call starts after the death (%s)" % label)
		check_eq(waves.alive_count(), alive, "nobody comes after the death (%s)" % label)
		check_eq(hunt.state, HuntDirector.State.OFF, "the hunt is over (%s)" % label)
		check_near(hunt.level, 0.0, "the meter is empty (%s)" % label, 0.0001)
		for each in speakers():
			check_eq(speaker_noise(each), "", "the loudspeakers are quiet (%s)" % label)
		check(not overlay.hud.get_hunt_meter().visible, "the hunt line is gone from the death screen (%s)" % label)
		check(not audio.is_call_sounding(), "no call is sounding (%s)" % label)
		await tap(&"restart")
		await frames(6)
		if not bind():
			return true
	return true


## Edge case: no round in the magazine when the loudspeaker calls.
func test_an_empty_gun_cannot_stop_a_call_until_a_swing_returns_a_round() -> bool:
	if not await start_hunt(SEED, 8.0, 60.0):
		return true
	if not await burn_ammo_down_to(0):
		return true
	var speaker := await wait_call(900)
	if speaker == null or not await stand_in_front_of(speaker):
		return true
	if not await aim_at(mouth(speaker)):
		return true
	await tap(&"shoot")
	await physics_frames(6)
	check(speaker.is_calling(), "a dry click does not stop the call")
	check_eq(said("stopped"), 0, "and announces nothing")
	check_eq(gun.ammo, 0, "control: the magazine is empty")

	# An enemy within reach, in front of the player: the swing that feeds the gun.
	var enemy := enemies()[0]
	var near := player.global_position + (mouth(speaker) - player.global_position).normalized() * 1.2
	enemy.global_position = Vector3(near.x, enemy.global_position.y, near.z)
	enemy.reset_physics_interpolation()
	enemy.health.invulnerable = false
	await physics_frames(3)
	await tap(&"melee")
	await physics_frames(ticks_for(tuned(&"melee/windup")) + 4)
	check(gun.ammo >= 1, "the swing returns a round (ammo %d)" % gun.ammo)
	check(speaker.is_calling(), "the swing itself does not stop the call")
	# Out of the line of fire again.
	if is_instance_valid(enemy):
		enemy.health.invulnerable = true
		var spawn := arena.get_player_spawn()
		enemy.global_position = Vector3(spawn.x, enemy.global_position.y, spawn.z)
		enemy.reset_physics_interpolation()
	await physics_frames(ticks_for(tuned(&"melee/cooldown")) + 3)
	check(await fire(), "control: the returned round is fired")
	check(not speaker.is_calling(), "the round a swing returned stops the call")
	check_eq(said("stopped"), 1, "the stop is announced")
	return true


## Eight calls in a row are missed. The floor fills up, stays sound and can be cleared.
func test_a_floor_flooded_with_reinforcements_can_still_be_cleared() -> bool:
	if not await start_hunt(SEED, 0.2, 0.2):
		return true
	var known: Dictionary[int, bool] = {}
	new_enemies(known)
	var base := roundi(tuned(&"hunt/wave_budget"))
	var total := waves.alive_count()
	for round_index in 8:
		if await wait_call(200) == null or not await wait_call_end(200):
			return true
		var came := 0
		for enemy in enemies():
			if known.has(enemy.get_instance_id()):
				continue
			known[enemy.get_instance_id()] = true
			came += 1
			check_eq(_spawn_problem(enemy), "", "wave %d: %s appears in a sound place" % [round_index + 1, kind_of(enemy)])
		# Raiders only on floor 50, one budget point each, and no more than a wave holds.
		check_eq(came, mini(base + round_index, RunPlanner.MAX_PER_WAVE), "wave %d has the size its budget buys" % (round_index + 1))
		total += came
	check_eq(waves.alive_count(), total, "everybody who came is counted")
	check_eq(director.state, FIGHT, "control: the fight goes on")
	if not await _kill_until_cleared():
		return true
	check_eq(director.state, CHOOSING, "with all of them dead the floor is cleared")
	check_eq(_living_enemies(), 0, "nobody is left")
	check(calling() == null, "nothing calls on the choice screen")
	return true


# --- helpers --------------------------------------------------------------------------

## Index of the loudspeaker that makes the first call on floor 50 of SEED.
## Found once by a dry run of the plan: the hunt takes it from the floor's own generator.
func _first_caller() -> int:
	var rng := director.run.current().rng(FloorPlan.STREAM_HUNT)
	return rng.randi() % speakers().size()


func _living_enemies() -> int:
	var count := 0
	for node in tree.get_nodes_in_group(Enemy.GROUP):
		if is_instance_valid(node) and not node.is_queued_for_deletion() and node is Enemy and node.is_inside_tree():
			var enemy: Enemy = node
			if not enemy.health.is_dead():
				count += 1
	return count


func _kill_until_cleared() -> bool:
	for tick in 600:
		if director.state != FIGHT:
			return true
		kill_all()
		await physics_frames(1)
	failures.append("the floor did not clear in 600 ticks of killing everybody")
	return false
