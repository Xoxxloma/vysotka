## The run log against docs/features/drum-brawl/design.md, section 12: a
## scenario is played with events, the file is read back and its numbers are
## compared with what happened. The director is a stand-in with the signals and
## the summary the log uses; the drum controller and the player are real.
extends "res://tests/run_log_case.gd"

const RunSteps := preload("res://tests/stubs/run_steps.gd")


func test_header() -> bool:
	_stage()
	RunLog.player_label = "Игрок 3"
	_begin(424242)
	# After the drum's setup: the loop lays its own numbers then (§8в.5).
	Tuning.set_value(&"drum/cooldown", 8.0)
	_director.enter(1, 1, &"fight")
	var data := _read()
	var header: Dictionary = data.get("header", {})
	check_near(_number(header.get("format_version")), 3.0, "the version of the format is in the header (3: the tier's hp_exit by tier)")
	check_near(_number(header.get("seed")), 424242.0, "the seed")
	check_eq(header.get("player_label"), "Игрок 3", "the label of the player")
	check_eq(header.get("drum_enabled"), true, "the drum is on")
	var started: String = header.get("started_at", "")
	check(started.length() == 19 and started[10] == "T", "the start time is written as date and time: %s" % started)
	var cooldown := {}
	for entry: Dictionary in header.get("tuning_changed", []):
		if entry.get("key") == "drum/cooldown":
			cooldown = entry
	check(not cooldown.is_empty(), "the changed knob is in the header")
	check_near(_number(cooldown.get("value")), 8.0, "with its value")
	check_near(_number(cooldown.get("default")), DrumController.TUNING[&"drum/cooldown"], "and its default (the knob's, §8в.5)")
	for entry: Dictionary in header.get("tuning_changed", []):
		check(entry.get("key") != "drum/charge_per_hit", "a knob at its default is not listed")
	check(_log.file_path().get_file().contains("424242"), "the file name carries the seed: %s" % _log.file_path().get_file())
	check(_log.file_path().begins_with(_folder), "the file is in the folder it was given")
	# The host types the label of the next player while this run still goes on
	# (then presses a session button): this run keeps its own label.
	RunLog.player_label = "Игрок 4"
	_director.enter(1, 2, &"fight")
	_log.end_for_session()
	header = _read().get("header", {})
	check_eq(header.get("player_label"), "Игрок 3", "the label is fixed when the run starts")
	_finish()
	return true


## §8н.15б: the player's accessibility settings and the device last touched are in the header (their
## modifiers are not in tuning_changed).
func test_the_header_has_the_players_settings() -> bool:
	_stage()
	Settings.set_shake(40)
	Settings.set_glitches(Settings.GLITCH_OFF)
	Settings.set_flicker(false)
	Settings.set_hit_stop(false)
	Settings.last_device = &"gamepad"
	_begin()
	_director.enter(1, 1, &"fight")
	var header: Dictionary = _read().get("header", {})
	var settings: Dictionary = header.get("settings", {})
	check_near(_number(settings.get("shake")), 40.0, "§8н.15б the shake")
	check_eq(settings.get("glitches"), "off", "§8н.15б the glitches")
	check_eq(settings.get("flicker"), false, "§8н.15б the flicker")
	check_eq(settings.get("hit_stop"), false, "§8н.15б the hit-stop")
	check_eq(header.get("input_device"), "gamepad", "§8н.15б the device")
	for entry: Dictionary in header.get("tuning_changed", []):
		check(not String(entry.get("key", "")).begins_with("camera/shake"), "the settings' modifier is not a changed knob")
	Settings.last_device = &"keyboard"
	_finish()
	return true


func test_a_run_started_without_a_label_takes_the_first_one_typed() -> bool:
	_stage()
	RunLog.player_label = ""
	_begin()
	_director.enter(1, 1, &"fight")
	check_eq((_read().get("header", {}) as Dictionary).get("player_label"), "", "no label at the start")
	RunLog.player_label = "P3-1203"
	_director.enter(1, 2, &"fight")
	check_eq((_read().get("header", {}) as Dictionary).get("player_label"), "P3-1203", "an empty label is filled")
	RunLog.player_label = "P4-1203"
	_director.enter(1, 3, &"fight")
	check_eq((_read().get("header", {}) as Dictionary).get("player_label"), "P3-1203", "and then it is fixed")
	_finish()
	return true


func test_header_of_a_session_without_the_drum() -> bool:
	_stage()
	Tuning.set_value(&"drum/enabled", 0.0)
	_begin()
	_director.enter(1, 1, &"fight")
	var header: Dictionary = _read().get("header", {})
	check_eq(header.get("drum_enabled"), false, "the session without the drum")
	_finish()
	return true


func test_run_events() -> bool:
	_stage()
	_begin()
	_director.enter(1, 3, &"fight")
	var psychosis_at_door := _play_the_events()
	var data := _read()
	var events: Array = data.get("events", [])
	var types: Array[String] = []
	for event: Dictionary in events:
		types.append(event.get("type", ""))
	var expected: Array[String] = [
		"module_dropped", "module", "module_dropped", "module", "module_dropped", "tuning", "door", "module",
		"module_dropped", "module",
	]
	check_eq(types, expected, "the events of the run, in order")
	if types != expected:
		_finish()
		return true
	var dropped: Dictionary = events[0]
	check_eq(dropped.get("module"), "rage", "the rage fell")
	check_near(_number(dropped.get("number_on_level")), 1.0, "the first module of the level")
	check_near(_number(dropped.get("level")), 1.0, "on level 1")
	check_near(_number(dropped.get("room")), 3.0, "in room 3")
	check_near(_number(dropped.get("time_sec")), 20.0, "20 s into the run")
	var installed: Dictionary = events[1]
	check_eq(installed.get("action"), "install", "it was installed")
	check_near(_number(installed.get("chamber")), 2.0, "into chamber 2")
	check_near(_number(installed.get("number_on_level")), 1.0, "the first module of the level")
	var limit: Dictionary = events[3]
	check_eq(limit.get("module"), "arson", "the arson")
	check_eq(limit.get("action"), "limit", "hit the limit of the level")
	check_near(_number(limit.get("chamber")), 0.0, "in no chamber")
	check_near(_number(limit.get("number_on_level")), 2.0, "the second module of the level")
	var knob: Dictionary = events[5]
	check_eq(knob.get("key"), "drum/cooldown", "the knob that was turned")
	check_near(_number(knob.get("value")), 6.0, "its last value: one event for the three steps")
	check_near(_number(knob.get("room")), 3.0, "in room 3")
	var door: Dictionary = events[6]
	check_eq(door.get("choice"), "rest", "the door to the rest was chosen")
	check_near(_number(door.get("hp")), 62.0, "at 62 health")
	check_near(_number(door.get("psychosis")), psychosis_at_door, "and its psychosis (%.0f)" % psychosis_at_door)
	var left: Dictionary = events[7]
	check_eq(left.get("module"), "uppercut", "the uppercut")
	check_eq(left.get("action"), "leave", "was left in the room")
	check_near(_number(left.get("number_on_level")), 3.0, "the third module of the level")
	var scrapped: Dictionary = events[9]
	check_eq(scrapped.get("action"), "scrap", "the rewind went to scrap")
	check_near(_number(scrapped.get("number_on_level")), 1.0, "the first module of level 2")
	check_near(_number(scrapped.get("level")), 2.0, "on level 2")
	var rooms: Array = data.get("rooms", [])
	check_eq(rooms.size(), 4, "four rooms so far")
	if rooms.size() == 4:
		var rest: Dictionary = rooms[1]
		check_eq(rest.get("kind"), "rest", "the fourth room was a rest")
		check_eq(rest.get("choice"), true, "behind the two doors")
		check_near(_number(rest.get("duration_sec")), 4.0, "of 4 s")
	_finish()
	return true


## The run of test_run_events: modules dropped and answered, a knob turned, the doors, a new level;
## the psychosis at the door to the rest back.
func _play_the_events() -> float:
	_controller.combat_active = true
	_log.advance(20.0)
	# The order of the real director: the drop, the install screen, the answer.
	# An elite drops the rage; the player installs it into chamber 2.
	_drop(&"rage")
	Events.module_resolved.emit(&"rage", &"install", 1)
	# The install of the level is spent: the next one picked up is scrap at once.
	_drop(&"arson")
	Events.module_resolved.emit(&"arson", &"limit", -1)
	# A third one is never picked up.
	_drop(&"uppercut")
	# A knob is turned in the middle of the room: three steps of the spin box.
	Tuning.set_value(&"drum/cooldown", 9.0)
	Tuning.set_value(&"drum/cooldown", 8.0)
	Tuning.set_value(&"drum/cooldown", 6.0)
	# The door to the rest, at 62 health and psychosis +30; what lies in the
	# room is gone with it (the director announces the door first).
	var wound := HitInfo.make(38.0, HitInfo.KIND_AREA)
	# Past the psychosis defence, so the number is exact.
	wound.true_damage = true
	_player.health.apply_hit(wound)
	_controller.add_psychosis(30.0)
	var psychosis_at_door := _controller.psychosis_total()
	Events.door_taken.emit(&"rest")
	Events.module_resolved.emit(&"uppercut", &"leave", -1)
	_director.enter(1, 4, &"rest", true)
	_log.advance(4.0)
	# A plain door is no choice.
	Events.door_taken.emit(&"next")
	_director.enter(1, 5, &"fight")
	# A new level counts its modules anew. ОСТАВИТЬ once, then to scrap.
	_director.enter(2, 1, &"fight")
	_drop(&"rewind")
	Events.module_resolved.emit(&"rewind", &"scrap", -1)
	# The file is written at the door of every room: what happened since is asked for.
	_log.flush()
	return psychosis_at_door


func test_death_ends_the_log() -> bool:
	_stage()
	_begin(31337)
	_director.enter(1, 1, &"fight")
	_log.advance(30.0)
	_director.enter(1, 2, &"fight")
	_log.advance(12.0)
	var brute := _enemy(&"brute")
	Events.player_hit.emit(HitInfo.make(8.0, HitInfo.KIND_CONTACT, _enemy(&"creep")))
	Events.player_hit.emit(HitInfo.make(20.0, HitInfo.KIND_AREA, brute, Vector3.FORWARD, 14.0, Brute.PISTON_TAG))
	_director.kills = 9
	_director.scrap = 1
	_director.fight_time = 40.5
	_director.end(false, "Громила")
	var data := _read()
	var result: Dictionary = data.get("result", {})
	check_eq(result.get("outcome"), "death", "the run ended in death")
	check_eq(result.get("killer"), "Громила", "by the brute")
	check_near(_number(result.get("level")), 1.0, "on level 1")
	check_near(_number(result.get("room")), 2.0, "in room 2")
	check_near(_number(result.get("kills")), 9.0, "kills")
	check_near(_number(result.get("scrap")), 1.0, "scrap")
	check_near(_number(result.get("run_time_sec")), 42.0, "42 s of the run")
	check_near(_number(result.get("fight_time_sec")), 40.5, "40.5 s of fighting")
	var events: Array = data.get("events", [])
	check_eq(events.size(), 1, "one event")
	if events.size() == 1:
		var death: Dictionary = events[0]
		check_eq(death.get("type"), "death", "the death")
		check_eq(death.get("killer"), "Громила", "and who did it")
		check_eq(death.get("attack"), "brute_piston", "with what: the last hit the hero took")
		check(death.has("enemies_within_3m") and death.has("hp_lost_3s"), "the death says how crowded it was and how fast (D-039 metrics)")
		check_near(_number(death.get("enemies_within_3m")), 0.0, "how many enemies stood within 3 m")
		check_near(_number(death.get("hp_lost_3s")), 28.0, "and the health lost in the last 3 s: 8 + 20")
		check_near(_number(death.get("room")), 2.0, "in room 2")
	check(result.get("first_use_sec") is Dictionary, "the result says when each verb was first used")
	check_eq(result.get("restarted"), false, "no restart yet")
	var rooms: Array = data.get("rooms", [])
	check_eq(rooms.size(), 2, "both rooms are in the file")
	if rooms.size() == 2:
		check_eq((rooms[1] as Dictionary).get("finished"), true, "the last one is closed")
		check_near(_number((rooms[1] as Dictionary).get("duration_sec")), 12.0, "after 12 s")
	# Nothing is added to a finished run.
	Events.player_hit.emit(HitInfo.make(8.0, HitInfo.KIND_CONTACT))
	_wall += 4.5
	_director.restart_requested.emit(0)
	var after: Dictionary = _read().get("result", {})
	check_eq(after.get("outcome"), "death", "a restart from the end screen does not rewrite the ending")
	check_eq(after.get("restarted"), true, "but says the player went again")
	check_near(_number(after.get("restart_after_sec")), 4.5, "4.5 s after the death")
	_wall += 3.0
	_director.restart_requested.emit(0)
	check_near(_number((_read().get("result", {}) as Dictionary).get("restart_after_sec")), 4.5, "a second press changes nothing")
	_finish()
	return true


func test_victory_restart_and_a_scene_that_goes_away() -> bool:
	_stage()
	_begin()
	_director.enter(2, 6, &"fight")
	_director.end(true, "")
	var result: Dictionary = _read().get("result", {})
	check_eq(result.get("outcome"), "victory", "a won run")
	check(not result.has("killer"), "with no killer")
	check_eq((_read().get("events", []) as Array).size(), 0, "and no death event")
	_finish()

	_stage()
	_begin()
	_director.enter(1, 2, &"fight")
	_log.advance(5.0)
	_director.restart_requested.emit(0)
	result = _read().get("result", {})
	check_eq(result.get("outcome"), "restart", "a restart in the middle of a run")
	check_near(_number(result.get("room")), 2.0, "from room 2")
	check_eq((_read().get("rooms", []) as Array).size(), 1, "with the room that was going on")
	_finish()

	_stage()
	_begin()
	_director.enter(1, 4, &"rest", true)
	var path := _log.file_path()
	_log.advance(3.0)
	check_eq((_read().get("result", {}) as Dictionary).get("outcome"), "running", "while the run goes on the file says so")
	_log.free()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(parsed is Dictionary, "the file is whole after the scene went away")
	if parsed is Dictionary:
		var gone: Dictionary = (parsed as Dictionary).get("result", {})
		check_eq(gone.get("outcome"), "quit", "a run nobody ended is closed as the game was quit")
		check_near(_number(gone.get("run_time_sec")), 3.0, "with its time")
	_finish()
	return true


func test_window_close_ends_the_log() -> bool:
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	_log.advance(2.0)
	_log.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check_eq((_read().get("result", {}) as Dictionary).get("outcome"), "quit", "closing the window ends the run as quit")
	_finish()
	return true


func test_file_is_rewritten_after_every_room() -> bool:
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	check_eq((_read().get("rooms", []) as Array).size(), 1, "the file is there from the first room")
	var path := _log.file_path()
	for room in range(2, 5):
		_log.advance(10.0)
		_director.enter(1, room, &"fight")
		check_eq((_read().get("rooms", []) as Array).size(), room, "%d rooms after entering room %d" % [room, room])
		check_eq(_log.file_path(), path, "the same file all along")
	check_eq(Array(DirAccess.get_files_at(_folder)).filter(func(f: String) -> bool: return f.ends_with(".json")).size(), 1, "one file per run (63.3: its events' .jsonl beside)")
	_finish()
	return true


func test_two_runs_never_share_a_file() -> bool:
	_stage()
	_begin(555)
	_director.enter(1, 1, &"fight")
	var first := _log.file_path()
	var folder := _folder
	# The same seed again within the same second, as R on the end screen does.
	var again := RunLog.new()
	again.directory = folder
	add_node(again)
	again.setup(_director, _controller, _player)
	check(again.file_path() != first, "a second run gets its own file: %s" % again.file_path().get_file())
	check(again.file_path().get_file().contains("555"), "with the same seed in its name")
	check_eq(DirAccess.get_files_at(folder).size(), 2, "two files")
	again.free()
	_finish()
	return true


func test_log_set_up_after_the_run_began() -> bool:
	_stage()
	_director.begin(888)
	_director.enter(1, 1, &"fight")
	var rng := RandomNumberGenerator.new()
	rng.seed = 888
	_controller.setup(rng)
	_log.setup(_director, _controller, _player)
	var data := _read()
	check_near(_number((data.get("header", {}) as Dictionary).get("seed")), 888.0, "the run in progress is picked up")
	check_eq((data.get("rooms", []) as Array).size(), 1, "with its room")
	_finish()
	return true


func test_headless_without_a_folder_writes_nothing() -> bool:
	_stage(false)
	_begin()
	_director.enter(1, 1, &"fight")
	_log.advance(5.0)
	_director.end(false, "Крип")
	check_eq(_log.file_path(), "", "no file in a headless run")
	var data := _log.snapshot()
	check_eq((data.get("result", {}) as Dictionary).get("outcome"), "death", "the log itself is kept all the same")
	check_eq((data.get("rooms", []) as Array).size(), 1, "with its room")
	check(RunLog.default_dir().replace("\\", "/").ends_with(".logs/runs"), "from the sources the default folder is .logs/runs: %s" % RunLog.default_dir())
	_finish()
	return true


func test_numbers_are_plain_json_numbers() -> bool:
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	_controller.combat_active = true
	_log.advance(1.0 / 3.0)
	_controller.fire()
	Events.enemy_hit.emit(_player, _hit(20.9, HitInfo.KIND_DRUM, &"wave"))
	_director.enter(1, 2, &"fight")
	var text := FileAccess.get_file_as_string(_log.file_path())
	check(not text.contains("&\""), "no engine notation of names in the file")
	check(not text.contains(": inf") and not text.contains(": -inf") and not text.contains(": nan"), "no inf or nan")
	check(text.contains("\"duration_sec\": 0.33"), "seconds are rounded to hundredths")
	check(text.contains("\"fire_delays_sec\""), "keys are snake_case words")
	for line in text.split("\n"):
		var key_end := line.find("\":")
		if key_end > 0:
			var key := line.substr(line.find("\"") + 1, key_end - line.find("\"") - 1)
			check(key == key.to_lower() and not key.contains(" "), "key `%s` is lower snake_case" % key)
	_finish()
	return true


func test_a_value_loaded_for_a_later_key_joins_the_header() -> bool:
	# A value from tuning.cfg whose key nobody has read yet (an enemy's, before
	# the first enemy appears) was the setting from the start of the run.
	var key := StringName("logtest/late_%d" % Time.get_ticks_usec())
	Tuning.set_value(key, 7.0)
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	var keys: Array[String] = []
	for entry: Dictionary in (_read().get("header", {}) as Dictionary).get("tuning_changed", []):
		keys.append(entry.get("key", ""))
	check(not keys.has(String(key)), "not listed while its key is unknown")
	Tuning.f(key, 3.0)
	_log.flush()
	var found := {}
	for entry: Dictionary in (_read().get("header", {}) as Dictionary).get("tuning_changed", []):
		if entry.get("key") == String(key):
			found = entry
	check(not found.is_empty(), "listed once its key is read")
	check_near(_number(found.get("value")), 7.0, "with the loaded value")
	check_near(_number(found.get("default")), 3.0, "and the reader's default")
	var events: Array = _read().get("events", [])
	check_eq(events.size(), 0, "it is a setting, not a change in the middle of the run")
	Tuning.set_value(key, 3.0)
	_finish()
	return true


func test_a_folder_given_after_the_start_gets_the_whole_run() -> bool:
	_stage(false)
	_begin(4321)
	_director.enter(1, 1, &"fight")
	_log.advance(5.0)
	_director.enter(1, 2, &"fight")
	check_eq(_log.file_path(), "", "no folder, no file")
	_folder = OS.get_temp_dir().path_join("vysotka_run_log_%d" % Time.get_ticks_usec())
	_log.directory = _folder
	check(_log.file_path().begins_with(_folder), "the file is started in the folder")
	var data := _read()
	check_near(_number((data.get("header", {}) as Dictionary).get("seed")), 4321.0, "with the header of the run")
	check_eq((data.get("rooms", []) as Array).size(), 2, "and both rooms")
	_finish()
	return true


func test_wall_time_beside_game_time() -> bool:
	_stage()
	_begin()
	_director.enter(1, 1, &"fight")
	# The hit-stop slows the game: 5 game seconds take 7 on the wall.
	_log.advance(5.0)
	_wall = 1007.0
	Events.door_taken.emit(&"fight")
	_director.enter(1, 2, &"fight")
	_wall = 1009.0
	_director.end(false, "Крип")
	var data := _read()
	var rooms: Array = data.get("rooms", [])
	check_eq(rooms.size(), 2, "two rooms")
	if rooms.size() == 2:
		var first: Dictionary = rooms[0]
		check_near(_number(first.get("duration_sec")), 5.0, "5 s of game")
		check_near(_number(first.get("wall_duration_sec")), 7.0, "7 s on the wall")
		var second: Dictionary = rooms[1]
		check_near(_number(second.get("time_sec")), 5.0, "the second room began at 5 s of game")
		check_near(_number(second.get("wall_time")), 7.0, "and 7 s on the wall")
	var door: Dictionary = (data.get("events", []) as Array)[0]
	check_near(_number(door.get("time_sec")), 5.0, "the door at 5 s of game")
	check_near(_number(door.get("wall_time")), 7.0, "7 s on the wall")
	check_near(_number((data.get("result", {}) as Dictionary).get("wall_time")), 9.0, "the run took 9 s on the wall")
	_finish()
	return true

const MAIN_SCENE := preload("res://main.tscn")


func test_log_of_the_real_scene() -> bool:
	# The game's drum, the loop (§8в).
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])
	RunLog.player_label = "тест"
	var main_script: GDScript = load("res://main.gd")
	main_script.set(&"pending_seed", 6161)
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	var director: RunDirector = scene.get(&"director")
	var drum: DrumController = scene.get(&"drum")
	var player: Player = scene.get(&"player")
	var waves: WaveDirector = scene.get(&"waves")
	# The scene's own log. Headless it writes nothing until it is given a folder.
	_log = scene.get(&"run_log")
	check(_log != null, "main.gd puts a run log into the scene")
	if _log == null:
		_finish()
		return true
	check_eq(_log.file_path(), "", "headless, no file without a folder")
	_folder = OS.get_temp_dir().path_join("vysotka_run_log_%d" % Time.get_ticks_usec())
	_log.directory = _folder
	await RunSteps.out_of_basement(director)
	# A4: the first wave steps in from the room's openings; then the shot of chamber 1 and a kill with a punch.
	var ticks := 0
	while ticks < 300 and not (drum.combat_active and drum.is_ready() and waves.get_enemies().any(func(e: Node) -> bool: return (e as Enemy).is_active())):
		await physics_frames(1)
		ticks += 1
	check(drum.fire(), "the drum fires in the fight")
	var enemies := waves.get_enemies()
	check(not enemies.is_empty(), "there are enemies")
	if not enemies.is_empty():
		var victim := enemies[0] as Enemy
		victim.hurtbox.take_hit(PlayerDamage.hit(500.0, HitInfo.KIND_MELEE, player, Vector3.FORWARD, 0.0))
	await physics_frames(10)
	# A restart in the middle of the run; the scene is kept for the test.
	director.restart_requested.disconnect(scene.restart)
	director.request_restart(false)
	var data := _read()
	var header: Dictionary = data.get("header", {})
	check_near(_number(header.get("seed")), 6161.0, "the seed of the run")
	check_eq(header.get("player_label"), "тест", "the label")
	var rooms: Array = data.get("rooms", [])
	check_eq(rooms.size(), 1, "one room")
	if rooms.size() == 1:
		var room: Dictionary = rooms[0]
		check_near(_number(room.get("level")), 1.0, "level 1")
		check_near(_number(room.get("room")), 1.0, "room 1")
		check_eq(room.get("kind"), "fight", "a fight")
		check_eq((room.get("shots", []) as Array).size(), 1, "one shot of the drum")
		check_eq((room.get("fire_delays_sec", []) as Array).size(), 1, "with its delay")
		check_near(_number((room.get("kills", {}) as Dictionary).get("punch")), 1.0, "one kill with a punch")
		check(_number((room.get("damage_dealt", {}) as Dictionary).get("punch")) >= 500.0, "and its damage")
		var played := (ticks + 10) / 60.0
		check(_number(room.get("duration_sec")) > played - 0.5 and _number(room.get("duration_sec")) < played + 0.5, "the game time it took, %.1f s (the hit-stop of the kill slows it): %s" % [played, room.get("duration_sec")])
		check_near(_number(room.get("psychosis_peak")), drum.psychosis_total(), "psychosis as it stood all along")
		var logged_waves: Array = room.get("waves", [])
		check(not logged_waves.is_empty(), "the first wave is in the log")
		if not logged_waves.is_empty():
			check_eq((logged_waves[0] as Dictionary).get("reason"), "start", "it came with the room")
	check_eq((data.get("result", {}) as Dictionary).get("outcome"), "restart", "ended by the restart")
	_finish()
	return true


## A room's template is its layout without "_mirrored".
func test_the_template_of_a_room() -> bool:
	check_eq(RunLog.template_of(Contracts.room({"layout": &"corridor_mirrored"})), "corridor", "a mirrored corridor is a corridor")
	check_eq(RunLog.template_of(Contracts.room({"layout": &"kitchen"})), "kitchen", "the kitchen")
	check_eq(RunLog.template_of(Contracts.room()), "", "none said: none")
	return true
