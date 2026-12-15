## Task 62.3 (the author: «где то в настройках еще раз объясняться»): the pause's «Как
## это работает» - HelpView (the mechanics, a list and the text of the one picked) on
## the pause's plate. Esc or B back to the pause; «Назад» for the mouse. Cream and
## ochre (the author: «без белого шрифта»). No class_name: preload("res://ui/pause_help_screen.gd").
extends Control

## Closed: back to the pause's menu.
signal closed

const TITLE_KEY := &"HELP_TITLE"
const KEYS_KEY := &"CONTROLS_KEYS"
const BACK_KEY := &"SET_BACK"
const HelpView := preload("res://ui/help_view.gd")
const WIDTH := 1180.0
const VIEW_HEIGHT := 560.0
const PAD := 32

var view: HelpView
var _keys: Label
var _back: Button


func _ready() -> void:
	name = "HelpScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	Settings.device_changed.connect(func(_gamepad: bool) -> void: _keys.text = UiFocus.keys(KEYS_KEY))


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause")):
		get_viewport().set_input_as_handled()
		close()


func open() -> void:
	_keys.text = UiFocus.keys(KEYS_KEY)
	visible = true
	view.pick(0)
	view.button(0).grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible


func _build_ui() -> void:
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size.x = WIDTH
	panel.add_theme_stylebox_override(&"panel", PauseOverlay.panel_box())
	centre.add_child(panel)
	var margin := UiStyle.margin(PAD)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 18)
	margin.add_child(column)
	column.add_child(PauseOverlay.ink_label(Strings.of(TITLE_KEY), UiStyle.FONT_HEADING + 8, PauseOverlay.INK_HEAD, true))
	view = HelpView.new(VIEW_HEIGHT)
	column.add_child(view)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override(&"separation", 24)
	column.add_child(bottom)
	_back = Button.new()
	_back.name = "Back"
	_back.text = Strings.of(BACK_KEY)
	_back.custom_minimum_size = Vector2(200.0, 46.0)
	PauseOverlay.style_button(_back, UiStyle.FONT_BODY + 2)
	_back.pressed.connect(close)
	UiFocus.hover(_back)
	bottom.add_child(_back)
	_keys = PauseOverlay.ink_label("", UiStyle.FONT_SMALL, PauseOverlay.PAPER_DIM)
	_keys.name = "Keys"
	_keys.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bottom.add_child(_keys)
