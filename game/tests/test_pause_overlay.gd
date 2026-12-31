extends TestCase



## A tap of `action`: its press and, right after it, its release - an action
## left held would eat the first press of the next file's tests.
func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)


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


## §8н.3: the restarts and leaving the game went to the F1
## panel - R, Enter, Q and Backspace in the pause do nothing; the menu's way out
## is «Выйти в меню» (outside a run with no question).
func test_r_enter_q_and_backspace_do_nothing_in_the_pause() -> bool:
	var overlay := PauseOverlay.new()
	overlay.leaves = false
	add_node(overlay)
	var left := [0]
	overlay.menu_requested.connect(func() -> void: left[0] += 1)
	overlay.set_paused(true)
	for action: StringName in [&"drum_spin", &"confirm", &"drum_click", &"quit_game"]:
		_press(action)
		await frames(2)
		check(overlay.is_paused() and tree.paused and not overlay.is_asking(), "§8н.3 %s: the pause stays, nothing asked" % action)
	check_eq(left[0], 0, "nobody left")
	check(not overlay.has_signal(&"restart_requested") and not overlay.has_signal(&"quit_confirmed"), "§8н.3 the restarts and the way out are F1's")
	overlay.to_menu()
	check_eq(left[0], 1, "§8н.3 «Выйти в меню» outside a run: at once")
	overlay.set_paused(false)
	return true


## The menu's keys with the drum and without it (the loop's own lines are test_controls_loop's).
func test_the_menu_names_the_drum_s_keys_only_with_the_drum() -> bool:
	var overlay := PauseOverlay.new()
	add_node(overlay)
	for enabled: float in [1.0, 0.0]:
		Tuning.set_value(&"drum/enabled", enabled)
		overlay.set_paused(true)
		var text := overlay.get_controls_text()
		var label := "drum %d" % enabled
		check_eq(text.contains("F — выстрел"), enabled > 0.5, "%s: F only with a drum" % label)
		check(text.contains("Esc — продолжить") and not text.contains("R — заново") and not text.contains("Enter — новый забег"), "%s: §8н.3 the menu's own keys, no restarts" % label)
		check(not text.contains("F1 —") and not text.contains("настройка чисел"), "%s: no line about F1 in the pause" % label)
		for key: String in ["ЛКМ — удар", "пробел — рывок"]:
			check(text.contains(key), "%s: the pause names `%s`" % [label, key])
		check(not text.contains("захват"), "%s: §8д.20 no grab" % label)
		overlay.set_paused(false)
	Tuning.set_value(&"drum/enabled", Tuning.default_of(&"drum/enabled"))
	tree.paused = false
	return true


## §8н.3: the host's session line is F1's, not the pause's.
func test_no_session_line_in_the_pause() -> bool:
	var overlay := PauseOverlay.new()
	add_node(overlay)
	overlay.set_paused(true)
	await frames(2)
	check(overlay.get_node_or_null(^"Dim/Session") == null, "§8н.3 no session line under the pause")
	check(not overlay.get_controls_text().contains(RunOverlay.session_text()), "§8н.3 no session's line in it")
	overlay.set_paused(false)
	return true


func test_removing_the_overlay_unpauses() -> bool:
	var overlay := PauseOverlay.new()
	add_node(overlay)
	overlay.set_paused(true)
	overlay.free()
	check(not tree.paused, "a scene reload while paused does not freeze the next scene")
	return true


func test_closing_the_menu_leaves_another_screens_freeze() -> bool:
	var overlay := PauseOverlay.new()
	add_node(overlay)
	# Another screen froze the game; the pause menu is closed.
	tree.paused = true
	overlay.set_paused(true)
	overlay.set_paused(false)
	check(tree.paused, "closing the menu leaves the tree frozen for the other screen")
	tree.paused = false
	return true


## Rules, section 9: a player with a gamepad reads its buttons in the pause.
func test_pause_names_the_gamepad_buttons() -> bool:
	Tuning.set_value(&"drum/enabled", 1.0)
	var overlay := PauseOverlay.new()
	add_node(overlay)
	overlay.set_paused(true)
	check(not Settings.is_gamepad(), "the keys at first")
	check(overlay.get_controls_text().contains("ЛКМ — удар"), "the keys are named")
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_LEFT_STICK
	button.pressed = true
	Input.parse_input_event(button)
	await frames(1)
	check(Settings.is_gamepad(), "a button of the gamepad")
	var text := overlay.get_controls_text()
	# The loop's buttons (§8д.20 with §8ящ: RT the strong strike, RB the shot; §8яу.52: LB nothing).
	for key: String in ["левый стик — движение", "правый стик — прицел", "X — удар", "RT — сильный удар", "A — рывок",
			"RB — выстрел", "B или Start — продолжить"]:
		check(text.contains(key), "the pause names `%s`" % key)
	check(not text.contains("LB —"), "§8яу.52 LB under the wheel says nothing")
	check(not text.contains("ЛКМ"), "and not the mouse")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_A
	key.pressed = true
	Input.parse_input_event(key)
	await frames(1)
	check(not Settings.is_gamepad() and overlay.get_controls_text().contains("ЛКМ — удар"), "a key: the keys again")
	button.pressed = false
	key.pressed = false
	Input.parse_input_event(button)
	Input.parse_input_event(key)
	await frames(1)
	overlay.set_paused(false)
	Tuning.set_value(&"drum/enabled", Tuning.default_of(&"drum/enabled"))
	return true
