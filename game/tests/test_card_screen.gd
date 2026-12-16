## Task 8 (rules §8б.21): the shared screen of cards - an upgrade, an augmentation.
## The frame by kind (the catalog: a circle, a riveted circle, a nut), the name in
## «ёлочки», one line; an augmentation says «активная» or «пассивная — занимает
## камору, осечка». 1-N choose, X the extra answer, Space and Esc nothing.
## And the knob `run/rewards`: §8б only with the presets 3 and 4А.
extends TestCase

const CARDS: Array[Dictionary] = [
	{"id": &"karepin", "kind": &"upgrade", "title": "Карепин", "line": "урон удара +15%"},
	{"id": &"lunge", "kind": &"active", "title": "Стриж", "line": "бросок к цели с ударом"},
	{"id": &"kinetic", "kind": &"passive", "title": "Кинетик", "line": "рывок оставляет ударную волну в точке старта"},
]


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
	screen.open("УЛУЧШЕНИЕ", CARDS)
	check(screen.is_open(), "open")
	var text := screen.get_text()
	for card in CARDS:
		check(text.contains("«%s»" % card["title"]), "§8б.21 the name in «ёлочки»: %s" % card["title"])
		check(text.contains(str(card["line"])), "its line: %s" % card["line"])
	# Task 30, slice B: an upgrade is its poster (no frame).
	check(screen.card_poster(0) != null and screen.card_frame(0) == null, "task 30: an upgrade's poster")
	check_eq(screen.card_frame(1).kind, CardFrame.ACTIVE, "an active one's")
	check_eq(screen.card_frame(2).kind, CardFrame.PASSIVE, "a passive one's")
	var notes: Array[String] = []
	for index in 3:
		var note := screen.card_button(index).find_child("Note", true, false) as Label
		notes.append(note.text.replace(CardChoiceScreen.NBSP, " ") if note.visible else "")
	check_eq(notes, ["", "активная", "пассивная: занимает камору, выстрел из неё — осечка"], "§8б.21 the augmentations say their kind, an upgrade nothing")
	check(text.contains("1–3 — выбор"), "the keys")
	check(not screen.extra_button().visible, "no extra answer when none is given")
	# Task 30 (the lead's slice A): an augmentation wears its icon in its frame,
	# its name under the frame; an upgrade none (its poster comes in slice B).
	var name_label := screen.card_button(1).find_child("Title", true, false) as Label
	check(name_label != null and name_label.text == "«Стриж»", "the name on the card")
	check(screen.card_icon(1) != null and screen.card_icon(1).id == &"lunge", "task 30: «Стриж»'s icon in its frame")
	check(screen.card_frame(1).find_child("Title", true, false) == null, "task 30: its name under the frame")
	check(screen.card_icon(2) != null and screen.card_icon(2).kind == ChamberIcon.PASSIVE, "task 30: «Кинетик»'s icon, a passive one's")
	check(screen.card_icon(0) == null, "an upgrade: no icon")
	check(screen.card_button(0).has_focus(), "the first card has the focus (a gamepad)")
	return true


## The frames' colours (the catalog: amber and red never): the upgrade steel,
## the active teal of the hero, the passive teal muted (§8яу.1: no cursed frame;
## violet is the overclock's ring, §8яу.6 - test_ui_wired50).
func test_the_frames_wear_the_colours_of_their_kinds() -> bool:
	check_eq(CardFrame.color_of(CardFrame.ACTIVE), Palette.HERO, "active: the hero's teal")
	check(CardFrame.color_of(CardFrame.PASSIVE) != Palette.HERO and CardFrame.color_of(CardFrame.PASSIVE).v < Palette.HERO.v, "passive: the teal muted")
	for kind in CardFrame.KINDS:
		var color := CardFrame.color_of(kind)
		check(color != Palette.DANGER and color != Palette.ALLY and not (color.r > 0.7 and color.g < 0.4), "no red or amber: %s" % kind)
	var frame := CardFrame.new()
	frame.custom_minimum_size = Vector2(100.0, 100.0)
	add_node(frame)
	for kind in CardFrame.KINDS:
		frame.kind = kind
		frame.queue_redraw()
		await frames(1)
	check(true, "every kind draws")
	return true


func test_a_key_chooses_its_card_and_the_screen_closes() -> bool:
	var screen := _screen()
	var heard: Array = []
	screen.chosen.connect(func(index: int, id: StringName) -> void: heard.append([index, id]))
	screen.open("УЛУЧШЕНИЕ", CARDS)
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
	screen.open("УЛУЧШЕНИЕ", CARDS)
	screen.card_button(2).pressed.emit()
	check_eq(heard[-1], [2, &"kinetic"], "the mouse: the card pressed")
	check(not screen.choose(0), "closed: no choice")
	return true


## The extra answer (the augmentations' «В ЛОМ», §8б.9): a button and X.
func test_the_extra_answer_is_a_button_and_x() -> bool:
	var screen := _screen()
	var extra: Array[int] = [0]
	var picked: Array[int] = [0]
	screen.extra_chosen.connect(func() -> void: extra[0] += 1)
	screen.chosen.connect(func(_index: int, _id: StringName) -> void: picked[0] += 1)
	screen.open("АУГМЕНТАЦИЯ", CARDS, "В ЛОМ")
	check(screen.extra_button().visible and screen.extra_button().text == "В ЛОМ", "the button")
	check(screen.get_text().contains("X — В ЛОМ"), "and its key")
	await _press(KEY_X)
	check_eq([extra[0], picked[0]], [1, 0], "X: the extra answer, no card")
	check(not screen.is_open(), "closed")
	screen.open("АУГМЕНТАЦИЯ", CARDS, "В ЛОМ")
	screen.extra_button().pressed.emit()
	check_eq(extra[0], 2, "the button")
	screen.open("УЛУЧШЕНИЕ", CARDS)
	check(not screen.extra_button().visible, "opened again without one: gone")
	screen.close()
	check(not screen.is_open(), "close() from outside")
	return true


## The review of 8.1 (the lead, 1600 x 900): a card's line never leaves «—», a
## unit or a short last word alone on a line - the no-break spaces of typeset();
## the words stay the catalog's.
func test_a_line_keeps_its_dash_unit_and_last_word_together() -> bool:
	var nb := CardChoiceScreen.NBSP
	var rows: Array = [
		["пассивная — занимает камору, осечка", "пассивная" + nb + "— занимает камору, осечка"],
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
	screen.open("УЛУЧШЕНИЕ", [{"id": &"nanorem", "kind": &"upgrade", "title": "Нанорем", "line": rows[2][0]}] as Array[Dictionary])
	var line := screen.card_button(0).find_child("Line", true, false) as Label
	check_eq(line.text, rows[2][1], "the card prints it so")
	return true


## Rules §8б: `run/rewards` 1 by default; §8б holds only with «Шаг 3», «Наган 4А»
## and «Петля» of §8в (game-developer2's DrumPresets.takes_rewards).
func test_the_rewards_of_8b_hold_only_with_the_presets_3_and_4a() -> bool:
	TierRewards.register()
	check_near(Tuning.default_of(&"run/rewards"), 1.0, "§8б run/rewards 1 by default")
	var before := Tuning.base(&"run/rewards", 1.0)
	Tuning.set_value(&"run/rewards", 1.0)
	var on: Array[int] = []
	for preset in range(DrumPresets.LEGACY, DrumPresets.LAST + 1):
		if TierRewards.rewards_on(preset):
			on.append(preset)
	check_eq(on, [DrumPresets.STEP_3, DrumPresets.REVOLVER, DrumPresets.LOOP] as Array[int], "only 3, 4А and the loop 7 (§8в)")
	TierPlan.register()
	var structure := Tuning.base(&"run/structure", 1.0)
	Tuning.set_value(&"run/structure", 0.0)
	check(not TierRewards.rewards_on(DrumPresets.STEP_3) and not TierRewards.rewards_on(DrumPresets.REVOLVER), "R-39 only in the tier: the two levels of §8 have none")
	Tuning.set_value(&"run/structure", structure)
	Tuning.set_value(&"run/rewards", 0.0)
	check(not TierRewards.rewards_on(DrumPresets.STEP_3) and not TierRewards.rewards_on(DrumPresets.REVOLVER), "0: §8а as it was")
	Tuning.set_value(&"run/rewards", before)
	return true
