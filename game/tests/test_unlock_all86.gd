## Task 86 (the author: «тестовый билд который должен открывать вообще все и вкачивать
## все перки которые можно купить у инженера врача и тд»; the lead's task): the test
## build's «Открыть всё». `meta/test_unlock_all` 0 (its default, the build for people) -
## no button in the main menu; 1 - «Открыть всё» (its top left corner), and one press lays
## in the save: every step of every row of the doctor, the engineer and the teacher made
## and sold now, the tier reached the top one made (3: tier 4 has no boss yet), the rows
## of the later tiers acting and bought on the screens, not locked; the teacher's tasks
## done; the breakthroughs at their most (4); the cards' and the house's stage the top
## (4) from the save, at the next run's door too; no scrap paid, the scrap as it was.
## After «Новая игра» and on any save; a note under the buttons after; F1 «Мета» the same.
extends TestCase

const UNLOCK := preload("res://run/meta_unlock.gd")
const PRESETS := preload("res://run/meta_presets.gd")
const LEVELS := preload("res://run/card_levels.gd")
const SOURCE := &"test_unlock_all86"
## The task's numbers: the top tier made (task 105.4: tier 4), the breakthroughs' most, the stages' top.
const TOP_TIER := 4
const BREAKTHROUGHS := 4
const TOP_STAGE := 4


## The stages the save's (TestCase pins every card open at 4).
func pinned() -> Dictionary:
	return {LEVELS.STAGE_KEY: -1.0}


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if FileAccess.file_exists(PRESETS.backup_path()):
		DirAccess.remove_absolute(PRESETS.backup_path())
	super()


func _knob(on: bool) -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, UNLOCK.KEY, Tuning.Op.SET, 1.0 if on else 0.0)


## Every row made and sold now: id -> its steps sold now (the shelter's tables).
static func _made() -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for id: StringName in MetaPerks.DEFS:
		var def: Array = MetaPerks.DEFS[id]
		if bool(def[5]) and int(def[3]) > 0:
			out[id] = int(def[3])
	return out


static func _names(menu: MainMenu) -> Array:
	return menu.buttons().map(func(button: Button) -> String: return String(button.name))


## All the press lays, `scrap` the save's scrap before it.
func _check_all_open(scrap: int) -> void:
	var made := _made()
	check_eq(MetaStore.all_steps(), made, "86 every step of every row made and sold now (doctor, engineer, teacher)")
	for who: StringName in MetaPerks.ROWS:
		check(not MetaPerks.ROWS[who].is_empty(), "the rows of %s" % who)
	check_eq(MetaStore.scrap(), scrap, "86 no scrap paid: the scrap as it was")
	check_eq(MetaStore.tier_reached(), TOP_TIER, "86 the tier reached: the top one made (4, task 105.4)")
	var late := 0
	for id: StringName in made:
		var state := MetaPerks.state(id)
		check(state == MetaPerks.DONE or state == MetaPerks.SOON, "86 %s bought on the screen, not locked (%s)" % [id, state])
		check_eq(MetaPerks.steps_acting(id), made[id], "86 %s acts in a run" % id)
		if MetaPerks.opens_on(id) > 1:
			late += 1
	check(late > 0, "the rows of the later tiers among them (%d)" % late)
	check_eq(MetaPerks.lives(), roundi(MetaPerks.tuned(&"meta/second_wind/lives") * 3.0), "«Вторая попытка» (tier 2) gives its lives")
	check_eq(Upgrades.choice_size(), Upgrades.CHOICE + 1, "«Выбор из четырёх» (tier 3): four cards a choice")
	check_eq(TeacherTasks.perks_open().size(), TeacherTasks.PERKS.size(), "86 the teacher's tasks done: every perk of theirs open")
	check_eq(MetaStore.breakthroughs(), BREAKTHROUGHS, "86 the breakthroughs at their most")
	check_eq(LEVELS.stage(), TOP_STAGE, "86 the cards' stage the top, from the save")
	check_eq(LEVELS.house_stage(), TOP_STAGE, "86 the house's stage the top, from the save")
	var run := RunState.new()
	LEVELS.begin_run(run)
	check_eq(run.unlock_stage, TOP_STAGE, "86 the next run's door fixes the cards' top")
	check_eq(run.house_stage, TOP_STAGE, "and the house's")
	check(UNLOCK.is_done(), "the save holds it all")


func test_knob_0_no_button() -> bool:
	UNLOCK.shown()
	check_near(Tuning.default_of(UNLOCK.KEY), 0.0, "86 meta/test_unlock_all 0 by default (the build for people)")
	_knob(false)
	var menu := add_node(MainMenu.new()) as MainMenu
	await frames(1)
	check(not menu.unlock_button().visible, "86 0: no «Открыть всё»")
	check_eq(_names(menu), ["NewGame", "Settings", "Quit"], "the column as it was")
	menu.press_unlock_all()
	check(MetaStore.all_steps().is_empty() and MetaStore.tier_reached() == 1, "and nothing opened by it")
	check(not menu.unlock_note_shown(), "no note")
	return true


func test_knob_1_after_a_new_game_opens_everything() -> bool:
	_knob(true)
	MetaStore.add_scrap(40)
	var menu := add_node(MainMenu.new()) as MainMenu
	await frames(1)
	menu.press_new_game()
	menu.confirm_new_game()
	check(not MetaStore.has_progress(), "«Новая игра»: from nothing")
	menu.show_menu()
	var button := menu.unlock_button()
	check(button.visible and button.is_visible_in_tree(), "86 1: «Открыть всё» in the menu")
	check_eq(button.text, "Открыть всё", "its words from the table")
	check_eq(_names(menu), ["NewGame", "Settings", "Quit"], "the column as it was (the button in its corner)")
	check(not menu.unlock_note_shown(), "no note before the press")
	button.pressed.emit()
	_check_all_open(0)
	check(menu.unlock_note_shown(), "86 the note under the buttons after the press")
	check_eq(menu.save_note(), tr(&"MENU_UNLOCK_DONE"), "its words")
	check_eq(_names(menu)[0], "Continue", "«Продолжить» there now")
	menu.show_menu()
	check(menu.unlock_note_shown(), "the note stays as the menu comes back")
	return true


func test_knob_1_on_any_save() -> bool:
	_knob(true)
	MetaStore.add_scrap(777)
	MetaStore.set_steps(&"fists", 1)
	MetaStore.reach_tier(2)
	MetaStore.set_counts({LEVELS.WINS % 1: 3})
	var menu := add_node(MainMenu.new()) as MainMenu
	await frames(1)
	check(menu.unlock_button().visible, "86 on a save too")
	menu.press_unlock_all()
	_check_all_open(777)
	check_eq(MetaStore.count(LEVELS.WINS % 1), 3, "the save's wins kept, not lowered")
	return true


func test_f1_meta_has_the_button() -> bool:
	var panel := add_node(DebugHud.new()) as DebugHud
	await frames(1)
	var found: Button = null
	for node in panel.find_children("*", "Button", true, false):
		if (node as Button).text == UNLOCK.F1_TEXT:
			found = node as Button
	check(found != null, "86 F1 «Мета» has «%s»" % UNLOCK.F1_TEXT)
	if found == null:
		return true
	MetaStore.add_scrap(5)
	found.pressed.emit()
	_check_all_open(5)
	return true
