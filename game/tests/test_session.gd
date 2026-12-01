extends TestCase
## The playtest host's tools against docs/features/drum-brawl/design.md,
## sections 9 and 12.6: the session keys F2-F4 and presets, and the settings file.

const ENABLED := &"drum/enabled"
const MODE := &"drum/mode"
const PEEK := &"drum/peek"

var _overlay: RunOverlay
var _director: RunDirector
var _restarts: Array[int] = []
var _base_changes: Array[StringName] = []
var _files: PackedStringArray = []


func _reset_knobs() -> void:
	Tuning.set_value(ENABLED, 1.0)
	Tuning.set_value(MODE, 0.0)
	Tuning.set_value(PEEK, 0.0)


## The overlay with a director behind it; the drum controller registers the knobs.
func _stage() -> void:
	# The drum as it was before the presets (rules §3а: drum/preset -1): these are its tests.
	Tuning.set_value(&"drum/preset", -1.0)
	# Q-15: the old numbers on the knobs now; the test's own values stand after this.
	DrumPresets.apply_numbers(DrumPresets.LEGACY)
	DrumController.numbers_of = DrumPresets.LEGACY
	_reset_knobs()
	add_node(DrumController.new())
	_overlay = RunOverlay.new()
	add_node(_overlay)
	_director = RunDirector.new()
	add_node(_director)
	_overlay.bind(_director)
	_restarts = []
	_director.restart_requested.connect(_on_restart)


func _finish() -> void:
	tree.paused = false
	RunOverlay.pending_session_caption = ""
	Tuning.config_path = ""
	for path in _files:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	_files = PackedStringArray()
	if Tuning.base_changed.is_connected(_on_base_changed):
		Tuning.base_changed.disconnect(_on_base_changed)
	_reset_knobs()


func _on_restart(run_seed: int) -> void:
	_restarts.append(run_seed)


func _on_base_changed(key: StringName, _value: float) -> void:
	_base_changes.append(key)


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await frames(2)
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)
	await frames(1)


func _knobs() -> Array[float]:
	return [Tuning.base(ENABLED, 1.0), Tuning.base(MODE, 0.0), Tuning.base(PEEK, 0.0)]


## A settings file of its own in the temporary folder, removed by _finish().
func _temp_file(tag: String) -> String:
	var path := OS.get_temp_dir().path_join("vysotka_%s_%d.cfg" % [tag, Time.get_ticks_usec()])
	_files.append(path)
	return path


func _unique(tag: String) -> StringName:
	return StringName("sessiontest/%s_%d" % [tag, Time.get_ticks_usec()])


func test_f2_switches_the_drum_and_starts_a_new_run() -> bool:
	_stage()
	_director.run = RunState.start(777)
	await _press(&"session_drum")
	check_near(Tuning.base(ENABLED, 1.0), 0.0, "F2 switches the drum off")
	check_eq(_restarts, [0] as Array[int], "and asks for a new run with a new seed, not 777 again")
	await _press(&"session_drum")
	check_near(Tuning.base(ENABLED, 1.0), 1.0, "F2 again switches it back on")
	check_eq(_restarts, [0, 0] as Array[int], "with another new run")
	check_near(Tuning.base(MODE, 0.0), 0.0, "the mode is not touched")
	check_near(Tuning.base(PEEK, 0.0), 0.0, "nor the peeking")
	_finish()
	return true


func test_f3_switches_the_mode_and_f4_the_peeking() -> bool:
	_stage()
	await _press(&"session_mode")
	check_near(Tuning.base(MODE, 0.0), 1.0, "F3: roulette becomes the revolver")
	check_eq(_restarts.size(), 1, "a new run")
	await _press(&"session_peek")
	check_near(Tuning.base(PEEK, 0.0), 1.0, "F4: peeking is on")
	check_eq(_restarts.size(), 2, "a new run")
	await _press(&"session_mode")
	check_near(Tuning.base(MODE, 0.0), 0.0, "F3 again: back to roulette")
	await _press(&"session_peek")
	check_near(Tuning.base(PEEK, 0.0), 0.0, "F4 again: peeking is off")
	check_eq(_restarts, [0, 0, 0, 0] as Array[int], "every press started a new run")
	check_near(Tuning.base(ENABLED, 1.0), 1.0, "the drum stayed on")
	_finish()
	return true


func test_session_keys_work_on_pause() -> bool:
	_stage()
	tree.paused = true
	await _press(&"session_mode")
	tree.paused = false
	check_near(Tuning.base(MODE, 0.0), 1.0, "F3 works while the game stands still")
	check_eq(_restarts.size(), 1, "and starts a new run")
	_finish()
	return true


func test_four_session_presets() -> bool:
	_stage()
	# drum/enabled, drum/mode, drum/peek of every button of the panel.
	var presets: Dictionary[StringName, Array] = {
		RunOverlay.SESSION_NO_DRUM: [0.0, 0.0, 0.0],
		RunOverlay.SESSION_REVOLVER_PEEK: [1.0, 1.0, 1.0],
		RunOverlay.SESSION_ROULETTE: [1.0, 0.0, 0.0],
		RunOverlay.SESSION_REVOLVER: [1.0, 1.0, 0.0],
	}
	var count := 0
	for preset: StringName in presets:
		check(_overlay.apply_session(preset), "preset `%s` is known" % preset)
		count += 1
		var expected: Array[float] = []
		expected.assign(presets[preset])
		check_eq(_knobs(), expected, "`%s` sets drum/enabled, drum/mode, drum/peek" % preset)
		check_eq(_restarts.size(), count, "`%s` starts a new run" % preset)
		check_eq(_restarts[count - 1], 0, "`%s`: with a new seed" % preset)
	_finish()
	return true


var _mode_at_switch: Array[float] = []


func _on_switching() -> void:
	_mode_at_switch.append(Tuning.base(MODE, 0.0))


func test_the_log_hears_of_a_switch_before_the_knobs_change() -> bool:
	_stage()
	_mode_at_switch = []
	_overlay.session_switching.connect(_on_switching)
	_overlay.apply_session(RunOverlay.SESSION_REVOLVER)
	await _press(&"session_mode")
	check_eq(_mode_at_switch, [0.0, 1.0] as Array[float], "each switch is told while the old session still stands")
	check_eq(_restarts.size(), 2, "and each starts a new run")
	_finish()
	return true


func test_the_new_run_opens_with_the_session_caption() -> bool:
	_stage()
	_overlay.apply_session(RunOverlay.SESSION_REVOLVER_PEEK)
	check_eq(RunOverlay.pending_session_caption, "СЕССИЯ: НАГАН + ПОДСМАТРИВАНИЕ", "the caption waits for the next run")
	check(not _overlay.hud.shot_caption.is_showing(), "the old run, about to be reloaded, does not show it")
	# The scene is reloaded: the overlay of the new run.
	var next := RunOverlay.new()
	add_node(next)
	var caption := next.hud.shot_caption
	check_eq(caption.shown_text(), "СЕССИЯ: НАГАН + ПОДСМАТРИВАНИЕ", "the new run says which session it is")
	check_near(caption.time_left(), 2.0, "for two seconds")
	check_eq(RunOverlay.pending_session_caption, "", "once")
	caption.advance(1.5)
	check(caption.is_showing(), "still there after 1.5 s")
	caption.advance(0.6)
	check(not caption.is_showing(), "gone after 2 s")
	# Only the overlay of the run takes the key.
	next.free()
	await _press(&"session_drum")
	check_eq(RunOverlay.pending_session_caption, "СЕССИЯ: БЕЗ БАРАБАНА", "F2 names its session too")
	_finish()
	return true


func test_a_switch_without_a_run_shows_the_caption_at_once() -> bool:
	_reset_knobs()
	add_node(DrumController.new())
	var overlay := RunOverlay.new()
	add_node(overlay)
	overlay.apply_session(RunOverlay.SESSION_ROULETTE)
	check_eq(overlay.hud.shot_caption.shown_text(), "СЕССИЯ: РУЛЕТКА", "nothing is reloaded: the caption is shown here")
	check_eq(RunOverlay.pending_session_caption, "", "and does not wait")
	_finish()
	return true


func test_a_session_changes_values_not_defaults() -> bool:
	_stage()
	_overlay.apply_session(RunOverlay.SESSION_NO_DRUM)
	_overlay.apply_session(RunOverlay.SESSION_REVOLVER_PEEK)
	check_near(Tuning.default_of(ENABLED), 1.0, "the default of drum/enabled is still 1")
	check_near(Tuning.default_of(MODE), 0.0, "the default of drum/mode is still 0")
	check_near(Tuning.default_of(PEEK), 0.0, "the default of drum/peek is still 0")
	var changed: Array[String] = []
	for entry in Tuning.changed_values():
		changed.append(String(entry["key"]))
	check(changed.has("drum/mode") and changed.has("drum/peek"), "the session knobs are listed as changed")
	check(not changed.has("drum/enabled"), "the one back at its default is not")
	_finish()
	return true


func test_a_value_set_before_the_first_read_is_not_the_default() -> bool:
	var key := _unique("early")
	Tuning.set_value(key, 5.0)
	check(not Tuning.has_key(key), "setting a value does not register the key")
	check_near(Tuning.f(key, 2.0), 5.0, "the first read finds the value that was set")
	check_near(Tuning.default_of(key), 2.0, "and the reader's default is the default")
	Tuning.reset_all()
	check_near(Tuning.f(key, 2.0), 2.0, "a reset brings the default back")
	var dropped := _unique("dropped")
	Tuning.set_value(dropped, 9.0)
	Tuning.reset_all()
	check_near(Tuning.f(dropped, 4.0), 4.0, "a reset forgets a value that was still waiting for its key")
	_finish()
	return true


func test_base_changed_is_sent_for_edits_only() -> bool:
	var key := _unique("signal")
	Tuning.f(key, 1.0)
	_base_changes = []
	Tuning.base_changed.connect(_on_base_changed)
	Tuning.set_value(key, 3.0)
	Tuning.set_value(key, 3.0)
	Tuning.add_modifier(&"test_session", key, Tuning.Op.MUL, 2.0)
	Tuning.remove_modifiers(&"test_session")
	check_eq(_base_changes, [key] as Array[StringName], "one signal for the edit, none for the repeat or the modifier")
	Tuning.set_value(key, 1.0)
	_finish()
	return true


func test_headless_runs_have_no_settings_file() -> bool:
	check_eq(Tuning.config_path, "", "a headless run has no settings file")
	check_eq(Tuning.save_config(), ERR_UNCONFIGURED, "saving without a file is refused")
	Tuning.reset_config()
	var from_sources := Tuning.default_config_path().replace("\\", "/")
	check(from_sources.ends_with(".logs/tuning.cfg"), "from the sources the file is .logs/tuning.cfg: %s" % from_sources)
	check(not from_sources.contains("/game/"), "in the repository, not inside the project: %s" % from_sources)
	_finish()
	return true


func test_save_writes_only_what_differs_from_the_default() -> bool:
	var changed := _unique("changed")
	var untouched := _unique("untouched")
	Tuning.f(changed, 1.0)
	Tuning.f(untouched, 4.0)
	Tuning.set_value(changed, 2.5)
	var path := _temp_file("save")
	check_eq(Tuning.save_config(path), OK, "the file is written")
	var file := ConfigFile.new()
	check_eq(file.load(path), OK, "and can be read")
	check(file.has_section_key(Tuning.CONFIG_SECTION, String(changed)), "the changed value is in it")
	check_near(file.get_value(Tuning.CONFIG_SECTION, String(changed), 0.0), 2.5, "as 2.5")
	check(not file.has_section_key(Tuning.CONFIG_SECTION, String(untouched)), "a value at its default is not")
	# A modifier is not a setting: only the base value is saved.
	Tuning.add_modifier(&"test_session", untouched, Tuning.Op.MUL, 3.0)
	Tuning.save_config(path)
	file = ConfigFile.new()
	file.load(path)
	check(not file.has_section_key(Tuning.CONFIG_SECTION, String(untouched)), "a modified value is still at its default")
	Tuning.remove_modifiers(&"test_session")
	Tuning.set_value(changed, 1.0)
	_finish()
	return true


func test_loaded_values_wait_for_their_keys() -> bool:
	var late := _unique("late")
	var known := _unique("known")
	var text := _unique("text")
	Tuning.f(known, 10.0)
	var path := _temp_file("load")
	var file := ConfigFile.new()
	file.set_value(Tuning.CONFIG_SECTION, String(late), 7.0)
	file.set_value(Tuning.CONFIG_SECTION, String(known), 12)
	file.set_value(Tuning.CONFIG_SECTION, String(text), "много")
	file.save(path)
	_base_changes = []
	Tuning.base_changed.connect(_on_base_changed)
	check_eq(Tuning.load_config(path), 2, "two numbers are taken, the text is skipped")
	check_near(Tuning.f(known, 10.0), 12.0, "a key that is already read gets its value at once")
	check(_base_changes.has(known), "and says so")
	check(not Tuning.has_key(late), "a key nobody has read yet is not registered by the file")
	check_near(Tuning.f(late, 3.0), 7.0, "its first read finds the loaded value")
	check_near(Tuning.default_of(late), 3.0, "and the reader's default stays the default")
	var listed := false
	for entry in Tuning.changed_values():
		if entry["key"] == late:
			listed = true
			check_near(entry["value"], 7.0, "listed as changed with its value")
			check_near(entry["default"], 3.0, "and its default")
	check(listed, "the loaded value is listed as changed")
	check_near(Tuning.f(text, 1.0), 1.0, "the entry that was not a number changed nothing")
	Tuning.reset_all()
	check_near(Tuning.f(late, 3.0), 3.0, "a reset returns the default, not the loaded value")
	check_near(Tuning.f(known, 10.0), 10.0, "for both")
	check_eq(Tuning.load_config(OS.get_temp_dir().path_join("vysotka_no_such_file.cfg")), 0, "a missing file is no values and no error")
	_finish()
	return true


func test_save_keeps_values_still_waiting() -> bool:
	var waiting := _unique("waiting")
	var source := _temp_file("waiting_in")
	var file := ConfigFile.new()
	file.set_value(Tuning.CONFIG_SECTION, String(waiting), 6.5)
	file.save(source)
	Tuning.load_config(source)
	var target := _temp_file("waiting_out")
	Tuning.save_config(target)
	file = ConfigFile.new()
	file.load(target)
	check_near(file.get_value(Tuning.CONFIG_SECTION, String(waiting), 0.0), 6.5, "a value whose key was never read is not lost by a save")
	Tuning.reset_all()
	_finish()
	return true


func test_reset_returns_defaults_and_removes_the_file() -> bool:
	var key := _unique("reset")
	Tuning.f(key, 2.0)
	Tuning.set_value(key, 8.0)
	var path := _temp_file("reset")
	Tuning.config_path = path
	check_eq(Tuning.save_config(), OK, "saved to the settings file")
	check(FileAccess.file_exists(path), "the file is there")
	Tuning.reset_config()
	check_near(Tuning.f(key, 2.0), 2.0, "the value is back at its default")
	check(not FileAccess.file_exists(path), "and the file is gone")
	check_eq(Tuning.changed_values().filter(func(entry: Dictionary) -> bool: return entry["key"] == key).size(), 0,
		"nothing of it is listed as changed")
	_finish()
	return true


func test_saved_settings_come_back_at_the_next_start() -> bool:
	var key := _unique("round")
	Tuning.f(key, 5.0)
	Tuning.set_value(key, 6.25)
	var path := _temp_file("round")
	Tuning.save_config(path)
	# The next launch: everything at defaults, then the file is read.
	Tuning.set_value(key, 5.0)
	check_near(Tuning.f(key, 5.0), 5.0, "at its default before the file is read")
	Tuning.load_config(path)
	check_near(Tuning.f(key, 5.0), 6.25, "the saved value is back")
	check_near(Tuning.default_of(key), 5.0, "and the default is what it was")
	Tuning.set_value(key, 5.0)
	_finish()
	return true


func test_keys_are_listed_in_alphabetical_order() -> bool:
	# Registered out of order on purpose: the panel groups keys by their first part.
	var stamp := Time.get_ticks_usec()
	Tuning.f(StringName("zzorder_%d/b" % stamp), 1.0)
	Tuning.f(StringName("aaorder_%d/z" % stamp), 1.0)
	Tuning.f(StringName("zzorder_%d/a" % stamp), 1.0)
	Tuning.f(StringName("aaorder_%d/a" % stamp), 1.0)
	var keys := Tuning.keys()
	var sorted: Array[String] = []
	for key in keys:
		sorted.append(String(key))
	var expected := sorted.duplicate()
	expected.sort()
	check_eq(sorted, expected, "Tuning.keys() is in alphabetical order")
	var groups: Array[String] = []
	for text in sorted:
		var group := text.get_slice("/", 0)
		if groups.is_empty() or groups[groups.size() - 1] != group:
			check(not groups.has(group), "the keys of `%s` stand together" % group)
			groups.append(group)
	var changed: Array[String] = []
	Tuning.set_value(StringName("zzorder_%d/a" % stamp), 2.0)
	Tuning.set_value(StringName("aaorder_%d/z" % stamp), 2.0)
	for entry in Tuning.changed_values():
		changed.append(String(entry["key"]))
	var changed_sorted := changed.duplicate()
	changed_sorted.sort()
	check_eq(changed, changed_sorted, "the list of changed values is in the same order")
	Tuning.reset_all()
	_finish()
	return true


func cleanup() -> void:
	super.cleanup()
	# After the nodes are queued away: no overlay of this test starts a run for it.
	Tuning.set_value(&"drum/preset", 1.0)
