extends TestCase
## The playtest host's settings file against docs/features/drum-brawl/design.md,
## section 12.6 (Tuning's values, their defaults, the file). The session keys F2-F4
## and their presets went with the drum's presets (rules §8д.21).

var _base_changes: Array[StringName] = []
var _files: PackedStringArray = []


func _finish() -> void:
	tree.paused = false
	Tuning.config_path = ""
	for path in _files:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	_files = PackedStringArray()
	if Tuning.base_changed.is_connected(_on_base_changed):
		Tuning.base_changed.disconnect(_on_base_changed)


func _on_base_changed(key: StringName, _value: float) -> void:
	_base_changes.append(key)


## A settings file of its own in the temporary folder, removed by _finish().
func _temp_file(tag: String) -> String:
	var path := OS.get_temp_dir().path_join("vysotka_%s_%d.cfg" % [tag, Time.get_ticks_usec()])
	_files.append(path)
	return path


func _unique(tag: String) -> StringName:
	return StringName("sessiontest/%s_%d" % [tag, Time.get_ticks_usec()])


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

