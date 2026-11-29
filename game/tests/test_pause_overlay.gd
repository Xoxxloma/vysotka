extends TestCase


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)


func test_pause_freezes_and_resumes_the_tree() -> bool:
	var overlay := PauseOverlay.new()
	add_node(overlay)
	check(not overlay.is_paused(), "not paused at start")
	overlay.set_paused(true)
	check(tree.paused, "the tree is paused")
	check(overlay.is_paused(), "the overlay reports paused")
	check(overlay.can_process(), "the overlay keeps processing while paused, so it can unpause")
	overlay.set_paused(false)
	check(not tree.paused, "the tree runs again")
	return true


func test_pause_action_toggles() -> bool:
	var overlay := PauseOverlay.new()
	add_node(overlay)
	_press(&"pause")
	await frames(2)
	check(overlay.is_paused(), "Esc pauses")
	_press(&"pause")
	await frames(2)
	check(not overlay.is_paused(), "Esc again resumes")
	check(not tree.paused, "the tree is not left paused")
	return true


func test_restart_and_new_run_work_from_the_pause_screen() -> bool:
	var overlay := PauseOverlay.new()
	add_node(overlay)
	var restarts := [0]
	var new_runs := [0]
	overlay.restart_requested.connect(func() -> void: restarts[0] += 1)
	overlay.new_run_requested.connect(func() -> void: new_runs[0] += 1)
	_press(&"drum_spin")
	_press(&"confirm")
	await frames(2)
	check_eq(restarts[0], 0, "R outside the pause is not the overlay's business: it spins the drum")
	check_eq(new_runs[0], 0, "Enter outside the pause is not the overlay's business")
	overlay.set_paused(true)
	_press(&"drum_spin")
	await frames(2)
	check_eq(restarts[0], 1, "R on the pause screen asks for a restart")
	check(not tree.paused, "and the tree is no longer paused")
	overlay.set_paused(true)
	_press(&"confirm")
	await frames(2)
	check_eq(new_runs[0], 1, "Enter on the pause screen asks for a new run")
	check(not tree.paused, "and the tree is no longer paused")
	return true


func test_removing_the_overlay_unpauses() -> bool:
	var overlay := PauseOverlay.new()
	add_node(overlay)
	overlay.set_paused(true)
	overlay.free()
	check(not tree.paused, "a scene reload while paused does not freeze the next scene")
	return true



func test_restart_keys_do_nothing_while_another_screen_holds_the_tree() -> bool:
	var overlay := PauseOverlay.new()
	add_node(overlay)
	var asked := [0]
	overlay.restart_requested.connect(func() -> void: asked[0] += 1)
	overlay.new_run_requested.connect(func() -> void: asked[0] += 1)
	# Another screen froze the game; the pause menu is closed.
	tree.paused = true
	_press(&"drum_spin")
	_press(&"confirm")
	await frames(2)
	check_eq(asked[0], 0, "Enter and R belong to that screen, not to the closed pause menu")
	check(tree.paused, "the tree stays as that screen left it")
	overlay.set_paused(true)
	overlay.set_paused(false)
	check(tree.paused, "closing the menu leaves the tree frozen for the other screen")
	tree.paused = false
	return true
