## The choice of a place on the drum's circle (§8б.9, §8як.8): the augmentation chosen on its card goes into a place the
## player points at (DrumCircle: the run's own chamber stands beside, never pointed at); allowed places ringed, the rest
## dim. Number keys, arrows/stick + Enter, Esc back when allowed, Space ignored (§10.7, §8б.21). The screen of the run's
## chamber offers (ui/screens.gd, ChamberOffer): a place puts the module in by the offer (put_in), Esc goes back by it
## (close).
class_name ChamberChoiceScreen
extends OfferScreen

## Kept generic: no case to bend in «Куда поставить «Встречный»».
const TITLE_FORMAT := &"CHAMBER_TITLE"
const NOTE_EMPTY := &"CHAMBER_NOTE_EMPTY"
const NOTE_REPLACE := &"CHAMBER_NOTE_REPLACE"
## The storekeeper's exchange (§8ш.3): the new one in the given-up one's place, nothing for it.
const NOTE_EXCHANGE := &"CHAMBER_NOTE_EXCHANGE"
const KEYS_TEXT := &"CHAMBER_KEYS"
const KEYS_BACK_TEXT := &"CHAMBER_KEYS_BACK"
const DRUM_CIRCLE := preload("res://ui/drum_circle.gd")
const COLOR_DIM := Color(0.0, 0.0, 0.0, 0.45)
## The ring round the places.
const RING_RADIUS := DRUM_CIRCLE.RADIUS + DRUM_CIRCLE.CHAMBER_RADIUS + 26.0
const CIRCLE_TALL := (DRUM_CIRCLE.RADIUS + DRUM_CIRCLE.CHAMBER_RADIUS + 70.0) * 2.0
const COLOR_ALLOWED := Color(1.0, 1.0, 1.0)
## The HUD dial's chamber, drawn large.
const DialChamber := preload("res://ui/dial_chamber.gd")
const CHAMBER_OFFER := preload("res://run/director/chamber_offer.gd")
## The modules in words by the circle; the gap between the two.
const MODULE_ROWS := preload("res://ui/module_rows.gd")
const LINES := preload("res://drum/module_lines.gd")
const SIDE_GAP := 16
const WORDS_GAP := 18
## The tags of the module being put in and of the one its place is taken from.
const TAKE := &"CHAMBER_TAKE"
const GIVE := &"CHAMBER_GIVE"

## The offer shown (null while shut).
var _offer: CHAMBER_OFFER
var _drum: Drum
var _id: StringName = &""
var _allowed: Array[int] = []
var _can_back: bool = false
var _selected: int = -1
var _circle: DRUM_CIRCLE
var _title: Label
var _note: Label
var _keys: Label
## The drum's modules in words, the one being put in over them.
var _rows: MODULE_ROWS
var _taken: VBoxContainer


## §8э.3: the keys' line by the device of the last input.
var _keys_count: int = 0


func _redraw_keys() -> void:
	if _keys != null:
		_keys.text = UiFocus.in_row([UiFocus.with_count(UiFocus.keys(KEYS_TEXT), _keys_count), UiFocus.keys(KEYS_BACK_TEXT) if _can_back else ""])


func _ready() -> void:
	Settings.device_changed.connect(func(_gamepad: bool) -> void: _redraw_keys())
	if name.is_empty() or name.begins_with("@"):
		name = "ChamberChoiceScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	# §8э.2: B goes back too.
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		back()
		return
	var key := event as InputEventKey
	if key != null and key.physical_keycode == KEY_SPACE:
		# Space is the dash, pressed by reflex, and Godot's ui_accept.
		get_viewport().set_input_as_handled()
		return
	if key != null and key.pressed and not key.echo:
		var number := DRUM_CIRCLE.number_key(key)
		if number > 0:
			get_viewport().set_input_as_handled()
			choose(_circle.place_numbered(number))
			return
	if event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"ui_down"):
		get_viewport().set_input_as_handled()
		_step_selection(1)
	elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"ui_up"):
		get_viewport().set_input_as_handled()
		_step_selection(-1)
	elif event.is_action_pressed(&"ui_accept") and _selected >= 0:
		get_viewport().set_input_as_handled()
		choose(_selected)


## Shows a chamber offer: the circle of its drum for its module, which may go into the places it allows; Esc goes
## back where it may; the note says what a replaced one brings, or the storekeeper's exchange. Another kind is not this
## screen's.
func show_offer(offer: Offer) -> bool:
	var shown := offer as CHAMBER_OFFER
	if shown == null or shown.drum == null:
		return false
	_offer = shown
	shown.closed.connect(_on_answered)
	shown.put.connect(_on_answered.unbind(1))
	_open(shown.module, shown.drum, shown.allowed, shown.can_back, shown.scrap, NOTE_EXCHANGE if shown.exchange else &"")
	return true


## The world's words are hidden for its choice; the HUD too (covers): its own drum would lie under the circle.
func mutes_world() -> bool:
	return true


## Its offer answered by someone else, or withdrawn by the run (the choice over by a call, the room gone): shut.
func _on_answered() -> void:
	if _offer != null and _offer.answered() and visible:
		close()


## The circle of `drum` for the module `id`: it may go into the places `allowed`; `can_back`: Esc goes back to the
## cards; `scrap`: what a replaced one brings; `note`: a line's key in place of the empty/replace one.
func _open(id: StringName, drum: Drum, allowed: Array[int], can_back: bool, scrap: int, note: StringName) -> void:
	_id = id
	_drum = drum
	_circle.show_drum(drum)
	var places := _circle.places()
	_allowed = allowed.filter(places.has)
	_can_back = can_back
	_selected = _allowed[0] if not _allowed.is_empty() else -1
	var def := ModuleDb.get_def(id)
	_title.text = Strings.of(TITLE_FORMAT) % (def.title if def != null else String(id))
	if note != &"":
		_note.text = Strings.of(note)
	else:
		_note.text = Strings.of(NOTE_EMPTY) if drum.has_empty() else Strings.of(NOTE_REPLACE) % scrap
	_keys_count = places.size()
	_redraw_keys()
	_rows.show_drum(drum)
	visible = true
	_light()


## Shuts the screen; its offer stays as it is (unanswered).
func close() -> void:
	if visible:
		_shut_hold()
	visible = false
	_allowed.clear()
	_drum = null
	_offer = null


## The augmentation being put in.
func augment() -> StringName:
	return _id


## The places it may go into now.
func allowed() -> Array[int]:
	return _allowed.duplicate()


## Chooses `chamber`: the screen closes, the module put in by its offer. False when closed or not allowed.
func choose(chamber: int) -> bool:
	if not visible or not _allowed.has(chamber):
		return false
	Events.sfx.emit(&"chamber_pick", Vector3.INF)
	var offer := _offer
	close()
	if offer != null:
		offer.put_in(chamber)
	return true


## Back to the cards (Esc): the screen closes, its offer closed. False when not allowed.
## Esc: back to the cards where it may (go_back); else the chamber is to be chosen, the circle stays.
func back() -> void:
	go_back()


func go_back() -> bool:
	if not visible or not _can_back:
		return false
	var offer := _offer
	close()
	if offer != null:
		offer.close()
	return true


func get_text() -> String:
	var parts := PackedStringArray([_title.text, _note.text, _keys.text, _circle.said()])
	for row in _taken.get_children():
		parts.append((row as MODULE_ROWS.Row).said())
	parts.append(_rows.said())
	return "\n".join(parts)


## What `chamber` of `drum` is drawn as here and on the reorder - the HUD dial's kind (§8як.8). No chamber
## holds a trophy (§8яф.2): a boss's trophy has its own slot outside the circle.
static func look_of(drum: Drum, chamber: int) -> StringName:
	return DialChamber.kind_of(drum, chamber)


## What a place on the circle wears: a ring where the module may go, the thick one round the selected, a dim elsewhere.
func _mark_place(place: int, at: Vector2) -> void:
	if _allowed.has(place):
		_circle.draw_arc(at, DRUM_CIRCLE.CHAMBER_RADIUS + 7.0, 0.0, TAU, 48, COLOR_ALLOWED, 6.0 if place == _selected else 3.0, true)
	else:
		_circle.draw_circle(at, DRUM_CIRCLE.CHAMBER_RADIUS + 2.0, COLOR_DIM)


func _step_selection(step: int) -> void:
	if _allowed.is_empty():
		return
	var at := _allowed.find(_selected)
	_selected = _allowed[posmod(at + step, _allowed.size())]
	_light()


## The mouse over `chamber`, on the circle or its row: selected where the module may go, as the stick selects it.
func point_at(chamber: int) -> void:
	if visible and _allowed.has(chamber) and chamber != _selected:
		_selected = chamber
		_light()


## The selected chamber on the circle and its row, tagged when its module goes; the one being put in at its level.
func _light() -> void:
	_show_taken()
	var goes := _drum != null and _selected >= 0 and _drum.module_at(_selected) != ModuleDb.NONE
	_rows.light(_selected, -1, Strings.of(GIVE) if goes else "", _allowed)
	_circle.queue_redraw()


## The row of the one being put in, as it would stand in the selected chamber.
func _show_taken() -> void:
	for child in _taken.get_children():
		_taken.remove_child(child)
		child.queue_free()
	var card := {}
	LINES.placed_card(card, _drum, _id, _selected)
	card["flashed"] = _offer.module_flashed
	_taken.add_child(MODULE_ROWS.alone(card, Strings.of(TAKE)))


func _build_ui() -> void:
	var centre := UiStyle.modal_centre(self)
	var sides := HBoxContainer.new()
	sides.name = "Sides"
	sides.add_theme_constant_override(&"separation", SIDE_GAP)
	sides.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override(&"separation", 14)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(column)
	_title = UiStyle.label("", UiStyle.FONT_TITLE)
	_title.name = "Heading"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)
	_note = UiStyle.label("", UiStyle.FONT_BODY, UiStyle.COLOR_TEXT_DIM)
	_note.name = "Note"
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_note)
	_circle = DRUM_CIRCLE.new(RING_RADIUS, CIRCLE_TALL)
	_circle.marks = _mark_place
	_circle.pointed.connect(point_at)
	_circle.picked.connect(choose)
	column.add_child(sides)
	sides.add_child(_circle)
	var words := VBoxContainer.new()
	words.name = "Words"
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override(&"separation", WORDS_GAP)
	sides.add_child(words)
	_taken = VBoxContainer.new()
	_taken.name = "Taken"
	_taken.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(_taken)
	_rows = MODULE_ROWS.new()
	_rows.name = "Rows"
	_rows.pointed.connect(point_at)
	_rows.picked.connect(choose)
	words.add_child(_rows)
	_keys = UiStyle.label("", UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	_keys.name = "Keys"
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_keys)
