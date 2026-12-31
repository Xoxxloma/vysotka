## Flashed cards of the drum on the screens: a card of the choice that is flashed wears the static and says what it adds
## to a shot's psychosis, its text the clean one's; the circle of places says the same of the one put in; the dial marks
## each place that was taken flashed, with no word; the pause says the price of each and the whole drum's.
extends TestCase

const DirectorStub := preload("res://tests/stubs/director_stub.gd")
const REWARD := preload("res://run/director/reward_cards.gd")
const CHAMBER_OFFER := preload("res://run/director/chamber_offer.gd")
const BUILD := preload("res://ui/pause_build_screen.gd")
const STATIC := preload("res://art/static_look.gd")
const OWN := &"rail"
const SCREEN := Vector2i(1600, 900)

var _root_size := Vector2i.ZERO


func cleanup() -> void:
	if _root_size != Vector2i.ZERO:
		tree.root.size = _root_size
	super()


func _wide() -> void:
	_root_size = tree.root.size
	tree.root.size = SCREEN


## What a card's or a drum's line says of `takings` flashed ones.
func _price(takings: int) -> String:
	return Strings.decimal(PsychosisLoop.tuned(&"psychosis/flash_shot") * takings)


## The choice of `ids` for `drum`, those in `flashed` flashed.
func _choice(drum: Drum, ids: Array[StringName], flashed: Array[StringName]) -> CardChoiceScreen:
	var offer := REWARD.augments(RunState.new(), drum, ids, &"", false)
	for card in offer.cards:
		if flashed.has(card["id"]):
			card["flashed"] = true
	var screen := CardChoiceScreen.new()
	add_node(screen)
	screen.show_offer(offer)
	return screen


func _label(under: Node, node_name: String) -> Label:
	return under.find_child(node_name, true, false) as Label


func test_a_flashed_card_of_the_choice() -> bool:
	_wide()
	var ids := ModuleDb.own_passives(OWN)
	var drum := Drum.new()
	drum.setup_augments(OWN, ids.slice(0, 1))
	drum.level_cap = 2
	var shown := ids.slice(0, 3)
	var clean := _choice(drum, shown, [])
	var mixed := _choice(drum, shown, [ids[0], ids[2]])
	await frames(2)
	for index in shown.size():
		var card := mixed.card_button(index)
		var tag := _label(card, "Flashed")
		var flashed := index != 1
		check_eq(tag != null, flashed, "card %d: the price's line on a flashed one alone, a level up too" % index)
		check_eq(mixed.card_frame(index).overclocked, flashed, "card %d: its frame in the static's ring" % index)
		check_eq(STATIC.wears(card), flashed, "card %d: its box rimmed with static" % index)
		if tag != null:
			check(tag.text.contains(_price(1)), "card %d says the price of one taking: %s" % [index, tag.text])
			check_eq(tag.get_line_count(), 1, "in one line")
		check_eq(_label(card, "Line").text, _label(clean.card_button(index), "Line").text, "card %d: its text the clean one's" % index)
	return true


## The longest of them too: every passive of every chamber, new, a level up and for a full drum.
func test_the_price_fits_every_card() -> bool:
	_wide()
	var over: Array[String] = []
	for own in ModuleDb.start_chambers():
		var ids := ModuleDb.own_passives(own)
		for id in ids:
			var others := ids.filter(func(other: StringName) -> bool: return other != id)
			for held: Array[StringName] in [[] as Array[StringName], [id] as Array[StringName], others.slice(0, Drum.CHAMBERS)]:
				var drum := Drum.new()
				drum.setup_augments(own, held)
				drum.level_cap = 2
				var screen := _choice(drum, [id] as Array[StringName], [id] as Array[StringName])
				await frames(1)
				var card := screen.card_button(0)
				var column := card.get_child(0) as Control
				var room := card.size.y - CardChoiceScreen.CARD_MARGIN - CardChoiceScreen.CARD_MARGIN_BOTTOM
				if column.get_combined_minimum_size().y > room:
					over.append("%s of %d held: %.0f in %.0f" % [id, held.size(), column.get_combined_minimum_size().y, room])
				screen.queue_free()
	check_eq(over, [] as Array[String], "every flashed card's lines inside it")
	return true


## The circle where `id` goes into `drum`, its card flashed or clean.
func _circle(drum: Drum, id: StringName, flashed: bool) -> ChamberChoiceScreen:
	var offer := CHAMBER_OFFER.new(id, drum, [0] as Array[int], true, 0)
	offer.module_flashed = flashed
	var screen := ChamberChoiceScreen.new()
	add_node(screen)
	screen.show_offer(offer)
	return screen


## Every passive coming into a full drum in place of one of level 2 - the longest words of its level.
func test_the_circle_of_places_marks_the_one_put_in() -> bool:
	_wide()
	for own in ModuleDb.start_chambers():
		var ids := ModuleDb.own_passives(own)
		for id in ids:
			var drum := Drum.new()
			drum.level_cap = 2
			drum.setup_augments(own, ids.filter(func(other: StringName) -> bool: return other != id).slice(0, Drum.CHAMBERS))
			check(drum.raise_level(drum.module_at(0), 2), "control: the one replaced at level 2")
			var clean := _circle(drum, id, false)
			var flashed := _circle(drum, id, true)
			await frames(2)
			var row := flashed.find_child("Taken", true, false).get_child(0) as Control
			var clean_row := clean.find_child("Taken", true, false).get_child(0) as Control
			var tag := _label(row, "Flashed")
			check(tag != null and tag.text.contains(_price(1)), "%s: the price of one taking" % id)
			check(_label(clean, "Flashed") == null and not STATIC.wears(clean_row), "%s clean: no mark" % id)
			check(STATIC.wears(row), "%s: its row rimmed with static" % id)
			check_eq(row.size, clean_row.size, "%s: its row as large as the clean one's" % id)
			clean.close()
			flashed.close()
	return true


func test_the_dial_marks_the_place() -> bool:
	var ids := ModuleDb.own_passives(OWN)
	var controller := DrumController.new()
	add_node(controller)
	controller.setup(RandomNumberGenerator.new())
	var drum := controller.drum
	drum.setup_augments(OWN, ids.slice(0, 2))
	var widget := DrumWidget.new()
	add_node(widget)
	widget.size = Vector2(164.0, 164.0)
	widget.bind(controller)
	await frames(2)
	check(not STATIC.wears(widget) and not widget.own.is_overclocked(), "a clean drum: no static")
	var words := widget.line_text()
	drum.flash(ids[1])
	Events.drum_changed.emit()
	await frames(2)
	check(STATIC.wears(widget), "a flashed passive's place in static")
	check(not widget.own.is_overclocked(), "the run's chamber is clean")
	drum.flash(OWN)
	Events.drum_changed.emit()
	await frames(2)
	check(widget.own.is_overclocked(), "the run's chamber flashed: its edge")
	check_eq(widget.line_text(), words, "no word of it on the dial")
	return true


func test_the_pause_says_the_prices() -> bool:
	_wide()
	var ids := ModuleDb.own_passives(OWN)
	var controller := DrumController.new()
	add_node(controller)
	controller.setup(RandomNumberGenerator.new())
	var drum := controller.drum
	drum.setup_augments(OWN, ids.slice(0, 2))
	var director := DirectorStub.new()
	add_node(director)
	var screen: BUILD = BUILD.new()
	add_node(screen)
	screen.refresh(director, controller)
	screen.open()
	check(not _label(screen, "ShotPrice").is_visible_in_tree(), "a clean drum: no price by its heading")
	check(_label(screen, "Flashed") == null, "nor on a card")
	drum.flash(ids[0])
	drum.flash(ids[0])
	drum.flash(OWN)
	screen.refresh(director, controller)
	await frames(2)
	var total := _label(screen, "ShotPrice")
	check(total.is_visible_in_tree() and total.text.contains(Strings.decimal(controller.flash_price())), "the whole drum's: %s" % total.text)
	var held: Array[int] = [1, 2, 0]
	for number in held.size():
		var cell_name := "Chamber_%d" % number
		var cell := screen.find_child(cell_name, true, false) as Button
		var takings := held[number]
		check_eq(STATIC.wears(cell), takings > 0, "%s in static" % cell_name)
		cell.grab_focus()
		await frames(2)
		var tag := _label(screen, "Flashed")
		check_eq(tag != null, takings > 0, "%s: its price in the large view" % cell_name)
		if tag != null:
			check(tag.text.contains(_price(takings)), "%s: all its takings together: %s" % [cell_name, tag.text])
	screen.close()
	return true
