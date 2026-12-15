## The flash warning (rules §8н.5, task 19): at the first start, before the main
## menu - the game has blinking light and sharp visual glitches. «Продолжить» on
## to the menu, «Настройки → Доступность» to that section (then the menu). Shown
## once (Settings.flash_seen(), the owner marks it); after that only from the
## settings, by a button of «Доступность».
##
## Mouse, keyboard (↑/↓ or ←/→, Enter) and gamepad (the stick, A). Esc and B do
## nothing: the warning is read and answered.
class_name FlashWarning
extends CanvasLayer

## «Продолжить».
signal continued
## «Настройки → Доступность».
signal access_requested

const GROUP := &"flash_warning"
const LAYER := 97
const WIDTH := 900.0

var _root: Control
var _continue: Button
var _access: Button


func _ready() -> void:
	if name.is_empty() or name.begins_with("@"):
		name = "FlashWarning"
	layer = LAYER
	add_to_group(GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_root.visible = false


func _input(event: InputEvent) -> void:
	if not is_open():
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()


func open() -> void:
	visible = true
	_root.visible = true
	_continue.grab_focus()


func close() -> void:
	_root.visible = false


func is_open() -> bool:
	return _root != null and _root.visible


## «Продолжить» pressed.
func proceed() -> void:
	if is_open():
		continued.emit()


## «Настройки → Доступность» pressed.
func open_access() -> void:
	if is_open():
		access_requested.emit()


## Its buttons in order: "Continue", "Access".
func buttons() -> Array[Button]:
	return [_continue, _access]


## Every line it shows (the title, the text, the buttons).
func get_text() -> String:
	var lines := PackedStringArray()
	for label: Label in _root.find_children("*", "Label", true, false):
		lines.append(label.text)
	for button in buttons():
		lines.append(button.text)
	return "\n".join(lines)


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.0, 0.0, 0.0, 1.0)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(centre)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.custom_minimum_size.x = WIDTH
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", 22)
	centre.add_child(column)
	var title := UiStyle.label(tr(&"FLASH_TITLE"), UiStyle.FONT_TITLE, UiStyle.COLOR_WARN)
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	for each: Array in [["Text", &"FLASH_TEXT", UiStyle.FONT_HEADING, UiStyle.COLOR_TEXT], ["Text2", &"FLASH_TEXT_2", UiStyle.FONT_BODY, UiStyle.COLOR_TEXT_DIM]]:
		var line := UiStyle.label(tr(each[1]), each[2], each[3])
		line.name = each[0]
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = WIDTH
		column.add_child(line)
	var gap := Control.new()
	gap.custom_minimum_size.y = 12.0
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(gap)
	var answers := HBoxContainer.new()
	answers.name = "Buttons"
	answers.alignment = BoxContainer.ALIGNMENT_CENTER
	answers.add_theme_constant_override(&"separation", 28)
	column.add_child(answers)
	_continue = _button("Continue", &"FLASH_CONTINUE", proceed)
	answers.add_child(_continue)
	_access = _button("Access", &"FLASH_ACCESS", open_access)
	answers.add_child(_access)


func _button(node_name: String, key: StringName, action: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = tr(key)
	button.custom_minimum_size = Vector2(340.0, 56.0)
	SettingsScreen.style_button(button, UiStyle.FONT_HEADING)
	button.pressed.connect(action)
	# Rules §8э.2: the mouse never steals the focus from the stick.
	UiFocus.hover(button)
	return button
