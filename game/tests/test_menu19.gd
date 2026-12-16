## Rules §8н.1-5, 13, 15б (task 19, D-056), game-developer2's slice A: boot.tscn
## (the flash warning once, the main menu), the main menu (Продолжить by the
## save, «Новая игра» asks and wipes meta.cfg, not the settings), the pause
## (Продолжить · Настройки · Выйти в меню, mid-run the question), the settings
## (settings.cfg, the knobs' modifiers of the source `settings`, the buses,
## rebinding with the swap, the refused keys, the defaults' table), the neon's
## flicker knob, the breakdown's screen by the glitches, the strings table, the
## hints with the keys bound, F1's restarts and the slice's stripped keys.
extends TestCase

## The hints before task 19 (GameHud's and the pause's constants then); the
## grab's words go through Strike.controls() as they did.
const OLD_FIGHT := "WASD — движение  ·  ЛКМ — удар  ·  ПКМ — захват / бросок  ·  пробел — рывок"
const OLD_FIGHT_PAD := "левый стик — движение  ·  X — удар  ·  RT — захват / бросок  ·  A — рывок"
## §8ящ (task 65): the loop's line names F's shot first.
const OLD_LOOP := "F — выстрел  ·  Q — случайный выстрел  ·  E — подобрать  ·  Esc — пауза"
const OLD_LOOP_PAD := "RB — выстрел  ·  LB — случайный выстрел  ·  Y — подобрать  ·  Start — пауза"
const OLD_PAUSE_FIGHT := "ЛКМ — удар        ПКМ — захват / бросок        пробел — рывок"


func pinned() -> Dictionary:
	return {}


func cleanup() -> void:
	super.cleanup()
	tree.paused = false
	Boot.menu_in_headless = false
	Boot.leaves = true
	Settings.last_device = &"keyboard"


func _file() -> String:
	return "user://test_menu19_%d.cfg" % OS.get_process_id()


func _remove_file() -> void:
	if FileAccess.file_exists(_file()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_file()))


func _key_event(code: Key, pressed: bool = true) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	return event


func _pad_button(index: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = true
	return event


func _press(code: Key) -> void:
	Input.parse_input_event(_key_event(code, true))
	await frames(1)
	Input.parse_input_event(_key_event(code, false))
	await frames(1)


# --- the settings ---------------------------------------------------------------

func test_a_clean_start_has_the_defaults_and_no_modifier() -> bool:
	check(not Settings.is_touched(), "TestCase put the defaults back")
	check_eq(Settings.file(), "", "§8н.15б headless: no settings file")
	check(not Settings.has_file(), "none read")
	check_eq(Settings.window_mode(), Settings.FULLSCREEN, "§8н.15б the first start full screen")
	check_eq(Settings.shake(), 100, "the shake whole")
	check(Settings.flicker() and Settings.hit_stop(), "the flicker and the hit-stop on")
	check_eq(Settings.glitches(), Settings.GLITCH_FULL, "the glitches full")
	check_eq(Settings.locale(), "ru", "§8н.15б Russian")
	check_eq(TranslationServer.get_locale(), "ru", "the server's language")
	for key: StringName in [&"camera/shake_max_offset", &"camera/shake_max_roll_deg", &"light/flicker", &"psychosis/screen_glitch", &"feel/hit_stop_scale"]:
		check(not Tuning.has_modifiers(key), "§8н.4 a clean start lays nothing on %s" % key)
	return true


func test_accessibility_lies_on_the_knobs_as_the_settings_source() -> bool:
	var offset := Tuning.f(&"camera/shake_max_offset", 0.35)
	var roll := Tuning.f(&"camera/shake_max_roll_deg", 1.2)
	Settings.set_shake(50)
	check_near(Tuning.f(&"camera/shake_max_offset", 0.35), offset * 0.5, "§8н.4 the shake 50 %: half the offset")
	check_near(Tuning.f(&"camera/shake_max_roll_deg", 1.2), roll * 0.5, "and half the roll")
	check_near(Tuning.base(&"camera/shake_max_offset", 0.35), offset, "the base untouched (F1)")
	Settings.set_shake(0)
	check_near(Tuning.f(&"camera/shake_max_offset", 0.35), 0.0, "0 %: no shake")
	Settings.set_flicker(false)
	check_near(Tuning.f(&"light/flicker", 1.0), 0.0, "§8н.4 the flicker off: light/flicker 0")
	Settings.set_glitches(Settings.GLITCH_WEAK)
	check_near(Tuning.f(&"psychosis/screen_glitch", 1.0), 0.5, "§8н.15а the weak glitches x0.5")
	Settings.set_glitches(Settings.GLITCH_OFF)
	check_near(Tuning.f(&"psychosis/screen_glitch", 1.0), 0.0, "off: 0")
	Settings.set_hit_stop(false)
	check_near(Tuning.f(&"feel/hit_stop_scale", 0.05), 1.0, "§8н.4 the hit-stop off: time keeps its pace")
	for entry in Tuning.changed_values():
		check(not String(entry["key"]).begins_with("camera/shake"), "nothing for tuning.cfg")
	Settings.reset_all()
	check(not Tuning.has_modifiers(&"camera/shake_max_offset") and not Tuning.has_modifiers(&"feel/hit_stop_scale"), "the defaults: the source empty")
	return true


func test_the_volume_by_bus_on_a_curve_in_decibels() -> bool:
	Settings.set_volume(AudioBuses.MUSIC, 50)
	var music := AudioServer.get_bus_index(AudioBuses.MUSIC)
	check_near(AudioServer.get_bus_volume_db(music), linear_to_db(0.25), "§8н.4 half the slider: -12 dB", 0.01)
	check(not AudioServer.is_bus_mute(music), "heard")
	Settings.set_volume(AudioBuses.MUSIC, 0)
	check(AudioServer.is_bus_mute(music), "§8н.4 0 %: silence")
	Settings.set_volume(AudioBuses.UI, 100)
	check_near(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(AudioBuses.UI)), 0.0, "100 %: as made")
	check_eq(AudioServer.get_bus_send(AudioServer.get_bus_index(AudioBuses.UI)), AudioBuses.MASTER, "§8н.4 the interface its own slider: UI under Master")
	check_eq(Settings.BUSES, [&"Master", &"Music", &"SFX", &"Ambience", &"UI"] as Array[StringName], "the five sliders")
	Settings.reset_all()
	check_near(AudioServer.get_bus_volume_db(music), 0.0, "the defaults back")
	check(not AudioServer.is_bus_mute(music), "unmuted")
	return true


func test_the_file_keeps_them_and_a_new_launch_reads_them() -> bool:
	_remove_file()
	Settings.path = _file()
	Settings.reload()
	check(not Settings.has_file(), "control: no file yet")
	Settings.set_shake(30)
	Settings.set_glitches(Settings.GLITCH_WEAK)
	Settings.set_window_mode(Settings.BORDERLESS)
	Settings.set_volume(AudioBuses.SFX, 70)
	Settings.set_flash_seen(true)
	check_eq(Settings.rebind(&"interact", _key_event(KEY_G)), &"", "a free key")
	check(Settings.has_file(), "§8н.4 written at once")
	var config := ConfigFile.new()
	check_eq(config.load(_file()), OK, "a config file")
	check_eq(int(config.get_value("access", "shake", -1)), 30, "the shake in it")
	# A new launch: everything as it was left.
	InputMap.load_from_project_settings()
	Tuning.remove_modifiers(Settings.SOURCE)
	Settings.reload()
	check_eq(Settings.shake(), 30, "the shake read")
	check_eq(Settings.glitches(), Settings.GLITCH_WEAK, "the glitches read")
	check_eq(Settings.window_mode(), Settings.BORDERLESS, "the window's mode read")
	check_eq(Settings.volume(AudioBuses.SFX), 70, "the effects' slider read")
	check(Settings.flash_seen(), "§8н.5 the warning's mark read")
	check_eq(Settings.key_name(&"interact", false), "G", "the key bound read")
	check_near(Tuning.f(&"psychosis/screen_glitch", 1.0), 0.5, "and laid on the knob")
	Settings.path = ""
	Settings.reload()
	_remove_file()
	check_eq(Settings.key_name(&"interact", false), "E", "the defaults with no file")
	return true


# --- the controls ---------------------------------------------------------------

func test_the_defaults_are_the_loops_table() -> bool:
	var table := {
		&"punch": ["ЛКМ", "X"], &"grab": ["ПКМ", "RT"], &"dash": ["пробел", "A"],
		&"drum_click": ["Q", "LB"], &"interact": ["E", "Y"], &"pause": ["Esc", "Start"],
	}
	for action: StringName in table:
		check_eq(Settings.key_name(action, false), table[action][0], "§8н.15б %s on the keyboard" % action)
		check_eq(Settings.key_name(action, true), table[action][1], "§8н.15б %s on a gamepad" % action)
	check_eq(Settings.move_name(false), "WASD", "moving: WASD")
	check_eq(Settings.move_name(true), "левый стик", "the left stick")
	check_eq(Settings.aim_name(false), "мышь", "the aim: the mouse")
	check_eq(Settings.aim_name(true), "правый стик", "the right stick")
	check(not Settings.REBINDABLE.has(&"pause") and not Settings.REBINDABLE.has(&"drum_fire") and not Settings.REBINDABLE.has(&"drum_spin"), "§8н.15б the pause, F and R not in the settings")
	return true


func test_a_taken_key_changes_places_and_the_refused_ones_change_nothing() -> bool:
	check_eq(Settings.rebind(&"punch", _key_event(KEY_E)), &"interact", "§8н.4 E was the interaction's: they change places")
	check_eq(Settings.key_name(&"punch", false), "E", "the punch on E")
	check_eq(Settings.key_name(&"interact", false), "ЛКМ", "the interaction on the punch's old button")
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	check_eq(Settings.rebind(&"punch", mouse), &"interact", "and back by a click")
	for code: Key in [KEY_ESCAPE, KEY_ENTER, KEY_BACKSPACE, KEY_F1, KEY_F5, KEY_F12]:
		check_eq(Settings.rebind(&"dash", _key_event(code)), &"", "§8н.15б %s refused" % OS.get_keycode_string(code))
		check_eq(Settings.key_name(&"dash", false), "пробел", "the dash kept its key")
	check_eq(Settings.rebind(&"pause", _key_event(KEY_P)), &"", "§8н.15б the pause is not rebound")
	check_eq(Settings.rebind(&"move_up", _pad_button(JOY_BUTTON_DPAD_UP)), &"", "§8н.15б the left stick moves")
	check_eq(Settings.move_name(true), "левый стик", "still")
	# Task 66 (§8ящ.2): RB and F are the shot's - no rebound action takes them (the strike on RB fired too).
	check_eq(Settings.rebind(&"grab", _pad_button(JOY_BUTTON_RIGHT_SHOULDER)), &"", "§8ящ.2 RB refused: the shot's")
	check_eq(Settings.key_name(&"grab", true), "RT", "the strong strike kept RT")
	check_eq(Settings.key_name(&"drum_fire", true), "RB", "the shot kept RB")
	check_eq(Settings.rebind(&"dash", _key_event(KEY_F)), &"", "§8ящ.2 F refused: the shot's")
	check_eq(Settings.key_name(&"dash", false), "пробел", "the dash kept its key")
	check_eq(Settings.rebind(&"grab", _pad_button(JOY_BUTTON_DPAD_LEFT)), &"", "§8н.15б a free button")
	check_eq(Settings.key_name(&"grab", true), "D←", "the strong strike on D←")
	check_eq(Settings.rebind(&"dash", _pad_button(JOY_BUTTON_DPAD_LEFT)), &"grab", "D← taken: a swap on the gamepad too")
	check_eq(Settings.key_name(&"grab", true), "A", "the strong strike took A")
	check_eq(Settings.rebind(&"move_up", _key_event(KEY_UP)), &"", "an arrow is free")
	check_eq(Settings.move_name(false), "↑ASD", "the hint: the four as one")
	Settings.reset_controls()
	check_eq(Settings.key_name(&"punch", false), "ЛКМ", "§8н.4 the reset: the defaults")
	check_eq(Settings.key_name(&"grab", true), "RT", "the gamepad's too")
	check_eq(Settings.move_name(false), "WASD", "and moving")
	return true


## Task 66 (§8ящ.2): a file of before with the strong strike on RB (task 65 let it be) -
## the strike keeps its own RT, RB stays the shot's alone.
func test_a_file_with_the_shot_s_button_on_the_strike_is_not_taken() -> bool:
	_remove_file()
	var config := ConfigFile.new()
	config.set_value(Settings.CONTROLS_SECTION, "grab", [Settings.event_to(_pad_button(JOY_BUTTON_RIGHT_SHOULDER))])
	config.set_value(Settings.CONTROLS_SECTION, "interact", [Settings.event_to(_key_event(KEY_G))])
	check_eq(config.save(_file()), OK, "control: the file written")
	Settings.path = _file()
	Settings.reload()
	check_eq(Settings.key_name(&"grab", true), "RT", "§8ящ.2 the strike not on RB")
	check_eq(Settings.key_name(&"drum_fire", true), "RB", "RB the shot's")
	check_eq(Settings.key_name(&"interact", false), "G", "control: the file's other key read")
	Settings.path = ""
	Settings.reload()
	_remove_file()
	return true


func test_the_hints_name_the_keys_bound_and_are_the_old_text_at_the_defaults() -> bool:
	check_eq(GameHud.controls_text(true, false, false, false, true), Strike.controls(OLD_FIGHT) + "\n" + OLD_LOOP, "§8н.15б the HUD's hint at the defaults as it was")
	check_eq(GameHud.controls_text(true, false, true, false, true), Strike.controls(OLD_FIGHT_PAD) + "\n" + OLD_LOOP_PAD, "the gamepad's too")
	check_eq(Settings.hint("{interact} — подобрать", false), "E — подобрать", "§8н.15б {interact}")
	check_eq(Settings.hint("{interact} — подобрать", true), "Y — подобрать", "by the device")
	var pause := PauseOverlay.controls_text(true, false)
	var drum_line := "Q — случайный выстрел        E — подобрать" if Guards.loop_on() else "F — выстрел барабана        E — подобрать модуль"
	for line: String in ["WASD — движение        мышь — прицел", Strike.controls(OLD_PAUSE_FIGHT), drum_line]:
		check(pause.contains(line), "the pause's controls as they were: %s" % line)
	Settings.rebind(&"interact", _key_event(KEY_G))
	check(GameHud.controls_text(true, false, false, false, true).contains("G — подобрать"), "§8н.4 the key bound named in the HUD")
	check(PauseOverlay.controls_text(true, false).contains("G — подобрать"), "and in the pause")
	Settings.reset_controls()
	return true


func test_the_slice_has_no_host_keys() -> bool:
	Settings.strip_host_keys()
	for action: StringName in [&"debug_toggle", &"session_drum", &"session_mode", &"session_peek", &"range_toggle", &"quit_game"]:
		check(InputMap.action_get_events(action).is_empty(), "§8н.15б the slice: no key for %s" % action)
	check(not InputMap.action_get_events(&"pause").is_empty(), "the player's keys stay")
	Settings.reload()
	check(not InputMap.action_get_events(&"debug_toggle").is_empty(), "outside the slice F1 again")
	return true


# --- the strings table ----------------------------------------------------------

func test_the_strings_table_gives_every_key_its_russian() -> bool:
	var file := FileAccess.open("res://text/strings.csv", FileAccess.READ)
	check(file != null, "§8н.13 game/text/strings.csv")
	if file == null:
		return true
	var head := file.get_csv_line()
	check_eq(head, PackedStringArray(["keys", "ru", "en"]), "§8н.13 Godot's format: keys, ru, en")
	var count := 0
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() < 2 or row[0].is_empty():
			continue
		count += 1
		# The importer unescapes the cells (a "\n" is a new line).
		check_eq(tr(row[0]), row[1].c_unescape(), "§8н.13 %s" % row[0])
	check(count > 50, "the slice's keys: %d" % count)
	# An English Windows: the empty English column falls back to Russian.
	TranslationServer.set_locale("en")
	check_eq(tr(&"MENU_CONTINUE"), "Продолжить", "§8н.15б the fallback ru, never the key")
	Settings.set_locale("en")
	check_eq(Settings.locale(), "ru", "only Russian is offered")
	check_eq(TranslationServer.get_locale(), "ru", "and set")
	return true


# --- the save ---------------------------------------------------------------------

func test_progress_and_a_new_game() -> bool:
	check(not MetaStore.has_progress(), "§8н.2 an empty meta: nothing to continue")
	MetaStore.add_scrap(5)
	check(MetaStore.has_progress(), "scrap: a game begun")
	MetaStore.new_game()
	check(not MetaStore.has_progress(), "§8н.2 «Новая игра»: none")
	check(not FileAccess.file_exists(MetaStore.file()), "§8н.15б meta.cfg gone whole")
	MetaStore.set_steps(&"armor", 1)
	check(MetaStore.has_progress(), "a purchase")
	MetaStore.new_game()
	var config := ConfigFile.new()
	config.set_value(MetaStore.STORY_SECTION, "returns", 1)
	config.set_value("future", "key", 3)
	config.save(MetaStore.file())
	check(MetaStore.has_progress(), "a story counter")
	MetaStore.add_boss_attempt()
	Settings.set_shake(20)
	MetaStore.new_game()
	check_eq(MetaStore.boss_attempts(), 0, "§8н.15б boss_attempts gone too")
	check(not MetaStore.has_progress(), "the story and any future key gone")
	check_eq(Settings.shake(), 20, "§8н.2 the settings stay")
	return true


# --- the menu and boot ------------------------------------------------------------

func test_the_main_menu_continue_by_the_save_new_game_asks() -> bool:
	var menu := add_node(MainMenu.new()) as MainMenu
	await frames(1)
	var played: Array[int] = [0]
	menu.play_requested.connect(func() -> void: played[0] += 1)
	var names := menu.buttons().map(func(button: Button) -> String: return String(button.name))
	check_eq(names, ["NewGame", "Settings", "Quit"], "§8н.2 no save: no «Продолжить»")
	check_eq(menu.buttons()[0].text, "Новая игра", "from the table")
	check(menu.buttons()[0].has_focus(), "the gamepad's focus on the first")
	menu.press_new_game()
	check_eq(played[0], 1, "no save: straight in")
	MetaStore.add_scrap(40)
	menu.show_menu()
	names = menu.buttons().map(func(button: Button) -> String: return String(button.name))
	check_eq(names, ["Continue", "NewGame", "Settings", "Quit"], "§8н.2 a save: «Продолжить» first")
	check_eq((menu.buttons()[0]).text, "Продолжить", "its text")
	menu.press_new_game()
	check(menu.is_confirming(), "§8н.2 «Новая игра» with a save asks")
	check((menu.get_node(^"Root/Question/Ask") as Label).text.begins_with("Начать заново?"), "the question")
	await _press(KEY_ESCAPE)
	check(not menu.is_confirming(), "Esc takes it back")
	check_eq(MetaStore.scrap(), 40, "nothing wiped")
	menu.press_new_game()
	menu.confirm_new_game()
	check_eq(MetaStore.scrap(), 0, "§8н.2 yes: the save wiped")
	check_eq(played[0], 2, "and into the game")
	MetaStore.add_scrap(1)
	menu.show_menu()
	menu.press_continue()
	check_eq(played[0], 3, "«Продолжить»")
	check_eq(MetaStore.scrap(), 1, "the save kept")
	return true


func test_boot_the_warning_once_then_the_menu() -> bool:
	Boot.menu_in_headless = true
	Boot.leaves = false
	var boot := add_node((load(Boot.SCENE) as PackedScene).instantiate()) as Boot
	await frames(2)
	check(boot.is_warning_shown(), "§8н.5 the first start: the warning")
	check(not boot.menu.is_shown(), "§8н.1 the menu after it")
	check(boot.warning.get_text().contains("мигающий свет"), "its text")
	check(not boot.find_children("*", "", true, false).any(func(node: Node) -> bool: return node is LedBoard), "§47.8 no LED board over the menu's art (the author: «аляповато»)")
	boot.warning.proceed()
	check(Settings.flash_seen(), "§8н.5 marked")
	check(boot.menu.is_shown() and not boot.is_warning_shown(), "§8н.1 the menu first after the warning")
	boot.menu.press_settings()
	check(boot.settings.is_open() and not boot.menu.is_shown(), "§8н.4 the settings from the menu")
	boot.settings.close()
	check(boot.menu.is_shown(), "back to the menu")
	boot.queue_free()
	await frames(1)
	var again := add_node((load(Boot.SCENE) as PackedScene).instantiate()) as Boot
	await frames(2)
	check(not again.is_warning_shown() and again.menu.is_shown(), "§8н.5 once: the next start the menu")
	return true


func test_the_warnings_access_button_opens_that_section_then_the_menu() -> bool:
	Boot.menu_in_headless = true
	Boot.leaves = false
	var boot := add_node((load(Boot.SCENE) as PackedScene).instantiate()) as Boot
	await frames(2)
	boot.warning.open_access()
	check(boot.settings.is_open(), "§8н.5 «Настройки → Доступность»")
	check_eq(boot.settings.section(), SettingsScreen.ACCESS, "that section")
	await _press(KEY_ESCAPE)
	check(not boot.settings.is_open() and boot.menu.is_shown(), "§8н.5 from it the menu")
	return true


func test_headless_boot_goes_into_the_game() -> bool:
	# The gate's and the build's smoke: boot.tscn headless loads main.tscn at once.
	check(not Boot.menu_in_headless, "control")
	check_eq(ProjectSettings.get_setting("application/run/main_scene"), "res://boot.tscn", "§8н.1 the project's main scene")
	var source := FileAccess.get_file_as_string("res://boot.gd")
	check(source.contains("change_scene_to_file.call_deferred(GAME_SCENE)") and source.contains("\"res://main.tscn\""), "headless straight to main.tscn")
	return true


# --- the pause --------------------------------------------------------------------

class FakeDirector extends Node:
	var mid := true
	var quits := 0

	func is_mid_run() -> bool:
		return mid

	func quit_run() -> void:
		quits += 1


func test_the_pause_three_buttons_and_the_question_mid_run() -> bool:
	var director := add_node(FakeDirector.new()) as FakeDirector
	director.add_to_group(&"run_director")
	var pause := add_node(PauseOverlay.new()) as PauseOverlay
	pause.leaves = false
	var asked: Array[int] = [0]
	pause.menu_requested.connect(func() -> void: asked[0] += 1)
	await frames(1)
	await _press(KEY_ESCAPE)
	check(pause.is_paused() and tree.paused, "§8н.3 Esc pauses")
	check_eq(pause.buttons().map(func(button: Button) -> String: return button.text), ["Продолжить", "Прокачка", "Управление", "Как это работает", "Настройки", "Выйти в меню"], "§8н.3 the five (task 47.3), task 62.3 «Как это работает»")
	check(pause.buttons()[0].has_focus(), "the gamepad's focus on «Продолжить»")
	check(not pause.get_controls_text().contains("Backspace") and not pause.get_controls_text().contains("R — заново"), "§8н.3 the host's keys gone from it")
	pause.to_menu()
	check(pause.is_asking(), "§8н.3 mid-run: the question")
	check_eq((pause.get_node(^"Dim/Centre/Question/Ask") as Label).text, "Выйти? Забег засчитается как смерть", "its words")
	check((pause.get_node(^"Dim/Centre/Question/Answers/No") as Button).has_focus(), "the focus on «Остаться»")
	await _press(KEY_ESCAPE)
	check(pause.is_paused() and not pause.is_asking(), "Esc: «Остаться», still paused")
	check_eq(asked[0], 0, "not left")
	pause.to_menu()
	pause.confirm_to_menu()
	check_eq(asked[0], 1, "§8н.3 yes: to the menu")
	director.mid = false
	pause.set_paused(false)
	pause.set_paused(true)
	pause.to_menu()
	check(not pause.is_asking(), "§8н.3 from the basement no question")
	check_eq(asked[0], 2, "straight out")
	pause.set_paused(false)
	return true


func test_the_settings_from_the_pause_and_back() -> bool:
	var pause := add_node(PauseOverlay.new()) as PauseOverlay
	pause.leaves = false
	await frames(1)
	pause.set_paused(true)
	pause.open_settings()
	check(pause.is_settings_open(), "§8н.4 the settings from the pause")
	await _press(KEY_ESCAPE)
	check(not pause.is_settings_open(), "Esc closes the settings first")
	check(pause.is_paused() and tree.paused, "§8н.3 the pause still there")
	await _press(KEY_ESCAPE)
	check(not pause.is_paused() and not tree.paused, "then Esc closes the pause")
	return true


func test_f1_has_the_restarts_and_the_way_out() -> bool:
	var panel := add_node(DebugHud.new()) as DebugHud
	await frames(1)
	panel.quits_game = false
	var quits: Array[int] = [0]
	panel.quit_confirmed.connect(func() -> void: quits[0] += 1)
	for button_name: String in ["RestartSame", "RestartNew", "QuitGame"]:
		check(panel.find_child(button_name, true, false) is Button, "§8н.3 F1 has %s" % button_name)
	(panel.find_child("QuitGame", true, false) as Button).pressed.emit()
	check_eq(quits[0], 1, "§8н.3 «Выйти из игры» from F1")
	return true


# --- the settings' screen ---------------------------------------------------------

func test_the_settings_screen_rebinds_with_a_press_and_lights_the_swap() -> bool:
	var screen := add_node(SettingsScreen.new()) as SettingsScreen
	await frames(1)
	screen.open()
	check_eq(screen.section(), SettingsScreen.AUDIO, "opens on the sound")
	for id in SettingsScreen.SECTIONS:
		screen.show_section(id)
		check_eq(screen.section(), id, "the section %s" % id)
	screen.show_section(SettingsScreen.CONTROLS)
	check(screen.bind_button(&"pause", false).disabled, "§8н.15б the pause's key shown, kept")
	check(screen.bind_button(&"move_up", true).disabled, "the stick's moving kept")
	check(screen.bind_button(&"aim", false).disabled and screen.bind_button(&"aim", false).text == "мышь", "the mouse aims")
	screen.bind_button(&"punch", false).pressed.emit()
	check(screen.is_listening() and screen.listening_action() == &"punch", "§8н.4 a cell pressed listens")
	Input.parse_input_event(_key_event(KEY_F5))
	await frames(1)
	check(screen.is_listening(), "§8н.15б F5 refused: still listening")
	Input.parse_input_event(_key_event(KEY_E))
	await frames(1)
	Input.parse_input_event(_key_event(KEY_E, false))
	await frames(1)
	check(not screen.is_listening(), "a key heard")
	check_eq(Settings.key_name(&"punch", false), "E", "§8н.4 bound")
	check_eq(screen.highlighted_action(), &"interact", "§8н.4 the action that gave it up lit")
	check_eq(screen.bind_button(&"interact", false).text, "ЛКМ", "its cell says its new key")
	screen.bind_button(&"dash", true).pressed.emit()
	Input.parse_input_event(_key_event(KEY_ESCAPE))
	await frames(1)
	check(not screen.is_listening() and screen.is_open(), "Esc gives up listening, the screen stays")
	(screen.control("ResetControls") as Button).pressed.emit()
	check_eq(Settings.key_name(&"punch", false), "ЛКМ", "the reset")
	screen.show_section(SettingsScreen.ACCESS)
	var flicker := screen.control("Flicker") as SettingsScreen.Choice
	flicker.step(1)
	check(not Settings.flicker(), "§8н.4 a choice applied at once")
	var shake := screen.control("Shake") as HSlider
	shake.value = 60.0
	check_eq(Settings.shake(), 60, "the slider")
	(screen.control("ShowWarning") as Button).pressed.emit()
	check(screen.warning() != null and screen.warning().is_open(), "§8н.5 the warning again from «Доступность»")
	screen.warning().proceed()
	check(not screen.warning().is_open() and screen.is_open(), "back to the settings")
	screen.show_section(SettingsScreen.LANGUAGE)
	var language := screen.control("Language") as OptionButton
	check(language.item_count == 1 and language.get_item_text(0) == "Русский", "§8н.4 the language: «Русский»")
	await _press(KEY_ESCAPE)
	check(not screen.is_open(), "Esc closes")
	return true


# --- the neon and the breakdown ---------------------------------------------------

func test_the_neon_steady_with_the_flicker_off() -> bool:
	var board := add_node(LedBoard.new()) as LedBoard
	var poster := add_node(LightPoster.new()) as LightPoster
	await frames(2)
	check_eq(float(board.material.get_shader_parameter(&"flicker")), 1.0, "control: the board's column flickers")
	Settings.set_flicker(false)
	var lit_all := true
	for i in 90:
		await frames(1)
		for stretch: Dictionary in poster.stretches:
			lit_all = lit_all and float((stretch["tube"] as ShaderMaterial).get_shader_parameter(&"lit")) > 0.5
	check_eq(float(board.material.get_shader_parameter(&"flicker")), 0.0, "§8н.4 the board steady")
	check(lit_all, "§8н.4 the poster's tube lit whole for 1.5 s, its dead stretch too")
	check_eq(LedBoard.message_image("[TODO]")[1], 36, "the table's stubs read on the board")
	return true


func test_the_breakdowns_screen_by_the_glitches() -> bool:
	var loop := add_node(PsychosisLoop.new()) as PsychosisLoop
	await frames(1)
	loop.call(&"_show_breakdown", true)
	check(loop.get_fill().visible and not loop.get_frame().visible, "full: the fill")
	check_near(loop.get_fill().color.a, PsychosisLoop.FILL_ALPHA, "at its alpha")
	Settings.set_glitches(Settings.GLITCH_WEAK)
	loop.call(&"_show_breakdown", true)
	check_near(loop.get_fill().color.a, PsychosisLoop.FILL_ALPHA * 0.5, "§8н.15а weak: half as strong")
	Settings.set_glitches(Settings.GLITCH_OFF)
	loop.call(&"_show_breakdown", true)
	check(not loop.get_fill().visible and loop.get_frame().visible, "§8н.15б off: the still white frame")
	loop.call(&"_show_breakdown", false)
	check(not loop.get_fill().visible and not loop.get_frame().visible, "the breakdown over: nothing")
	return true
