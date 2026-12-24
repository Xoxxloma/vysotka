## A resident's deals (§8ш.2): 2-3 rows, «Уйти» last, grey rows not chosen; the tree paused as
## RestChoiceScreen. A card a deal gives is shown after it (§8ш.3, show_card) with one row «Забрать».
## Keys: W/S, arrows, stick between rows; E, Enter, A or a click chooses; Esc, B or Start - «Уйти».
## The screen of the run's deals' offer (ui/screens.gd): a row chosen is the offer's choice; the card its second step.
class_name EventChoiceScreen
extends OfferScreen

## The card shown (show_card) closed; the screen is shut by then.
signal card_closed

## §8э.3: the device of an input event (the keys' line follows it).
const INPUT_DEVICE := preload("res://core/input_device.gd")
const GROUP := &"event_choice"
const KEYS := &"EVENT_KEYS"
## The row that closes a card given.
const TAKE := &"take"
const TAKE_KEY := &"EVENT_CARD_TAKE"
const WIDTH := 900.0
const ROW_HEIGHT := 46.0
const COLOR_OFF := Color(0.5, 0.5, 0.52)
const EVENT_OFFER := preload("res://run/director/event_offer.gd")

var _frozen_before: bool = false
var _gamepad: bool = false
var _title: Label
var _list: VBoxContainer
var _keys: Label
## The card a deal gave, beside its row; hidden with none.
var _card_slot: CenterContainer
## True while a card given is shown (show_card), not the deals.
var _showing: bool = false
## The deals' offer shown (null while shut or on a card).
var _offer: EVENT_OFFER


func _ready() -> void:
	if name.is_empty() or name.begins_with("@"):
		name = "EventChoiceScreen"
	add_to_group(GROUP)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()


func _input(event: InputEvent) -> void:
	# §8ш.7: the device is tracked while shut too, so the keys' line is right as it opens.
	var device := INPUT_DEVICE.device_of(event)
	if device != INPUT_DEVICE.DEVICE_NONE and (device == INPUT_DEVICE.DEVICE_GAMEPAD) != _gamepad:
		_gamepad = device == INPUT_DEVICE.DEVICE_GAMEPAD
		_keys.text = UiFocus.keys_for(KEYS, _gamepad)
	if not visible:
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		back()
		return
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		var focus := get_viewport().gui_get_focus_owner() as Button
		if focus != null and _list.is_ancestor_of(focus) and not focus.disabled:
			choose(StringName(String(focus.name).trim_prefix("Row_")))
		return
	# The cross, the stick, the arrows: row to row, past the grey ones.
	if event.is_action_pressed(&"ui_down") or event.is_action_pressed(&"ui_up"):
		get_viewport().set_input_as_handled()
		_step(1 if event.is_action_pressed(&"ui_down") else -1)
		return
	var key := event as InputEventKey
	if key == null:
		return
	if key.physical_keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		return
	if key.pressed and (key.physical_keycode == KEY_W or key.physical_keycode == KEY_S):
		get_viewport().set_input_as_handled()
		_step(-1 if key.physical_keycode == KEY_W else 1)


## Shows the deals' offer: its title (the resident's name) and its rows in order, «Уйти» last; another kind is not
## this screen's.
func show_offer(offer: Offer) -> bool:
	var deals := offer as EVENT_OFFER
	if deals == null:
		return false
	if not visible:
		_frozen_before = get_tree().paused
	_offer = deals
	deals.chosen.connect(_on_answered.unbind(1))
	_title.text = deals.title
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_showing = false
	_clear_card()
	for i in deals.ids.size():
		_list.add_child(_row(deals.ids[i], deals.lines[i], deals.open[i]))
	_keys.text = UiFocus.keys_for(KEYS, _gamepad)
	visible = true
	get_tree().paused = true
	_focus_first()
	return true


## The button of row `id`: "Row_<id>".
func row(id: StringName) -> Button:
	return _list.get_node_or_null(NodePath("Row_%s" % id)) as Button


## Card `card` given by a deal (Upgrades.card's) shown with `title` till closed - its picture, name and
## line, one row «Забрать».
func show_card(title: String, card: Dictionary) -> void:
	if not visible:
		_frozen_before = get_tree().paused
	_showing = true
	_offer = null
	_title.text = title
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_clear_card()
	var view := CardChoiceScreen.card_view(card)
	view.focus_mode = Control.FOCUS_NONE
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_slot.add_child(view)
	_card_slot.visible = true
	_list.add_child(_row(TAKE, Strings.of(TAKE_KEY), true))
	_keys.text = UiFocus.keys_for(KEYS, _gamepad)
	visible = true
	get_tree().paused = true
	_focus_first()


## The card shown after a deal; null with none.
func shown_card() -> Button:
	if not _showing or _card_slot.get_child_count() == 0:
		return null
	return _card_slot.get_child(0) as Button


func _clear_card() -> void:
	for child in _card_slot.get_children():
		_card_slot.remove_child(child)
		child.queue_free()
	_card_slot.visible = false


## The rows' ids in order.
func row_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for child in _list.get_children():
		out.append(StringName(String(child.name).trim_prefix("Row_")))
	return out


## Its deals answered past it (the gate's bot): shut, no card shown.
func _on_answered() -> void:
	if _offer != null and _offer.answered() and visible and not _showing:
		_offer = null
		_hide()


## Esc: «Уйти» (§8ш.2); the card a deal gave taken.
func back() -> void:
	choose(ResidentEvents.LEAVE)


## Chooses row `id`: the screen shut, the offer's choice; a card the deal gave shown after it. False when shut, no
## such row or grey.
func choose(id: StringName) -> bool:
	if visible and _showing:
		# A card given: any choice, Esc too, closes it.
		_showing = false
		_hide()
		card_closed.emit()
		return true
	var button := row(id)
	if not visible or button == null or button.disabled:
		return false
	var offer := _offer
	_offer = null
	_hide()
	if offer != null:
		offer.choose(id)
		if not offer.card.is_empty():
			show_card(offer.title, offer.card)
	return true


func _step(step: int) -> void:
	var rows := _list.get_children().filter(func(child: Node) -> bool: return not (child as Button).disabled)
	if rows.is_empty():
		return
	var index := rows.find(get_viewport().gui_get_focus_owner())
	(rows[clampi(index + step, 0, rows.size() - 1) if index >= 0 else 0] as Control).grab_focus()


func _focus_first() -> void:
	for child in _list.get_children():
		var button := child as Button
		if button != null and not button.disabled and not button.is_queued_for_deletion():
			button.grab_focus()
			return


func _hide() -> void:
	visible = false
	get_tree().paused = _frozen_before
	_frozen_before = false
	_shut_hold()


func _row(id: StringName, text: String, on: bool) -> Button:
	var button := Button.new()
	button.name = "Row_%s" % id
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override(&"font_size", UiStyle.FONT_BODY)
	button.focus_mode = Control.FOCUS_ALL if on else Control.FOCUS_NONE
	button.disabled = not on
	button.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	UiStyle.row_button(button, Palette.UI_HEAD)
	if not on:
		button.add_theme_color_override(&"font_disabled_color", COLOR_OFF)
	button.pressed.connect(func() -> void: choose(id))
	# §8э.2: the mouse never steals the focus from the stick (a choice not open: never).
	if not button.disabled:
		UiFocus.hover(button)
	return button


func _build_ui() -> void:
	var centre := UiStyle.modal_centre(self)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.add_theme_stylebox_override(&"panel", UiStyle.panel_box(Color(UiStyle.COLOR_TEXT_DIM, 0.55)))
	panel.custom_minimum_size.x = WIDTH
	centre.add_child(panel)
	var margin := UiStyle.margin(24)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", 12)
	margin.add_child(column)
	_title = UiStyle.label("", UiStyle.FONT_TITLE, UiStyle.COLOR_TEXT)
	_title.name = "Title"
	column.add_child(_title)
	var body := HBoxContainer.new()
	body.name = "Body"
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override(&"separation", 16)
	column.add_child(body)
	_card_slot = CenterContainer.new()
	_card_slot.name = "CardSlot"
	_card_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_slot.visible = false
	body.add_child(_card_slot)
	_list = VBoxContainer.new()
	_list.name = "Rows"
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_list.add_theme_constant_override(&"separation", 6)
	body.add_child(_list)
	_keys = UiStyle.label(Strings.of(KEYS), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	_keys.name = "Keys"
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_keys)
