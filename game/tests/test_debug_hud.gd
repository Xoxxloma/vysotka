extends TestCase


func _make_hud() -> DebugHud:
	var hud := DebugHud.new()
	add_node(hud)
	return hud


func test_lists_registered_keys_and_new_ones() -> bool:
	Tuning.f(&"hudtest/first", 1.5)
	var hud := _make_hud()
	check(hud.get_spin_box(&"hudtest/first") != null, "key registered before the HUD has a row")
	Tuning.f(&"hudtest/late", 3.0)
	await frames(2)
	var late := hud.get_spin_box(&"hudtest/late")
	check(late != null, "key registered after the HUD gets a row")
	if late != null:
		check_near(late.value, 3.0, "row shows the current value")
	return true


func test_spin_box_and_tuning_stay_in_sync() -> bool:
	Tuning.f(&"hudtest/sync", 2.0)
	var hud := _make_hud()
	var spin := hud.get_spin_box(&"hudtest/sync")
	check(spin != null, "row exists")
	if spin == null:
		return true
	spin.value = 4.25
	check_near(Tuning.f(&"hudtest/sync", 2.0), 4.25, "editing the spin box writes Tuning")
	Tuning.set_value(&"hudtest/sync", 0.5)
	check_near(spin.value, 0.5, "Tuning changes update the spin box")
	check(hud.changed_values_text().contains("hudtest/sync = 0.5"), "changed values are reported")
	Tuning.reset_all()
	check_near(spin.value, 2.0, "reset_all restores the spin box")
	return true


func test_toggle_hides_panel_and_pointer_check() -> bool:
	DebugHud.panel_open = false
	var hud := _make_hud()
	check(not hud.is_panel_visible(), "panel is closed at start so it does not cover the arena")
	check(not hud.is_pointer_over(), "a hidden panel never captures the pointer")
	hud.toggle()
	check(hud.is_panel_visible(), "toggle opens the panel")
	hud.toggle()
	check(not hud.is_panel_visible(), "toggle closes it again")
	return true


func test_panel_state_survives_a_new_hud() -> bool:
	DebugHud.panel_open = false
	var first := _make_hud()
	first.toggle()
	var second := _make_hud()
	check(second.is_panel_visible(), "a HUD created after a reload opens in the state the last one had")
	second.toggle()
	check(not DebugHud.panel_open, "closing is remembered too")
	return true


func test_status_shows_fps_and_no_ammo() -> bool:
	var hud := _make_hud()
	hud.set_panel_open(true)
	await frames(2)
	var status := hud.get_node(^"Status") as Label
	check(status.text.contains("FPS"), "status line shows fps, got `%s`" % status.text)
	check(status.text.contains("HP"), "status line shows hp, got `%s`" % status.text)
	check(not status.text.contains("AMMO"), "there is no ammo in the game any more, got `%s`" % status.text)
	hud.set_panel_open(false)
	return true


func test_nothing_of_the_host_shows_while_the_panel_is_closed() -> bool:
	DebugHud.panel_open = false
	var hud := _make_hud()
	await frames(2)
	var status := hud.get_node(^"Status") as Label
	check(not status.visible, "closed: no fps / hp line on the player's screen")
	for node in hud.get_children():
		if node is Label:
			check(not (node as Label).visible, "closed: no `%s` on the screen" % (node as Label).text)
	check(hud.find_child("Hint", true, false) == null, "and no «F1 — настройка» hint")
	hud.set_panel_open(true)
	await frames(2)
	check(status.visible and status.text.contains("FPS"), "open: the fps / hp line is there")
	check(hud.session_line_text().contains(RunOverlay.session_name(true)), "and the session line on top: %s" % hud.session_line_text())
	hud.set_panel_open(false)
	check(not status.visible, "closed again: gone")
	return true


func test_the_session_line_of_the_host() -> bool:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/mode", 1.0)
	Tuning.set_value(&"drum/peek", 1.0)
	add_node(DrumController.new())
	RunLog.player_label = "P3-1203"
	var since := RunOverlay.session_started_msec
	# The session began 12 min 31 s ago by the wall clock.
	RunOverlay.session_started_msec = Time.get_ticks_msec() - 751000
	check_eq(RunOverlay.session_text(), "P3-1203 · Наган + подсм. · 12:31", "label, session, time of the session")
	var hud := _make_hud()
	hud.set_panel_open(true)
	await frames(1)
	check(hud.session_line_text().begins_with("P3-1203 · Наган + подсм. · 12:3"), "the panel shows it on top: %s" % hud.session_line_text())
	hud.set_panel_open(false)
	RunLog.player_label = ""
	Tuning.set_value(&"drum/mode", 0.0)
	Tuning.set_value(&"drum/peek", 0.0)
	check(RunOverlay.session_text().begins_with("без метки · Рулетка · "), "no label yet: %s" % RunOverlay.session_text())
	Tuning.set_value(&"drum/peek", 1.0)
	check(RunOverlay.session_text().contains("· Рулетка ·"), "peeking means nothing in the roulette")
	Tuning.set_value(&"drum/enabled", 0.0)
	check(RunOverlay.session_text().contains("· Без барабана ·"), "the session without a drum")
	RunOverlay.session_started_msec = since
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/peek", 0.0)
	return true


func test_closed_panel_builds_no_rows_until_it_is_opened() -> bool:
	DebugHud.panel_open = false
	var hud := _make_hud()
	var rows := hud.find_child("Panel", true, false).find_children("*", "SpinBox", true, false)
	check_eq(rows.size(), 0, "a closed panel has built nothing")
	for index in 30:
		Tuning.f(StringName("hudtest/lazy_%d" % index), float(index))
	await frames(2)
	rows = hud.find_child("Panel", true, false).find_children("*", "SpinBox", true, false)
	check_eq(rows.size(), 0, "new keys cost nothing while it is closed")
	hud.toggle()
	check(hud.get_spin_box(&"hudtest/lazy_29") != null, "opening the panel builds every row")
	hud.toggle()
	return true


# --- the playtest host's part of the panel (rules, sections 9 and 12.6) ---------

var _session_restarts: Array[int] = []


func _on_session_restart(run_seed: int) -> void:
	_session_restarts.append(run_seed)


func test_player_label_goes_to_the_run_log() -> bool:
	RunLog.player_label = ""
	var hud := _make_hud()
	var field := hud.get_label_field()
	check(field != null, "the panel has a field for the label of the player")
	check_eq(field.placeholder_text, "метка игрока", "and says what it is for")
	field.text = "  Игрок 7 "
	field.text_changed.emit(field.text)
	check_eq(RunLog.player_label, "Игрок 7", "what is typed is the label of the run log, without the spaces around")
	var after_reload := _make_hud()
	check_eq(after_reload.get_label_field().text, "Игрок 7", "the label is still there after the scene is reloaded")
	after_reload.set_player_label("")
	check_eq(RunLog.player_label, "", "and can be cleared")
	return true


func test_typing_the_label_stops_the_game() -> bool:
	var hud := _make_hud()
	hud.set_panel_open(true)
	var field := hud.get_label_field()
	# The game reads its keys from Input, which a focused field does not stop.
	field.grab_focus()
	check(tree.paused, "while the label is typed the game stands still")
	check(hud.is_paused_for_label(), "the panel did it")
	field.text_submitted.emit("Вася")
	check(not field.has_focus(), "Enter gives the keyboard back")
	check(not tree.paused, "and the game goes on")
	# Another screen froze the game: the field leaves it frozen.
	tree.paused = true
	field.grab_focus()
	field.release_focus()
	check(tree.paused, "a game frozen by somebody else stays frozen")
	tree.paused = false
	hud.set_panel_open(false)
	return true


func test_four_session_buttons_start_sessions() -> bool:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/mode", 0.0)
	Tuning.set_value(&"drum/peek", 0.0)
	add_node(DrumController.new())
	var hud := _make_hud()
	var overlay := RunOverlay.new()
	add_node(overlay)
	var director := RunDirector.new()
	add_node(director)
	overlay.bind(director)
	_session_restarts = []
	director.restart_requested.connect(_on_session_restart)
	# Caption -> drum/enabled, drum/mode, drum/peek.
	var captions: Dictionary[String, Array] = {
		"Без барабана": [0.0, 0.0, 0.0],
		"Наган": [1.0, 1.0, 0.0],
		"Наган + подсматривание": [1.0, 1.0, 1.0],
		"Рулетка": [1.0, 0.0, 0.0],
	}
	var buttons: Dictionary[String, Button] = {}
	for node in hud.find_child("Panel", true, false).find_children("*", "Button", true, false):
		buttons[(node as Button).text] = node as Button
	var pressed := 0
	for caption: String in captions:
		check(buttons.has(caption), "the panel has the button `%s`" % caption)
		if not buttons.has(caption):
			continue
		buttons[caption].pressed.emit()
		pressed += 1
		var knobs: Array = captions[caption]
		check_near(Tuning.base(&"drum/enabled", 1.0), knobs[0], "`%s`: drum/enabled" % caption)
		check_near(Tuning.base(&"drum/mode", 0.0), knobs[1], "`%s`: drum/mode" % caption)
		check_near(Tuning.base(&"drum/peek", 0.0), knobs[2], "`%s`: drum/peek" % caption)
		check_eq(_session_restarts.size(), pressed, "`%s` starts a new run" % caption)
	check_eq(_session_restarts.count(0), _session_restarts.size(), "every one with a new seed")
	check(hud.get_session_button(RunOverlay.SESSION_REVOLVER_PEEK) == buttons.get("Наган + подсматривание"), "a session button is found by its preset")
	RunOverlay.pending_session_caption = ""
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/mode", 0.0)
	Tuning.set_value(&"drum/peek", 0.0)
	return true


func test_save_leaves_the_session_out_and_reset_keeps_it() -> bool:
	add_node(DrumController.new())
	Tuning.set_value(&"drum/mode", 1.0)
	Tuning.set_value(&"drum/peek", 1.0)
	var key := StringName("hudtest/session_%d" % Time.get_ticks_usec())
	Tuning.f(key, 2.0)
	Tuning.set_value(key, 3.0)
	var hud := _make_hud()
	var overlay := RunOverlay.new()
	add_node(overlay)
	var director := RunDirector.new()
	add_node(director)
	overlay.bind(director)
	_session_restarts = []
	director.restart_requested.connect(_on_session_restart)
	var path := OS.get_temp_dir().path_join("vysotka_hud_session_%d.cfg" % Time.get_ticks_usec())
	Tuning.config_path = path
	check_eq(hud.save_settings(), OK, "saved")
	var file := ConfigFile.new()
	file.load(path)
	check(file.has_section_key(Tuning.CONFIG_SECTION, String(key)), "a changed knob is saved")
	for session_key: StringName in [&"drum/enabled", &"drum/mode", &"drum/peek"]:
		check(not file.has_section_key(Tuning.CONFIG_SECTION, String(session_key)), "`%s` is not: the session is chosen by a button" % session_key)
	hud.reset_settings()
	check_near(Tuning.f(key, 2.0), 2.0, "`Сбросить` returns the default")
	check(not FileAccess.file_exists(path), "and removes the file")
	check_near(Tuning.base(&"drum/mode", 0.0), 1.0, "the session stays: still the revolver")
	check_near(Tuning.base(&"drum/peek", 0.0), 1.0, "with peeking")
	check_eq(_session_restarts, [0] as Array[int], "and a new run begins, with a new seed")
	check_eq(RunOverlay.pending_session_caption, "", "it is no session switch")
	Tuning.config_path = ""
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	Tuning.set_value(&"drum/mode", 0.0)
	Tuning.set_value(&"drum/peek", 0.0)
	return true


func test_the_label_is_kept_for_the_next_launch() -> bool:
	var path := OS.get_temp_dir().path_join("vysotka_host_%d.cfg" % Time.get_ticks_usec())
	var kept := RunLog.label_path
	RunLog.label_path = path
	var hud := _make_hud()
	var field := hud.get_label_field()
	field.text = " P5-1203 "
	field.text_changed.emit(field.text)
	check(FileAccess.file_exists(path), "the label is written down")
	# The next launch reads it back.
	RunLog.player_label = ""
	check_eq(RunLog.read_player_label(path), "P5-1203", "as it was typed, without the spaces")
	RunLog.label_path = kept
	RunLog.player_label = ""
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	return true


func test_save_and_reset_buttons() -> bool:
	var key := StringName("hudtest/saved_%d" % Time.get_ticks_usec())
	Tuning.f(key, 2.0)
	var hud := _make_hud()
	var panel := hud.find_child("Panel", true, false)
	var save := panel.find_child("Save", true, false) as Button
	var reset := panel.find_child("Reset", true, false) as Button
	check(save != null and save.text == "Сохранить", "the panel has `Сохранить`")
	check(reset != null and reset.text == "Сбросить", "and `Сбросить`")
	if save == null or reset == null:
		return true
	# A headless run has no settings file: saving says so and writes nothing.
	Tuning.config_path = ""
	save.pressed.emit()
	check(hud.note_text().contains("не задан"), "without a file the panel says so: %s" % hud.note_text())
	var path := OS.get_temp_dir().path_join("vysotka_hud_%d.cfg" % Time.get_ticks_usec())
	Tuning.config_path = path
	Tuning.set_value(key, 3.5)
	save.pressed.emit()
	check(FileAccess.file_exists(path), "`Сохранить` writes the settings file")
	var file := ConfigFile.new()
	file.load(path)
	check_near(file.get_value(Tuning.CONFIG_SECTION, String(key), 0.0), 3.5, "with the changed value in it")
	check(hud.note_text().contains(path), "the panel says where: %s" % hud.note_text())
	reset.pressed.emit()
	check_near(Tuning.f(key, 2.0), 2.0, "`Сбросить` returns the default")
	check(not FileAccess.file_exists(path), "and removes the file")
	var spin := hud.get_spin_box(key)
	check(spin != null and is_equal_approx(spin.value, 2.0), "the row of the panel shows the default again")
	Tuning.config_path = ""
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	return true


func test_panel_buttons_leave_the_keyboard_to_the_game() -> bool:
	var hud := _make_hud()
	for node in hud.find_child("Panel", true, false).find_children("*", "Button", true, false):
		var button := node as Button
		if button.get_parent() is SpinBox:
			continue
		check_eq(button.focus_mode, Control.FOCUS_NONE, "`%s` never takes the keyboard focus" % button.text)
	return true
