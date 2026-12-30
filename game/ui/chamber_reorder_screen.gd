## «Перестановка» (§8м.3, the engineer's lasting purchase): in a rest room, pick two places on the drum's circle
## (DrumCircle: the run's own chamber stands beside and stays) and they trade what they hold, as often as wanted. Tree
## paused. Number keys, arrows/cross/stick + Enter or A, Esc/B/Start unmark then shut. The screen of the run's reorder offer
## (ui/screens.gd): its trades go by the offer, its shutting closes the offer (the run settles the hammer, §8м.3).
class_name ChamberReorderScreen
extends OfferScreen

## §8э.3: the device of an input event (the keys' line follows it).
const GROUP := &"chamber_reorder"
const TITLE := &"REORDER_TITLE"
const SUBTITLE := &"REORDER_SUBTITLE"
const NOTE := &"REORDER_NOTE"
const NOTE_WIDTH := 1400.0
const KEYS := &"REORDER_KEYS"
const KEYS_PICKED := &"REORDER_KEYS_PICKED"
const DRUM_CIRCLE := preload("res://ui/drum_circle.gd")
## The ring round the places, the circle a little tighter than the choice's: the keys stay clear of the HUD's hint at the
## bottom of 900 px.
const RING_RADIUS := DRUM_CIRCLE.RADIUS + DRUM_CIRCLE.CHAMBER_RADIUS + 18.0
const CIRCLE_TALL := (DRUM_CIRCLE.RADIUS + DRUM_CIRCLE.CHAMBER_RADIUS + 48.0) * 2.0
const REORDER_OFFER := preload("res://run/director/reorder_offer.gd")
## The modules in words by the circle, as the choice of a chamber has them.
const MODULE_ROWS := preload("res://ui/module_rows.gd")
## The cursor's ring: white, as the choice of a chamber rings what may be chosen.
const COLOR_CURSOR := Color(1.0, 1.0, 1.0)
## The place picked first: the interface's ochre (art bible §2: the three's gold is theirs alone).
const COLOR_PICKED := Palette.UI_HEAD

var _drum: Drum
## The offer shown (null while shut): its drum, its trades.
var _offer: REORDER_OFFER
var _cursor: int = -1
var _picked: int = -1
var _frozen_before: bool = false
var _circle: DRUM_CIRCLE
var _keys: Label
var _rows: MODULE_ROWS


func _ready() -> void:
	if name.is_empty() or name.begins_with("@"):
		name = "ChamberReorderScreen"
	add_to_group(GROUP)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	Settings.device_changed.connect(_refresh_keys.unbind(1))


func _input(event: InputEvent) -> void:
	if not visible:
		return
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
			pick(_circle.place_numbered(number))
			return
		# W/A back round the circle, S/D on (the arrows and the cross below).
		if key.physical_keycode == KEY_W or key.physical_keycode == KEY_A:
			get_viewport().set_input_as_handled()
			_step_cursor(-1)
			return
		if key.physical_keycode == KEY_S or key.physical_keycode == KEY_D:
			get_viewport().set_input_as_handled()
			_step_cursor(1)
			return
	if event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"ui_down"):
		get_viewport().set_input_as_handled()
		_step_cursor(1)
	elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"ui_up"):
		get_viewport().set_input_as_handled()
		_step_cursor(-1)
	elif event.is_action_pressed(&"ui_accept") and _cursor >= 0:
		get_viewport().set_input_as_handled()
		pick(_cursor)


## Shows the reorder offer's circle (its drum); another kind is not this screen's.
func show_offer(offer: Offer) -> bool:
	var reorder := offer as REORDER_OFFER
	if reorder == null or reorder.drum == null:
		return false
	if not visible:
		_frozen_before = get_tree().paused
	_drum = reorder.drum
	_offer = reorder
	_picked = -1
	_circle.show_drum(_drum)
	_cursor = _circle.place_numbered(1)
	visible = true
	get_tree().paused = true
	refresh()
	return true


## Rereads the drum: the names, the frames, the keys.
func refresh() -> void:
	if _drum == null:
		return
	_circle.show_drum(_drum)
	_refresh_keys()
	_rows.show_drum(_drum)
	_light()


## Shuts the screen: its offer closed (the run settles the hammer, §8м.3).
func close() -> void:
	if not visible:
		return
	visible = false
	_picked = -1
	_drum = null
	var offer := _offer
	_offer = null
	get_tree().paused = _frozen_before
	_frozen_before = false
	_shut_hold()
	if offer != null:
		offer.close()


## Esc: the mark off; with none, the screen shut.
func back() -> void:
	if not visible:
		return
	if _picked >= 0:
		_picked = -1
		refresh()
	else:
		close()


## The place picked first (Drum's), -1 with none.
func picked() -> int:
	return _picked


## The place under the cursor (Drum's), -1 with none.
func cursor() -> int:
	return _cursor


## True when `chamber` may be picked: a place for a passive, never the run's own chamber's.
func can_pick(chamber: int) -> bool:
	return _drum != null and _circle.places().has(chamber)


## What a key, a click or Enter on `chamber` does: the first marks it, a second
## one trades places with it (the offer's trade), the same one again takes the
## mark off. False when nothing happened (closed or the trade refused).
func pick(chamber: int) -> bool:
	if not visible or not can_pick(chamber):
		return false
	_cursor = chamber
	if _picked < 0:
		_picked = chamber
		refresh()
		return true
	if _picked == chamber:
		_picked = -1
		refresh()
		return true
	var first := _picked
	_picked = -1
	var done := _offer != null and _offer.trade(first, chamber)
	if done:
		Events.sfx.emit(&"chamber_swap", Vector3.INF)
	refresh()
	return done


func get_text() -> String:
	var parts := PackedStringArray([Strings.of(TITLE), Strings.of(SUBTITLE), Strings.of(NOTE), _keys.text, _circle.said(), _rows.said()])
	return "\n".join(parts)


## What a place on the circle wears: the cursor's ring, the ochre one of the place picked first.
func _mark_place(place: int, at: Vector2) -> void:
	if place == _picked:
		_circle.draw_arc(at, DRUM_CIRCLE.CHAMBER_RADIUS + 8.0, 0.0, TAU, 48, COLOR_PICKED, 7.0, true)
	if place == _cursor:
		_circle.draw_arc(at, DRUM_CIRCLE.CHAMBER_RADIUS + (17.0 if place == _picked else 7.0), 0.0, TAU, 48, COLOR_CURSOR, 3.0, true)


func _step_cursor(step: int) -> void:
	if _drum == null:
		return
	var places := _circle.places()
	_cursor = places[posmod(places.find(_cursor) + step, places.size())]
	_light()


## The mouse over `chamber`, on the circle or its row: the cursor there, as the stick brings it.
func point_at(chamber: int) -> void:
	if visible and can_pick(chamber) and chamber != _cursor:
		_cursor = chamber
		_light()


## The cursor and the chamber picked first, on the circle and their rows.
func _light() -> void:
	_rows.light(_cursor, _picked)
	_circle.queue_redraw()


func _refresh_keys() -> void:
	_keys.text = UiFocus.with_count(UiFocus.keys(KEYS_PICKED if _picked >= 0 else KEYS), _circle.places().size())


func _build_ui() -> void:
	var centre := UiStyle.modal_centre(self)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override(&"separation", 10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(column)
	var title := UiStyle.label(Strings.of(TITLE), UiStyle.FONT_TITLE, Palette.UI_HEAD)
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var subtitle := UiStyle.label(Strings.of(SUBTITLE), UiStyle.FONT_BODY)
	subtitle.name = "Subtitle"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(subtitle)
	var note := UiStyle.label(Strings.of(NOTE), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	note.name = "Note"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = NOTE_WIDTH
	column.add_child(note)
	_circle = DRUM_CIRCLE.new(RING_RADIUS, CIRCLE_TALL)
	_circle.marks = _mark_place
	_circle.pointed.connect(point_at)
	_circle.picked.connect(pick)
	var sides := HBoxContainer.new()
	sides.name = "Sides"
	sides.add_theme_constant_override(&"separation", ChamberChoiceScreen.SIDE_GAP)
	sides.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(sides)
	sides.add_child(_circle)
	_rows = MODULE_ROWS.new()
	_rows.name = "Rows"
	_rows.pointed.connect(point_at)
	_rows.picked.connect(pick)
	sides.add_child(_rows)
	_keys = UiStyle.label("", UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	_keys.name = "Keys"
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_keys)
