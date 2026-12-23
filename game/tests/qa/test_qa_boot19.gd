## Acceptance, rules 8н.1-2, 5 (D-056): the start of the game - boot.tscn's flash warning once, then the menu; main.tscn
## the game with no menu; the menu's buttons, «Продолжить» by the save, «Новая игра» asking and wiping meta.cfg (not
## the settings), no host keys in the slice. By name only: PENDING till `class_name Boot` is in the code.
extends "res://tests/qa/qa_base.gd"

const BOOT := "res://boot.tscn"
const GAME := "res://main.tscn"
const SettingsScript := preload("res://autoload/settings.gd")
const ASK := "Начать заново? Лом, покупки, задания и история будут сброшены"
const MENU_ORDER: Array[String] = ["Continue", "NewGame", "Settings", "Quit"]
const MENU_TEXTS: Array[String] = ["Продолжить", "Новая игра", "Настройки", "Выход"]
const INTRO_NAME := "Intro"
const INTRO_TEXT := "Вступление"


## The menu's buttons as the rules have them: «Продолжить» with a game begun; «Вступление» once the intro is in the
## code and the comics are on (the tests keep them off: story/comics 0).
func _order(begun: bool) -> Array[String]:
	var out: Array[String] = []
	for name in MENU_ORDER:
		if name == "Continue" and not begun:
			continue
		out.append(name)
		if name == "NewGame" and _intro_shown():
			out.append(INTRO_NAME)
	return out


func _intro_shown() -> bool:
	return Tuning.f(&"story/comics", 0.0) >= 0.5

var _boot: Boot
var _plays: int = 0
var _settings_path := ""


## A clean meta.cfg and settings.cfg of this test's own.
func _clean() -> void:
	MetaStore.path = qa_meta_path("boot19")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	_settings_path = "user://qa_settings_boot19_%d.cfg" % OS.get_process_id()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_settings_path))
	Settings.path = _settings_path
	Settings.reload()


## boot.tscn as the game starts it, its screens shown though headless and staying (no
## change of scene): its node.
func _start_boot() -> Node:
	_plays = 0
	var node := (load(BOOT) as PackedScene).instantiate()
	var script := node.get_script() as GDScript
	script.set(&"menu_in_headless", true)
	script.set(&"leaves", false)
	tree.root.add_child(node)
	await frames(3)
	var menu: Node = node.get(&"menu")
	if menu != null and menu.has_signal(&"play_requested") and not menu.is_connected(&"play_requested", _on_play):
		menu.connect(&"play_requested", _on_play)
	_boot = node as Boot
	return node


func _on_play(_a: Variant = null) -> void:
	_plays += 1


func _stop_boot() -> void:
	if is_instance_valid(_boot):
		var script := _boot.get_script() as GDScript
		_boot.queue_free()
		await frames(2)
		script.set(&"menu_in_headless", false)
		script.set(&"leaves", true)
	_boot = null


func _done() -> void:
	await _stop_boot()
	Settings.path = ""
	Settings.reload()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_settings_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""


## Whether a screen is up: its own is_open() / is_shown() (the screens are CanvasLayers),
## else its visibility.
static func _shown(node: Variant) -> bool:
	if not (node is Object) or not is_instance_valid(node):
		return false
	if node is FlashWarning:
		return (node as FlashWarning).is_open()
	if node is SettingsScreen:
		return (node as SettingsScreen).is_open()
	if node is MainMenu:
		return (node as MainMenu).is_shown()
	return node is CanvasItem and (node as CanvasItem).is_visible_in_tree()


func _menu_names() -> Array:
	return _boot.menu.buttons().map(func(button: Node) -> String: return String(button.name))


## The main scene's path (project.godot may hold its uid).
static func _main_scene() -> String:
	var main_scene := String(ProjectSettings.get_setting("application/run/main_scene", ""))
	if main_scene.begins_with("uid://"):
		var id := ResourceUID.text_to_id(main_scene)
		if ResourceUID.has_id(id):
			return ResourceUID.get_id_path(id)
	return main_scene


## 1: the project starts at boot.tscn; main.tscn is the game with no menu or warning -
## the run's room at once.
func test_the_project_starts_at_boot_and_main_has_no_menu() -> bool:
	check_eq(_main_scene(), BOOT, "§8н.1 the project's main scene is boot.tscn")
	var boot_node := (load(BOOT) as PackedScene).instantiate()
	var constants := (boot_node.get_script() as GDScript).get_script_constant_map()
	check_eq(String(constants.get("GAME_SCENE", "")), GAME, "§8н.1 boot leads to main.tscn")
	boot_node.free()
	await start_main(19001)
	var screens: Array[String] = []
	for node in main.find_children("*", "", true, false):
		var script := node.get_script() as Script
		if script != null and ["Boot", "FlashWarning", "MainMenu"].has(String(script.get_global_name())):
			screens.append(String(node.name))
	check(screens.is_empty(), "§8н.1 main.tscn has no warning and no menu: %s" % [screens])
	check(not tree.paused and arena != null and arena.layout != null, "§8н.1 main.tscn starts the game at once: a room built, nothing paused")
	await finish()
	return true


## 5, 2: the first start - the warning first, the menu after it; the mark kept; the
## next start - the menu at once. M1 (§8н.16): the menu first after the warning.
func test_the_warning_once_then_the_menu() -> bool:
	_clean()
	check(not Settings.flash_seen(), "control: a clean settings.cfg - the warning not seen")
	await _start_boot()
	var warning: Variant = _boot.warning
	var menu: Variant = _boot.menu
	check(warning != null and _shown(warning), "§8н.5 the first start opens on the flash warning")
	check(not _shown(menu), "§8н.5 the menu not before the warning")
	if warning != null:
		var said := " ".join(visible_texts(warning as Node)).to_lower()
		check(said.contains("мига") and said.contains("сбо"), "§8н.5 the warning: flashing light and sharp visual glitches: «%s»" % said)
		for row: Array in [["Continue", "Продолжить"], ["Access", "Настройки"]]:
			var button := (warning as Node).find_child(row[0], true, false) as Button
			check(button != null and button.is_visible_in_tree() and button.text.contains(row[1]), "§8н.5 its button «%s»: %s" % [row[1], button.text if button != null else "none"])
		(warning as FlashWarning).proceed()
		await frames(3)
	check(not _shown(_boot.warning), "§8н.5 «Продолжить» closes the warning")
	check(_shown(_boot.menu), "§8н.2 (M1) the main menu after the warning")
	check_eq(_plays, 0, "§8н.2 (M1) the game not started past the menu")
	check(Settings.flash_seen(), "§8н.5 the warning's mark kept")
	check(FileAccess.get_file_as_string(_settings_path).length() > 0, "§8н.5 the mark in settings.cfg")
	await _stop_boot()
	# The next start: the menu at once.
	Settings.reload()
	await _start_boot()
	check(_boot.warning == null or not _shown(_boot.warning), "§8н.5 the warning shown once: not at the next start")
	check(_shown(_boot.menu), "§8н.5 the next start opens on the menu")
	await _done()
	return true


## 5: «Настройки → Доступность» opens that section of the settings; from it, the menu.
func test_the_warning_s_access_opens_the_settings() -> bool:
	_clean()
	await _start_boot()
	var warning: Variant = _boot.warning
	check(warning != null, "control: the warning")
	if warning != null:
		(warning as FlashWarning).open_access()
		await frames(3)
		var screen: Variant = _boot.settings
		check(_shown(screen), "§8н.5 «Настройки → Доступность» opens the settings")
		if screen != null:
			var access: Variant = ((screen as Node).get_script() as GDScript).get_script_constant_map().get("ACCESS")
			check(access != null and (screen as SettingsScreen).section() == access, "§8н.5 at its accessibility: %s" % [(screen as SettingsScreen).section()])
		await press_key(KEY_ESCAPE)
		await frames(3)
		check(_shown(_boot.menu) and not _shown(_boot.settings), "§8н.5 from the settings - the menu")
	await _done()
	return true


## 2: the four in order; «Продолжить» only with a game begun - scrap, a purchase (a save before 8н counts); the
## words; «ВЫСОТКА»; no LED board.
func test_the_menu_and_continue_by_the_save() -> bool:
	_clean()
	Settings.set_flash_seen(true)
	await _start_boot()
	check_eq(_menu_names(), _order(false), "§8н.2 a clean meta.cfg: no «Продолжить» (task 27 §3: «Вступление» after «Новая игра»)")
	check(not _boot.menu.can_continue(), "§8н.2 no game begun")
	var texts := visible_texts(_boot.menu)
	for word: String in MENU_TEXTS.slice(1) + ([INTRO_TEXT] if _intro_shown() else []):
		check(texts.has(word), "§8н.2 the menu says «%s»: %s" % [word, texts])
	check(" ".join(visible_texts(_boot)).contains("ВЫСОТКА"), "§8н.2 the title «ВЫСОТКА»")
	# No LED board under the title.
	await game_frames_for_board()
	var boards := _boot.find_children("*", "", true, false).filter(func(node: Node) -> bool: return node.is_in_group(LedBoard.GROUP))
	check(boards.is_empty(), "47.8 no LED board in the menu: %s" % [boards])
	await _stop_boot()
	for row: Array in [["scrap", 40], ["a purchase", 0]]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
		if row[0] == "scrap":
			MetaStore.add_scrap(int(row[1]))
		else:
			MetaStore.set_steps(&"health", 1)
		await _start_boot()
		check_eq(_menu_names(), _order(true), "§8н.2 a game begun (%s): Продолжить · Новая игра · (Вступление ·) Настройки · Выход" % row[0])
		check(_boot.menu.can_continue(), "§8н.2 (R-88) %s: «Продолжить»" % row[0])
		check(visible_texts(_boot.menu).has(MENU_TEXTS[0]), "§8н.2 it says «Продолжить»")
		await _stop_boot()
	await _done()
	return true


## The intro seen again from the menu - «Вступление» plays the comic over the menu, and
## after it (held E skips it) the menu is there.
func test_the_menu_plays_the_intro_again() -> bool:
	_clean()
	Settings.set_flash_seen(true)
	# The comics on for this one (the tests keep them off).
	knob(&"story/comics", 1.0)
	await _start_boot()
	var menu: MainMenu = _boot.menu
	check_eq(_menu_names(), _order(false), "§3, §8як.10 «Вступление» after «Новая игра» with the comics on")
	menu.press_intro()
	# No main here, no game clock: frames (60 a second).
	await physics_frames(30)
	var comic: Node = null
	for node in tree.get_nodes_in_group(ComicPlayer.GROUP):
		if node is ComicPlayer and (node as ComicPlayer).is_running():
			comic = node
	check(comic != null, "§3 «Вступление»: the intro's comic plays")
	hold(&"interact")
	await physics_frames(90)
	release(&"interact")
	await physics_frames(40)
	check(not tree.get_nodes_in_group(ComicPlayer.GROUP).any(func(n: Node) -> bool: return n is ComicPlayer and (n as ComicPlayer).is_running()), "§3 the comic skipped by holding E")
	check(is_instance_valid(menu) and _shown(menu), "§3 after the intro the menu is there")
	unknob(&"story/comics")
	await _done()
	return true


func game_frames_for_board() -> void:
	for i in 30:
		await physics_frames(1)


## 2: «Новая игра» with a save asks; «Нет» keeps all; «Да» resets the scrap, purchases,
## tasks, tier and the story (meta.cfg's [story]), not settings.cfg. With no save - no
## question. M2 (§8н.16).
func test_new_game_asks_and_resets_the_save_not_the_settings() -> bool:
	_clean()
	Settings.set_flash_seen(true)
	Settings.set_shake(40)
	var settings_before := FileAccess.get_file_as_string(_settings_path)
	check(not settings_before.is_empty(), "control: settings.cfg written (the shake 40)")
	MetaStore.add_scrap(120)
	MetaStore.set_steps(&"health", 2)
	MetaStore.add_task_done(&"qa_task")
	MetaStore.reach_tier(2)
	MetaStore.add_boss_attempt()
	MetaStore.set_boss_met()
	var config := ConfigFile.new()
	config.load(MetaStore.file())
	config.set_value("story", "returns", 2)
	config.set_value("story", "breakthroughs", 1)
	# 15б: meta.cfg wiped whole - a key of the future too.
	config.set_value("qa_future", "key", 5)
	config.save(MetaStore.file())
	await _start_boot()
	var menu: MainMenu = _boot.menu
	menu.press_new_game()
	await frames(3)
	check(menu.is_confirming(), "§8н.2 «Новая игра» with a save asks first")
	var said := " ".join(visible_texts(menu))
	check(said.contains(ASK), "§8н.2 the question «%s»: %s" % [ASK, said.left(200)])
	menu.cancel_new_game()
	await frames(3)
	check(not menu.is_confirming() and _plays == 0, "§8н.2 «Нет»: back to the menu, no game")
	check_eq(MetaStore.scrap(), 120, "§8н.2 «Нет» keeps the scrap")
	menu.press_new_game()
	await frames(3)
	menu.confirm_new_game()
	await frames(3)
	check_eq(_plays, 1, "§8н.2 «Да» starts the game")
	check_eq(MetaStore.scrap(), 0, "§8н.2 (M2) the scrap reset")
	check_eq(MetaStore.steps(&"health"), 0, "§8н.2 (M2) the purchases reset")
	check(MetaStore.tasks_done().is_empty(), "§8н.2 (M2) the teacher's tasks reset: %s" % [MetaStore.tasks_done()])
	check(MetaStore.tier_reached() <= 1, "§8н.2 (M2) the tier reached reset: %d" % MetaStore.tier_reached())
	config = ConfigFile.new()
	config.load(MetaStore.file())
	var story_keys: Array = Array(config.get_section_keys("story")) if config.has_section("story") else []
	check(story_keys.all(func(key: String) -> bool: return int(config.get_value("story", key, 0)) == 0), "§8н.2 (M2) the story's counters reset: %s" % [story_keys])
	check(MetaStore.boss_attempts() == 0 and not MetaStore.boss_met(), "§8н.15б meta.cfg wiped whole: the boss's attempts %d, met %s" % [MetaStore.boss_attempts(), MetaStore.boss_met()])
	check(not config.has_section("qa_future"), "§8н.15б meta.cfg wiped whole: any other key gone")
	check(not MetaStore.has_progress(), "§8н.2 no game begun after it")
	check_eq(FileAccess.get_file_as_string(_settings_path), settings_before, "§8н.2 (M2) settings.cfg untouched")
	await _stop_boot()
	# With no save: no question.
	await _start_boot()
	menu = _boot.menu
	menu.press_new_game()
	await frames(3)
	check(not menu.is_confirming() and _plays == 1, "§8н.2 «Новая игра» with no save: no question, the game")
	await _done()
	return true


## 15б: the slice's build has no host's keys - with `slice` the start strips debug_toggle, session_*, range_toggle,
## quit_game (Settings.strip_host_keys()): F1 opens no panel, F2 switches no session; the playtest's record still
## written. M7.
func test_the_slice_has_no_host_keys() -> bool:
	SettingsScript.strip_host_keys()
	for action: StringName in [&"debug_toggle", &"range_toggle", &"quit_game"]:
		check(InputMap.has_action(action) and InputMap.action_get_events(action).is_empty(), "§8н.15б (M7) the slice: %s has no key" % action)
	await start_main(19005)
	catch_restarts()
	var panel := main.get(&"hud") as DebugHud
	await press_key(KEY_F1)
	await frames(2)
	check(not panel.is_panel_visible(), "§8н.15б (M7) the slice: F1 opens no panel")
	await press_key(KEY_F2)
	await frames(2)
	check(restarts.is_empty(), "§8н.15б the slice: F2 switches no session")
	var log := main.get(&"run_log") as RunLog
	if log != null:
		log.directory = OS.get_user_data_dir().path_join("qa_logs_boot19_%d" % OS.get_process_id())
		log.flush()
	check(log != null and FileAccess.file_exists(log.file_path()), "§8н.15б the slice: the playtest's record still written")
	await finish()
	InputMap.load_from_project_settings()
	check(not InputMap.action_get_events(&"debug_toggle").is_empty(), "control: the host's keys back")
	return true


## 2: the menu by the keyboard and the gamepad - down to «Новая игра», Enter / A takes it.
func test_the_menu_by_keys_and_the_pad() -> bool:
	for pad: bool in [false, true]:
		_clean()
		Settings.set_flash_seen(true)
		MetaStore.add_scrap(10)
		await _start_boot()
		var focused := tree.root.gui_get_focus_owner()
		check(focused != null and String(focused.name) == "Continue", "§8н.2 %s: the focus on the first, «Продолжить»: %s" % ["the pad" if pad else "the keys", focused.name if focused != null else "none"])
		if pad:
			await press_pad(JOY_BUTTON_DPAD_DOWN)
		else:
			await press_key(KEY_DOWN)
		focused = tree.root.gui_get_focus_owner()
		check(focused != null and String(focused.name) == "NewGame", "§8н.2 %s: down to «Новая игра»: %s" % ["the pad" if pad else "the keys", focused.name if focused != null else "none"])
		if pad:
			await press_pad(JOY_BUTTON_A)
		else:
			await press_key(KEY_ENTER)
		await frames(3)
		check(_boot.menu.is_confirming(), "§8н.2 %s: it takes «Новая игра» (its question up)" % ["A" if pad else "Enter"])
		await _done()
	return true
