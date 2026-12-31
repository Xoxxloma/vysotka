## Rules §8б.21: the shared screen of cards (an upgrade, an augmentation) - the frame by kind, the name in «ёлочки» on
## one line, a firing augmentation's «активная», nothing under a passive one's; 1-N choose, X the extra answer, Space
## and Esc nothing. §8б: the rewards' drum of the loop.
extends TestCase

const CARD_OFFER := preload("res://run/director/card_offer.gd")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const CARDS: Array[Dictionary] = [
	{"id": &"karepin", "kind": &"upgrade", "title": "Карепин", "line": "урон удара +15%"},
	{"id": &"lunge", "kind": &"active", "title": "Стриж", "line": "бросок к цели с ударом"},
	{"id": &"nozzle", "kind": &"passive", "title": "Сопло Кораблева", "line": "после рывка герой ненадолго бегает и бьёт быстрее"},
]


## CARDS as an offer (`extra`: the extra answer's words, "" none): what answers it goes into `heard` - a card's
## [index, id], or &"extra".
func _offer(title: String, heard: Array, extra: String = "") -> CARD_OFFER:
	var offer := CARD_OFFER.new(title, CARDS, CARD_OFFER.SCRAP if not extra.is_empty() else &"", extra)
	offer.chosen.connect(func(id: StringName) -> void:
		if id == CARD_OFFER.SCRAP:
			heard.append(&"extra")
			return
		heard.append([CARDS.map(func(card: Dictionary) -> StringName: return card["id"]).find(id), id]))
	return offer


func _screen() -> CardChoiceScreen:
	var screen := CardChoiceScreen.new()
	add_node(screen)
	return screen


func _press(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await frames(2)
	var release := InputEventKey.new()
	release.physical_keycode = code
	release.keycode = code
	release.pressed = false
	Input.parse_input_event(release)
	await frames(1)


func test_a_card_shows_its_frame_its_name_in_quotes_one_line_and_its_kind() -> bool:
	var screen := _screen()
	check(not screen.is_open(), "closed until opened")
	screen.show_offer(CARD_OFFER.new("УЛУЧШЕНИЕ", CARDS))
	check(screen.is_open(), "open")
	var text := screen.get_text()
	for card in CARDS:
		check(text.contains("«%s»" % card["title"]), "§8б.21 the name in «ёлочки»: %s" % card["title"])
		check(text.contains(str(card["line"])), "its line: %s" % card["line"])
	# An upgrade is its poster (no frame).
	check(screen.card_poster(0) != null and screen.card_frame(0) == null, "task 30: an upgrade's poster")
	check_eq(screen.card_frame(1).kind, CardKind.ACTIVE, "an active one's")
	check_eq(screen.card_frame(2).kind, CardKind.PASSIVE, "a passive one's")
	var notes: Array[String] = []
	for index in 3:
		var note := screen.card_button(index).find_child("Note", true, false) as Label
		notes.append(note.text.replace(CardChoiceScreen.NBSP, " ") if note.visible else "")
	check_eq(notes, ["", "активная", ""], "§8б.21 a firing augmentation says its kind, a passive one and an upgrade nothing")
	check(text.contains("1–3 — выбор"), "the keys")
	check(not screen.extra_button().visible, "no extra answer when none is given")
	# An augmentation wears its icon in its frame, its name under the frame; an upgrade none (it has its poster).
	var name_label := screen.card_button(1).find_child("Title", true, false) as Label
	check(name_label != null and name_label.text == "«Стриж»", "the name on the card")
	check(screen.card_icon(1) != null and screen.card_icon(1).id == &"lunge", "task 30: «Стриж»'s icon in its frame")
	check(screen.card_frame(1).find_child("Title", true, false) == null, "task 30: its name under the frame")
	check(screen.card_icon(2) != null and screen.card_icon(2).kind == ChamberIcon.PASSIVE, "task 30: «Сопло»'s icon, a passive one's")
	check(screen.card_icon(0) == null, "an upgrade: no icon")
	check(screen.card_button(0).has_focus(), "the first card has the focus (a gamepad)")
	return true


## §8ш.10: a drum's worth of cards (the Accountant's) - the row drawn smaller, whole on the screen, each with its key;
## three stand at their own size.
func test_a_full_drum_s_cards_fit_the_screen() -> bool:
	var screen := _screen()
	var cards: Array[Dictionary] = []
	for id: StringName in ModuleDb.augment_actives().slice(0, Drum.MODULE_CHAMBERS):
		cards.append({"id": id, "kind": CardKind.ACTIVE, "title": ModuleDb.get_def(id).title, "line": "урон"})
	var chosen: Array[StringName] = []
	var offer := CARD_OFFER.new("СДАТЬ", cards)
	offer.chosen.connect(func(id: StringName) -> void: chosen.append(id))
	screen.show_offer(offer)
	await frames(2)
	var room := screen.get_viewport_rect()
	for index in cards.size():
		check(room.encloses(screen.card_button(index).get_global_rect()), "card %d on the screen" % (index + 1))
	await _press(KEY_6)
	check_eq(chosen, [cards[5]["id"]] as Array[StringName], "the sixth by its key")
	screen.show_offer(CARD_OFFER.new("УЛУЧШЕНИЕ", CARDS))
	await frames(2)
	check_near(screen.card_button(0).get_global_rect().size.x, CardChoiceScreen.CARD_SIZE.x, "three at their own size", 0.5)
	return true


## The frames' colours (the catalog: amber and red never): the upgrade steel, the active the hero's teal, the passive
## teal muted (§8яу.1: no cursed frame; violet is the overclock's ring, §8яу.6 - test_ui_wired50).
func test_the_frames_wear_the_colours_of_their_kinds() -> bool:
	check_eq(CardFrame.color_of(CardKind.ACTIVE), Palette.HERO, "active: the hero's teal")
	check(CardFrame.color_of(CardKind.PASSIVE) != Palette.HERO and CardFrame.color_of(CardKind.PASSIVE).v < Palette.HERO.v, "passive: the teal muted")
	for kind in CardKind.KINDS:
		var color := CardFrame.color_of(kind)
		check(color != Palette.DANGER and color != Palette.ALLY and not (color.r > 0.7 and color.g < 0.4), "no red or amber: %s" % kind)
	var frame := CardFrame.new()
	frame.custom_minimum_size = Vector2(100.0, 100.0)
	add_node(frame)
	for kind in CardKind.KINDS:
		frame.kind = kind
		frame.queue_redraw()
		await frames(1)
	check(true, "every kind draws")
	return true


func test_a_key_chooses_its_card_and_the_screen_closes() -> bool:
	var screen := _screen()
	var heard: Array = []
	screen.show_offer(_offer("УЛУЧШЕНИЕ", heard))
	await _press(KEY_SPACE)
	check(screen.is_open() and heard.is_empty(), "§10.7 Space does nothing (the dash by reflex)")
	var esc := InputEventAction.new()
	esc.action = &"pause"
	esc.pressed = true
	Input.parse_input_event(esc)
	await frames(2)
	var esc_up := InputEventAction.new()
	esc_up.action = &"pause"
	esc_up.pressed = false
	Input.parse_input_event(esc_up)
	await frames(1)
	check(screen.is_open() and heard.is_empty(), "Esc neither: the choice is to be made")
	await _press(KEY_X)
	check(screen.is_open(), "X without an extra answer: nothing")
	await _press(KEY_2)
	check_eq(heard, [[1, &"lunge"]], "2: the second card")
	check(not screen.is_open(), "the screen closed")
	await _press(KEY_1)
	check_eq(heard.size(), 1, "closed, its keys do nothing")
	screen.show_offer(_offer("УЛУЧШЕНИЕ", heard))
	screen.card_button(2).pressed.emit()
	check_eq(heard[-1], [2, &"nozzle"], "the mouse: the card pressed")
	check(not screen.choose(0), "closed: no choice")
	return true


## The extra answer (the augmentations' «В ЛОМ», §8б.9): a button and X.
func test_the_extra_answer_is_a_button_and_x() -> bool:
	var screen := _screen()
	var heard: Array = []
	screen.show_offer(_offer("АУГМЕНТАЦИЯ", heard, "В ЛОМ"))
	check(screen.extra_button().visible and screen.extra_button().text == "В ЛОМ", "the button")
	check(screen.get_text().contains("X — В ЛОМ"), "and its key")
	await _press(KEY_X)
	check_eq(heard, [&"extra"], "X: the extra answer, no card")
	check(not screen.is_open(), "closed")
	screen.show_offer(_offer("АУГМЕНТАЦИЯ", heard, "В ЛОМ"))
	screen.extra_button().pressed.emit()
	check_eq(heard, [&"extra", &"extra"], "the button")
	screen.show_offer(CARD_OFFER.new("УЛУЧШЕНИЕ", CARDS))
	check(not screen.extra_button().visible, "opened again without one: gone")
	screen.close()
	check(not screen.is_open(), "close() from outside")
	return true


## A card's line never leaves «—», a unit or a short last word alone on a line (typeset()'s no-break spaces, at
## 1600 x 900); the words stay the catalog's.
func test_a_line_keeps_its_dash_unit_and_last_word_together() -> bool:
	var nb := CardChoiceScreen.NBSP
	var rows: Array = [
		["трофей · пассивный — в отсеке, места в барабане не занимает", "трофей · пассивный" + nb + "— в отсеке, места в барабане не занимает"],
		["сокращает перезарядку барабана на 0,3 с (за взмах, а не за каждого врага)", "сокращает перезарядку барабана на 0,3" + nb + "с (за взмах, а не за каждого врага)"],
		["после убийства толпы (5+ врагов за 3 с) — лечение на 10", "после убийства толпы (5+ врагов за 3" + nb + "с)" + nb + "— лечение на" + nb + "10"],
		["дальность удара 2,8 м вместо 2,2", "дальность удара 2,8" + nb + "м вместо" + nb + "2,2"],
		["бросок к цели с ударом", "бросок к цели с ударом"],
		["урон удара +15%", "урон удара +15%"],
	]
	for row: Array in rows:
		var printed := CardChoiceScreen.typeset(row[0])
		check_eq(printed, row[1], "typeset: %s" % row[0])
		check_eq(printed.replace(nb, " "), row[0], "the words as they were")
	var screen := _screen()
	screen.show_offer(CARD_OFFER.new("УЛУЧШЕНИЕ", [{"id": &"nanorem", "kind": &"upgrade", "title": "Нанорем", "line": rows[2][0]}] as Array[Dictionary]))
	var line := screen.card_button(0).find_child("Line", true, false) as Label
	check_eq(line.text, rows[2][1], "the card prints it so")
	return true


## Rules §8б: the loop's drum is the rewards' one once a run started it - the wave alone (§8б.5).
func test_the_drum_of_a_run_is_the_rewards_one() -> bool:
	var controller := DrumController.new()
	add_node(controller)
	check(not controller.rewards(), "not started: no drum of a run")
	LoopDrum.start(controller, 1)
	check(controller.is_enabled(), "control: the loop")
	check(controller.rewards(), "§8б started: the rewards' drum")
	check_eq(controller.drum.module_ids(), [&"wave"] as Array[StringName], "§8б.5 the wave alone")
	return true
