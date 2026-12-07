## Acceptance, rules 8н.1-2 and 5 (task 19, D-056; 1d44c76, 81f96e9 R-88; the author's
## tasks/19_menu.md 1, 3): the start of the game.
## 1: the project's main scene boot.tscn - the flash warning (the first time only), the
##    main menu, then main.tscn; main.tscn the game as it is: the tests, the bot and the
##    smoke load it straight and see no menu.
## 5: the warning at the first start, before the menu - the game has flashing light and
##    sharp visual glitches; «Продолжить» and «Настройки → Доступность» (that section,
##    from it the menu); shown once (a mark in settings.cfg).
## 2: the menu Продолжить · Новая игра · Настройки · Выход over a dark screen, «ВЫСОТКА»,
##    the Housekeeper's LED board under it with its running line. «Продолжить» only with
##    a game begun in meta.cfg (scrap over 0, a purchase or a story counter). «Новая игра»
##    with a save asks «Начать заново? Лом, покупки, задания и история будут сброшены»;
##    it resets the scrap, the purchases, the teacher's tasks, the tier reached and the
##    story's counters, not the settings. 15б (c8c625e): it wipes meta.cfg whole.
##
## The code (game-developer2, his names of 5 December): the autoload Settings (path,
## reload(), flash_seen(), set_flash_seen(), set_shake()); Boot (boot.tscn; static
## menu_in_headless, leaves; warning, menu, settings); FlashWarning (proceed(),
## open_access(), buttons Continue, Access); MainMenu (buttons(), can_continue(),
## press_new_game(), is_confirming(), confirm_new_game(), cancel_new_game(),
## play_requested, quit_requested); MetaStore.has_progress(), new_game(). By name only
## (load(), the tree): PENDING till `class_name Boot` is in the code.
extends "res://tests/qa/qa_base.gd"

const MARK := "class_name Boot"
const BOOT := "res://boot.tscn"
const GAME := "res://main.tscn"
const META := "res://run/meta_store.gd"
const ASK := "Начать заново? Лом, покупки, задания и история будут сброшены"
const MENU_ORDER: Array[String] = ["Continue", "NewGame", "Settings", "Quit"]
const MENU_TEXTS: Array[String] = ["Продолжить", "Новая игра", "Настройки", "Выход"]
## Task 27 §3 (game-developer's slice 5): the intro seen again from the menu - «Вступление» between
## «Новая игра» and «Настройки» (with the comics on).
const INTRO := "func play_intro("
const INTRO_NAME := "Intro"
const INTRO_TEXT := "Вступление"


## The menu's buttons as the rules have them: «Продолжить» with a game begun; «Вступление» once
## task 27's intro is in the code and the comics are on (the tests keep them off: story/comics 0).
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
	return code_holds(INTRO) and Tuning.f(&"story/comics", 0.0) >= 0.5

var _boot: Node
var _plays: int = 0
var _settings_path := ""


func _settings() -> Node:
	return tree.root.get_node_or_null(^"Settings")


func _meta() -> GDScript:
	return load(META) as GDScript


## A clean meta.cfg and settings.cfg of this test's own.
func _clean() -> void:
	MetaStore.path = qa_meta_path("boot19")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	_settings_path = "user://qa_settings_boot19_%d.cfg" % OS.get_process_id()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_settings_path))
	var settings := _settings()
	settings.set(&"path", _settings_path)
	settings.call(&"reload")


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
	_boot = node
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
	var settings := _settings()
	if settings != null:
		settings.set(&"path", "")
		settings.call(&"reload")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_settings_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""


## Whether a screen is up: its own is_open() / is_shown() (the screens are CanvasLayers),
## else its visibility.
static func _shown(node: Variant) -> bool:
	if not (node is Object) or not is_instance_valid(node):
		return false
	var object := node as Object
	if object.has_method(&"is_open"):
		return bool(object.call(&"is_open"))
	if object.has_method(&"is_shown"):
		return bool(object.call(&"is_shown"))
	return node is CanvasItem and (node as CanvasItem).is_visible_in_tree()


func _menu_names() -> Array:
	var menu: Node = _boot.get(&"menu")
	return (menu.call(&"buttons") as Array).map(func(button: Node) -> String: return String(button.name))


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
	if not awaits_text(MARK, "rules 8n.1: boot.tscn"):
		return true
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
	if not awaits_text(MARK, "rules 8n.5: the flash warning"):
		return true
	_clean()
	var settings := _settings()
	check(not bool(settings.call(&"flash_seen")), "control: a clean settings.cfg - the warning not seen")
	await _start_boot()
	var warning: Variant = _boot.get(&"warning")
	var menu: Variant = _boot.get(&"menu")
	check(warning != null and _shown(warning), "§8н.5 the first start opens on the flash warning")
	check(not _shown(menu), "§8н.5 the menu not before the warning")
	if warning != null:
		var said := " ".join(visible_texts(warning as Node)).to_lower()
		check(said.contains("мига") and said.contains("сбо"), "§8н.5 the warning: flashing light and sharp visual glitches: «%s»" % said)
		for row: Array in [["Continue", "Продолжить"], ["Access", "Настройки"]]:
			var button := (warning as Node).find_child(row[0], true, false) as Button
			check(button != null and button.is_visible_in_tree() and button.text.contains(row[1]), "§8н.5 its button «%s»: %s" % [row[1], button.text if button != null else "none"])
		(warning as Node).call(&"proceed")
		await frames(3)
	check(not _shown(_boot.get(&"warning")), "§8н.5 «Продолжить» closes the warning")
	check(_shown(_boot.get(&"menu")), "§8н.2 (M1) the main menu after the warning")
	check_eq(_plays, 0, "§8н.2 (M1) the game not started past the menu")
	check(bool(settings.call(&"flash_seen")), "§8н.5 the warning's mark kept")
	check(FileAccess.get_file_as_string(_settings_path).length() > 0, "§8н.5 the mark in settings.cfg")
	await _stop_boot()
	# The next start: the menu at once.
	settings.call(&"reload")
	await _start_boot()
	check(_boot.get(&"warning") == null or not _shown(_boot.get(&"warning")), "§8н.5 the warning shown once: not at the next start")
	check(_shown(_boot.get(&"menu")), "§8н.5 the next start opens on the menu")
	await _done()
	return true


## 5: «Настройки → Доступность» opens that section of the settings; from it, the menu.
func test_the_warning_s_access_opens_the_settings() -> bool:
	if not awaits_text(MARK, "rules 8n.5: the warning's settings"):
		return true
	_clean()
	await _start_boot()
	var warning: Variant = _boot.get(&"warning")
	check(warning != null, "control: the warning")
	if warning != null:
		(warning as Node).call(&"open_access")
		await frames(3)
		var screen: Variant = _boot.get(&"settings")
		check(_shown(screen), "§8н.5 «Настройки → Доступность» opens the settings")
		if screen != null:
			var access: Variant = ((screen as Node).get_script() as GDScript).get_script_constant_map().get("ACCESS")
			check(access != null and (screen as Node).call(&"section") == access, "§8н.5 at its accessibility: %s" % [(screen as Node).call(&"section")])
		await press_key(KEY_ESCAPE)
		await frames(3)
		check(_shown(_boot.get(&"menu")) and not _shown(_boot.get(&"settings")), "§8н.5 from the settings - the menu")
	await _done()
	return true


## 2: the four in order; «Продолжить» only with a game begun - scrap, a purchase (R-88:
## a save before 8н counts); the words; the dark screen, «ВЫСОТКА», the LED board.
func test_the_menu_and_continue_by_the_save() -> bool:
	if not awaits_text(MARK, "rules 8n.2: the main menu"):
		return true
	_clean()
	_settings().call(&"set_flash_seen", true)
	await _start_boot()
	check_eq(_menu_names(), _order(false), "§8н.2 a clean meta.cfg: no «Продолжить» (task 27 §3: «Вступление» after «Новая игра»)")
	check(not bool(_boot.get(&"menu").call(&"can_continue")), "§8н.2 no game begun")
	var texts := visible_texts(_boot.get(&"menu") as Node)
	for word: String in MENU_TEXTS.slice(1) + ([INTRO_TEXT] if _intro_shown() else []):
		check(texts.has(word), "§8н.2 the menu says «%s»: %s" % [word, texts])
	check(" ".join(visible_texts(_boot)).contains("ВЫСОТКА"), "§8н.2 the title «ВЫСОТКА»")
	var boards := _boot.find_children("*", "", true, false).filter(func(node: Node) -> bool: return node.is_in_group(LedBoard.GROUP))
	check(not boards.is_empty(), "§8н.2 the Housekeeper's LED board under the title")
	await game_frames_for_board()
	if not boards.is_empty():
		var board: Node = boards[0]
		check(not String(board.get(&"shown")).is_empty() or not (board.get(&"queue") as Array).is_empty(), "§8н.2 its running line")
	await _stop_boot()
	for row: Array in [["scrap", 40], ["a purchase", 0]]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
		if row[0] == "scrap":
			MetaStore.add_scrap(int(row[1]))
		else:
			MetaStore.set_steps(&"health", 1)
		await _start_boot()
		check_eq(_menu_names(), _order(true), "§8н.2 a game begun (%s): Продолжить · Новая игра · (Вступление ·) Настройки · Выход" % row[0])
		check(bool(_boot.get(&"menu").call(&"can_continue")), "§8н.2 (R-88) %s: «Продолжить»" % row[0])
		check(visible_texts(_boot.get(&"menu") as Node).has(MENU_TEXTS[0]), "§8н.2 it says «Продолжить»")
		await _stop_boot()
	await _done()
	return true


## Task 27 §3: the intro seen again from the menu - «Вступление» plays the comic over the menu, and
## after it (held E skips it) the menu is there.
func test_the_menu_plays_the_intro_again() -> bool:
	if not awaits_text(INTRO, "task 27 §3: the intro again from the menu (game-developer's slice 5)"):
		return true
	_clean()
	_settings().call(&"set_flash_seen", true)
	# The comics on for this one (the tests keep them off).
	knob(&"story/comics", 1.0)
	await _start_boot()
	var menu: Node = _boot.get(&"menu")
	check_eq(_menu_names(), _order(false), "§3, §8як.10 «Вступление» after «Новая игра» with the comics on")
	menu.call(&"press_intro")
	# No main here, no game clock: frames (60 a second).
	await physics_frames(30)
	var comic: Node = null
	for node in tree.get_nodes_in_group(&"comics"):
		if node.has_method(&"is_running") and bool(node.call(&"is_running")):
			comic = node
	check(comic != null, "§3 «Вступление»: the intro's comic plays")
	hold(&"interact")
	await physics_frames(90)
	release(&"interact")
	await physics_frames(40)
	check(not tree.get_nodes_in_group(&"comics").any(func(n: Node) -> bool: return n.has_method(&"is_running") and bool(n.call(&"is_running"))), "§3 the comic skipped by holding E")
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
	if not awaits_text(MARK, "rules 8n.2: a new game"):
		return true
	_clean()
	var settings := _settings()
	settings.call(&"set_flash_seen", true)
	settings.call(&"set_shake", 40)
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
	# 15б (c8c625e): meta.cfg wiped whole - a key of the future too.
	config.set_value("qa_future", "key", 5)
	config.save(MetaStore.file())
	await _start_boot()
	var menu: Node = _boot.get(&"menu")
	menu.call(&"press_new_game")
	await frames(3)
	check(bool(menu.call(&"is_confirming")), "§8н.2 «Новая игра» with a save asks first")
	var said := " ".join(visible_texts(menu))
	check(said.contains(ASK), "§8н.2 the question «%s»: %s" % [ASK, said.left(200)])
	menu.call(&"cancel_new_game")
	await frames(3)
	check(not bool(menu.call(&"is_confirming")) and _plays == 0, "§8н.2 «Нет»: back to the menu, no game")
	check_eq(MetaStore.scrap(), 120, "§8н.2 «Нет» keeps the scrap")
	menu.call(&"press_new_game")
	await frames(3)
	menu.call(&"confirm_new_game")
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
	check(not bool(_meta().call(&"has_progress")), "§8н.2 no game begun after it")
	check_eq(FileAccess.get_file_as_string(_settings_path), settings_before, "§8н.2 (M2) settings.cfg untouched")
	await _stop_boot()
	# With no save: no question.
	await _start_boot()
	menu = _boot.get(&"menu")
	menu.call(&"press_new_game")
	await frames(3)
	check(not bool(menu.call(&"is_confirming")) and _plays == 1, "§8н.2 «Новая игра» with no save: no question, the game")
	await _done()
	return true


## 15б (c8c625e): the slice's build has no host's keys - with `slice` the start strips
## debug_toggle, session_*, range_toggle, quit_game (game-developer2's
## Settings.strip_host_keys(), what the start calls): F1 opens no panel, F2 switches no
## session; the playtest's record still written. M7 (the lead's candidate).
func test_the_slice_has_no_host_keys() -> bool:
	if not awaits_text("func strip_host_keys(", "rules 8n.15b: the slice without the host's keys"):
		return true
	var settings := _settings()
	settings.call(&"strip_host_keys")
	for action: StringName in [&"debug_toggle", &"session_drum", &"session_mode", &"session_peek", &"range_toggle", &"quit_game"]:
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
	if not awaits_text(MARK, "rules 8n.2: the menu by keys"):
		return true
	for pad: bool in [false, true]:
		_clean()
		_settings().call(&"set_flash_seen", true)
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
		check(bool(_boot.get(&"menu").call(&"is_confirming")), "§8н.2 %s: it takes «Новая игра» (its question up)" % ["A" if pad else "Enter"])
		await _done()
	return true
