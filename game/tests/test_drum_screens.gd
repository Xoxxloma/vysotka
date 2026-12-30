## Rules §8яяг.2: the run's own chamber stands apart from the drum on every screen that shows it - the choice of a place,
## «Перестановка», the pause's «Прокачка» -, the places are its passives' alone, as many as Drum.slots() says: the numbers,
## the arrows and the mouse go over them and never onto the chamber.
extends TestCase

const PLACE_KEYS := preload("res://tests/stubs/place_keys.gd")
const DirectorStub := preload("res://tests/stubs/director_stub.gd")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const CHAMBER_OFFER := preload("res://run/director/chamber_offer.gd")
const REORDER_OFFER := preload("res://run/director/reorder_offer.gd")
const BUILD := preload("res://ui/pause_build_screen.gd")
const CIRCLE := preload("res://ui/drum_circle.gd")
const LEVEL := preload("res://ui/card_level.gd")
const OWN := &"rail"
## The chamber's passives with the longest names.
const HELD: Array[StringName] = [&"rail_refund", &"rail_prey", &"rail_back", &"rail_burn", &"rail_mark", &"rail_strike"]
const COMES := &"rail_hold"
const COUNTS: Array[int] = [Drum.CHAMBERS]
const SCREEN := Vector2i(1600, 900)

var _root_size := Vector2i.ZERO


func cleanup() -> void:
	if tree != null:
		tree.paused = false
		if _root_size != Vector2i.ZERO:
			tree.root.size = _root_size
	super()


## `drum` with OWN and `count` places, `held` of them taken.
func _lay(drum: Drum, count: int, held: int) -> void:
	drum.setup_augments(OWN, HELD.slice(0, held))
	check_eq(drum.slots().size(), count, "control: its places")
	drum.raise_level(OWN, 2)
	check(drum.own_chamber() == OWN and not PLACE_KEYS.places(drum).has(Drum.OWN), "control: «%s» in none of the places" % OWN)


func _drum(count: int, held: int) -> Drum:
	var drum := Drum.new()
	_lay(drum, count, held)
	return drum


func _wide() -> void:
	_root_size = tree.root.size
	tree.root.size = SCREEN


func _push(event: InputEvent) -> void:
	tree.root.push_input(event)


func _action(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_push(event)


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	_push(event)


## A click `at` from the middle of `screen`'s circle.
func _click(screen: Control, at: Vector2) -> void:
	var circle := screen.find_child("Circle", true, false) as Control
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = circle.get_global_rect().get_center() + at
	event.global_position = event.position
	_push(event)


func _choice(drum: Drum, allowed: Array[int], put: Array[int]) -> ChamberChoiceScreen:
	var offer := CHAMBER_OFFER.new(COMES, drum, allowed, true, 0)
	offer.put.connect(func(place: int) -> void: put.append(place))
	var screen := ChamberChoiceScreen.new()
	add_node(screen)
	screen.show_offer(offer)
	return screen


func test_every_place_is_chosen_by_its_number() -> bool:
	for count in COUNTS:
		var drum := _drum(count, count)
		var places := PLACE_KEYS.places(drum)
		for index in places.size():
			var put: Array[int] = []
			var screen := _choice(drum, places, put)
			await frames(1)
			_key(KEY_0)
			_key((KEY_1 + places.size()) as Key)
			check(screen.is_open() and put.is_empty(), "%d places: a number of no place does nothing" % places.size())
			check_eq(Drum.Slot.number_of(places[index]), index + 1, "a resident's card and the record count it the same")
			_key((KEY_1 + index) as Key)
			check_eq(put, [places[index]] as Array[int], "%d places: %d is the one with that number" % [places.size(), index + 1])
	return true


func test_the_arrows_go_round_the_places_alone() -> bool:
	for count in COUNTS:
		var drum := _drum(count, count)
		var places := PLACE_KEYS.places(drum)
		var reorder := ChamberReorderScreen.new()
		add_node(reorder)
		reorder.show_offer(REORDER_OFFER.new(drum, func(a: int, b: int) -> bool: return drum.swap_chambers(a, b)))
		await frames(1)
		var seen: Array[int] = []
		for step in places.size():
			seen.append(reorder.cursor())
			_action(&"ui_right")
		check_eq(seen, places, "each place in turn")
		check_eq(reorder.cursor(), places[0], "and the first again")
		check(not reorder.can_pick(Drum.OWN), "the run's own chamber does not move")
		_click(reorder, CIRCLE.OWN_AT)
		check_eq(reorder.picked(), -1, "a click on it marks nothing")
		reorder.close()
	return true


## An offer that names the chamber's place too leaves it out: only the places are pointed at.
func test_the_chamber_is_no_choice() -> bool:
	var drum := _drum(Drum.CHAMBERS, Drum.CHAMBERS)
	var places := PLACE_KEYS.places(drum)
	var put: Array[int] = []
	var screen := _choice(drum, [Drum.OWN] as Array[int] + places, put)
	await frames(2)
	check_eq(screen.allowed(), places, "the places alone")
	_click(screen, CIRCLE.OWN_AT)
	check(screen.is_open() and not screen.choose(Drum.OWN) and put.is_empty(), "nothing goes into the run's own chamber")
	check(screen.get_text().contains(ModuleDb.get_def(OWN).title), "it is told with the rest")
	check_eq(LEVEL.chamber_level(drum, Drum.OWN), drum.own_level(), "its own level")
	return true


## The longest names and lines stand on the screen, clear of one another.
func test_the_names_stand_on_the_screen() -> bool:
	_wide()
	for count in COUNTS:
		var drum := _drum(count, count)
		var put: Array[int] = []
		var choice := _choice(drum, PLACE_KEYS.places(drum), put)
		var reorder := ChamberReorderScreen.new()
		add_node(reorder)
		reorder.show_offer(REORDER_OFFER.new(drum, func(_a: int, _b: int) -> bool: return true))
		await frames(3)
		for screen: Control in [choice, reorder]:
			var rows := (screen.find_child("Rows", true, false) as Control).get_global_rect()
			var view := Rect2(Vector2.ZERO, Vector2(SCREEN))
			check(view.encloses(rows), "%s, %d places: the rows on the screen: %s" % [screen.name, count, rows])
			var names := screen.find_child("Circle", true, false).find_children("*", "Label", true, false).filter(func(label: Label) -> bool: return label.visible)
			check_eq(names.size(), drum.slots().size() + 1, "a name a place, the chamber's own")
			var rects: Array[Rect2] = []
			for label: Label in names:
				var rect := label.get_global_rect()
				check(view.encloses(rect) and not rect.intersects(rows), "%s: «%s» whole: %s" % [screen.name, label.text, rect])
				check(not rects.any(func(other: Rect2) -> bool: return other.intersects(rect)), "%s: «%s» apart from the others" % [screen.name, label.text])
				rects.append(rect)
		choice.close()
		reorder.close()
	return true


## The pause: the chamber in a group of its own, first; the places after it; all of it on the screen.
func test_the_pause_has_the_chamber_apart() -> bool:
	_wide()
	for count in COUNTS:
		var controller := DrumController.new()
		add_node(controller)
		LoopDrum.start(controller)
		_lay(controller.drum, count, count - 1)
		var director := DirectorStub.new()
		add_node(director)
		var screen: BUILD = BUILD.new()
		add_node(screen)
		screen.refresh(director, controller)
		screen.open()
		await frames(3)
		var expected: Array = [OWN]
		for slot in controller.drum.slots():
			expected.append(slot.module)
		check_eq(screen.chambers().map(func(row: Array) -> StringName: return row[1]), expected, "the chamber, then the places")
		check_eq(screen.find_child("Own", true, false).get_child_count(), 1, "the chamber in its own group")
		check_eq(screen.find_child("Drum", true, false).get_child_count(), controller.drum.slots().size(), "the places in the drum's")
		var panel := (screen.find_child("Panel", true, false) as Control).get_global_rect()
		check(Rect2(Vector2.ZERO, Vector2(SCREEN)).encloses(panel), "%d places: the panel on the screen: %s" % [count, panel])
		screen.close()
	return true
