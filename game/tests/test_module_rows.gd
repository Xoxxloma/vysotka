## The drum's modules in words where one of them goes or moves (rules §8ш.3, §8м.3): the storekeeper's circle and the
## reorder say each module's name, chamber, level and the card's own line at that level; the stick and the mouse light
## the row of the chamber they are on; the residents' cards of the drum's modules say their chamber.
extends TestCase

const CHAMBER_OFFER := preload("res://run/director/chamber_offer.gd")
const REORDER_OFFER := preload("res://run/director/reorder_offer.gd")
const CARD_OFFER := preload("res://run/director/card_offer.gd")
const LINES := preload("res://drum/module_lines.gd")
const HELD: Array[StringName] = [&"wave", &"harpoon", &"chapaev"]


func cleanup() -> void:
	if tree != null:
		tree.paused = false
	super()


## A drum of HELD, the second at its top level; the rest of its chambers empty.
func _drum() -> Drum:
	var drum := Drum.new()
	drum.setup_augments(HELD)
	check(drum.raise_level(HELD[1], 2) and drum.raise_level(HELD[1], 3), "control: «%s» at level 3" % HELD[1])
	return drum


func _check_said(text: String, drum: Drum, screen: String) -> void:
	for chamber in HELD.size():
		var id := drum.module_at(chamber)
		var level := drum.level_at(chamber)
		check(text.contains(ModuleDb.get_def(id).title), "%s: «%s» by its whole name" % [screen, id])
		check(text.contains(LINES.augment_line(id, level)), "%s: `%s` says what it does at level %d" % [screen, id, level])
	check(text.contains(Strings.of(&"LEVEL_SHORT") % 3) and text.contains(Strings.of(&"LEVEL_SHORT") % 1), "%s: the levels" % screen)


func _exchange(drum: Drum) -> ChamberChoiceScreen:
	var screen := ChamberChoiceScreen.new()
	add_node(screen)
	screen.show_offer(CHAMBER_OFFER.new(&"chain", drum, [0, 1, 2] as Array[int], true, 0, true))
	await frames(2)
	return screen


func test_the_exchange_says_what_goes_and_what_comes() -> bool:
	var drum := _drum()
	var screen := await _exchange(drum)
	_check_said(screen.get_text(), drum, "the exchange")
	check(screen.get_text().contains(LINES.augment_line(&"chain", 1)), "the new one's line at level 1, as its card has it")
	check(screen.get_text().contains(Strings.of(&"LEVEL_NEW")), "the new one's level")
	return true


## The rows with the tag of the one given up: the chambers (from 0) whose words hold it.
func _given(screen: ChamberChoiceScreen) -> Array:
	var rows := screen.find_child("Rows", true, false)
	return range(rows.get_child_count()).filter(func(at: int) -> bool:
		return (rows.get_child(at).find_child("Tag", true, false) as Label).text == Strings.of(&"CHAMBER_GIVE"))


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	tree.root.push_input(event)


func test_the_stick_and_the_mouse_light_the_row() -> bool:
	var screen := await _exchange(_drum())
	check_eq(_given(screen), [0], "the first that may go")
	_press(&"ui_right")
	check_eq(_given(screen), [1], "the stick on: the next one's row")
	var row := screen.find_child("Rows", true, false).get_child(2) as Control
	row.mouse_entered.emit()
	check_eq(_given(screen), [2], "the mouse on a row: that one's")
	screen.point_at(3)
	check_eq(_given(screen), [2], "an empty chamber is no exchange: the row stays")
	return true


func test_the_reorder_says_them_too() -> bool:
	var drum := _drum()
	var screen := ChamberReorderScreen.new()
	add_node(screen)
	screen.show_offer(REORDER_OFFER.new(drum, func(a: int, b: int) -> bool: return drum.swap_chambers(a, b)))
	await frames(2)
	_check_said(screen.get_text(), drum, "the reorder")
	screen.pick(0)
	screen.pick(1)
	check_eq(drum.module_at(0), HELD[1], "control: traded")
	var first := screen.find_child("Rows", true, false).get_child(0).find_child("Title", true, false) as Label
	check_eq(first.text, ModuleDb.get_def(HELD[1]).title, "its row in its new place")
	screen.close()
	return true


func test_a_module_s_card_says_its_chamber() -> bool:
	var drum := _drum()
	var card := {}
	LINES.held_card(card, drum, HELD[1])
	card["place"] = 2
	var screen := CardChoiceScreen.new()
	add_node(screen)
	screen.show_offer(CARD_OFFER.new("", [card] as Array[Dictionary]))
	await frames(2)
	var place := screen.find_child("Place", true, false) as Label
	check(place != null and place.text.replace("\u00a0", " ") == Strings.of(&"CARD_PLACE") % 2, "its chamber on the card")
	check(screen.get_text().contains(Strings.of(&"LEVEL_SHORT") % 3), "and its level")
	return true


## The longest lines at the top level in all the chambers: the exchange and the reorder stand on the 1600 x 900 screen,
## a line in two rows at most.
func test_a_drum_of_the_longest_lines_stands_on_the_screen() -> bool:
	var ids := ModuleDb.augment_actives() + ModuleDb.passive_ids()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return LINES.augment_line(a, 3).length() > LINES.augment_line(b, 3).length())
	var drum := Drum.new()
	drum.setup_augments(ids.slice(0, Drum.CHAMBERS))
	for id in drum.module_ids():
		check(drum.raise_level(id, 2) and drum.raise_level(id, 3), "control: «%s» at level 3" % id)
	var exchange := ChamberChoiceScreen.new()
	add_node(exchange)
	exchange.show_offer(CHAMBER_OFFER.new(ids[Drum.CHAMBERS], drum, [0] as Array[int], true, 0, true))
	var reorder := ChamberReorderScreen.new()
	add_node(reorder)
	reorder.show_offer(REORDER_OFFER.new(drum, func(_a: int, _b: int) -> bool: return true))
	await frames(3)
	for screen: Control in [exchange, reorder]:
		var column := screen.find_child("Column", true, false) as Control
		var least := column.get_combined_minimum_size()
		check(least.x <= 1600.0 and least.y <= 900.0, "%s: %s" % [screen.name, least])
		for line: Label in screen.find_children("Line", "Label", true, false):
			check(line.get_line_count() <= 2, "two rows at most: %s" % line.text)
	reorder.close()
	return true


func test_the_hud_is_off_under_the_circle() -> bool:
	var screen := await _exchange(_drum())
	check(screen.covers(), "the HUD's own drum is not seen under the circle")
	return true
