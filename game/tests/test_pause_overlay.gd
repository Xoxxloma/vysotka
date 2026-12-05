extends TestCase


## Rules §8д.21 (task 13): about the old presets (the grab, step 1) - pinned.
func pinned() -> Dictionary:
	return OLD_PRESETS


## A tap of `action`: its press and, right after it, its release - an action
## left held would eat the first press of the next file's tests (test_run_log's
## Q and R, task 18).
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


var _quits: int = 0


func _on_quit() -> void:
	_quits += 1


func test_q_quits_nothing_and_leaving_the_game_asks_first() -> bool:
	var overlay := PauseOverlay.new()
	overlay.quits_game = false
	add_node(overlay)
	_quits = 0
	overlay.quit_confirmed.connect(_on_quit)
	var restarts := [0]
	overlay.restart_requested.connect(func() -> void: restarts[0] += 1)
	for event in InputMap.action_get_events(&"quit_game"):
		var key := event as InputEventKey
		check(key == null or key.physical_keycode != KEY_Q, "quit_game is not on Q: in the revolver Q is a drum key")
	overlay.set_paused(true)
	_press(&"drum_click")
	await frames(2)
	check(overlay.is_paused() and not overlay.is_asking_to_quit(), "Q in the menu does nothing")
	check_eq(_quits, 0, "and quits nothing")
	_press(&"quit_game")
	await frames(2)
	check(overlay.is_asking_to_quit(), "quit_game asks first")
	_press(&"drum_spin")
	await frames(2)
	check_eq(restarts[0], 0, "while it asks, R restarts nothing")
	check(overlay.is_asking_to_quit(), "and the question stays")
	_press(&"pause")
	await frames(2)
	check(overlay.is_paused() and not overlay.is_asking_to_quit(), "Esc goes back to the menu, still paused")
	check(tree.paused, "the game stands still")
	check_eq(_quits, 0, "nobody left")
	(overlay.get_node(^"Dim/Centre/Menu/QuitButton") as Button).pressed.emit()
	check(overlay.is_asking_to_quit(), "the button «Выйти из игры» asks too")
	(overlay.get_node(^"Dim/Centre/Question/Answers/No") as Button).pressed.emit()
	check(not overlay.is_asking_to_quit(), "«Остаться» goes back")
	overlay.ask_quit()
	_press(&"confirm")
	await frames(2)
	check_eq(_quits, 1, "Enter on the question leaves the game")
	overlay.ask_quit()
	(overlay.get_node(^"Dim/Centre/Question/Answers/Yes") as Button).pressed.emit()
	check_eq(_quits, 2, "so does «Выйти»")
	overlay.set_paused(false)
	overlay.ask_quit()
	check(not overlay.is_asking_to_quit(), "outside the menu nothing asks")
	return true


func test_the_menu_names_q_and_r_only_in_the_revolver() -> bool:
	var keys: Array[StringName] = [&"drum/enabled", &"drum/mode"]
	var overlay := PauseOverlay.new()
	add_node(overlay)
	for setting: Array in [[1.0, 0.0], [1.0, 1.0], [0.0, 1.0]]:
		Tuning.set_value(keys[0], setting[0])
		Tuning.set_value(keys[1], setting[1])
		overlay.set_paused(true)
		var text := overlay.get_controls_text()
		var label := "drum %d, mode %d" % [setting[0], setting[1]]
		var revolver: bool = setting[0] > 0.5 and setting[1] > 0.5
		check_eq(text.contains("Q — холостой щелчок"), revolver, "%s: Q named only in the revolver" % label)
		check_eq(text.contains("R — прокрутка"), revolver, "%s: R as a drum key only in the revolver" % label)
		check_eq(text.contains("F — выстрел"), setting[0] > 0.5, "%s: F only with a drum" % label)
		check(text.contains("R — заново") and text.contains("Enter — новый забег"), "%s: the menu's own keys" % label)
		check(not text.contains("F1 —") and not text.contains("настройка чисел"), "%s: no line about F1 in the pause" % label)
		for key: String in ["ЛКМ — удар", "ПКМ — захват / бросок", "пробел — рывок"]:
			check(text.contains(key), "%s: the pause names `%s`" % [label, key])
		check_eq(text.contains("E — подобрать модуль"), setting[0] > 0.5, "%s: E with a drum" % label)
		overlay.set_paused(false)
	for key in keys:
		Tuning.set_value(key, Tuning.default_of(key))
	return true


## "label · session" of a session line, without its clock.
static func _without_clock(line: String) -> String:
	return line.rsplit(" · ", true, 1)[0]


func test_the_host_session_line_stands_at_the_bottom() -> bool:
	var overlay := PauseOverlay.new()
	add_node(overlay)
	var line := overlay.get_node(^"Dim/Session") as Label
	check(not line.is_visible_in_tree(), "nothing shows while the menu is closed")
	var mode := &"drum/mode"
	for value: float in [0.0, 1.0]:
		Tuning.set_value(mode, value)
		overlay.set_paused(true)
		await frames(2)
		check(line.is_visible_in_tree(), "mode %d: the host's line shows in the menu" % value)
		check_eq(_without_clock(overlay.get_session_text()), _without_clock(RunOverlay.session_text()),
			"mode %d: it is the session line of the run overlay" % value)
		check(overlay.get_session_text().contains(RunOverlay.session_name(true)), "mode %d: with the session's name" % value)
		overlay.set_paused(false)
	check(line.get_theme_font_size(&"font_size") < PauseOverlay.FONT_TEXT, "smaller than the controls")
	Tuning.set_value(mode, Tuning.default_of(mode))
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


## Rules, section 9: a player with a gamepad reads its buttons in the pause.
func test_pause_names_the_gamepad_buttons() -> bool:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/mode", 1.0)
	var overlay := PauseOverlay.new()
	add_node(overlay)
	overlay.set_paused(true)
	check(not overlay.is_gamepad(), "the keys at first")
	check(overlay.get_controls_text().contains("ЛКМ — удар"), "the keys are named")
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_START
	button.pressed = true
	overlay._input(button)
	check(overlay.is_gamepad(), "a button of the gamepad")
	var text := overlay.get_controls_text()
	for key: String in ["левый стик — движение", "правый стик — прицел", "X — удар", "RT — захват / бросок", "A — рывок",
			"RB — выстрел барабана", "Y — подобрать модуль", "LB — холостой щелчок", "LT — прокрутка барабана", "B или Start — продолжить"]:
		check(text.contains(key), "the pause names `%s`" % key)
	check(not text.contains("ЛКМ"), "and not the mouse")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_A
	key.pressed = true
	overlay._input(key)
	check(not overlay.is_gamepad() and overlay.get_controls_text().contains("ЛКМ — удар"), "a key: the keys again")
	overlay.set_paused(false)
	Tuning.set_value(&"drum/enabled", Tuning.default_of(&"drum/enabled"))
	Tuning.set_value(&"drum/mode", Tuning.default_of(&"drum/mode"))
	return true
