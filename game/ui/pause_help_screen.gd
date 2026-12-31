## The pause's «Как это работает»: HelpView on the pause's plate; Esc, B or «Назад» back to the pause.
## Cream and ochre, no white. No class_name: preload("res://ui/pause_help_screen.gd").
extends Control

## Closed: back to the pause's menu.
signal closed

const TITLE_KEY := &"HELP_TITLE"
const KEYS_KEY := &"CONTROLS_KEYS"
const HelpView := preload("res://ui/help_view.gd")
## The pause's inks and plates.
const KIT := preload("res://ui/pause_kit.gd")
const WIDTH := 1180.0
const VIEW_HEIGHT := 560.0
const PAD := 32

var view: HelpView
var _keys: Label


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
	var centre := UiStyle.screen_centre(self)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size.x = WIDTH
	panel.add_theme_stylebox_override(&"panel", KIT.panel_box())
	centre.add_child(panel)
	var margin := UiStyle.margin(PAD)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 18)
	margin.add_child(column)
	column.add_child(KIT.ink_label(Strings.of(TITLE_KEY), UiStyle.FONT_HEADING + 8, KIT.INK_HEAD, true))
	view = HelpView.new(VIEW_HEIGHT)
	column.add_child(view)
	var bottom := KIT.back_row(column, close)
	_keys = bottom.get_node(^"Keys") as Label
