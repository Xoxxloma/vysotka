## A rest room's choice of two (rules §8м.3, task 18): with «Перемена» (§8л.13)
## and «Перестановка» both open, E asks which - «Обменять улучшение» or
## «Переставить каморы». The game stands still (the tree paused, put back as
## found); the owner opens the screen chosen.
##
## Keys: W/S, the arrows, a gamepad's cross or stick between the rows; Enter, A
## or a click chooses; Esc, B or Start - nothing chosen; Space does nothing.
class_name RestChoiceScreen
extends Control

## The row `id` chosen (SWAP, REORDER); the screen is shut by then.
signal chosen(id: StringName)
## Shut with nothing chosen.
signal closed

const GROUP := &"rest_choice"
const SWAP := &"swap"
const REORDER := &"reorder"
const TITLE := "ОТДЫХ"
const ROWS: Array[Array] = [
	[SWAP, "Обменять улучшение", "одно взятое — на выбор из трёх, раз за отдых"],
	[REORDER, "Переставить каморы", "поменять местами каморы барабана"],
]
const KEYS := "W/S или стрелки — выбор   ·   Enter — открыть   ·   Esc — отмена"
const KEYS_PAD := "стик — выбор   ·   A — открыть   ·   B — отмена"
const WIDTH := 820.0
const ROW_HEIGHT := 46.0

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
	var device := GameHud.device_of(event)
	if device != GameHud.DEVICE_NONE and (device == GameHud.DEVICE_GAMEPAD) != _gamepad:
		_gamepad = device == GameHud.DEVICE_GAMEPAD
		_keys.text = KEYS_PAD if _gamepad else KEYS
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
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


func open() -> void:
	if not visible:
		_frozen_before = get_tree().paused
	_keys.text = KEYS_PAD if _gamepad else KEYS
	visible = true
	get_tree().paused = true
	(_list.get_child(0) as Control).grab_focus()


func close() -> void:
	if not visible:
		return
	_hide()
	closed.emit()


func is_open() -> bool:
	return visible


## The button of row `id` (SWAP, REORDER): "Row_<id>".
func row(id: StringName) -> Button:
	return _list.get_node_or_null(NodePath("Row_%s" % id)) as Button


## Chooses row `id`: chosen(), the screen shut. False when shut or no such row.
func choose(id: StringName) -> bool:
	if not visible or row(id) == null:
		return false
	_hide()
	chosen.emit(id)
	return true


func _hide() -> void:
	visible = false
	get_tree().paused = _frozen_before
	_frozen_before = false


## A row: its name the button's own text on the left, what it does dim on the right.
func _row(id: StringName, title: String, line: String) -> Button:
	var button := Button.new()
	button.name = "Row_%s" % id
	button.text = title
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override(&"font_size", UiStyle.FONT_BODY)
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	PerkShopScreen._style_row(button)
	button.pressed.connect(choose.bind(id))
	button.mouse_entered.connect(button.grab_focus)
	var line_label := UiStyle.label(line, UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	line_label.name = "Line"
	line_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line_label.offset_right = -float(PerkShopScreen.ROW_MARGIN)
	line_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_child(line_label)
	return button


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
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.add_theme_stylebox_override(&"panel", UiStyle.panel_box(Color(Palette.ALLY, 0.55)))
	panel.custom_minimum_size.x = WIDTH
	centre.add_child(panel)
	var margin := UiStyle.margin(24)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", 12)
	margin.add_child(column)
	var title := UiStyle.label(TITLE, UiStyle.FONT_TITLE, Palette.ALLY)
	title.name = "Title"
	column.add_child(title)
	_list = VBoxContainer.new()
	_list.name = "Rows"
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_theme_constant_override(&"separation", 6)
	column.add_child(_list)
	for each: Array in ROWS:
		_list.add_child(_row(each[0], each[1], each[2]))
	_keys = UiStyle.label(KEYS, UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	_keys.name = "Keys"
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_keys)
