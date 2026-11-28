## Stage 6 acceptance: what the player sees, hears and feels of the hunt on the
## real run scene. The hunt line and the arrow of the HUD, the beeps of a call,
## the feedback of its two endings.
## Rules: docs/features/hunt/design.md.
extends "res://tests/qa/hunt_case.gd"

const SEED := 271828
## Clearly outside the screen: the arrow must be shown.
const OUTSIDE_MARGIN := 10.0
## Clearly inside the screen: the arrow must be hidden.
const INSIDE_MARGIN := 80.0


func test_the_hunt_line_shows_the_meter_and_then_the_countdown() -> bool:
	const FILL := 2.0
	const CALL := 2.0
	if not await start_hunt(SEED, FILL, CALL):
		return true
	var meter := overlay.hud.get_hunt_meter()
	await physics_frames(60)
	await frames(1)
	check(meter.visible, "the hunt line is shown while the meter fills")
	check_eq(meter.get_caption_text(), HuntMeter.CAPTION_IDLE, "it is named РОЗЫСК")
	check_near(meter.fill(), hunt.level, "its bar is the meter", 0.02)
	check(not meter.is_calling(), "no countdown before the call")

	var speaker := await wait_call(200)
	if speaker == null:
		return true
	var called_at := director.elapsed
	await physics_frames(30)
	await frames(1)
	check(meter.visible and meter.is_calling(), "during a call the hunt line counts down")
	check(meter.get_caption_text().begins_with(HuntMeter.CAPTION_CALL), "it is named ВЫЗОВ (%s)" % meter.get_caption_text())
	var left := CALL - (director.elapsed - called_at)
	check_near(meter.time_left(), left, "the countdown on the HUD is the countdown of the loudspeaker", 0.05)
	check_near(meter.fill(), 1.0 - speaker.call_progress(), "its bar is the time that is left", 0.03)
	check(meter.get_caption_text().ends_with("%.1f" % meter.time_left()), "the caption shows the seconds (%s)" % meter.get_caption_text())

	if not await wait_call_end(200):
		return true
	await frames(2)
	check(not meter.is_calling(), "the countdown is gone when the wave has come")
	check_near(meter.fill(), hunt.level, "the bar is the meter again, from zero", 0.02)
	await physics_frames(20)
	await frames(1)
	check(meter.visible, "the hunt line is back while the meter fills again")
	check_eq(meter.get_caption_text(), HuntMeter.CAPTION_IDLE, "and it is named РОЗЫСК again")

	Tuning.set_value(&"hunt/enabled", 0.0)
	await physics_frames(2)
	await frames(1)
	check(not meter.visible, "with the hunt switched off there is no hunt line")
	return true


func test_the_arrow_shows_the_way_to_a_calling_speaker_outside_the_frame() -> bool:
	if not await start_hunt(SEED, 0.5, 120.0):
		return true
	var pointer := overlay.hud.get_hunt_pointer()
	check(not pointer.is_tracking() and not pointer.is_arrow_visible(), "no arrow before a call")
	var speaker := await wait_call(200)
	if speaker == null:
		return true
	var view := Rect2(Vector2.ZERO, Vector2(tree.root.size))
	var pips := (overlay.hud.get_node(^"Resources") as Control).get_global_rect()
	var seen_outside := 0
	var seen_inside := 0
	var layout := arena.layout
	var x := -layout.size.x * 0.5 + 1.0
	while x <= layout.size.x * 0.5 - 1.0:
		var z := -layout.size.y * 0.5 + 1.0
		while z <= layout.size.y * 0.5 - 1.0:
			if layout.is_free(Vector2(x, z), 0.5):
				await _look_from(x, z)
				var camera := tree.root.get_camera_3d()
				var on_screen := camera.unproject_position(speaker.global_position)
				var where := "player at %.0f,%.0f, loudspeaker on the screen at %s" % [x, z, on_screen]
				if not view.grow(OUTSIDE_MARGIN).has_point(on_screen):
					seen_outside += 1
					check(pointer.is_arrow_visible(), "the arrow is shown for a loudspeaker outside the frame (%s)" % where)
					var at := pointer.get_arrow_position()
					check(view.has_point(at), "the arrow is on the screen (%s)" % where)
					check((on_screen - at).normalized().dot(pointer.get_arrow_direction()) > 0.95, "the arrow points at the loudspeaker (%s)" % where)
					check(view.encloses(pointer.get_label_rect()), "the word by the arrow is on the screen (%s)" % where)
					check(not pips.intersects(pointer.get_label_rect()), "the word does not lie on the pips (%s)" % where)
					check(not pips.grow(30.0).has_point(at), "the arrow does not lie on the pips (%s)" % where)
				elif view.grow(-INSIDE_MARGIN).has_point(on_screen):
					seen_inside += 1
					check(not pointer.is_arrow_visible(), "no arrow for a loudspeaker inside the frame (%s)" % where)
			z += 2.0
		x += 2.0
	check(seen_outside >= 5, "control: the loudspeaker was outside the frame from %d places" % seen_outside)
	check(seen_inside >= 5, "control: and inside the frame from %d places" % seen_inside)

	# Back in front of the loudspeaker, then the shot that stops the call.
	check(speaker.is_calling(), "control: the call is still running")
	if not await stand_in_front_of(speaker):
		return true
	check(await shoot_at(mouth(speaker)), "control: one round is fired")
	await frames(2)
	check(not pointer.is_tracking(), "a stopped call takes the arrow away")
	check(not pointer.is_arrow_visible(), "nothing of the arrow is left on the screen")
	return true


func test_a_call_beeps_faster_and_its_two_endings_sound_once() -> bool:
	const CALL := 3.0
	if not await start_hunt(SEED, 1.0, CALL):
		return true
	await physics_frames(30)
	check_eq(audio.play_count(&"hunt_beep"), 0, "no beep while the meter fills")
	check(not audio.is_call_sounding(), "no call is sounding")
	var speaker := await wait_call(200)
	if speaker == null:
		return true
	await frames(1)
	check(audio.is_call_sounding(), "the call is heard")
	check(audio.play_count(&"hunt_beep") >= 1, "the first beep comes with the call")
	var early_gap := audio.beep_gap()
	await physics_frames(ticks_for(CALL * 0.5))
	var first_half := audio.play_count(&"hunt_beep")
	await physics_frames(ticks_for(CALL * 0.5) - 6)
	var second_half := audio.play_count(&"hunt_beep") - first_half
	check(audio.beep_gap() < early_gap, "the beeps come closer together towards the end (%.2f s -> %.2f s)" % [early_gap, audio.beep_gap()])
	check(second_half > first_half, "more beeps in the second half of the call (%d, then %d)" % [first_half, second_half])
	if not await wait_call_end(60):
		return true
	await frames(2)
	check_eq(said("wave"), 1, "control: the call ran out")
	check_eq(audio.play_count(&"hunt_arrive"), 1, "the arrival of the wave sounds once")
	check_eq(audio.play_count(&"hunt_interrupt"), 0, "and not as a stopped call")
	check(not audio.is_call_sounding(), "the beeps end with the call")
	var beeps := audio.play_count(&"hunt_beep")
	await physics_frames(30)
	check_eq(audio.play_count(&"hunt_beep"), beeps, "no beep between calls")
	check_near(Engine.time_scale, 1.0, "the arrival of a wave does not slow time", 0.001)

	# The second call is stopped with a real shot.
	speaker = await wait_call(200)
	if speaker == null or not await stand_in_front_of(speaker):
		return true
	if not await aim_at(mouth(speaker)):
		return true
	check(speaker.is_calling(), "control: the second call is still running")
	await tap(&"shoot")
	var slowed := false
	for tick in 6:
		await physics_frames(1)
		slowed = slowed or Engine.time_scale < 0.99
	await frames(2)
	check_eq(said("stopped"), 1, "control: the shot stopped the call")
	check_eq(audio.play_count(&"hunt_interrupt"), 1, "the stopped call sounds once")
	check_eq(audio.play_count(&"hunt_arrive"), 1, "and not as an arrival")
	check(not audio.is_call_sounding(), "the beeps end with the stopped call")
	check(slowed, "the shot that stops a call is felt as a hit (a short hit-stop)")
	await wait_for(func() -> bool: return is_equal_approx(Engine.time_scale, 1.0), 120)
	check_near(Engine.time_scale, 1.0, "time is normal again after the hit-stop", 0.001)
	return true


## Was Q6-3. The arrow to a loudspeaker straight ahead of the player must not be drawn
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


## Puts the player on a floor point, the cursor on the player and lets the HUD redraw.
func _look_from(x: float, z: float) -> void:
	player.global_position = Vector3(x, 0.0, z)
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	var rig := _first_child_of_type(main, "CameraRig") as CameraRig
	rig.snap_to_target()
	move_mouse(Vector2(tree.root.size) * 0.5)
	await frames(2)
