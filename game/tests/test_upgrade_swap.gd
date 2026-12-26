## «Перемена»'s screen (§8л.13, §8э): the upgrades taken as cards in a grid, the one in focus large beside it. However
## many are held, each is reached, seen whole and readable on the screen; the mouse steals nothing; space chooses
## nothing. And the prizes with no card of their own, on the choice of cards.
extends TestCase

const SWAP_OFFER := preload("res://run/director/swap_offer.gd")
const CARD_OFFER := preload("res://run/director/card_offer.gd")
const Pad := preload("res://tests/stubs/pad.gd")
const SCREEN := Vector2i(1600, 900)

var _size_was: Vector2i = Vector2i.ZERO
var _pad: Pad
var _screen: UpgradeSwapScreen
var _offer: SWAP_OFFER


## The screen of the game's own shape (the runner's is square).
func pin() -> void:
	super.pin()
	_size_was = tree.root.size
	tree.root.size = SCREEN
	_pad = Pad.new(tree)


func cleanup() -> void:
	_pad.let_go()
	if _size_was != Vector2i.ZERO:
		tree.root.size = _size_was
	StringsStretch.apply(StringsStretch.NONE)
	Settings.last_device = &"keyboard"
	tree.paused = false
	super()


## The screen open with `count` upgrades of the catalog, held at levels 1-3 by turns.
func _open(count: int) -> void:
	var cards: Array[Dictionary] = []
	for id: StringName in StyleCards.all_ids().slice(0, count):
		var level := mini(cards.size() % 3 + 1, Upgrades.LEVELS.cap(id))
		var card := Upgrades.held_card(id, level)
		card["count"] = level
		cards.append(card)
	check_eq(cards.size(), count, "control: as many upgrades in the catalog")
	if _screen == null or not is_instance_valid(_screen):
		_screen = add_node(UpgradeSwapScreen.new()) as UpgradeSwapScreen
		await frames(1)
	_offer = SWAP_OFFER.new(cards)
	check(_screen.show_offer(_offer), "the offer shown")
	await frames(3)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
	await frames(2)


func _focus() -> Button:
	return tree.root.gui_get_focus_owner() as Button


func _scroll() -> ScrollContainer:
	return _screen.find_child("Scroll", true, false) as ScrollContainer


## The card in focus whole in the grid's sight.
func _in_sight() -> bool:
	return _focus() != null and _scroll().get_global_rect().grow(1.0).encloses(_focus().get_global_rect())


## Every card walked through by `step` (it takes: right, down, left): rightwards along a row, down, back leftwards.
func _walk(step: Callable, what: String) -> void:
	var seen: Array[Button] = [_focus()]
	var way := Vector2.RIGHT
	for i in _offer.cards.size() * 2:
		var before := _focus()
		await step.call(way)
		if _focus() == before:
			await step.call(Vector2.DOWN)
			way = -way
			if _focus() == before:
				break
		if not seen.has(_focus()):
			seen.append(_focus())
		check(_in_sight(), "%s: «%s» seen whole" % [what, _focus().name])
	check_eq(seen.size(), _offer.cards.size(), "%s: every card reached" % what)


func test_any_number_of_cards_within_the_screen_and_each_reached() -> bool:
	for stretch: int in [StringsStretch.NONE, StringsStretch.LONG]:
		StringsStretch.apply(stretch)
		for count: int in [1, 6, 12, 25]:
			await _open(count)
			var what := "%d cards" % count
			var panel := _screen.find_child("Panel", true, false) as Control
			check(_screen.get_viewport_rect().encloses(panel.get_global_rect()), "%s: the panel on the screen: %s" % [what, panel.get_global_rect()])
			check_eq(_focus(), _screen.row(_offer.ids[0]), "%s: the first in focus" % what)
			check_eq(_scroll().get_v_scroll_bar().is_visible_in_tree(), count > 12, "%s: its bar only where the cards do not fit" % what)
			await _walk(func(way: Vector2) -> void: await _key({Vector2.RIGHT: KEY_D, Vector2.LEFT: KEY_A, Vector2.DOWN: KEY_S}[way] as Key), "%s, W/A/S/D" % what)
			_screen.close()
	return true


func test_the_arrows_and_the_stick_go_as_the_letters() -> bool:
	await _open(25)
	await _walk(func(way: Vector2) -> void: await _key({Vector2.RIGHT: KEY_RIGHT, Vector2.LEFT: KEY_LEFT, Vector2.DOWN: KEY_DOWN}[way] as Key), "the arrows")
	_screen.close()
	await _open(25)
	await _walk(func(way: Vector2) -> void: await _pad.flick(way), "the stick")
	return true


## What the card in focus is: its name, its level, its line of effect - large beside the grid.
func test_the_card_in_focus_is_read() -> bool:
	await _open(6)
	var detail := _screen.find_child("Detail", true, false) as Control
	for card in _offer.cards:
		var id: StringName = card["id"]
		_screen.row(id).grab_focus()
		await frames(1)
		var said := PackedStringArray()
		for label: Label in detail.find_children("*", "Label", true, false):
			if label.is_visible_in_tree():
				said.append(label.text)
		var text := " ".join(said).replace(CardChoiceScreen.NBSP, " ")
		var title: String = card["title"]
		var line: String = card["line"]
		check(text.contains(title), "«%s»: its name" % title)
		check(text.contains(line), "«%s»: its line: %s" % [title, text])
		check((_screen.row(id).find_child("Name", true, false) as Label).text == title, "«%s»: its name on the small card" % title)
		check(_screen.get_viewport_rect().encloses((detail.get_child(0) as Control).get_global_rect()), "«%s»: whole on the screen" % title)
	return true


func _mouse(at: Vector2, relative: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	motion.relative = relative
	tree.root.push_input(motion, true)


func test_the_mouse_takes_the_focus_by_its_own_move_and_never_from_the_stick() -> bool:
	await _open(6)
	var first := _screen.row(_offer.ids[0])
	var third := _screen.row(_offer.ids[2])
	var over := third.get_global_rect().get_center()
	_mouse(over, Vector2.ZERO)
	await frames(1)
	check_eq(_focus(), first, "a mouse that lies still takes nothing")
	_mouse(over, Vector2(2.0, 0.0))
	await frames(1)
	check_eq(_focus(), third, "moved over a card: that one")
	await _pad.flick(Vector2.LEFT)
	var by_stick := _focus()
	check(by_stick != third, "control: the stick's own step")
	Settings.last_device = &"gamepad"
	_mouse(over, Vector2(2.0, 0.0))
	await frames(1)
	check_eq(_focus(), by_stick, "§8э.2 nothing from the stick")
	return true


func test_the_wheel_scrolls_and_the_keys_that_answer() -> bool:
	await _open(25)
	var answers: Array[StringName] = []
	_offer.chosen.connect(func(id: StringName) -> void: answers.append(id))
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	wheel.factor = 1.0
	wheel.position = _scroll().get_global_rect().get_center()
	wheel.global_position = wheel.position
	tree.root.push_input(wheel, true)
	await frames(1)
	check(_scroll().scroll_vertical > 0, "the wheel scrolls the grid")
	await _key(KEY_SPACE)
	check(_screen.is_open() and answers.is_empty(), "space chooses nothing")
	await _key(KEY_ESCAPE)
	check(not _screen.is_open() and answers.is_empty() and _offer.answered(), "Esc: shut with no swap")
	await _open(6)
	var second := _offer.ids[1]
	_offer.chosen.connect(func(id: StringName) -> void: answers.append(id))
	await _key(KEY_D)
	await _key(KEY_ENTER)
	check_eq(answers, [second] as Array[StringName], "D, Enter: the second one goes")
	return true


## A prize that is a number: its sign on a plate, its name, its number; another's card beside it as ever.
func test_a_prize_with_no_card_of_its_own_has_a_plate() -> bool:
	var choice := add_node(CardChoiceScreen.new()) as CardChoiceScreen
	await frames(1)
	var card := Upgrades.held_card(&"karepin", 1)
	choice.show_offer(CARD_OFFER.new("Что?", [{"id": &"scrap", "title": "Лом", "line": "+40 лома", "sign": &"scrap"},
		{"id": &"health", "title": "Здоровье", "line": "+40 здоровья", "sign": &"health"}, card] as Array[Dictionary]))
	await frames(2)
	for index in 2:
		var button := choice.card_button(index)
		var mark := button.find_child("Sign", true, false) as TextureRect
		check(mark != null and mark.is_visible_in_tree() and mark.texture != null, "card %d: its sign" % index)
	check(choice.card_button(2).find_child("Sign", true, false) == null and choice.card_poster(2) != null, "an upgrade: its poster")
	check(choice.get_text().contains("+40"), "the number said")
	return true
