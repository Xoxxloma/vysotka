## Stage 6 checks that fail on a defect of the game (docs/qa/stage6-acceptance.md,
## Q6-3). Held out of the run: the runner picks up test_*.gd only.
## To run them, copy this file as test_stage6_held.gd and use -Filter stage6_held.
extends "res://tests/qa/hunt_case.gd"

const SEED := 271828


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
