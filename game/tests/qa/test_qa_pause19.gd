## Acceptance, rules 8н.3 (task 19, D-056; 1d44c76, 81f96e9 R-87; the author's
## tasks/19_menu.md 1): the pause.
## - Esc in a run and in the shelter: Продолжить · Настройки · Выйти в меню. Esc first
##   closes what is open (the screen of purchases, a choice, the dialogue's window); the
##   pause when nothing is open.
## - «Выйти в меню» mid-run asks «Выйти? Забег засчитается как смерть» and counts as a
##   death: the modules, the run's upgrades and the psychosis gone, the run's scrap kept,
##   no noise and no summary (R-87), the playtest's record ends «quit»; it is a return
##   (8н.9: story/returns). From the shelter - no question.
## - The session line, «Перезапуск» and «Выйти из игры» are the panel F1's
##   (test_qa_host).
##
## The code (game-developer2, his names of 5 December): PauseOverlay buttons() (Resume,
## Settings, ToMenu), to_menu(), is_asking(), QUESTION, confirm_to_menu(),
## cancel_to_menu(), menu_requested, leaves; game-developer's RunDirector.quit_run().
## By name only: PENDING till `func to_menu(` is in the code.
extends "res://tests/qa/qa_base.gd"

const MARK := "func to_menu("
const TRIO := preload("res://tests/qa/test_qa_trio15.gd")
## The run opens in the shelter (rules 8з, as test_qa_basement15 starts it).
const SHELTER := {&"run/basement": 1.0, &"run/structure": 1.0}
const QUESTION := "Выйти? Забег засчитается как смерть"
const BUTTONS: Array[String] = ["Resume", "Settings", "ToMenu"]
const TEXTS: Array[String] = ["Продолжить", "Настройки", "Выйти в меню"]

var pause: Node
var _asked_menu: int = 0


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	_asked_menu = 0
	await start_main(run_seed, knobs)
	no_hit_stop()
	pause = main.get_node(^"PauseOverlay")
	pause.set(&"leaves", false)
	if not pause.is_connected(&"menu_requested", _on_menu):
		pause.connect(&"menu_requested", _on_menu)


func _on_menu() -> void:
	_asked_menu += 1


func _paused() -> bool:
	return bool(pause.call(&"is_paused"))


## A talk with one of the three open (the director's talking_ally()).
func _talking() -> bool:
	return director.has_method(&"talking_ally") and director.call(&"talking_ally") != null


func _names() -> Array:
	return (pause.call(&"buttons") as Array).map(func(button: Node) -> String: return String(button.name))


## The three, their words, in a run and in the shelter; Продолжить lets the game run.
func test_the_pause_in_a_run_and_in_the_shelter() -> bool:
	if not awaits_text(MARK, "rules 8n.3: the pause"):
		return true
	for shelter: bool in [false, true]:
		var where := "the shelter" if shelter else "a run"
		await _setup(19101, SHELTER if shelter else {})
		check_eq(bool(director.call(&"in_basement")) if director.has_method(&"in_basement") else false, shelter, "control: in %s" % where)
		await press_key(KEY_ESCAPE)
		check(_paused() and tree.paused, "§8н.3 %s: Esc pauses" % where)
		check_eq(_names(), BUTTONS, "§8н.3 %s: Продолжить · Настройки · Выйти в меню" % where)
		var texts := visible_texts(pause)
		for word: String in TEXTS:
			check(texts.has(word), "§8н.3 %s: the pause says «%s»: %s" % [where, word, texts])
		for word: String in ["Перезапуск", "Выйти из игры"]:
			check(not texts.has(word), "§8н.3 %s: «%s» not in the pause (it is in F1)" % [where, word])
		var resume := pause.find_child("Resume", true, false) as Button
		await click(resume)
		await frames(2)
		check(not _paused() and not tree.paused, "§8н.3 %s: «Продолжить» lets the game run" % where)
		await finish()
	return true


## «Настройки» from the pause opens the settings; Esc from them back to the pause.
func test_the_settings_from_the_pause() -> bool:
	if not awaits_text(MARK, "rules 8n.4: the settings from the pause"):
		return true
	await _setup(19102)
	await press_key(KEY_ESCAPE)
	await click(pause.find_child("Settings", true, false) as Button)
	await frames(3)
	var shown := " | ".join(visible_texts(main))
	check(shown.contains("Звук") and shown.contains("Доступность"), "§8н.4 «Настройки» from the pause opens the settings (their sections): %s" % shown.left(300))
	await press_key(KEY_ESCAPE)
	await frames(3)
	check(_paused() and _names() == BUTTONS, "§8н.4 Esc from the settings - back to the pause")
	await press_key(KEY_ESCAPE)
	await finish()
	return true


## «Выйти в меню»: from the shelter at once; mid-run the question, «Нет» back to the
## pause, «Да» to the menu.
func test_to_the_menu_from_the_shelter_at_once_mid_run_asked() -> bool:
	if not awaits_text(MARK, "rules 8n.3: to the menu"):
		return true
	await _setup(19103, SHELTER)
	await press_key(KEY_ESCAPE)
	pause.call(&"to_menu")
	await frames(3)
	check(not bool(pause.call(&"is_asking")), "§8н.3 from the shelter: no question")
	check_eq(_asked_menu, 1, "§8н.3 from the shelter: to the menu at once")
	await finish()
	await _setup(19104)
	await press_key(KEY_ESCAPE)
	pause.call(&"to_menu")
	await frames(3)
	check(bool(pause.call(&"is_asking")), "§8н.3 mid-run «Выйти в меню» asks first")
	check_eq(String(pause.call(&"question_text")), QUESTION, "§8н.3 the question's words (from the table of strings)")
	check(" ".join(visible_texts(pause)).contains(QUESTION), "§8н.3 «%s» on the screen" % QUESTION)
	check_eq(_asked_menu, 0, "§8н.3 nothing left before the answer")
	pause.call(&"cancel_to_menu")
	await frames(3)
	check(_paused() and not bool(pause.call(&"is_asking")) and _asked_menu == 0, "§8н.3 «Нет» - back to the pause, still in the run")
	pause.call(&"to_menu")
	await frames(3)
	pause.call(&"confirm_to_menu")
	await frames(3)
	check_eq(_asked_menu, 1, "§8н.3 «Да» - to the menu")
	await finish()
	return true


## 3, 8, 9 (R-87): leaving mid-run counts as a death - the playtest's record ends «quit»,
## the run's scrap kept, a return counted (story/returns), no noise, no summary. M3
## (§8н.16). game-developer's RunDirector.quit_run() - what the pause calls with «Да».
func test_leaving_mid_run_counts_as_a_death() -> bool:
	if not awaits_text(MARK, "rules 8n.3: leaving mid-run"):
		return true
	if not awaits_text("func quit_run(", "rules 8n.3: the run quit as a death"):
		return true
	MetaStore.path = qa_meta_path("pause19")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	await _setup(19105, {&"drum/preset": 7.0, &"psychosis/bonus_max": 0.0})
	var log := main.get(&"run_log") as RunLog
	log.directory = OS.get_user_data_dir().path_join("qa_logs_pause19_%d" % OS.get_process_id())
	drum.call(&"set_psychosis_total", 45.0)
	director.run.scrap += 7
	var scrap_before := MetaStore.scrap()
	var returns_before := _returns()
	await press_key(KEY_ESCAPE)
	pause.call(&"to_menu")
	await frames(2)
	pause.call(&"confirm_to_menu")
	await frames(2)
	director.call(&"quit_run")
	await frames(3)
	log.flush()
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(log.file_path()))
	var result: Dictionary = (data as Dictionary).get("result", {}) if data is Dictionary else {}
	check_eq(result.get("outcome"), "quit", "§8н.3 (M3) the playtest's record ends «quit»")
	check(MetaStore.scrap() >= scrap_before, "§8н.3 the run's scrap kept: %d -> %d" % [scrap_before, MetaStore.scrap()])
	check_eq(_returns(), returns_before + 1, "§8н.9 (M3) leaving mid-run is a return (story/returns)")
	# The summary's plate (game-developer's StoryDirector.plate, a SummaryPlate) not up, nor
	# the death's noise; no «лом +» shown. The pause's own question («…как смерть») stays
	# on the screen here (the test keeps the scene): the words of death read outside it.
	var story: Object = director.call(&"story") if director.has_method(&"story") else null
	var plate: Object = story.get(&"plate") if story != null else null
	var noise: Object = story.get(&"noise") if story != null else null
	check(plate == null or not bool(plate.call(&"is_open")), "§8н.3 (R-87) no summary after leaving")
	check(noise == null or not bool(noise.call(&"is_playing")), "§8н.3 no death's noise after leaving")
	var shown := PackedStringArray()
	for child in main.get_children():
		if child != pause:
			shown.append_array(visible_texts(child))
	var said := " | ".join(shown)
	check(not said.contains("лом +"), "§8н.3 (R-87) no summary's «лом +» on the screen: %s" % said.left(200))
	check(not said.to_lower().contains("смерть") and not said.to_lower().contains("погиб"), "§8н.8 no word of death but the pause's question: %s" % said.left(200))
	await finish()
	MetaStore.path = ""
	return true


## meta.cfg's story/returns ([story] returns; 0 when none).
static func _returns() -> int:
	var config := ConfigFile.new()
	if config.load(MetaStore.file()) != OK:
		return 0
	return int(config.get_value("story", "returns", 0))


## Into a talk with `who` in the shelter and E until his screen of purchases opens (the
## talk's panel: E, E; the dialogue's window, 8н.14: E through its lines to the choice):
## true when it opened.
func _open_shop(who: StringName) -> bool:
	var place: Node = null
	for group: StringName in TRIO.PLACE_GROUPS:
		for node in tree.get_nodes_in_group(group):
			if place == null and main.is_ancestor_of(node) and node.get(&"who") != null and StringName(node.get(&"who")) == who:
				place = node
	if place == null:
		return false
	place_player(TRIO._ask(place, &"talk_from"))
	await physics_frames(5)
	var shop: Node = overlay.get(&"perk_shop")
	# §8н.14 (as test_qa_perks17): the talk opened, through its lines to the choice, then E - eight E's
	# in a row no longer reach it (the talks' sets of §8як.1 are longer).
	await tap(&"interact")
	await game_seconds(0.5)
	await to_the_choice()
	await tap(&"interact")
	await frames(3)
	return shop != null and bool(shop.call(&"is_open"))


## Esc first closes what is open - the engineer's screen of purchases in the shelter; the
## pause only when nothing is open.
func test_esc_closes_what_is_open_first() -> bool:
	if not awaits_text(MARK, "rules 8n.3: Esc closes the open first"):
		return true
	await _setup(19106, SHELTER)
	var opened: bool = await _open_shop(&"engineer")
	var shop: Node = overlay.get(&"perk_shop")
	check(opened and shop != null, "control: the engineer's screen of purchases open")
	if opened and shop != null:
		await press_key(KEY_ESCAPE)
		await frames(2)
		check(not bool(shop.call(&"is_open")), "§8н.3 Esc closes the screen of purchases")
		check(not _paused(), "§8н.3 Esc closed the screen - no pause over it")
		# The talk under the screen (§8и.3; the dialogue's window, 8н.14) is open too: the
		# next Esc closes it, no pause; the pause when nothing is open.
		if _talking():
			await press_key(KEY_ESCAPE)
			await frames(2)
			check(not _talking() and not _paused(), "§8н.3 the next Esc closes the talk, no pause over it")
		await press_key(KEY_ESCAPE)
		check(_paused(), "§8н.3 Esc with nothing open - the pause")
	await finish()
	return true
