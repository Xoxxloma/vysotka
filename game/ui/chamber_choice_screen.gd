## The choice of a chamber on the drum's circle (§8б.9, §8як.8): the augmentation chosen on its card goes into
## a chamber the player points at, drawn as the HUD dial draws it (DialChamber); allowed chambers ringed, the
## rest dim. Keys 1-7, arrows/stick + Enter, Esc back when allowed, Space ignored (§10.7, §8б.21). The screen of the
## run's chamber offers (ui/screens.gd, ChamberOffer; the module bought before the climb, §8б.17, too): a chamber puts
## the module in by the offer (put_in), Esc goes back by it (close).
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
const CIRCLE_RADIUS := 170.0
const CHAMBER_RADIUS := 46.0
const NAME_FONT := 15
const CHAMBER_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7]
const CHAMBER_PAD_KEYS: Array[Key] = [KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4, KEY_KP_5, KEY_KP_6, KEY_KP_7]
const COLOR_DIM := Color(0.0, 0.0, 0.0, 0.45)
## The ring round the chambers, and the room between it and a chamber's label.
const RING_RADIUS := CIRCLE_RADIUS + CHAMBER_RADIUS + 26.0
const NAME_GAP := 10.0
const COLOR_ALLOWED := Color(1.0, 1.0, 1.0)
## The HUD dial's chamber, drawn large.
const DialChamber := preload("res://ui/dial_chamber.gd")
const CHAMBER_OFFER := preload("res://run/director/chamber_offer.gd")
## The modules in words by the circle; the room between the two (the circle's names reach over its side).
const MODULE_ROWS := preload("res://ui/module_rows.gd")
const LINES := preload("res://drum/module_lines.gd")
const SIDE_GAP := 70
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
var _circle: Circle
var _title: Label
var _note: Label
var _keys: Label
var _names: Array[Label] = []
## The drum's modules in words, the one being put in over them.
var _rows: MODULE_ROWS
var _taken: VBoxContainer


## The circle itself, drawn: the frames, the rings of the allowed, the dim of the rest.
class Circle:
	extends Control

	var screen: ChamberChoiceScreen

	func _draw() -> void:
		screen.draw_circle_on(self)

	func _gui_input(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			var chamber := screen.chamber_at(click.position)
			if chamber >= 0:
				accept_event()
				screen.choose(chamber)
		elif event is InputEventMouseMotion:
			screen.point_at(screen.chamber_at((event as InputEventMouseMotion).position))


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
		var index := CHAMBER_KEYS.find(key.physical_keycode)
		if index < 0:
			index = CHAMBER_PAD_KEYS.find(key.physical_keycode)
		if index >= 0:
			get_viewport().set_input_as_handled()
			choose(index)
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


## Shows a chamber offer: the circle of its drum for its module, which may go into the chambers it allows; Esc goes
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


## The circle of `drum` for the module `id`: it may go into the chambers `allowed`; `can_back`: Esc goes back to the
## cards; `scrap`: what a replaced one brings; `note`: a line's key in place of the empty/replace one.
func _open(id: StringName, drum: Drum, allowed: Array[int], can_back: bool, scrap: int, note: StringName) -> void:
	_id = id
	_drum = drum
	_allowed = allowed.duplicate()
	_can_back = can_back
	_selected = _allowed[0] if not _allowed.is_empty() else -1
	var def := ModuleDb.get_def(id)
	_title.text = Strings.of(TITLE_FORMAT) % (def.title if def != null else String(id))
	if note != &"":
		_note.text = Strings.of(note)
	else:
		_note.text = Strings.of(NOTE_EMPTY) if drum.has_empty() else Strings.of(NOTE_REPLACE) % scrap
	_keys_count = drum.chamber_count()
	_redraw_keys()
	for chamber in _names.size():
		_names[chamber].visible = chamber < drum.chamber_count()
		if chamber < drum.chamber_count():
			_names[chamber].text = name_of(chamber)
	_rows.show_drum(drum)
	visible = true
	_layout_names()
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


## The chambers it may go into now.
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
	var parts := PackedStringArray([_title.text, _note.text, _keys.text])
	for label in _names:
		if label.visible:
			parts.append(label.text)
	for row in _taken.get_children():
		parts.append((row as MODULE_ROWS.Row).said())
	for chamber in _names.size():
		parts.append(_rows.said(chamber))
	return "\n".join(parts)


## The number and the short name a chamber shows: «3 · пусто», «1 · Импульс».
func name_of(chamber: int) -> String:
	if _drum == null:
		return ""
	var what := tr(&"CHAMBER_EMPTY")
	var def := ModuleDb.get_def(_drum.module_at(chamber))
	if def != null:
		what = def.short
	return "%d · %s" % [chamber + 1, what]


## What `chamber` of `drum` is drawn as here and on the reorder - the HUD dial's kind (§8як.8). No chamber
## holds a trophy (§8яф.2): a boss's trophy has its own slot outside the circle.
static func look_of(drum: Drum, chamber: int) -> StringName:
	return DialChamber.kind_of(drum, chamber)


## The centre of `chamber` in the circle's own space: the first at twelve
## o'clock, the rest clockwise.
func chamber_centre(chamber: int) -> Vector2:
	var count := _drum.chamber_count() if _drum != null else Drum.CHAMBERS
	var angle := -PI / 2.0 + TAU * float(chamber) / float(count)
	return _circle.size * 0.5 + Vector2(cos(angle), sin(angle)) * CIRCLE_RADIUS


## The chamber under `point` (the circle's space), -1 when none.
func chamber_at(point: Vector2) -> int:
	if _drum == null:
		return -1
	for chamber in _drum.chamber_count():
		if point.distance_to(chamber_centre(chamber)) <= CHAMBER_RADIUS:
			return chamber
	return -1


func draw_circle_on(canvas: Control) -> void:
	if _drum == null:
		return
	DialChamber.draw_ring(canvas, canvas.size * 0.5, RING_RADIUS)
	for chamber in _drum.chamber_count():
		var at := chamber_centre(chamber)
		DialChamber.draw(canvas, _drum, chamber, at, CHAMBER_RADIUS, chamber == _drum.hammer)
		if _allowed.has(chamber):
			var width := 6.0 if chamber == _selected else 3.0
			canvas.draw_arc(at, CHAMBER_RADIUS + 7.0, 0.0, TAU, 48, COLOR_ALLOWED, width, true)
		else:
			canvas.draw_circle(at, CHAMBER_RADIUS + 2.0, COLOR_DIM)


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
	_taken.add_child(MODULE_ROWS.alone(card, Strings.of(TAKE)))


func _layout_names() -> void:
	for chamber in _names.size():
		var label := _names[chamber]
		if not label.visible:
			continue
		var middle := _circle.size * 0.5
		var outward := (chamber_centre(chamber) - middle).normalized()
		label.size = label.get_minimum_size()
		# Each over its chamber, the same gap past the ring: by the label's own half along the way out.
		var half := label.size * 0.5
		var reach := RING_RADIUS + NAME_GAP + absf(outward.x) * half.x + absf(outward.y) * half.y
		label.position = middle + outward * reach - half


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
	_circle = Circle.new()
	_circle.name = "Circle"
	_circle.screen = self
	var side := (CIRCLE_RADIUS + CHAMBER_RADIUS + 70.0) * 2.0
	_circle.custom_minimum_size = Vector2(side, side)
	_circle.mouse_filter = Control.MOUSE_FILTER_STOP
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
	for chamber in Drum.CHAMBERS:
		var label := UiStyle.label("", NAME_FONT)
		label.name = "Chamber%d" % (chamber + 1)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_circle.add_child(label)
		_names.append(label)
	_circle.resized.connect(_layout_names)
	_keys = UiStyle.label("", UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	_keys.name = "Keys"
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_keys)
