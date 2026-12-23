## The pause's «Управление» (§8н.3, §10.9): the actions' keys now by group, each a key plate and its action; cream
## and ochre, no white. Esc, B or «Назад» back to the pause.
extends Control

## Closed: back to the pause's menu.
signal closed

const TITLE_KEY := &"CONTROLS_TITLE"
const KEYS_KEY := &"CONTROLS_KEYS"
## The pause's inks and plates.
const KIT := preload("res://ui/pause_kit.gd")
## The controls' groups (show_controls): moving, the fight, the drum, the pause's own.
const GROUP_MOVE := &"move"
const GROUP_FIGHT := &"fight"
const GROUP_DRUM := &"drum"
const GROUP_MENU := &"menu"
## The groups' headings.
const HEADINGS: Dictionary[StringName, StringName] = {
	GROUP_MOVE: &"CONTROLS_MOVE", GROUP_FIGHT: &"CONTROLS_FIGHT",
	GROUP_DRUM: &"CONTROLS_DRUM", GROUP_MENU: &"CONTROLS_MENU",
}
## A line's pairs are set apart by two spaces or more; a pair's key and action by « — ».
const PAIRS := "\\s{2,}"
const DASH := " — "
const WIDTH := 780.0
const KEY_WIDTH := 250.0
const PAD := 32

var _text: String = ""
var _rows: VBoxContainer
var _keys: Label
var _back: Button


func _ready() -> void:
	name = "ControlsScreen"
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


## Shows `groups` ([group id GROUP_*, its line of pairs], in order);
## `text` the same as the pause's words (get_text, for tests).
func show_controls(groups: Array[Array], text: String) -> void:
	_text = text
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	var last := &""
	var grid: GridContainer = null
	for group: Array in groups:
		var id: StringName = group[0]
		if id != last:
			_rows.add_child(KIT.ink_label(Strings.of(HEADINGS.get(id, &"")), UiStyle.FONT_BODY + 2, KIT.INK_HEAD))
			grid = GridContainer.new()
			grid.name = "Group_%s" % id
			grid.columns = 2
			grid.add_theme_constant_override(&"h_separation", 18)
			grid.add_theme_constant_override(&"v_separation", 8)
			_rows.add_child(grid)
			last = id
		for pair in RegEx.create_from_string(PAIRS).sub(String(group[1]).strip_edges(), "\n", true).split("\n", false):
			var cut := pair.find(DASH)
			grid.add_child(_key(pair.substr(0, cut) if cut >= 0 else ""))
			grid.add_child(KIT.ink_label(pair.substr(cut + DASH.length()) if cut >= 0 else pair, UiStyle.FONT_BODY, KIT.PAPER))


## The controls' words as shown (the lines; the menu's apart).
func get_text() -> String:
	return _text


func open() -> void:
	_keys.text = UiFocus.keys(KEYS_KEY)
	visible = true
	_back.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible


## The keys' plates in order (for tests): each shows a key's name.
func key_names() -> PackedStringArray:
	var out := PackedStringArray()
	for node in _rows.find_children("Key", "Label", true, false):
		out.append((node as Label).text)
	return out


func _key(text: String) -> Control:
	var box := HBoxContainer.new()
	box.custom_minimum_size.x = KEY_WIDTH
	box.alignment = BoxContainer.ALIGNMENT_END
	if text.is_empty():
		return box
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override(&"panel", UiStyle.chip_box(KIT.PAPER_DIM))
	box.add_child(plate)
	var label := KIT.ink_label(text, UiStyle.FONT_BODY, KIT.PAPER)
	label.name = "Key"
	plate.add_child(label)
	return box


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
	_rows = VBoxContainer.new()
	_rows.name = "Rows"
	_rows.add_theme_constant_override(&"separation", 10)
	column.add_child(_rows)
	var bottom := KIT.back_row(column, close)
	_back = bottom.get_node(^"Back") as Button
	_keys = bottom.get_node(^"Keys") as Label
