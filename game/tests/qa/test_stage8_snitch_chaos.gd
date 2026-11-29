## Stage 8 acceptance: attempts to break the snitch and the hunt on a big floor.
## Things that happen in the same tick, a second request, a pause and a restart
## on the run and during the call, reinforcements among sleepers, many floors
## with their doorways and obstacles. Then what the player sees and hears.
## Rules: docs/features/hunt/design.md.
extends "res://tests/qa/snitch_case.gd"

const HALLS_LINE := "залы %d из %d"
## A call of this length ends in the 30th tick after the tick it started in.
const SHORT_CALL := 0.5
const SHORT_CALL_TICKS := 30


## The snitch dies around the tick it reaches the loudspeaker. Whatever the tick:
## no wave, at most one call and that one cut, and nothing of the hunt afterwards.
func test_the_snitch_killed_around_the_tick_it_arrives_never_brings_a_wave() -> bool:
	if not await start_snitch_floor():
		return true
	# A dry pass: how many ticks the run takes.
	await isolate_snitch(spare_hall())
	var run_ticks := await _ticks_until(func() -> bool: return snitch.state == Snitch.State.ASK or snitch.state == Snitch.State.HOLD, 1800)
	check(run_ticks > 100, "control: the run takes %d ticks" % run_ticks)
	var seen_call := false
	var seen_none := false
	for offset: int in [-3, -2, -1, 0, 1, 2]:
		if not await _same_floor_again():
			return true
		await isolate_snitch(spare_hall())
		await _ticks_until(func() -> bool: return false, run_ticks + offset)
		var label := "killed %+d ticks from its arrival" % offset
		check(snitch_alive(), "control: the snitch is alive until then (%s)" % label)
		kill_snitch()
		await physics_frames(5)
		await frames(2)
		check(calling() == null, "no call is running after its death (%s)" % label)
		for speaker in speakers():
			check_eq(speaker_noise(speaker), "", "the loudspeakers are silent (%s)" % label)
		check(not overlay.hud.get_hunt_meter().visible, "the hunt line is gone (%s)" % label)
		check(not overlay.hud.get_runner_pointer().is_tracking() and not overlay.hud.get_hunt_pointer().is_tracking(), "no arrow of the hunt is left (%s)" % label)
		check(not audio.is_call_sounding(), "no beeps (%s)" % label)
		var entries := hunt_log.size()
		await wait_for(func() -> bool: return false, ticks_for(6.0))
		check_eq(heard("wave"), 0, "no wave comes for a dead snitch (%s: %s)" % [label, hunt_log])
		check(heard("call") <= 1, "one call at most (%s: %s)" % [label, hunt_log])
		check_eq(heard("stopped"), heard("call"), "a call that did start was cut (%s: %s)" % [label, hunt_log])
		check_eq(hunt_log.size(), entries, "nothing of the hunt happens later (%s: %s)" % [label, hunt_log])
		seen_call = seen_call or heard("call") == 1
		seen_none = seen_none or heard("call") == 0
	check(seen_call and seen_none, "control: the sweep crosses the arrival (a call started: %s, no call: %s)" % [seen_call, seen_none])
	return true


## The snitch dies around the last tick of its call. The call ends one way: cut,
## or run out with a wave. Never both, never neither; and nothing follows.
func test_the_snitch_dying_around_the_last_tick_of_the_call_gives_one_outcome() -> bool:
	presets[&"hunt/call_duration"] = SHORT_CALL
	if not await start_snitch_floor():
		return true
	var outcomes: Array[String] = []
	for wait_ticks: int in [27, 28, 29, 30, 31, 32]:
		await isolate_snitch(spare_hall())
		if await wait_call() == null:
			return true
		var alive := enemies().size()
		await physics_frames(wait_ticks)
		var label := "death %d ticks into a %d-tick call" % [wait_ticks, SHORT_CALL_TICKS]
		kill_snitch()
		await physics_frames(5)
		check_eq(heard("stopped") + heard("wave"), 1, "the call ends exactly one way (%s: %s)" % [label, hunt_log])
		check_eq(hunt.calls_completed, heard("wave"), "a wave is counted only when it came (%s)" % label)
		if heard("wave") == 1:
			check(enemies().size() > alive - 1, "a call that ran out brought its wave (%s)" % label)
		else:
			check_eq(enemies().size(), alive - 1, "a cut call brought nobody (%s)" % label)
		check(calling() == null, "the call is over (%s)" % label)
		var entries := hunt_log.size()
		await wait_for(func() -> bool: return false, ticks_for(5.0))
		check_eq(hunt_log.size(), entries, "nothing of the hunt happens after the death (%s: %s)" % [label, hunt_log])
		outcomes.append("wave" if heard("wave") == 1 else "cut")
		if not await _same_floor_again():
			return true
	check(outcomes.has("cut") and outcomes.has("wave"), "control: the sweep crosses the end of the call (%s)" % [outcomes])
	var first_wave := outcomes.find("wave")
	check(not outcomes.slice(first_wave).has("cut"), "a later death never cuts what an earlier one did not (%s)" % [outcomes])
	return true


## Edge case: while one call runs a second one does not start.
func test_a_second_request_during_a_call_changes_nothing() -> bool:
	presets[&"hunt/call_duration"] = 30.0
	if not await start_snitch_floor():
		return true
	await isolate_snitch()
	var speaker := await wait_call()
	if speaker == null:
		return true
	var other: Loudspeaker = null
	for candidate in speakers():
		if candidate != speaker:
			other = candidate
	var progress := speaker.call_progress()
	check(not hunt.request_call(snitch, other), "a request for another loudspeaker is refused during a call")
	check(not hunt.request_call(snitch, speaker), "and so is a second request for the same one")
	Events.hunt_call_requested.emit(snitch, other)
	Events.hunt_call_requested.emit(snitch, speaker)
	await physics_frames(10)
	check_eq(heard("call"), 1, "one call is running (%s)" % [hunt_log])
	check(calling() == speaker, "on the loudspeaker it started on")
	check_eq(speaker_noise(other), "", "the other loudspeaker is silent")
	check(speaker.call_progress() > progress, "and the countdown was not started over")
	check_eq(snitch.state, Snitch.State.HOLD, "the snitch holds the line")
	return true


func test_a_pause_freezes_the_run_and_the_call() -> bool:
	if not await start_snitch_floor():
		return true
	await isolate_snitch()
	await wait_for(func() -> bool: return heard("run") > 0, 90)
	await physics_frames(60)
	await tap(&"pause", 1)
	await frames(2)
	check(tree.paused, "control: paused while the snitch runs")
	var place := snitch.global_position
	var entries := hunt_log.size()
	var sounds := audio.play_count(&"hunt_runner")
	await frames(180)
	check(snitch.global_position.distance_to(place) < 0.001, "the snitch does not run in a pause")
	check_eq(hunt_log.size(), entries, "nothing of the hunt happens in a pause")
	check_eq(audio.play_count(&"hunt_runner"), sounds, "no signal sounds in a pause")
	await tap(&"pause", 1)
	await frames(2)
	var speaker := await wait_call()
	if speaker == null:
		return true
	var called_at := director.elapsed
	await physics_frames(20)
	await tap(&"pause", 1)
	await frames(2)
	check(tree.paused, "control: paused during the call")
	var progress := speaker.call_progress()
	var beeps := audio.play_count(&"hunt_beep")
	await frames(ticks_for(tuned(&"hunt/call_duration")) * 2)
	check_near(speaker.call_progress(), progress, "the countdown stands still in a pause", 0.0001)
	check_eq(audio.play_count(&"hunt_beep"), beeps, "no beeps in a pause")
	check_eq(heard("wave"), 0, "no wave comes in a pause")
	await tap(&"pause", 1)
	await frames(2)
	check(await wait_for(func() -> bool: return heard("wave") > 0, 400), "after the pause the call runs out")
	check_near(director.elapsed - called_at, tuned(&"hunt/call_duration"), "in its hunt/call_duration of game time", 0.1)
	return true


## R while the snitch runs, R during the call, R from the pause screen, N.
func test_a_restart_on_the_run_and_during_the_call_leaves_nothing_of_the_hunt() -> bool:
	presets[&"hunt/call_duration"] = 30.0
	if not await start_snitch_floor():
		return true
	for way: String in ["restart on the run", "restart during the call", "restart from the pause during the call", "new_run during the call"]:
		await isolate_snitch()
		check(await wait_for(func() -> bool: return heard("run") > 0, 90), "control: the snitch runs before %s" % way)
		await physics_frames(60)
		if way != "restart on the run":
			if await wait_call() == null:
				return true
			await physics_frames(20)
		var old_scene := main
		if way == "restart from the pause during the call":
			await tap(&"pause", 1)
			await frames(2)
			check(tree.paused, "control: paused")
		await tap(&"new_run" if way.begins_with("new_run") else &"restart")
		await frames(6)
		check(not is_instance_valid(old_scene), "control: %s reloads the run" % way)
		if not bind():
			return true
		hunt_log.clear()
		check(not tree.paused, "%s: the new run is not paused" % way)
		check_near(Engine.time_scale, 1.0, "%s: time is normal" % way, 0.001)
		check_eq(plan().number, RunPlanner.FIRST_FLOOR, "%s: the run starts from floor 50" % way)
		check(find_snitch() == null, "%s: floor 50 has no snitch" % way)
		check_eq(speakers().size(), 4, "%s: four loudspeakers of the new floor" % way)
		for speaker in speakers():
			check_eq(speaker_noise(speaker), "", "%s: all silent" % way)
		check(not overlay.hud.get_hunt_meter().visible, "%s: no hunt line on the HUD" % way)
		check(not overlay.hud.get_runner_pointer().is_tracking(), "%s: no arrow to a snitch" % way)
		check(not overlay.hud.get_hunt_pointer().is_tracking(), "%s: no arrow to a loudspeaker" % way)
		check(not audio.is_call_sounding(), "%s: no call is heard" % way)
		var count := enemies().size()
		await wait_for(func() -> bool: return false, ticks_for(4.0))
		check_eq(hunt_log.size(), 0, "%s: nothing of the old hunt happens in the new run (%s)" % [way, hunt_log])
		check(enemies().size() <= count, "%s: nobody comes" % way)
		# Back to the floor with the snitch for the next way.
		director.begin(SNITCH_SEED, SNITCH_FLOOR)
		await physics_frames(3)
		hunt_log.clear()
		journal.clear()
		if find_snitch() == null:
			failures.append("arrangement: no snitch after %s" % way)
			return true
	return true


func test_the_death_of_the_player_stops_a_running_snitch() -> bool:
	if not await start_snitch_floor():
		return true
	await isolate_snitch(spare_hall())
	check(await wait_for(func() -> bool: return heard("run") > 0, 90), "control: the snitch sets off")
	await wait_for(func() -> bool: return false, 90)
	check_eq(snitch.state, Snitch.State.RUN, "control: it is on the run")
	player.health.apply_hit(HitInfo.make(9999.0, HitInfo.KIND_AREA))
	await physics_frames(3)
	await frames(2)
	check_eq(director.state, RunDirector.State.DEAD, "control: the player is dead")
	check_eq(hunt_log.back(), "off", "the hunt ends with the player")
	check(not overlay.hud.get_hunt_meter().visible, "the line СТУКАЧ БЕЖИТ leaves the death screen")
	check(not overlay.hud.get_runner_pointer().is_tracking(), "and the arrow to the snitch")
	var place := snitch.global_position
	var entries := hunt_log.size()
	await physics_frames(ticks_for(10.0))
	check(snitch.global_position.distance_to(place) < 0.3, "the snitch stops where the death found it")
	check_eq(hunt_log.size(), entries, "nothing of the hunt happens after the death (%s)" % [hunt_log])
	for speaker in speakers():
		check_eq(speaker_noise(speaker), "", "the loudspeakers stay silent")
	check(not audio.is_call_sounding(), "no call is heard on the death screen")
	return true


## Reinforcements appear at spawn points all over a big floor, also in halls where
## a group sleeps. They wake nobody, change nothing in the halls line, come for
## the player, and the floor waits for them.
func test_reinforcements_on_a_big_floor_leave_the_sleepers_asleep_and_come_for_the_player() -> bool:
	if not await start_snitch_floor():
		return true
	var spare := spare_hall()
	await isolate_snitch(spare)
	await frames(2)
	# Killing a sleeping group wakes it first; from here on nobody should wake.
	journal.clear()
	var line := overlay.hud.get_wave_text()
	check_eq(line, HALLS_LINE % [2, 4], "control: two halls are cleared, the snitch and the sleepers hold the other two")
	var known: Dictionary[int, bool] = {}
	for enemy in enemies():
		known[enemy.get_instance_id()] = true
	var came: Array[Enemy] = []
	var halls_used: Dictionary[int, bool] = {}
	for wave_index in 3:
		if not await wait_for(func() -> bool: return heard("wave") > wave_index, 2400):
			failures.append("wave %d did not come (%s)" % [wave_index + 1, hunt_log])
			return true
		for enemy in enemies():
			if known.has(enemy.get_instance_id()):
				continue
			known[enemy.get_instance_id()] = true
			came.append(enemy)
			halls_used[hall_at(enemy.global_position)] = true
			check(not enemy is Snitch, "10: no snitch among reinforcements")
			check(not enemy.is_active(), "10: a reinforcement appears under a spawn mark")
			check(not enemy.is_dormant(), "10: and awake")
			var local := arena.to_local(enemy.global_position)
			check(arena.layout.is_free(Vector2(local.x, local.z), enemy.body_radius - WALL_SLACK), "10: %s appears clear of walls at %s" % [kind_of(enemy), _point_text(enemy.global_position)])
			check(_near_a_spawn_point(enemy), "10: %s appears at a spawn point of the floor" % kind_of(enemy))
	var came_ids: Array[StringName] = []
	for enemy in came:
		came_ids.append(StringName(kind_of(enemy).to_lower()))
	check_eq(RunPlanner.cost_of(came_ids), 2 + 3 + 4, "9: three waves on floor 49 spend budgets of 2, 3 and 4 (%s)" % [came_ids])
	check(halls_used.size() >= 2, "control: reinforcements appeared in more than one hall (%s)" % [halls_used.keys()])
	check(is_asleep(spare), "8: reinforcements do not wake a sleeping group (they appeared in halls %s, hall %d sleeps)" % [halls_used.keys(), spare])
	check_eq(overlay.hud.get_wave_text(), line, "the halls line does not change with reinforcements")
	check_eq(said("woken"), 0, "8: nobody was woken by the waves (%s)" % [journal])

	var arrived := await wait_for(func() -> bool: return _away(came).is_empty(), 3600)
	check(arrived, "10: every reinforcement comes for the player (still away: %s)" % [_away(came)])

	# The floor waits for them: everybody of the halls dies, the reinforcements live.
	kill_snitch()
	kill_group(spare)
	await wait_for(func() -> bool: return false, ticks_for(tuned(&"wave/clear_beat")) * 3)
	await frames(1)
	check_eq(overlay.hud.get_wave_text(), HALLS_LINE % [4, 4], "all four halls are cleared")
	check_eq(director.state, FIGHT, "10: the floor is not cleared while reinforcements live")
	check(waves.alive_count() > 0, "control: reinforcements are alive")
	for enemy in enemies():
		enemy.health.invulnerable = false
		kill(enemy)
	check(await wait_for(func() -> bool: return director.state == CHOOSING, 200), "10: with them dead the floor is cleared")
	return true


## Twelve floors with a snitch, each with its own rooms, doorways and obstacles;
## the snitch starts in every room of the pool. With nobody in its way it has to
## get to a loudspeaker and call on every one of them.
func test_the_snitch_alone_gets_to_a_loudspeaker_on_many_floors() -> bool:
	if not await start_snitch_floor():
		return true
	var slowest := await run_many_floors(true)
	check(slowest > 0.0 and slowest < 12.0, "3: the slowest snitch needed %.1f s from waking to the call" % slowest)
	return true


## Was Q8-2. The same twelve floors with everybody alive: the group of the snitch
## runs the other way, the groups of other halls sleep at their posts on its
## route. The snitch goes through other enemies.
func test_the_snitch_gets_to_a_loudspeaker_with_everybody_in_the_way() -> bool:
	if not await start_snitch_floor():
		return true
	var slowest := await run_many_floors(false)
	check(slowest > 0.0 and slowest < 15.0, "3: the slowest snitch needed %.1f s from waking to the call" % slowest)
	return true


# --- what the player sees and hears -----------------------------------------------------------

func test_the_hud_follows_the_snitch_from_the_run_to_the_call_and_never_shows_two_arrows() -> bool:
	if not await start_snitch_floor():
		return true
	var meter := overlay.hud.get_hunt_meter()
	var runner_arrow := overlay.hud.get_runner_pointer()
	var speaker_arrow := overlay.hud.get_hunt_pointer()
	var enemy_arrow := overlay.hud.get_enemy_pointer()
	await frames(2)
	check(not meter.visible, "no hunt line while the snitch sleeps")
	check_eq(audio.play_count(&"hunt_runner"), 0, "no signal before it runs")
	await isolate_snitch(spare_hall())
	check(await wait_for(func() -> bool: return heard("run") > 0, 90), "control: the snitch sets off")
	await frames(2)
	check(meter.visible and meter.is_runner_shown(), "the hunt line appears when the snitch sets off")
	check_eq(meter.get_caption_text(), HuntMeter.CAPTION_RUNNER, "it says СТУКАЧ БЕЖИТ")
	check_eq(audio.play_count(&"hunt_runner"), 1, "the signal sounds once")
	check(runner_arrow.get_pointed() == snitch, "the snitch arrow follows the snitch")
	check(enemy_arrow.is_suppressed(), "the arrow to the enemies gives way")

	# From the corner of the floor farthest from the snitch: it is outside the frame.
	var away := _far_corner_from(snitch.global_position)
	await place_player(away.x, away.z)
	await frames(3)
	var most := _arrows_shown()
	check(runner_arrow.is_arrow_visible(), "the arrow shows where the snitch is when it is outside the frame")
	check_eq(runner_arrow.get_label_text(), HuntPointer.RUNNER_LABEL_TEXT, "it is named СТУКАЧ")
	var camera := tree.root.get_camera_3d()
	var on_screen := camera.unproject_position(snitch.global_position + Vector3(0.0, 1.0, 0.0))
	check((on_screen - runner_arrow.get_arrow_position()).normalized().dot(runner_arrow.get_arrow_direction()) > 0.9, "the arrow points towards the snitch")
	for block: String in ["Resources", "FloorLine"]:
		var rect := (overlay.hud.get_node(NodePath(block)) as Control).get_global_rect()
		check(not rect.has_point(runner_arrow.get_arrow_position()), "the arrow does not lie on the %s block" % block)
		check(not rect.intersects(runner_arrow.get_label_rect()), "its word does not lie on the %s block" % block)

	var speaker: Loudspeaker = null
	for tick in 1800:
		if calling() != null:
			speaker = calling()
			break
		player.health.heal(99.0)
		await physics_frames(1)
		most = maxi(most, _arrows_shown())
	if speaker == null:
		failures.append("no call in 30 s (%s)" % [hunt_log])
		return true
	await frames(2)
	check(meter.is_calling() and meter.get_caption_text().begins_with(HuntMeter.CAPTION_CALL), "when the call starts the line turns into the countdown (%s)" % meter.get_caption_text())
	check(not meter.is_runner_shown(), "СТУКАЧ БЕЖИТ is gone")
	check(not runner_arrow.is_tracking(), "the snitch arrow is gone")
	check(speaker_arrow.get_pointed() == speaker, "the loudspeaker arrow points at the calling loudspeaker")
	check(enemy_arrow.is_suppressed(), "the arrow to the enemies still gives way")
	for tick in 600:
		if heard("wave") > 0:
			break
		player.health.heal(99.0)
		await physics_frames(1)
		most = maxi(most, _arrows_shown())
	await frames(2)
	check_eq(heard("wave"), 1, "control: the call ran out")
	check(not meter.visible, "after the wave the hunt line is gone while the snitch rests")
	check(not speaker_arrow.is_tracking(), "the loudspeaker arrow is gone")
	check(not enemy_arrow.is_suppressed(), "the arrow to the enemies may come back")
	check(await wait_for(func() -> bool: return heard("run") > 1, 300), "control: the snitch sets off again")
	await frames(2)
	check_eq(meter.get_caption_text(), HuntMeter.CAPTION_RUNNER, "СТУКАЧ БЕЖИТ is back for the second run")
	check_eq(audio.play_count(&"hunt_runner"), 2, "and the signal sounds again")
	for tick in 60:
		await physics_frames(1)
		most = maxi(most, _arrows_shown())
	kill_snitch()
	await physics_frames(2)
	await frames(2)
	check(not meter.visible, "the line goes when the snitch dies")
	check(not runner_arrow.is_tracking(), "and the snitch arrow")
	check(most <= 1, "two arrows are never on the screen at once (most at once: %d)" % most)
	return true


## Was Q8-3. Rule 13: with the hunt switched off the floor has no running snitch. The
## switch is turned off while the snitch is on its run.
func test_the_hud_drops_the_running_snitch_when_the_hunt_is_switched_off() -> bool:
	if not await start_snitch_floor():
		return true
	await isolate_snitch()
	check(await wait_for(func() -> bool: return heard("run") == 1, 90), "control: the snitch sets off")
	await wait_for(func() -> bool: return false, 60)
	# The same call the debug panel makes.
	Tuning.set_value(&"hunt/enabled", 0.0)
	await wait_for(func() -> bool: return false, 30)
	var place := snitch.global_position
	await wait_for(func() -> bool: return false, ticks_for(2.0))
	await frames(2)
	check(flat(snitch.global_position).distance_to(flat(place)) < 0.3, "control: the snitch stands where the switch found it")
	check(not overlay.hud.get_hunt_meter().visible, "13: the line СТУКАЧ БЕЖИТ is gone while the hunt is off (%s)" % overlay.hud.get_hunt_meter().get_caption_text())
	check(not overlay.hud.get_runner_pointer().is_tracking(), "13: the arrow СТУКАЧ is gone")
	check(not overlay.hud.get_enemy_pointer().is_suppressed(), "13: the arrow to the enemies is free to show the way to it")
	return true


# --- helpers ----------------------------------------------------------------------------------------

## Steps the game, healing the player, until `condition` is true. Returns the ticks it took.
func _ticks_until(condition: Callable, limit: int) -> int:
	for tick in limit:
		if condition.call():
			return tick
		player.health.heal(99.0)
		await physics_frames(1)
	return limit


## The floor with the snitch from its start, in the same scene.
func _same_floor_again() -> bool:
	director.begin(SNITCH_SEED, SNITCH_FLOOR)
	await physics_frames(3)
	hunt_log.clear()
	journal.clear()
	if find_snitch() == null:
		failures.append("arrangement: no snitch on the floor after starting it again")
		return false
	return true


func _arrows_shown() -> int:
	var count := 0
	for pointer: EdgePointer in [overlay.hud.get_runner_pointer(), overlay.hud.get_hunt_pointer(), overlay.hud.get_enemy_pointer()]:
		if pointer.is_arrow_visible():
			count += 1
	return count


func _near_a_spawn_point(enemy: Enemy) -> bool:
	var reach := tuned(&"wave/spawn_spread") * 2.0 + 0.01
	for point in arena.get_enemy_spawns():
		if flat(point).distance_to(flat(enemy.global_position)) <= reach:
			return true
	return false


## Living enemies of `list` that are neither in the player's hall nor within 14 m of the player.
func _away(list: Array[Enemy]) -> Array[String]:
	var out: Array[String] = []
	var here := hall_at(player.global_position)
	for enemy in list:
		if not is_instance_valid(enemy) or enemy.health.is_dead():
			continue
		if hall_at(enemy.global_position) == here or flat(enemy.global_position).distance_to(flat(player.global_position)) <= 14.0:
			continue
		out.append("%s@%s" % [kind_of(enemy), _point_text(enemy.global_position)])
	return out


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
