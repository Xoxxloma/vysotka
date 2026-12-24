## «Перемена» (§8л.13): in a rest room, the list of upgrades taken; the one chosen goes and the usual choice of three
## of its kind (§8б.14, CardChoiceScreen), a level lower, comes in its place. Once a rest, tree paused; Esc/B/Start
## - no swap. Frame and heading in Palette.UI_HEAD. The screen of the run's swap offer (ui/screens.gd): its cards, the
## one chosen its answer, shut - closed.
class_name UpgradeSwapScreen
extends OfferScreen

## §8э.3: the device of an input event (the keys' line follows it).
const INPUT_DEVICE := preload("res://core/input_device.gd")
const GROUP := &"upgrade_swap"
const TITLE := &"SWAP_TITLE"
const SUBTITLE := &"SWAP_SUBTITLE"
const KEYS := &"SWAP_KEYS"
## Wide enough for the longest card's line on one line («Отличник»'s).
const WIDTH := 1100.0
const ROW_HEIGHT := 48.0
const PIPS := preload("res://ui/level_pips.gd")
const LEVEL := preload("res://ui/card_level.gd")
## The level's column by a row's name: the marks and «ур. N», the same width in every row.
const LEVEL_WIDTH := 130.0
const INK := Palette.UI_HEAD
const SWAP_OFFER := preload("res://run/director/swap_offer.gd")

## The offer shown (null while shut).
var _offer: SWAP_OFFER
var _ids: Array[StringName] = []
var _rows: Array[Button] = []
var _frozen_before: bool = false
var _gamepad: bool = false
var _list: VBoxContainer
var _keys: Label
var _title: Label
var _subtitle: Label


func _ready() -> void:
	if name.is_empty() or name.begins_with("@"):
		name = "UpgradeSwapScreen"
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
	if not key.pressed:
		return
	if key.physical_keycode == KEY_W or key.physical_keycode == KEY_S:
		get_viewport().set_input_as_handled()
		var index := _rows.find(get_viewport().gui_get_focus_owner())
		var step := -1 if key.physical_keycode == KEY_W else 1
		if not _rows.is_empty():
			_rows[clampi(index + step, 0, _rows.size() - 1) if index >= 0 else 0].grab_focus()


## Shows the swap offer's upgrades: each {"id", "title", "line", "count"} (Upgrades.card; a bare count is read as
## its level). Another kind is not this screen's.
func show_offer(offer: Offer) -> bool:
	var swap := offer as SWAP_OFFER
	if swap == null:
		return false
	_offer = swap
	_title.text = Strings.of(TITLE)
	_subtitle.text = Strings.of(SUBTITLE)
	_fill(swap.cards)
	return true


func _fill(cards: Array[Dictionary]) -> void:
	if not visible:
		_frozen_before = get_tree().paused
	_ids.clear()
	_rows.clear()
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for card in cards:
		var id: StringName = card.get("id", &"")
		_ids.append(id)
		var button := _row(id, card)
		_list.add_child(button)
		_rows.append(button)
	_keys.text = UiFocus.keys_for(KEYS, _gamepad)
	visible = true
	get_tree().paused = true
	if not _rows.is_empty():
		_rows[0].grab_focus()


## Shut with no swap: its offer closed.
## Esc: shut with no swap.
func back() -> void:
	close()


func close() -> void:
	if not visible:
		return
	var offer := _hide()
	if offer != null:
		offer.close()


## The upgrades on the list, in order.
func ids() -> Array[StringName]:
	return _ids.duplicate()


func row(id: StringName) -> Button:
	return _list.get_node_or_null(NodePath("Row_%s" % id)) as Button


## Gives up `id`: the list shut, its offer answered (the run opens the choice of three).
func choose(id: StringName) -> bool:
	if not visible or not _ids.has(id):
		return false
	var offer := _hide()
	if offer != null:
		offer.choose(id)
	return true


## Shut: the tree as it was; the offer it showed (null none).
func _hide() -> SWAP_OFFER:
	visible = false
	get_tree().paused = _frozen_before
	_frozen_before = false
	_shut_hold()
	var offer := _offer
	_offer = null
	return offer


func _row(id: StringName, card: Dictionary) -> Button:
	var button := Button.new()
	button.name = "Row_%s" % id
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	UiStyle.row_button(button, Palette.UI_HEAD)
	button.pressed.connect(choose.bind(id))
	# Rules §8э.2: the mouse never steals the focus from the stick.
	UiFocus.hover(button)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 16.0
	line.offset_right = -16.0
	line.add_theme_constant_override(&"separation", 16)
	button.add_child(line)
	var title := UiStyle.label(CardChoiceScreen.TITLE_FORMAT % str(card.get("title", "")), UiStyle.FONT_BODY)
	title.custom_minimum_size.x = 260.0
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.size_flags_vertical = Control.SIZE_FILL
	line.add_child(title)
	# Its level (none for a card without one: a teacher's perk).
	var level := HBoxContainer.new()
	level.name = "Level"
	level.custom_minimum_size.x = LEVEL_WIDTH
	level.add_theme_constant_override(&"separation", 8)
	level.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(level)
	var level_info := LEVEL.info(card, int(card.get("count", 1)))
	if not level_info.is_empty():
		var pips: PIPS = PIPS.new()
		pips.name = "Pips"
		pips.top = int(level_info["top"])
		pips.held = int(level_info["from"])
		pips.level = int(level_info["level"])
		pips.cap = int(level_info["cap"])
		pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		level.add_child(pips)
		var word := UiStyle.label(LEVEL.caption(level_info), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
		word.name = "Word"
		word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		word.size_flags_vertical = Control.SIZE_FILL
		level.add_child(word)
	var effect := UiStyle.label(str(card.get("line", "")), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	effect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	effect.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	effect.size_flags_vertical = Control.SIZE_FILL
	effect.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.add_child(effect)
	return button


func _build_ui() -> void:
	var centre := UiStyle.modal_centre(self)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.add_theme_stylebox_override(&"panel", UiStyle.panel_box(Color(INK, 0.55)))
	panel.custom_minimum_size.x = WIDTH
	centre.add_child(panel)
	var margin := UiStyle.margin(24)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", 12)
	margin.add_child(column)
	_title = UiStyle.label(Strings.of(TITLE), UiStyle.FONT_TITLE, INK)
	_title.name = "Title"
	column.add_child(_title)
	_subtitle = UiStyle.label(Strings.of(SUBTITLE), UiStyle.FONT_BODY, UiStyle.COLOR_TEXT_DIM)
	_subtitle.name = "Subtitle"
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_subtitle)
	_list = VBoxContainer.new()
	_list.name = "Rows"
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_theme_constant_override(&"separation", 4)
	column.add_child(_list)
	_keys = UiStyle.label(Strings.of(KEYS), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	_keys.name = "Keys"
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_keys)
