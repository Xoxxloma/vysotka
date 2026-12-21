## Acceptance, second pass, rules 9: the host's tools (F1: the panel, the label, the restarts,
## leaving) and the pause menu, driven by real key and mouse events. The sessions F2-F4 and their
## buttons went with the drum's presets (§8д.21: the loop is the only drum).
extends "res://tests/qa/qa_base.gd"

## The pause menu (PauseOverlay), read by name: rules 8н.3 (task 19) take its session
## line, its restarts and the game's quit to the panel F1 - its methods of §9 go.
var pause: Node
var panel: DebugHud
var _quits: int = 0


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, knobs)
	_bind()


## Rules 8н.3 (task 19): the pause Resume · Settings · ToMenu, the host's tools in F1
## (game-developer2's pause.to_menu()).
func _new_pause() -> bool:
	return pause != null and pause.has_method(&"to_menu")


func _bind() -> void:
	pause = main.get_node(^"PauseOverlay")
	panel = main.get(&"hud") as DebugHud
	# Who leaves the game: the pause (§9) or the panel F1 (§8н.3).
	var quitter: Object = panel if _new_pause() else pause
	if &"quits_game" in quitter:
		quitter.set(&"quits_game", false)
	if quitter.has_signal(&"quit_confirmed") and not quitter.is_connected(&"quit_confirmed", _on_quit):
		quitter.connect(&"quit_confirmed", _on_quit)
	catch_restarts()


func _paused() -> bool:
	return bool(pause.call(&"is_paused"))


func _asking() -> bool:
	return bool(pause.call(&"is_asking")) if _new_pause() else bool(pause.call(&"is_asking_to_quit"))


func _on_quit() -> void:
	_quits += 1


func test_fps_and_the_f1_hint_show_only_with_the_panel_and_its_label_field() -> bool:
	await _setup(2203)
	await physics_frames(2)
	for text in visible_texts(main):
		check(not text.contains("FPS"), "§9 without the panel no FPS line is on the screen: %s" % text)
		check(not text.contains("F1"), "§9 without the panel no «F1» hint is on the screen: %s" % text)
	await press_key(KEY_F1)
	await frames(2)
	var shown := " | ".join(visible_texts(main))
	check(shown.contains("FPS"), "§9 with the panel the FPS line shows")
	check(shown.contains("F1"), "§9 with the panel its F1 hint shows")
	# The player's label typed into the field of the panel.
	var field := panel.get_label_field()
	await click(field)
	for code: Key in [KEY_Q, KEY_A, KEY_1]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.unicode = [0x51, 0x41, 0x31][[KEY_Q, KEY_A, KEY_1].find(code)]
		event.pressed = true
		Input.parse_input_event(event)
		await frames(1)
		event = event.duplicate()
		event.pressed = false
		Input.parse_input_event(event)
		await frames(1)
	await press_key(KEY_ENTER)
	check_eq(RunLog.player_label, "QA1", "§12.2 the label typed in the panel is the player's label")
	await frames(2)
	await press_key(KEY_F1)
	await finish()
	return true


func test_leaving_the_game_asks_first_and_q_closes_nothing() -> bool:
	await _setup(2204)
	if _new_pause():
		await _leaving_from_the_panel()
		await finish()
		return true
	await press_key(KEY_ESCAPE)
	check(_paused() and tree.paused, "§9 Esc pauses")
	await press_key(KEY_Q)
	check(_paused() and not _asking(), "§9 Q in the pause menu (a drum key in the revolver) closes nothing")
	await press_key(KEY_BACKSPACE)
	check(_asking(), "§9 leaving asks first")
	await press_key(KEY_ESCAPE)
	check(_paused() and not _asking(), "§9 Esc on the question goes back to the menu, still paused")
	var quit_button := pause.find_child("QuitButton", true, false) as Button
	await click(quit_button)
	check(_asking(), "§9 the button «Выйти из игры» asks too")
	await click(pause.find_child("No", true, false) as Button)
	check(_paused() and not _asking(), "§9 «Остаться» goes back")
	check_eq(_quits, 0, "§9 nothing has quit so far")
	await press_key(KEY_BACKSPACE)
	await press_key(KEY_ENTER)
	check_eq(_quits, 1, "§9 Enter on the question leaves the game")
	await finish()
	return true


## Rules 8н.3 (task 19): the pause Продолжить · Настройки · Выйти в меню; Q and Backspace
## in it neither ask nor leave; leaving the game is the panel F1's «Выйти из игры»
## (QuitGame: the host's tool, it leaves at once - game-developer2; the player leaves
## from the main menu).
func _leaving_from_the_panel() -> void:
	await press_key(KEY_ESCAPE)
	check(_paused() and tree.paused, "§9 Esc pauses")
	var names: Array = (pause.call(&"buttons") as Array).map(func(button: Node) -> String: return String(button.name))
	# Task 47.3 (eb61d786): «Прокачка» and «Управление» between them. §8яч.6 (task 62.3, cd8864f8): «Как это
	# работает» after «Управление».
	check_eq(names, ["Resume", "Build", "Controls", "Help", "Settings", "ToMenu"], "§8н.3 (47.3), §8яч.6 the pause: Продолжить · Прокачка · Управление · Как это работает · Настройки · Выйти в меню")
	await press_key(KEY_Q)
	await press_key(KEY_BACKSPACE)
	check(_paused() and not _asking(), "§8н.3 Q and Backspace in the pause neither ask nor leave")
	check_eq(_quits, 0, "§8н.3 nothing has quit from the pause")
	await press_key(KEY_ESCAPE)
	check(not tree.paused, "control: Esc closes the pause")
	await press_key(KEY_F1)
	await frames(2)
	var quit_button := panel.find_child("QuitGame", true, false) as Button
	check(quit_button != null, "§8н.3 the panel F1 has «Выйти из игры» (QuitGame)")
	if quit_button != null:
		await click(quit_button)
		await frames(2)
		check_eq(_quits, 1, "§8н.3 «Выйти из игры» from the panel F1 leaves the game")


func test_restart_from_the_pause_r_same_seed_enter_new() -> bool:
	await _setup(2205)
	if _new_pause():
		# §8н.3: the restarts are the panel F1's (RestartSame, RestartNew); R and Enter in
		# the pause restart nothing.
		await press_key(KEY_ESCAPE)
		await press_key(KEY_R)
		await press_key(KEY_ENTER)
		check(restarts.is_empty(), "§8н.3 R and Enter in the pause restart nothing: %s" % [restarts])
		if tree.paused:
			await press_key(KEY_ESCAPE)
		await press_key(KEY_F1)
		await frames(2)
		for name: String in ["RestartSame", "RestartNew"]:
			var button := panel.find_child(name, true, false) as Button
			check(button != null, "§8н.3 the panel F1 has %s" % name)
			if button != null:
				await click(button)
				await frames(2)
		check_eq(restarts, [2205, 0] as Array[int], "§8н.3 from the panel F1: «Перезапуск» the same run again, then a new run")
		await finish()
		return true
	await press_key(KEY_ESCAPE)
	await press_key(KEY_R)
	check_eq(restarts, [2205] as Array[int], "§9 a restart from the pause (R, the game's key; the rules name none): the same run again")
	check(not tree.paused, "§9 the restart lets the game run")
	await press_key(KEY_ESCAPE)
	await press_key(KEY_ENTER)
	check_eq(restarts, [2205, 0] as Array[int], "§9 a new run from the pause (Enter, the game's key; the rules name none)")
	await finish()
	return true

