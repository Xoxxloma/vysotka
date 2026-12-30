## The drum drawn large on a screen (the choice of a place §8б.9, «Перестановка» §8м.3): the places for the chamber's
## passives (Drum.slots) round a circle, the first right of twelve o'clock, on clockwise, each with its number and what
## stands in it; the run's own chamber (rules §8яяг) beside the circle in a round of its own, as the HUD has it: it is in
## none of the places, nothing here points at it. The chambers are the HUD dial's (DialChamber); what a place is marked
## with is the screen's (marks). No class_name: preload("res://ui/drum_circle.gd").
extends Control

## The mouse moved over a place (-1: over none); a place was clicked.
signal pointed(place: int)
signal picked(place: int)

const DIAL_CHAMBER := preload("res://ui/dial_chamber.gd")
const RADIUS := 170.0
const CHAMBER_RADIUS := 46.0
## The run's own chamber from the circle's middle: right of it, low, as on the HUD.
const OWN_AT := Vector2(270.0, 166.0)
const NAME_FONT := 15
const NAME_GAP := 10.0
## The room for the longest name beside the ring.
const NAME_ROOM := 132.0
const KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]
const PAD_KEYS: Array[Key] = [KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4, KEY_KP_5, KEY_KP_6, KEY_KP_7, KEY_KP_8, KEY_KP_9]

## The screen's marks over a place drawn: Callable(place: int, at: Vector2).
var marks: Callable
var _drum: Drum
## The places, in order (Drum.slots).
var _places: Array[int] = []
## The ring round the places; their names stand past it.
var _ring: float
var _names: Array[Label] = []
var _own_name: Label


func _init(ring: float, tall: float) -> void:
	_ring = ring
	name = "Circle"
	custom_minimum_size = Vector2((ring + NAME_GAP + NAME_ROOM) * 2.0, tall)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_own_name = _name_label("Own")
	resized.connect(_lay_names)


## Shows `drum` as it holds now; null: nothing.
func show_drum(drum: Drum) -> void:
	_drum = drum
	_places.clear()
	if drum != null:
		for slot in drum.slots():
			_places.append(slot.place)
	while _names.size() < _places.size():
		_names.append(_name_label("Chamber%d" % (_names.size() + 1)))
	for index in _names.size():
		_names[index].visible = index < _places.size()
		_names[index].text = name_of(_places[index]) if index < _places.size() else ""
	_own_name.visible = _has_own()
	_own_name.text = _word_of(drum.own_chamber()) if _has_own() else ""
	_lay_names()
	queue_redraw()


## The places, in order.
func places() -> Array[int]:
	return _places.duplicate()


## The number of `place` as the player counts them, from 1; 0 for none of the places.
func number_of(place: int) -> int:
	return _places.find(place) + 1


## The number key of `event`, from 1; 0 for another key.
static func number_key(event: InputEventKey) -> int:
	return maxi(KEYS.find(event.physical_keycode), PAD_KEYS.find(event.physical_keycode)) + 1


## The place with `number` (from 1), -1 when the drum has none.
func place_numbered(number: int) -> int:
	return _places[number - 1] if number >= 1 and number <= _places.size() else -1


## The number and the short name of `place`: «3 · Эхо», «4 · пусто»; "" for none of the places.
func name_of(place: int) -> String:
	if not _places.has(place):
		return ""
	return "%d · %s" % [number_of(place), _word_of(_drum.module_at(place))]


## The names on the screen, a line each.
func said() -> String:
	var parts := PackedStringArray()
	for label in _names:
		if label.visible:
			parts.append(label.text)
	if _own_name.visible:
		parts.append(_own_name.text)
	return "\n".join(parts)


## The middle of `place` in this control's own space.
func centre_of(place: int) -> Vector2:
	return size * 0.5 + _way_to(place) * RADIUS


## The place under `point` (this control's space), -1 when none.
func place_at(point: Vector2) -> int:
	for place in _places:
		if point.distance_to(centre_of(place)) <= CHAMBER_RADIUS:
			return place
	return -1


func _way_to(place: int) -> Vector2:
	return Vector2.from_angle(-PI * 0.5 + TAU * (float(_places.find(place)) + 0.5) / float(_places.size()))


func _has_own() -> bool:
	return _drum != null and _drum.own_chamber() != ModuleDb.NONE


static func _word_of(module: StringName) -> String:
	var def := ModuleDb.get_def(module)
	return def.short if def != null else Strings.of(&"CHAMBER_EMPTY")


func _name_label(node_name: String) -> Label:
	var label := UiStyle.label("", NAME_FONT)
	label.name = node_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


## Each name out past its place, the same gap from the circle: by the label's own half along the way out. The own
## chamber's under its round.
func _lay_names() -> void:
	for index in _places.size():
		var label := _names[index]
		label.size = label.get_minimum_size()
		var out := _way_to(_places[index])
		var half := label.size * 0.5
		var reach := _ring + NAME_GAP + absf(out.x) * half.x + absf(out.y) * half.y
		label.position = size * 0.5 + out * reach - half
	_own_name.size = _own_name.get_minimum_size()
	_own_name.position = size * 0.5 + OWN_AT + Vector2(-_own_name.size.x * 0.5, CHAMBER_RADIUS + NAME_GAP)


func _draw() -> void:
	if _drum == null:
		return
	DIAL_CHAMBER.draw_ring(self, size * 0.5, _ring)
	for place in _places:
		var at := centre_of(place)
		DIAL_CHAMBER.draw(self, _drum, place, at, CHAMBER_RADIUS, false)
		if marks.is_valid():
			marks.call(place, at)
	if _has_own():
		DIAL_CHAMBER.draw(self, _drum, Drum.OWN, size * 0.5 + OWN_AT, CHAMBER_RADIUS, false)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		var place := place_at(click.position)
		if place >= 0:
			accept_event()
			picked.emit(place)
	elif event is InputEventMouseMotion:
		pointed.emit(place_at((event as InputEventMouseMotion).position))
