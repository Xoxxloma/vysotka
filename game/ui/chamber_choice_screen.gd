## The choice of a chamber on the drum's circle (rules §8б.9, task 8): the
## augmentation chosen on its card goes into a chamber the player points at -
## an empty one while there is one, else any but the cursed one, the one it
## replaces going to scrap. The circle as the drum widget draws it, large: the
## frames of the chambers by their kind (CardFrame), the number of each and its
## short name; the chambers the augmentation may go into ringed, the rest dim.
## The game stands still.
##
## Keys: 1-7 a chamber; the arrows (a gamepad's stick) and Enter (its confirm)
## too; Esc back to the cards when the owner allows it; Space does nothing
## (§10.7, §8б.21). A click on a chamber. Knows no director: open() and chosen()
## or back(); it closes itself on either.
class_name ChamberChoiceScreen
extends Control

## A chamber (0..6) was chosen.
signal chosen(chamber: int)
## Esc: back to the cards.
signal back

## The lead: no case to bend - «Куда поставить «Встречный»».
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
## The room between a chamber's edge and its label.
const NAME_GAP := 10.0
const COLOR_ALLOWED := Color(1.0, 1.0, 1.0)
const COLOR_EMPTY := Color(0.42, 0.45, 0.5)
const COLOR_LOCK := Palette.GLITCH_PALE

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


## Rules §8э.3 (task 21): the keys' line by the device of the last input.
var _keys_count: int = 0


func _redraw_keys() -> void:
	if _keys != null:
		_keys.text = UiFocus.with_count(UiFocus.keys(KEYS_TEXT), _keys_count) + (UiFocus.keys(KEYS_BACK_TEXT) if _can_back else "")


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
	# Rules §8э.2 (task 21): B back too.
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		if _can_back:
			go_back()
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


## Shows the circle of `drum` for the augmentation `id`: it may go into the
## chambers `allowed`; `can_back`: Esc goes back to the cards; `scrap`: what a
## replaced one brings; `note`: a line's key in place of the empty/replace one.
func open(id: StringName, drum: Drum, allowed: Array[int], can_back: bool, scrap: int, note: StringName = &"") -> void:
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
	visible = true
	_layout_names()
	_circle.queue_redraw()


func close() -> void:
	visible = false
	_allowed.clear()
	_drum = null


func is_open() -> bool:
	return visible


## The augmentation being put in.
func augment() -> StringName:
	return _id


## The chambers it may go into now.
func allowed() -> Array[int]:
	return _allowed.duplicate()


## Chooses `chamber`: chosen() and the screen closes. False when closed or not allowed.
func choose(chamber: int) -> bool:
	if not visible or not _allowed.has(chamber):
		return false
	close()
	chosen.emit(chamber)
	return true


## Back to the cards (Esc): back() and the screen closes. False when not allowed.
func go_back() -> bool:
	if not visible or not _can_back:
		return false
	close()
	back.emit()
	return true


func get_text() -> String:
	var parts := PackedStringArray([_title.text, _note.text, _keys.text])
	for label in _names:
		if label.visible:
			parts.append(label.text)
	return "\n".join(parts)


## The number and the short name a chamber shows: «3 · пусто», «7 · проклятая».
func name_of(chamber: int) -> String:
	if _drum == null:
		return ""
	var what := tr(&"CHAMBER_EMPTY")
	if chamber == _drum.black_chamber():
		what = tr(&"CHAMBER_SEALED" if _drum.sealed else &"CHAMBER_CURSED")
	else:
		var def := ModuleDb.get_def(_drum.module_at(chamber))
		if def != null:
			what = def.short
	return "%d · %s" % [chamber + 1, what]


## The frame of a chamber of the rewards' drum (as the widget draws it):
## CardFrame.ACTIVE, PASSIVE, ELITE (a trophy, §8щ.4), CURSED, or &"empty" / &"sealed".
static func frame_kind(drum: Drum, chamber: int) -> StringName:
	if chamber == drum.black_chamber():
		return &"sealed" if drum.sealed else CardFrame.CURSED
	if ModuleDb.is_trophy(drum.module_at(chamber)):
		return CardFrame.ELITE
	if drum.is_passive_chamber(chamber):
		return CardFrame.PASSIVE
	return CardFrame.ACTIVE if drum.module_at(chamber) != ModuleDb.NONE else &"empty"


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
	var middle := canvas.size * 0.5
	canvas.draw_arc(middle, CIRCLE_RADIUS + CHAMBER_RADIUS + 18.0, 0.0, TAU, 96, Color(Palette.HERO, 0.5), 4.0, true)
	for chamber in _drum.chamber_count():
		var at := chamber_centre(chamber)
		var kind := frame_kind(_drum, chamber)
		match kind:
			&"empty":
				canvas.draw_circle(at, CHAMBER_RADIUS, COLOR_EMPTY)
			&"sealed":
				CardFrame.draw_frame(canvas, CardFrame.CURSED, at, CHAMBER_RADIUS)
				var body := Rect2(at + Vector2(-0.42, -0.05) * CHAMBER_RADIUS, Vector2(0.84, 0.62) * CHAMBER_RADIUS)
				canvas.draw_rect(body, COLOR_LOCK)
				canvas.draw_arc(at + Vector2(0.0, -0.05) * CHAMBER_RADIUS, 0.28 * CHAMBER_RADIUS, PI, TAU, 16, COLOR_LOCK, 5.0, true)
			_:
				CardFrame.draw_frame(canvas, kind, at, CHAMBER_RADIUS)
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
	_circle.queue_redraw()


func _layout_names() -> void:
	for chamber in _names.size():
		var label := _names[chamber]
		if not label.visible:
			continue
		var at := chamber_centre(chamber)
		var outward := (at - _circle.size * 0.5).normalized()
		label.size = label.get_minimum_size()
		# Out from the chamber by its edge, the gap and the label's own half
		# along the way out: a side label does not cover its chamber.
		var half := label.size * 0.5
		var reach := CHAMBER_RADIUS + NAME_GAP + absf(outward.x) * half.x + absf(outward.y) * half.y
		label.position = at + outward * reach - half


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = UiStyle.COLOR_DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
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
	column.add_child(_circle)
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
