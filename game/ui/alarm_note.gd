## Rules §8яю.2: «Дом помнит» on the run's summary - each tier's alarm and the wins left to the next, as the save has
## them after the run; hidden before the first win over the first tier's boss. A strip as unlock_note.gd's, the
## Housekeeper's amber. No class_name: preload("res://ui/alarm_note.gd").
extends PanelContainer

const ALARM_WORDS := preload("res://run/alarm_words.gd")
## The pause's inks and plates (§8н.3).
const PAUSE_KIT := preload("res://ui/pause_kit.gd")
const TITLE_KEY := &"ALARM_SUMMARY_TITLE"
## Two tiers a row: four stay over the house's plate under the summary.
const COLUMNS := 2

var _title: Label
var _rows: GridContainer


func _init() -> void:
	name = "AlarmNote"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var box := UiStyle.panel_box(GameHud.HOUSE_COLOR, Color(GameHud.HOUSE_COLOR, 0.1), 1)
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	box.content_margin_top = 4.0
	box.content_margin_bottom = 4.0
	add_theme_stylebox_override(&"panel", box)
	var row := HBoxContainer.new()
	row.name = "Row"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 18)
	add_child(row)
	_title = PAUSE_KIT.ink_label(Strings.of(TITLE_KEY), UiStyle.FONT_BODY, GameHud.HOUSE_COLOR, true)
	_title.name = "Title"
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_title)
	_rows = GridContainer.new()
	_rows.name = "Rows"
	_rows.columns = COLUMNS
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.add_theme_constant_override(&"h_separation", 28)
	_rows.add_theme_constant_override(&"v_separation", 0)
	row.add_child(_rows)
	visible = false


## The alarms as the save has them now; hidden with none to tell.
func show_now() -> void:
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	var lines := ALARM_WORDS.in_summary()
	for line in lines:
		_rows.add_child(PAUSE_KIT.ink_label(line, UiStyle.FONT_SMALL, PAUSE_KIT.PAPER))
	visible = not lines.is_empty()


## The words shown ("" hidden).
func text() -> String:
	if not visible:
		return ""
	var out := PackedStringArray([_title.text])
	for label: Label in _rows.get_children():
		out.append(label.text)
	return "\n".join(out)
