## Task 49.P5 (the author: «можешь собрать билд для иос и винды так, чтобы я мог
## отправить людям?»; «именно мак, да; для винды — обычная игровая сборка»): the
## build for people (Tuning.public_build, the export's feature `public`) - no F1
## panel and no host's keys (F1-F4, F6, Backspace); the author's balance from
## res://public/tuning.cfg inside the game, no file of its own read or written; the
## game's files in the user folder (a Mac app's own folder is no place to write).
## Outside it all as before. tools\build.ps1 -Public / -Mac checks the export itself.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
## What the build for people strips (Settings.SLICE_STRIPPED): F1, F2-F4, F6, Backspace.
const HOST_ACTIONS: Array[StringName] = [
	&"debug_toggle", &"session_drum", &"session_mode", &"session_peek", &"range_toggle", &"quit_game",
]
const PLAYER_ACTIONS: Array[StringName] = [
	&"move_up", &"punch", &"grab", &"dash", &"drum_click", &"ampoule", &"interact", &"pause", &"toggle_fullscreen",
]
const STEP_KEY := &"upgrade/styles_step"
const WOULD_WRITE := "user://test_public49_tuning.cfg"

var _scene: Node
## key -> its base before the author's file; null: nobody had read it.
var _bases_was: Dictionary = {}
var _config_was: String = ""


func cleanup() -> void:
	Tuning.public_build = false
	_free_scene()
	for key: StringName in _bases_was:
		var was: Variant = _bases_was[key]
		if was != null:
			Tuning.set_value(key, float(was))
		elif Tuning.has_key(key):
			Tuning.set_value(key, Tuning.default_of(key))
		else:
			(Tuning.get(&"_pending") as Dictionary).erase(key)
	_bases_was.clear()
	Tuning.config_path = _config_was
	if FileAccess.file_exists(WOULD_WRITE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(WOULD_WRITE))
	Settings.reload()
	super()


func _free_scene() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null


## Every knob of the game's classes (the F1 panel's tables) with its default,
## none of them registered: a key of the author's file that is no knob would
## change nothing in the build.
static func _game_knobs() -> Dictionary:
	var knobs := {}
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		var path := String(entry.get("path", ""))
		if path.is_empty() or path.get_base_dir() == "res://" or DebugHud.KNOB_SKIP.any(func(skip: String) -> bool: return path.begins_with(skip)):
			continue
		var script := load(path) as Script
		if script == null:
			continue
		var constants := script.get_script_constant_map()
		for table_name in DebugHud.KNOB_TABLES:
			var table: Variant = constants.get(table_name)
			if not table is Dictionary:
				continue
			for key: Variant in table:
				var value: Variant = table[key]
				if (key is StringName or key is String) and String(key).contains("/") and (value is float or value is int):
					knobs[StringName(key)] = float(value)
	return knobs


func test_the_authors_balance_inside_and_no_file_of_its_own() -> bool:
	var file := ConfigFile.new()
	check_eq(file.load(Tuning.PUBLIC_CONFIG), OK, "49.P5 the author's balance inside the game: %s" % Tuning.PUBLIC_CONFIG)
	var keys := file.get_section_keys(Tuning.CONFIG_SECTION) if file.has_section(Tuning.CONFIG_SECTION) else PackedStringArray()
	check_eq(float(file.get_value(Tuning.CONFIG_SECTION, String(STEP_KEY), 0.0)), 2.0, "his upgrade/styles_step 2.0 (build/task-49b/tuning.cfg)")
	var knobs := _game_knobs()
	for entry in keys:
		var key := StringName(entry)
		check(knobs.has(key), "%s: a knob of the game" % key)
		_bases_was[key] = Tuning.base(key, knobs[key]) if Tuning.has_key(key) else null
	check_eq(Styles.step(), 1, "control: the tests' step 1")
	_config_was = Tuning.config_path
	Tuning.config_path = WOULD_WRITE
	Tuning.public_build = true
	check_eq(Tuning.load_public(), keys.size(), "every value of the file taken")
	for entry in keys:
		var key := StringName(entry)
		check_eq(Tuning.base(key, knobs.get(key, 0.0)), float(file.get_value(Tuning.CONFIG_SECTION, entry)), "%s as the author's" % key)
	check_eq(Styles.step(), 2, "the build for people plays at his step 2")
	check_eq(Tuning.config_path, "", "no file of its own")
	check_eq(Tuning.save_config(), ERR_UNCONFIGURED, "nothing to write to")
	check(not FileAccess.file_exists(WOULD_WRITE), "and nothing written")
	return true


func test_no_host_keys_the_players_stay() -> bool:
	Tuning.public_build = true
	Settings.reload()
	for action in HOST_ACTIONS:
		check(InputMap.action_get_events(action).is_empty(), "49.P5 no key for %s" % action)
	for action in PLAYER_ACTIONS:
		check(not InputMap.action_get_events(action).is_empty(), "the player's %s stays" % action)
	Tuning.public_build = false
	Settings.reload()
	for action in HOST_ACTIONS:
		check(not InputMap.action_get_events(action).is_empty(), "outside it %s has its key" % action)
	return true


func test_the_run_has_no_f1_panel() -> bool:
	Tuning.public_build = true
	(load("res://main.gd") as GDScript).set(&"pending_seed", 4951)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(3)
	check(_scene.get(&"hud") == null, "49.P5 no F1 panel in the run")
	check(_scene.get_node_or_null(^"DebugHud") == null, "no node of it")
	check(_scene.get(&"director") != null and _scene.get(&"overlay") != null, "the run itself is there")
	_free_scene()
	Tuning.public_build = false
	(load("res://main.gd") as GDScript).set(&"pending_seed", 4952)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(3)
	check(_scene.get(&"hud") is DebugHud, "outside it the panel as before")
	return true


func test_the_games_files_in_the_user_folder() -> bool:
	var before := Tuning.storage_dir()
	Tuning.public_build = true
	check_eq(Tuning.storage_dir(), OS.get_user_data_dir(), "49.P5 the user folder, never the game's own")
	check(RunLog.default_dir().begins_with(OS.get_user_data_dir()), "the run logs there: %s" % RunLog.default_dir())
	Tuning.public_build = false
	check_eq(Tuning.storage_dir(), before, "outside it as before")
	check(before != OS.get_user_data_dir(), "control: the two differ here")
	return true
