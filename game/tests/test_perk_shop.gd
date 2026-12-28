## §8л (D-054) the permanent purchases' screen (PerkShopScreen, §8л.5-6, §8л.12): rows' states and words, steps,
## scrap, keys (W/S, Enter, no Space, Esc), the reset asked first, the teacher's tasks and pages, 1600 x 900 fit,
## no signal colours; the task banner, tasks in the pause, a teacher's perk card, scouting, «Перемена»'s list.
extends TestCase

const CARD_OFFER := preload("res://run/director/card_offer.gd")
const ALLY_OFFER := preload("res://run/director/ally_offer.gd")
const KIT := preload("res://ui/perk_shop_kit.gd")
const SWAP_OFFER := preload("res://run/director/swap_offer.gd")

## §8л.5: the screen holds the input the frame it shuts (core/modal_hold.gd).
const MODAL_HOLD := preload("res://core/modal_hold.gd")
## The pause's «Прокачка»: it lists the tasks under way.
const PAUSE_BUILD := preload("res://ui/pause_build_screen.gd")
const KEEP_OUT_TEAL := Vector2(0.42, 0.56)
const KEEP_OUT_VIOLET := Vector2(0.7, 0.86)


func cleanup() -> void:
	super.cleanup()
	tree.paused = false
	# §8э: the pad's buttons sent here leave no gamepad for the next tests.
	Settings.last_device = &"keyboard"


func _row(id: String, bought: int, steps: int, price: int, state: StringName, tier: int = 0) -> Dictionary:
	return {"id": StringName(id), "title": "Строка " + id, "line": "эффект ступени " + id, "bought": bought,
		"steps": steps, "price": price, "state": state, "tier": tier, "kind": &"power"}


func _doctor() -> Dictionary:
	return {"who": PerkShopScreen.DOCTOR, "title": "Врач", "scrap": 145, "rows": [
		_row("health", 1, 5, 55, KIT.STATE_BUY),
		_row("rest", 2, 3, 200, KIT.STATE_SHORT),
		_row("guard", 3, 3, 0, KIT.STATE_DONE),
		_row("purge", 0, 1, 270, KIT.STATE_LOCKED, 2),
		_row("second_wind", 0, 2, 410, KIT.STATE_LOCKED, 3),
		_row("second_module", 0, 1, 2040, KIT.STATE_LOCKED, 4),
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
	screen.show_offer(ALLY_OFFER.new(_doctor()))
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
	check_eq(PerkShopScreen.state_text({"state": KIT.STATE_SOON}), "следующие страницы — скоро", "§8л.12 the notebook's pages 3-5")
	screen.close()
	check(not screen.is_open() and not tree.paused, "shut: the game goes on")
	return true


func test_a_player_buys_by_the_keys() -> bool:
	var screen := _screen()
	await frames(1)
	var asked: Array[StringName] = []
	var offer := ALLY_OFFER.new(_doctor())
	offer.buy_asked.connect(func(id: StringName) -> void: asked.append(id))
	var shut := [0]
	var held := [false]
	offer.closed.connect(func() -> void:
		shut[0] += 1
		held[0] = MODAL_HOLD.holds(tree))
	screen.show_offer(offer)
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
	check(not MODAL_HOLD.holds(tree), "the next frames are the talk's again")
	return true


func test_the_reset_asked_first() -> bool:
	var screen := _screen()
	await frames(1)
	var reset := [0]
	var page := {"who": PerkShopScreen.ENGINEER, "title": "Инженер", "scrap": 10, "reset": 230,
		"rows": [_row("fists", 1, 3, 95, KIT.STATE_SHORT)]}
	var offer := ALLY_OFFER.new(page)
	offer.reset_asked.connect(func() -> void: reset[0] += 1)
	screen.show_offer(offer)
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
	screen.show_offer(ALLY_OFFER.new({"who": PerkShopScreen.TEACHER, "title": "Учитель", "scrap": 0,
		"rows": [_row("notebook", 2, 5, 0, KIT.STATE_SOON)],
		"tasks": [
			{"id": &"armor", "kind": "урок", "text": "Пробей броню громилы выстрелом барабана", "perk": "Отличник", "state": KIT.TASK_DONE},
			{"id": &"vent", "kind": "упражнение", "text": "Пройди вентиляцию без урона", "perk": "Разминка", "state": KIT.TASK_QUEUED},
		],
		"pages": [{"id": &"armor", "title": "Страница 1", "text": "Текст страницы."}]}))
	await frames(1)
	check_eq(String(screen.row_info(&"notebook").get("state_text", "")), "следующие страницы — скоро", "§8л.12 the notebook")
	check_eq(screen.task_info(&"armor"), {"text": "Пробей броню громилы выстрелом барабана", "state": KIT.TASK_DONE}, "§8л.12 a task done, its words (§8о.3: no «урок» shown)")
	check_eq(String(screen.task_info(&"vent").get("state", "")), "queued", "one waiting its turn")
	check(screen.get_text().contains("выполнено · перк «Отличник»"), "§8л.12 what it opened")
	check(screen.page_button(&"armor") != null, "§8л.12 its page of lore")
	check(screen.open_page(&"armor") and screen.page_text() == "Текст страницы.", "the page opens")
	await _key(KEY_ESCAPE)
	check(screen.is_open() and screen.page_text().is_empty(), "Esc: back to the list")
	screen.close()
	return true


## §8м.1 (§8л.15): the rows of the three - MetaPerks' own,
## with tier 2 shut and open (the locks' words, the prices) - on 1280 x 720, the
## canvas's 1600 x 900 (canvas_items, expand): the panel on it, a line a row (no
## effect wrapped), each row's words inside the panel; no scrolling anywhere.
func test_it_fits_the_screen() -> bool:
	# On the game's 1600 x 900 (the runner's window is 1600 x 1600: a list that would
	# scroll in the game would not here).
	var was := tree.root.size
	tree.root.size = Vector2i(1600, 900)
	var screen := _screen()
	await frames(1)
	var counts := {PerkShopScreen.ENGINEER: 17, PerkShopScreen.DOCTOR: 10, PerkShopScreen.TEACHER: 7}
	for tier: int in [1, 2]:
		if tier == 2:
			MetaPerks.open_tier(2)
			MetaPerks.add_scrap(5000)
			# «Допуск» with a step taken says «ещё»: the longest row.
			MetaStore.set_steps(&"blat", 1)
		for who: StringName in counts:
			screen.show_offer(ALLY_OFFER.of(who))
			await frames(3)
			var rows := screen.find_children("RowBox_*", "", true, false)
			check_eq(rows.size(), int(counts[who]), "§8м.1 %s's rows" % who)
			var panel := screen.find_child("Panel", true, false) as Control
			var size := panel.get_global_rect().size
			check(size.x <= 1600.0 and size.y <= 900.0, "§8м.1 %s's panel fits 1600 x 900 (tier %d): %s" % [who, tier, size])
			for box: Control in rows:
				check(box.size.y <= KIT.ROW_HEIGHT + 1.0, "§8м.1 «%s» a line (tier %d): %.0f px" % [box.name, tier, box.size.y])
			for node in panel.find_children("*", "Label", true, false):
				var label := node as Label
				if label.is_visible_in_tree() and not label.text.is_empty():
					check(panel.get_global_rect().grow(1.0).encloses(label.get_global_rect()), "«%s» inside the panel: %s" % [label.text, label.get_global_rect()])
			# A list scrolls only with longer words (StringsStretch) - as written nothing does.
			check(not screen.list_scrolls(), "§8м.1 nothing scrolls")
			screen.close()
	tree.root.size = was
	return true


func _pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await frames(1)


## §8м.1: a gamepad's cross walks the engineer's rows from the first to the last
## and back; A buys the one in focus.
func test_the_cross_walks_all_seventeen() -> bool:
	MetaPerks.add_scrap(60)
	var screen := _screen()
	await frames(1)
	var asked: Array[StringName] = []
	var offer := ALLY_OFFER.of(PerkShopScreen.ENGINEER)
	offer.buy_asked.connect(func(id: StringName) -> void: asked.append(id))
	screen.show_offer(offer)
	await frames(2)
	var ids: Array = MetaPerks.ROWS[PerkShopScreen.ENGINEER]
	check(screen.row(ids[0]).has_focus(), "the first row to buy in focus: «Кулаки»")
	var seen: Array[StringName] = []
	for i in ids.size() + 2:
		await _pad(JOY_BUTTON_DPAD_DOWN)
		var focus := screen.get_viewport().gui_get_focus_owner()
		if focus != null and focus.name.begins_with("Row_") and not seen.has(StringName(focus.name.trim_prefix("Row_"))):
			seen.append(StringName(focus.name.trim_prefix("Row_")))
	check_eq(seen.size(), ids.size() - 1, "§8м.1 the cross reached every row after the first: %s" % [seen])
	check(screen.row(ids[ids.size() - 1]).has_focus(), "the last, «%s», in focus at the bottom" % ids[ids.size() - 1])
	for i in ids.size() + 2:
		await _pad(JOY_BUTTON_DPAD_UP)
	check(screen.row(ids[0]).has_focus(), "§8м.1 and back up to the first")
	await _pad(JOY_BUTTON_A)
	check_eq(asked, [ids[0]] as Array[StringName], "§8м.1 A buys it")
	screen.close()
	return true


func _teacher_page(notes: int, cards: int) -> Dictionary:
	var found: Array[Dictionary] = []
	for i in notes:
		found.append({"id": str(i + 1), "title": "Записка %d" % (i + 1), "text": "Текст записки %d." % (i + 1), "read": i != 1})
	var open: Array[Dictionary] = []
	for i in cards:
		open.append({"id": "role%d" % i, "title": "Карточка %d" % i, "text": "Текст карточки %d." % i, "read": true})
	return {"who": PerkShopScreen.TEACHER, "title": "Учитель", "scrap": 0,
		"rows": [_row("notebook", 2, 5, 0, KIT.STATE_SOON)], "tasks": [], "pages": [],
		"notes": found, "notes_total": 24, "cards": open, "cards_total": 15}


## The teacher's offer of `page`: what it is told read goes into `read` ([tab, id] each).
func _teacher_offer(page: Dictionary, read: Array) -> ALLY_OFFER:
	var offer := ALLY_OFFER.new(page)
	offer.note_read.connect(func(note: int) -> void: read.append([KIT.TAB_NOTES, str(note)]))
	offer.card_read.connect(func(role: StringName) -> void: read.append([KIT.TAB_CARDS, String(role)]))
	return offer


func _shift_tab() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_TAB
		event.keycode = KEY_TAB
		event.shift_pressed = true
		event.pressed = pressed
		Input.parse_input_event(event)
		await frames(1)


## §8ч.3: the teacher's notebook in tabs «Задания · Записки ·
## Картотека» - Tab / Shift+Tab, a gamepad's LB / RB, round; an archive's list and
## the text of the one in focus on the right; the focus on the first unread, its
## dot and its tab's gone as it is shown (the owner told once); W/S along the
## list; Esc shuts it from any tab; the doctor's screen no tabs.
func test_the_notebook_s_tabs() -> bool:
	var screen := _screen()
	await frames(1)
	var read: Array = []
	screen.show_offer(_teacher_offer(_teacher_page(3, 2), read))
	await frames(2)
	check_eq(screen.tab(), KIT.TAB_TASKS, "§8ч.3 it opens on «Задания»")
	var strip := screen.find_child("Tabs", true, false) as Control
	check(strip != null and strip.is_visible_in_tree(), "§8ч.3 the tabs' strip")
	for title: String in ["Задания", "Записки", "Картотека"]:
		check(screen.get_text().contains(title), "§8ч.3 the tab «%s»" % title)
	check(screen.tab_has_new(KIT.TAB_NOTES), "§8ч.3 a dot on «Записки»: one unread")
	check(not screen.tab_has_new(KIT.TAB_CARDS), "none on «Картотека»: all read")
	check(screen.row(&"notebook").is_visible_in_tree(), "«Задания»: his purchases")
	check(screen.get_text().contains("Shift+Tab / Tab — вкладки"), "§8э.3 the keys: the tabs' (ui_tab_left / _right): %s" % screen.get_text())
	await _key(KEY_TAB)
	check_eq(screen.tab(), KIT.TAB_NOTES, "§8ч.3 Tab: «Записки»")
	check(not screen.row(&"notebook").is_visible_in_tree(), "the purchases hidden")
	check_eq(screen.archive_ids(), PackedStringArray(["1", "2", "3"]), "the notes found")
	check(screen.get_text().contains("найдено 3 из 24"), "the count over the list: %s" % screen.get_text())
	check(screen.archive_button("2") != null and screen.archive_button("2").has_focus(), "§8ч.3 the focus on the unread one")
	check_eq(screen.archive_text(), "Записка 2\nТекст записки 2.", "§8ч.3 its text on the right")
	await frames(1)
	check(not screen.is_unread("2"), "§8ч.3 shown - read: its dot gone")
	check(not screen.tab_has_new(KIT.TAB_NOTES), "and its tab's")
	check_eq(read, [[KIT.TAB_NOTES, "2"]], "the owner told, once")
	check(screen.get_text().contains("Shift+Tab / Tab — вкладки") and not screen.get_text().contains("купить"), "an archive's keys: %s" % screen.get_text())
	await _key(KEY_S)
	check(screen.archive_button("3").has_focus() and screen.archive_text().begins_with("Записка 3"), "S: the next, its text")
	check_eq(read.size(), 1, "a read one tells nothing")
	await _key(KEY_W)
	await _key(KEY_W)
	check(screen.archive_button("1").has_focus(), "W: up to the first")
	await _shift_tab()
	check_eq(screen.tab(), KIT.TAB_TASKS, "§8ч.3 Shift+Tab: back to «Задания»")
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	check_eq(screen.tab(), KIT.TAB_CARDS, "§8ч.3 LB from «Задания»: round to «Картотека»")
	check_eq(screen.archive_ids(), PackedStringArray(["role0", "role1"]), "the cards open")
	check(screen.get_text().contains("LB / RB — вкладки"), "a gamepad's keys: %s" % screen.get_text())
	check(screen.get_text().contains(Strings.fill(&"ARCHIVE_CARDS_COUNT", {"met": 2, "all": 15})), "the cards' count (the scriptwriter's words): %s" % screen.get_text())
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	check_eq(screen.tab(), KIT.TAB_TASKS, "§8ч.3 RB from «Картотека»: round to «Задания»")
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	check_eq(screen.tab(), KIT.TAB_NOTES, "RB: «Записки»")
	await _key(KEY_ESCAPE)
	check(not screen.is_open() and not tree.paused, "§8ч.3 Esc shuts it from a tab")
	await physics_frames(3)
	screen.show_offer(ALLY_OFFER.new(_doctor()))
	await frames(1)
	check(not strip.is_visible_in_tree(), "the doctor's screen: no tabs")
	await _key(KEY_TAB)
	check_eq(screen.tab(), KIT.TAB_TASKS, "Tab: no tab of his")
	screen.close()
	screen.show_offer(ALLY_OFFER.new(_teacher_page(0, 1)))
	await frames(1)
	check_eq(screen.tab(), KIT.TAB_TASKS, "the teacher's again: «Задания» first")
	check(screen.show_tab(KIT.TAB_NOTES), "«Записки»")
	check(screen.get_text().contains("Записок пока нет"), "none found: its words: %s" % screen.get_text())
	screen.close()
	return true


## §8ч.3 with §8м.1: all the notes and all the cards,
## each shown in turn - the panel on 1600 x 900, every word inside it, nothing
## scrolls.
func test_the_archive_fits_the_screen() -> bool:
	for note in Archive.NOTES_REAL:
		Archive.find_note(note)
	for tier in range(1, Tiers.MOST + 1):
		for note in Archive.notes_of_tier(tier):
			Archive.find_note(note)
	for role in Archive.CARDS:
		Archive.open_card(role)
	var screen := _screen()
	await frames(1)
	screen.show_offer(ALLY_OFFER.of(PerkShopScreen.TEACHER))
	await frames(2)
	var panel := screen.find_child("Panel", true, false) as Control
	var counts := {KIT.TAB_NOTES: Archive.notes_total(), KIT.TAB_CARDS: Archive.CARDS.size()}
	check_eq(Archive.CARDS.size(), 18, "§8яв.3 the cards with the loader's, the welder's and the inspector's")
	for tab_id: StringName in counts:
		check(screen.show_tab(tab_id), "the tab %s" % tab_id)
		await frames(2)
		var ids := screen.archive_ids()
		check_eq(ids.size(), int(counts[tab_id]), "§8ч.3 all of %s" % tab_id)
		var tallest := 0.0
		for id in ids:
			screen.archive_button(id).grab_focus()
			await frames(1)
			var size := panel.get_global_rect().size
			tallest = maxf(tallest, size.y)
			check(size.x <= 1600.0 and size.y <= 900.0, "§8м.1 %s «%s»: the panel fits 1600 x 900: %s" % [tab_id, id, size])
			var text := screen.find_child("ItemText", true, false) as Label
			check(panel.get_global_rect().grow(1.0).encloses(text.get_global_rect()), "§8ч.3 %s «%s»'s text inside the panel" % [tab_id, id])
			check(not screen.archive_text().contains("[TODO]"), "§8ч.5 %s «%s»: no [TODO]" % [tab_id, id])
		for node in panel.find_children("*", "Button", true, false):
			var button := node as Button
			if button.is_visible_in_tree():
				check(panel.get_global_rect().grow(1.0).encloses(button.get_global_rect()), "«%s» inside the panel" % button.text)
				var font := button.get_theme_font(&"font")
				var words := font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, button.get_theme_font_size(&"font_size")).x
				check(not button.clip_text or words <= button.size.x, "«%s» not cut: %.0f of %.0f px" % [button.text, words, button.size.x])
		print("  %s: the tallest panel %.0f px" % [tab_id, tallest])
	# A list scrolls only with longer words - as written nothing does.
	check(not screen.list_scrolls(), "§8м.1 nothing scrolls")
	screen.close()
	return true


## An item of the archive picked leaves the list where it lies, on every tab: the mouse over an item picks it, and a list
## that moved as the text's length changed put the neighbour under a mouse that hardly stirred - the two picked in turn,
## the whole panel jumping each frame.
func test_a_picked_item_does_not_move_the_list() -> bool:
	for role in Archive.CARDS:
		Archive.open_card(role)
	for tier in range(1, Tiers.MOST + 1):
		for note in Archive.notes_of_tier(tier):
			Archive.find_note(note)
	var screen := _screen()
	await frames(1)
	screen.show_offer(ALLY_OFFER.of(PerkShopScreen.TEACHER))
	await frames(2)
	var panel := screen.find_child("Panel", true, false) as Control
	var head := panel.get_global_rect()
	for tab_id: StringName in [KIT.TAB_NOTES, KIT.TAB_CARDS]:
		check(screen.show_tab(tab_id), "the tab %s" % tab_id)
		await frames(3)
		check_eq(panel.get_global_rect(), head, "the panel stands as the tab %s opens" % tab_id)
		var ids := screen.archive_ids()
		check(ids.size() > 1, "control: %s to pick from" % tab_id)
		var stood := screen.archive_button(ids[0]).get_global_rect()
		for id in ids:
			screen.archive_button(id).grab_focus()
			await frames(3)
			check(screen.archive_text().length() > 1, "control: %s «%s» shown" % [tab_id, id])
			check_eq(panel.get_global_rect(), head, "%s «%s» picked: the panel stands" % [tab_id, id])
			check_eq(screen.archive_button(ids[0]).get_global_rect(), stood, "%s «%s» picked: the list stands" % [tab_id, id])
	screen.close()
	return true


## None of the screens' colours is teal, red or violet (CLAUDE.md: the signals).
func test_no_signal_colours() -> bool:
	for colour: Color in [KIT.COLOR_OURS, PerkShopScreen.COLOR_SCRAP, KIT.COLOR_LOCKED,
			KIT.COLOR_DONE, Door.COLOR_SCOUT]:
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
	check_eq(PAUSE_BUILD.tasks_text([]), "", "none: no lines")
	check_eq(PAUSE_BUILD.tasks_text([{"kind": "урок", "text": "Выстрели проклятой каморой"}]),
		"Задания учителя:\n• Выстрели проклятой каморой", "§8л.12 the tasks under way (§8о.3: no «урок»)")
	return true


func test_a_teachers_perk_on_its_card() -> bool:
	check_eq(CardChoiceScreen.note_of({"id": &"otlichnik", "kind": CardKind.UPGRADE, "teacher": true}), "перк учителя", "§8л.12 its own mark")
	check_eq(CardChoiceScreen.note_of({"id": &"karepin", "kind": CardKind.UPGRADE}), "", "an upgrade of the shop's: none")
	var cards := add_node(CardChoiceScreen.new()) as CardChoiceScreen
	await frames(1)
	cards.show_offer(CARD_OFFER.new("УЛУЧШЕНИЕ", [{"id": &"otlichnik", "kind": CardKind.UPGRADE, "title": "Отличник", "line": "x", "teacher": true}] as Array[Dictionary], CARD_OFFER.REROLL, "Перебросить (1)"))
	check(cards.get_text().contains("перк учителя") and cards.get_text().contains("Перебросить (1)"), "on the card, the reroll under it: %s" % cards.get_text())
	cards.close()
	return true


func test_the_scouting_under_a_ways_hint() -> bool:
	var door := add_node(Door.new()) as Door
	await frames(1)
	door.open(Door.KIND_STAIRS, "Лестница")
	check_eq(door.get_scout(), "", "nothing bought: no line")
	door.set_scout([Tiers.SKIRMISH, Tiers.FIGHT, Tiers.ELITE])
	check_eq(door.get_scout(), "засада · бой · элитка", "§8л the rooms of its way in order")
	var label := door.find_child("Scout", true, false) as Label3D
	check(label != null and label.visible and label.text == "засада · бой · элитка", "under the hint")
	door.close()
	check(door.get_scout().is_empty() and not label.visible, "shut: gone")
	door.open(Door.KIND_VENT, "Вентиляция")
	check(door.get_scout().is_empty(), "a new way: its own line or none")
	return true


func test_the_swap_list() -> bool:
	var swap := add_node(UpgradeSwapScreen.new()) as UpgradeSwapScreen
	await frames(1)
	var gone: Array[StringName] = []
	var first := SWAP_OFFER.new([{"id": &"karepin", "title": "Карепин", "line": "x", "count": 2},
		{"id": &"synapse", "title": "Синапс", "line": "y", "count": 1}] as Array[Dictionary])
	first.chosen.connect(func(id: StringName) -> void: gone.append(id))
	swap.show_offer(first)
	await frames(1)
	check(swap.is_open() and tree.paused, "§8л.13 the cards, the game paused")
	check_eq(swap.ids(), [&"karepin", &"synapse"] as Array[StringName], "the upgrades taken")
	await _key(KEY_D)
	await _key(KEY_ENTER)
	check_eq(gone, [&"synapse"] as Array[StringName], "D, Enter: that one goes")
	check(not swap.is_open() and not tree.paused, "the list shut for the choice of three")
	var second := SWAP_OFFER.new([{"id": &"karepin", "title": "Карепин", "line": "x", "count": 1}] as Array[Dictionary])
	second.chosen.connect(func(id: StringName) -> void: gone.append(id))
	swap.show_offer(second)
	await frames(1)
	await _key(KEY_ESCAPE)
	check(not swap.is_open() and gone.size() == 1, "Esc: no swap")
	return true
