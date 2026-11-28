## Stage 6 checks that fail on a defect of the game (docs/qa/stage6-acceptance.md,
## Q6-1 ... Q6-3). Held out of the run: the runner picks up test_*.gd only.
## To run them, copy this file as test_stage6_held.gd and use -Filter stage6_held.
extends "res://tests/qa/hunt_case.gd"

const SEED := 271828


## Q6-1. Rule 6: a bullet outside a call does nothing to a loudspeaker. The player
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


## Q6-1, the same cause. An enemy stands at the wall beyond a silent loudspeaker,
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


## Q6-1, the same cause. Rule 5 asks for a bullet in the loudspeaker. The player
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


## Q6-2. Edge case: the last enemy is killed during the countdown, the call is cut.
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


## Q6-3. The arrow to a loudspeaker straight ahead of the player must not be drawn
## over the floor line and the hunt line. Floor 45 of this seed is the courtyard,
## the deepest room; its loudspeaker in the middle of the far wall.
func test_the_arrow_does_not_lie_on_the_hunt_line() -> bool:
	if not await start_hunt(SEED, 0.3, 600.0):
		return true
	director.begin(SEED, 45)
	await physics_frames(3)
	check_eq(String(arena.layout.id), "courtyard", "control: the courtyard")
	var far: Loudspeaker = null
	for speaker in speakers():
		if absf(speaker.global_position.x) < 0.1:
			far = speaker
	if far == null:
		failures.append("control: no loudspeaker in the middle of the far wall")
		return true
	# Until the far loudspeaker is the one that calls.
	for attempt in 20:
		var speaker := await wait_call(200)
		if speaker == null:
			return true
		if speaker == far:
			break
		speaker.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_BULLET))
		await physics_frames(2)
	check(calling() == far, "control: the far loudspeaker calls")
	var pointer := overlay.hud.get_hunt_pointer()
	var overlaps := 0
	var example := ""
	var z := 0.0
	while z <= 9.0:
		player.global_position = Vector3(0.0, 0.0, z)
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		(_first_child_of_type(main, "CameraRig") as CameraRig).snap_to_target()
		move_mouse(Vector2(tree.root.size) * 0.5)
		await frames(3)
		var top := (overlay.hud.get_node(^"FloorLine") as Control).get_global_rect()
		if pointer.is_arrow_visible() and (top.has_point(pointer.get_arrow_position()) or top.intersects(pointer.get_label_rect())):
			overlaps += 1
			example = "player at 0,%.0f: arrow at %s, its word %s, the floor and hunt lines %s" % [z, pointer.get_arrow_position(), pointer.get_label_rect(), top]
		z += 1.0
	check_eq(overlaps, 0, "the arrow and its word stay clear of the floor line and the hunt line (%s)" % example)
	return true
