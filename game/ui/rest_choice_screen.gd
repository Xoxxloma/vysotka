## A rest room's choice of two (§8м.3): with «Перемена» (§8л.13) and «Перестановка» both open, E asks which.
## The tree is paused while it is open. The screen of the run's rest offer (ui/screens.gd): the row chosen its answer
## (the run offers that one next), shut - closed.
class_name RestChoiceScreen
extends OfferScreen

## §8э.3: the device of an input event (the keys' line follows it).
const INPUT_DEVICE := preload("res://core/input_device.gd")
const REST_OFFER := preload("res://run/director/rest_offer.gd")
const GROUP := &"rest_choice"
const TITLE := &"REST_TITLE"
const ROWS: Array[Array] = [
	[REST_OFFER.SWAP, &"REST_SWAP", &"REST_SWAP_LINE"],
	[REST_OFFER.REORDER, &"REST_REORDER", &"REST_REORDER_LINE"],
]
const KEYS := &"REST_KEYS"
const WIDTH := 820.0
const ROW_HEIGHT := 46.0
## The finds on the floor whose lit hint takes E (e_taken).
const PICKUP_HINTS := preload("res://pickups/pickup_hints.gd")
## The table of the shelter's shop: the rows' margin.
const SHOP_KIT := preload("res://ui/perk_shop_kit.gd")


## The offer shown (null while shut).
var _offer: REST_OFFER
var _frozen_before: bool = false
var _gamepad: bool = false
var _list: VBoxContainer
var _keys: Label


func _ready() -> void:
	if name.is_empty() or name.begins_with("@"):
		name = "RestChoiceScreen"
	add_to_group(GROUP)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var device := INPUT_DEVICE.device_of(event)
	if device != INPUT_DEVICE.DEVICE_NONE and (device == INPUT_DEVICE.DEVICE_GAMEPAD) != _gamepad:
		_gamepad = device == INPUT_DEVICE.DEVICE_GAMEPAD
		_keys.text = UiFocus.keys_for(KEYS, _gamepad)
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		back()
		return
	var key := event as InputEventKey
	if key == null:
		return
	if key.physical_keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		return
	if key.pressed and (key.physical_keycode == KEY_W or key.physical_keycode == KEY_S):
		get_viewport().set_input_as_handled()
		var rows := _list.get_children()
		var index := rows.find(get_viewport().gui_get_focus_owner())
		var step := -1 if key.physical_keycode == KEY_W else 1
		(rows[clampi(index + step, 0, rows.size() - 1) if index >= 0 else 0] as Control).grab_focus()


## True while E in the hero's reach belongs to something else: the stairs' way up («E — выйти») or a thing on the
## floor with its hint lit. The rest's E is not asked there, or on a rest room's stairs it would open this screen
## in place of the way up on every press.
static func e_taken(tree: SceneTree) -> bool:
	var talk := tree.get_first_node_in_group(BasementTalk.GROUP) as BasementTalk
	if talk != null and talk.is_exit_hinted():
		return true
	return PICKUP_HINTS.any_lit(tree)


## Shows the rest offer's two rows; another kind is not this screen's.
func show_offer(offer: Offer) -> bool:
	var rest := offer as REST_OFFER
	if rest == null:
		return false
	_offer = rest
	if not visible:
		_frozen_before = get_tree().paused
	_keys.text = UiFocus.keys_for(KEYS, _gamepad)
	visible = true
	get_tree().paused = true
	(_list.get_child(0) as Control).grab_focus()
	return true


## Shut with nothing chosen: its offer closed.
## Esc: shut with nothing chosen.
func back() -> void:
	close()


func close() -> void:
	if not visible:
		return
	var offer := _hide()
	if offer != null:
		offer.close()


## The button of row `id` (REST_OFFER.SWAP, REST_OFFER.REORDER): "Row_<id>".
func row(id: StringName) -> Button:
	return _list.get_node_or_null(NodePath("Row_%s" % id)) as Button


## Chooses row `id`: the screen shut, its offer answered. False when shut or no such row.
func choose(id: StringName) -> bool:
	if not visible or row(id) == null:
		return false
	var offer := _hide()
	if offer != null:
		offer.choose(id)
	return true


## Shut: the tree as it was; the offer it showed (null none).
func _hide() -> REST_OFFER:
	visible = false
	get_tree().paused = _frozen_before
	_frozen_before = false
	_shut_hold()
	var offer := _offer
	_offer = null
	return offer


## A row: its name the button's own text on the left, what it does dim on the right.
func _row(id: StringName, title: String, line: String) -> Button:
	var button := Button.new()
	button.name = "Row_%s" % id
	button.text = title
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override(&"font_size", UiStyle.FONT_BODY)
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	UiStyle.row_button(button, Palette.UI_HEAD)
	button.pressed.connect(choose.bind(id))
	# Rules §8э.2: the mouse never steals the focus from the stick.
	UiFocus.hover(button)
	var line_label := UiStyle.label(line, UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	line_label.name = "Line"
	line_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line_label.offset_right = -float(SHOP_KIT.ROW_MARGIN)
	line_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_child(line_label)
	return button


func _build_ui() -> void:
	var centre := UiStyle.modal_centre(self)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.add_theme_stylebox_override(&"panel", UiStyle.panel_box(Color(Palette.UI_HEAD, 0.55)))
	panel.custom_minimum_size.x = WIDTH
	centre.add_child(panel)
	var margin := UiStyle.margin(24)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", 12)
	margin.add_child(column)
	var title := UiStyle.label(Strings.of(TITLE), UiStyle.FONT_TITLE, Palette.UI_HEAD)
	title.name = "Title"
	column.add_child(title)
	_list = VBoxContainer.new()
	_list.name = "Rows"
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_theme_constant_override(&"separation", 6)
	column.add_child(_list)
	for each: Array in ROWS:
		_list.add_child(_row(each[0], tr(each[1]), tr(each[2])))
	_keys = UiStyle.label(Strings.of(KEYS), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	_keys.name = "Keys"
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_keys)
