## Rules §8л (task 17, D-054): what the permanent purchases show - the screen of
## the three (PerkShopScreen, §8л.5-6, §8л.12) on a page of its own making (the
## data are game-developer's MetaPerks, their own tests): its rows' states and
## words, the steps, the scrap, the keys of a player (W/S, Enter, no Space, Esc),
## the reset asked first, the teacher's tasks and pages, its size on a 1600 x 900
## screen, its colours none of the signals'; the banner of a task done, the tasks
## in the pause, a teacher's perk on its card, the scouting under a way's hint,
## «Перемена»'s list.
extends TestCase

const KEEP_OUT_TEAL := Vector2(0.42, 0.56)
const KEEP_OUT_VIOLET := Vector2(0.7, 0.86)


func cleanup() -> void:
	super.cleanup()
	tree.paused = false


func _row(id: String, bought: int, steps: int, price: int, state: StringName, tier: int = 0) -> Dictionary:
	return {"id": StringName(id), "title": "Строка " + id, "line": "эффект ступени " + id, "bought": bought,
		"steps": steps, "price": price, "state": state, "tier": tier, "kind": &"power"}


func _doctor() -> Dictionary:
	return {"who": PerkShopScreen.DOCTOR, "title": "Врач", "scrap": 145, "rows": [
		_row("health", 1, 5, 55, PerkShopScreen.STATE_BUY),
		_row("rest", 2, 3, 200, PerkShopScreen.STATE_SHORT),
		_row("guard", 3, 3, 0, PerkShopScreen.STATE_DONE),
		_row("purge", 0, 1, 270, PerkShopScreen.STATE_LOCKED, 2),
		_row("second_wind", 0, 2, 410, PerkShopScreen.STATE_LOCKED, 3),
		_row("second_module", 0, 1, 2040, PerkShopScreen.STATE_LOCKED, 4),
	]}


func _screen() -> PerkShopScreen:
	return add_node(PerkShopScreen.new()) as PerkShopScreen


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await frames(1)


func test_the_rows_and_their_words() -> bool:
	var screen := _screen()
	await frames(1)
	check(not screen.is_open(), "shut at first")
	screen.open(_doctor())
	await frames(1)
	check(screen.is_open() and tree.paused, "§8л.5 open, the game paused")
	check_eq(screen.who(), PerkShopScreen.DOCTOR, "his screen")
	check_eq(screen.scrap_text(), "Лом: 145", "§8л.5 the player's scrap")
	check(screen.row(&"health") != null, "a row a purchase")
	var words := {
		&"health": "купить", &"rest": "мало лома", &"guard": "всё куплено",
		&"purge": "откроется после победы над Трёхликой", &"second_wind": "откроется на ярусе 3",
		&"second_module": "откроется на ярусе 4",
	}
	for id: StringName in words:
		check_eq(String(screen.row_info(id).get("state_text", "")), words[id], "§8л.5 «%s»'s state" % id)
		check(screen.row_text(id).contains(words[id]), "§8л.5 «%s» says it: %s" % [id, screen.row_text(id)])
	check_eq(screen.pips_text(&"health"), "●○○○○", "§8л.5 the steps: one of five")
	check_eq(screen.pips_text(&"guard"), "●●●", "all three")
	check(screen.row_text(&"health").contains("55 лома"), "the next step's price: %s" % screen.row_text(&"health"))
	check(not screen.row_text(&"guard").contains("лома"), "no price when all is bought: %s" % screen.row_text(&"guard"))
	check(screen.row_text(&"purge").contains("270 лома"), "a locked row's price seen: %s" % screen.row_text(&"purge"))
	check(screen.row(&"purge").find_parent("RowBox_purge").find_child("Lock", true, false) != null, "§8л.3 a lock on it")
	check(screen.reset_button() == null, "no reset at the doctor's")
	# The notebook: «следующие страницы — скоро».
	check_eq(PerkShopScreen.state_text({"state": PerkShopScreen.STATE_SOON}), "следующие страницы — скоро", "§8л.12 the notebook's pages 3-5")
	screen.close()
	check(not screen.is_open() and not tree.paused, "shut: the game goes on")
	return true


func test_a_player_buys_by_the_keys() -> bool:
	var screen := _screen()
	await frames(1)
	var asked: Array[StringName] = []
	screen.buy_asked.connect(func(id: StringName) -> void: asked.append(id))
	var shut := [0]
	var held := [false]
	screen.closed.connect(func() -> void:
		shut[0] += 1
		held[0] = PerkShopScreen.holds_input(tree))
	screen.open(_doctor())
	await frames(2)
	check(screen.row(&"health").has_focus(), "the focus on the first row to buy")
	await _key(KEY_SPACE)
	check(asked.is_empty(), "§8л.5 Space buys nothing (the dash by reflex)")
	await _key(KEY_ENTER)
	check_eq(asked, [&"health"] as Array[StringName], "§8л.5 Enter buys the row in focus")
	await _key(KEY_S)
	check(screen.row(&"rest").has_focus(), "S: the next row")
	await _key(KEY_ENTER)
	check_eq(asked, [&"health", &"rest"] as Array[StringName], "«мало лома»: the owner is asked (its scrap decides, it may have come since)")
	await _key(KEY_W)
	check(screen.row(&"health").has_focus(), "W: back up")
	check(not screen.buy(&"purge"), "a locked row asks nothing")
	check(not screen.buy(&"guard"), "nor one all bought")
	# A refresh keeps the focus where it was.
	await _key(KEY_S)
	await _key(KEY_S)
	screen.refresh(_doctor())
	await frames(1)
	check(screen.row(&"guard").has_focus(), "the focus stays on its row after a refresh")
	await _key(KEY_ESCAPE)
	check(not screen.is_open() and shut[0] == 1, "§8л.5 Esc shuts it")
	check(held[0], "the Esc that shut it is no key of the talk under it")
	await physics_frames(3)
	check(not PerkShopScreen.holds_input(tree), "the next frames are the talk's again")
	return true


func test_the_reset_asked_first() -> bool:
	var screen := _screen()
	await frames(1)
	var reset := [0]
	screen.reset_confirmed.connect(func() -> void: reset[0] += 1)
	var page := {"who": PerkShopScreen.ENGINEER, "title": "Инженер", "scrap": 10, "reset": 230,
		"rows": [_row("fists", 1, 3, 95, PerkShopScreen.STATE_SHORT)]}
	screen.open(page)
	await frames(1)
	var button := screen.reset_button()
	check(button != null and button.text == "Сбросить всё — вернуть 230 лома", "§8л.6 the reset's line: %s" % (button.text if button != null else "none"))
	check(screen.ask_reset() and screen.is_asking_reset(), "§8л.6 it asks first")
	check(screen.get_text().contains("Сбросить покупки у всех троих и вернуть 230 лома?"), "the question names the sum")
	await _key(KEY_ESCAPE)
	check(screen.is_open() and not screen.is_asking_reset() and reset[0] == 0, "§8л.6 Esc: back to the list, nothing reset")
	screen.ask_reset()
	await frames(1)
	await _key(KEY_ENTER)
	check_eq(reset[0], 1, "§8л.6 Enter on «Сбросить»: reset")
	page["reset"] = 0
	screen.refresh(page)
	await frames(1)
	check(screen.reset_button() != null and screen.reset_button().disabled, "nothing spent: the line grey")
	check(not screen.ask_reset(), "and asks nothing")
	screen.close()
	return true


func test_the_teachers_tasks_and_pages() -> bool:
	var screen := _screen()
	await frames(1)
	screen.open({"who": PerkShopScreen.TEACHER, "title": "Учитель", "scrap": 0,
		"rows": [_row("notebook", 2, 5, 0, PerkShopScreen.STATE_SOON)],
		"tasks": [
			{"id": &"armor", "kind": "урок", "text": "Пробей броню громилы выстрелом барабана", "perk": "Отличник", "state": PerkShopScreen.TASK_DONE},
			{"id": &"vent", "kind": "упражнение", "text": "Пройди вентиляцию без урона", "perk": "Дежурный", "state": PerkShopScreen.TASK_QUEUED},
		],
		"pages": [{"id": &"armor", "title": "Страница 1", "text": "Текст страницы."}]})
	await frames(1)
	check_eq(String(screen.row_info(&"notebook").get("state_text", "")), "следующие страницы — скоро", "§8л.12 the notebook")
	check_eq(screen.task_info(&"armor"), {"text": "Урок: «Пробей броню громилы выстрелом барабана»", "state": PerkShopScreen.TASK_DONE}, "§8л.12 a task done, its kind and words")
	check_eq(String(screen.task_info(&"vent").get("state", "")), "queued", "one waiting its turn")
	check(screen.get_text().contains("выполнено · перк «Отличник»"), "§8л.12 what it opened")
	check(screen.page_button(&"armor") != null, "§8л.12 its page of lore")
	check(screen.open_page(&"armor") and screen.page_text() == "Текст страницы.", "the page opens")
	await _key(KEY_ESCAPE)
	check(screen.is_open() and screen.page_text().is_empty(), "Esc: back to the list")
	screen.close()
	return true


## The engineer's eleven rows, of the rules' lengths, on a 1600 x 900 screen: the
## panel on it, each row's words inside the panel.
func test_it_fits_the_screen() -> bool:
	var screen := _screen()
	await frames(1)
	var rows: Array[Dictionary] = []
	for i in 11:
		var row := _row("r%d" % i, 0, 3, 2040, PerkShopScreen.STATE_LOCKED, 2)
		row["title"] = "Второй модуль на старте"
		row["line"] = "перезарядка барабана −0,3 с (ступень 3: 4,8 с)"
		rows.append(row)
	screen.open({"who": PerkShopScreen.ENGINEER, "title": "Инженер", "scrap": 9999, "reset": 9999, "rows": rows})
	await frames(3)
	var panel := screen.find_child("Panel", true, false) as Control
	var size := panel.get_global_rect().size
	check(size.x <= 1600.0 and size.y <= 900.0, "the panel fits a 1600 x 900 screen: %s" % size)
	for node in panel.find_children("*", "Label", true, false):
		var label := node as Label
		if label.is_visible_in_tree() and not label.text.is_empty():
			check(panel.get_global_rect().grow(1.0).encloses(label.get_global_rect()), "«%s» inside the panel: %s" % [label.text, label.get_global_rect()])
	screen.close()
	return true


## None of the screens' colours is teal, red or violet (CLAUDE.md: the signals).
func test_no_signal_colours() -> bool:
	for colour: Color in [PerkShopScreen.COLOR_OURS, PerkShopScreen.COLOR_SCRAP, PerkShopScreen.COLOR_LOCKED,
			PerkShopScreen.COLOR_DONE, Door.COLOR_SCOUT]:
		var hue := colour.h
		var red := (hue < 0.03 or hue > 0.95) and colour.s > 0.5
		var teal := hue >= KEEP_OUT_TEAL.x and hue <= KEEP_OUT_TEAL.y and colour.s >= 0.35
		var violet := hue >= KEEP_OUT_VIOLET.x and hue <= KEEP_OUT_VIOLET.y and colour.s >= 0.3
		check(not red and not teal and not violet, "a colour of no signal: %s (hue %.2f)" % [colour, hue])
	return true


func test_the_banner_of_a_task_done() -> bool:
	var banner := add_node(TaskBanner.new()) as TaskBanner
	await frames(1)
	check(not banner.is_showing(), "none at first")
	banner.show_done("Выстрели проклятой каморой")
	check_eq(banner.text(), "ЗАДАНИЕ УЧИТЕЛЯ: «Выстрели проклятой каморой» — выполнено", "§8л.12 its words")
	await seconds(1.0)
	check(banner.is_showing(), "still on at 1 s")
	await seconds(1.3)
	check(not banner.is_showing(), "§8л.12 gone after 2 s")
	return true


func test_the_tasks_in_the_pause() -> bool:
	check_eq(PauseOverlay.tasks_text([]), "", "none: no lines")
	check_eq(PauseOverlay.tasks_text([{"kind": "урок", "text": "Выстрели проклятой каморой"}]),
		"Задания учителя:\n• Урок: «Выстрели проклятой каморой»", "§8л.12 the tasks under way")
	return true


func test_a_teachers_perk_on_its_card() -> bool:
	check_eq(CardChoiceScreen.note_of({"id": &"otlichnik", "kind": CardFrame.UPGRADE, "teacher": true}), "перк учителя", "§8л.12 its own mark")
	check_eq(CardChoiceScreen.note_of({"id": &"karepin", "kind": CardFrame.UPGRADE}), "", "an upgrade of the shop's: none")
	var cards := add_node(CardChoiceScreen.new()) as CardChoiceScreen
	await frames(1)
	cards.open("УЛУЧШЕНИЕ", [{"id": &"otlichnik", "kind": CardFrame.UPGRADE, "title": "Отличник", "line": "x", "teacher": true}] as Array[Dictionary], "Перебросить (1)")
	check(cards.get_text().contains("перк учителя") and cards.get_text().contains("Перебросить (1)"), "on the card, the reroll under it: %s" % cards.get_text())
	cards.close()
	return true


func test_the_scouting_under_a_ways_hint() -> bool:
	var door := add_node(Door.new()) as Door
	await frames(1)
	door.open(Door.KIND_STAIRS, "Лестница")
	check_eq(door.get_scout(), "", "nothing bought: no line")
	door.set_scout([TierPlan.SKIRMISH, TierPlan.FIGHT, TierPlan.ELITE])
	check_eq(door.get_scout(), "стычка · бой · элитка", "§8л the rooms of its way in order")
	var label := door.find_child("Scout", true, false) as Label3D
	check(label != null and label.visible and label.text == "стычка · бой · элитка", "under the hint")
	door.close()
	check(door.get_scout().is_empty() and not label.visible, "shut: gone")
	door.open(Door.KIND_VENT, "Вентиляция")
	check(door.get_scout().is_empty(), "a new way: its own line or none")
	return true


func test_the_swap_list() -> bool:
	var swap := add_node(UpgradeSwapScreen.new()) as UpgradeSwapScreen
	await frames(1)
	var gone: Array[StringName] = []
	swap.chosen.connect(func(id: StringName) -> void: gone.append(id))
	swap.open([{"id": &"karepin", "title": "Карепин", "line": "x", "count": 2},
		{"id": &"synapse", "title": "Синапс", "line": "y", "count": 1}] as Array[Dictionary])
	await frames(1)
	check(swap.is_open() and tree.paused, "§8л.13 the list, the game paused")
	check_eq(swap.ids(), [&"karepin", &"synapse"] as Array[StringName], "the upgrades taken")
	await _key(KEY_S)
	await _key(KEY_ENTER)
	check_eq(gone, [&"synapse"] as Array[StringName], "S, Enter: that one goes")
	check(not swap.is_open() and not tree.paused, "the list shut for the choice of three")
	swap.open([{"id": &"karepin", "title": "Карепин", "line": "x", "count": 1}] as Array[Dictionary])
	await frames(1)
	await _key(KEY_ESCAPE)
	check(not swap.is_open() and gone.size() == 1, "Esc: no swap")
	return true
