## Acceptance, second pass, rules 9: the host's tools (F1-F4, the session
## buttons and line) and the pause menu, driven by real key and mouse events.
extends "res://tests/qa/qa_base.gd"

## Section 9: the four sessions as {drum/enabled, drum/mode, drum/peek}.
const SESSIONS: Dictionary[String, Array] = {
	"Без барабана": [0.0, -1.0, -1.0],
	"Рулетка": [1.0, 0.0, -1.0],
	"Наган": [1.0, 1.0, 0.0],
	"Наган + подсматривание": [1.0, 1.0, 1.0],
}
const LINE := "^%s · %s · \\d+:\\d\\d$"

var pause: PauseOverlay
var panel: DebugHud
var _quits: int = 0


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, knobs)
	_bind()


func _bind() -> void:
	pause = main.get_node(^"PauseOverlay") as PauseOverlay
	pause.quits_game = false
	if not pause.quit_confirmed.is_connected(_on_quit):
		pause.quit_confirmed.connect(_on_quit)
	panel = main.get(&"hud") as DebugHud
	catch_restarts()


func _on_quit() -> void:
	_quits += 1


func _knobs() -> Array[float]:
	return [Tuning.base(&"drum/enabled", 1.0), Tuning.base(&"drum/mode", 0.0), Tuning.base(&"drum/peek", 0.0)]


## The session the knobs make, checked against the rules' table.
func _check_session(name: String, label: String) -> void:
	var wanted: Array = SESSIONS[name]
	var now := _knobs()
	for i in 3:
		if wanted[i] >= 0.0:
			check_near(now[i], wanted[i], "§9 %s: %s" % [label, ["drum/enabled", "drum/mode", "drum/peek"][i]])


## After a switch: a new run with a new seed was asked for; the next scene says
## «СЕССИЯ: …» for 2 s.
func _check_switch(caption: String, label: String) -> void:
	check_eq(restarts, [0] as Array[int], "§9 %s starts a new run with a new seed" % label)
	await reload(7000 + restarts.size())
	_bind()
	var shown := overlay.hud.shot_caption
	check_eq(shown.shown_text(), caption, "§9 %s: the new run opens with «%s»" % [label, caption])
	check_near(shown.time_left(), 2.0, "§9 %s: for 2 s" % label, 0.1)


func test_f2_f3_f4_switch_the_session_and_start_a_new_run() -> bool:
	await _setup(2201)
	_check_session("Рулетка", "control: the defaults")
	await press_key(KEY_F3)
	_check_session("Наган", "F3 from the roulette")
	await _check_switch("СЕССИЯ: НАГАН", "F3")
	check_eq(drum.mode(), Drum.MODE_REVOLVER, "§9 F3: the new run plays the revolver")
	await press_key(KEY_F4)
	_check_session("Наган + подсматривание", "F4")
	await _check_switch("СЕССИЯ: НАГАН + ПОДСМАТРИВАНИЕ", "F4")
	check(drum.peek(), "§9 F4: peeking is on in the new run")
	await press_key(KEY_F2)
	_check_session("Без барабана", "F2")
	await _check_switch("СЕССИЯ: БЕЗ БАРАБАНА", "F2")
	check(not drum.is_enabled(), "§9 F2: the new run has no drum")
	await press_key(KEY_F2)
	check_near(_knobs()[0], 1.0, "§9 F2 again: the drum is back")
	check_eq(restarts, [0] as Array[int], "§9 and a new run again")
	await finish()
	return true


func test_the_session_buttons_of_the_panel() -> bool:
	await _setup(2202)
	await press_key(KEY_F1)
	check(panel.is_panel_visible(), "§9 F1 opens the panel")
	for name: String in SESSIONS:
		var preset: StringName = DebugHud.SESSION_BUTTONS.find_key(name)
		var button := panel.get_session_button(preset)
		check(button != null and button.text == name, "§12.6 the panel has the button «%s»" % name)
		if button == null:
			continue
		await click(button)
		_check_session(name, "the button «%s»" % name)
		await _check_switch("СЕССИЯ: %s" % name.to_upper(), "the button «%s»" % name)
		check(panel.is_panel_visible(), "§9 the panel stays open across the new run")
	await finish()
	return true


func test_fps_and_the_f1_hint_show_only_with_the_panel_and_the_session_line_with_it() -> bool:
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
	var line := panel.session_line_text()
	check(RegEx.create_from_string(LINE % ["QA1", "Рулетка"]).search(line) != null, "§9 the session line on top of the panel: label · session · time: «%s»" % line)
	await press_key(KEY_F1)
	await press_key(KEY_ESCAPE)
	check(pause.is_paused(), "control: the pause menu is open")
	await frames(2)
	var bottom := pause.get_session_text()
	check(RegEx.create_from_string(LINE % ["QA1", "Рулетка"]).search(bottom) != null, "§9 the same line at the bottom of the pause menu: «%s»" % bottom)
	await press_key(KEY_ESCAPE)
	await finish()
	return true


func test_leaving_the_game_asks_first_and_q_closes_nothing() -> bool:
	await _setup(2204, {&"drum/mode": 1.0})
	await press_key(KEY_ESCAPE)
	check(pause.is_paused() and tree.paused, "§9 Esc pauses")
	await press_key(KEY_Q)
	check(pause.is_paused() and not pause.is_asking_to_quit(), "§9 Q in the pause menu (a drum key in the revolver) closes nothing")
	await press_key(KEY_BACKSPACE)
	check(pause.is_asking_to_quit(), "§9 leaving asks first")
	await press_key(KEY_ESCAPE)
	check(pause.is_paused() and not pause.is_asking_to_quit(), "§9 Esc on the question goes back to the menu, still paused")
	var quit_button := pause.find_child("QuitButton", true, false) as Button
	await click(quit_button)
	check(pause.is_asking_to_quit(), "§9 the button «Выйти из игры» asks too")
	await click(pause.find_child("No", true, false) as Button)
	check(pause.is_paused() and not pause.is_asking_to_quit(), "§9 «Остаться» goes back")
	check_eq(_quits, 0, "§9 nothing has quit so far")
	await press_key(KEY_BACKSPACE)
	await press_key(KEY_ENTER)
	check_eq(_quits, 1, "§9 Enter on the question leaves the game")
	await finish()
	return true


func test_restart_from_the_pause_r_same_seed_enter_new() -> bool:
	await _setup(2205)
	await press_key(KEY_ESCAPE)
	await press_key(KEY_R)
	check_eq(restarts, [2205] as Array[int], "§9 a restart from the pause (R, the game's key; the rules name none): the same run again")
	check(not tree.paused, "§9 the restart lets the game run")
	await press_key(KEY_ESCAPE)
	await press_key(KEY_ENTER)
	check_eq(restarts, [2205, 0] as Array[int], "§9 a new run from the pause (Enter, the game's key; the rules name none)")
	await finish()
	return true


func test_q_and_r_are_named_only_in_the_revolver() -> bool:
	for row: Array in [[1.0, 0.0, false, true], [1.0, 1.0, true, true], [0.0, 1.0, false, false]]:
		await _setup(2206, {&"drum/enabled": row[0], &"drum/mode": row[1]})
		var label := "drum %s, mode %s" % [row[0], row[1]]
		var hint := overlay.hud.get_controls_text()
		check_eq(hint.contains("Q —") and hint.contains("R —"), row[2], "not in the rules (§9 names keys, not hints): %s: the HUD hint names Q and R only in the revolver" % label)
		check_eq(hint.contains("F —"), row[3], "not in the rules: %s: the HUD hint names F only with a drum" % label)
		await press_key(KEY_ESCAPE)
		var menu := pause.get_controls_text()
		check_eq(menu.contains("Q —") and menu.contains("R —"), row[2], "not in the rules: %s: the pause menu names Q and R only in the revolver" % label)
		check_eq(menu.contains("F —") and menu.contains("E —"), row[3], "not in the rules: %s: the pause menu names F and E only with a drum" % label)
		await press_key(KEY_ESCAPE)
		await finish()
	return true
