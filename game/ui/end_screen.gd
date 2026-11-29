## Death and victory screens, built from RunDirector.summary(). The restart keys
## are only shown here; RunOverlay handles them.
class_name EndScreen
extends Control

const PANEL_WIDTH := 780.0
const TITLE_DEATH := "ПОЙМАН"
const TITLE_VICTORY := "ЯРУС ПРОЙДЕН"
const PLACE_TEXT := "Ярус %d · комната %d/%d"
## What a hit is called when nobody is to blame for it, by HitInfo kind.
const KILLER_NAMES: Dictionary[String, String] = {
	"": "неизвестно",
	"melee": "удар",
	"throw": "бросок",
	"drum": "барабан",
	"glitch": "сбой",
	"contact": "удар",
	"area": "удар по площади",
}

var _panel: PanelContainer
var _title: Label
var _stats: GridContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


## Keys of `summary`: victory, level, room, rooms, seed, killer, time_sec, kills, scrap.
func show_summary(summary: Dictionary) -> void:
	var victory: bool = summary.get("victory", false)
	var color := UiStyle.COLOR_VICTORY if victory else UiStyle.COLOR_DEATH
	_title.text = TITLE_VICTORY if victory else TITLE_DEATH
	_title.add_theme_color_override(&"font_color", color)
	_panel.add_theme_stylebox_override(&"panel", UiStyle.panel_box(color))

	for child in _stats.get_children():
		_stats.remove_child(child)
		child.queue_free()
	_add_stat("Где", PLACE_TEXT % [summary.get("level", 1), summary.get("room", 1), summary.get("rooms", 1)])
	if not victory:
		_add_stat("Убил", killer_text(summary.get("killer", "")))
	_add_stat("Время боя", UiStyle.clock_text(summary.get("time_sec", 0.0)))
	_add_stat("Убито врагов", str(summary.get("kills", 0)))
	_add_stat("Лом", str(summary.get("scrap", 0)))
	_add_stat("Сид забега", str(summary.get("seed", 0)))
	visible = true


func close() -> void:
	visible = false


func is_open() -> bool:
	return visible


func get_panel() -> PanelContainer:
	return _panel


## All the text on the screen, for tests.
func get_text() -> String:
	var parts := PackedStringArray()
	for node in find_children("*", "Label", true, false):
		parts.append((node as Label).text)
	return "\n".join(parts)


static func killer_text(killer: String) -> String:
	return KILLER_NAMES.get(killer, killer)


func _add_stat(caption: String, value: String) -> void:
	_stats.add_child(UiStyle.label(caption, UiStyle.FONT_BODY, UiStyle.COLOR_TEXT_DIM))
	_stats.add_child(UiStyle.label(value, UiStyle.FONT_BODY))


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = UiStyle.COLOR_DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)

	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.custom_minimum_size.x = PANEL_WIDTH
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(_panel)

	var margin := UiStyle.margin(32)
	_panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 16)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)

	_title = UiStyle.label("", UiStyle.FONT_TITLE)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)

	_stats = GridContainer.new()
	_stats.columns = 2
	_stats.add_theme_constant_override(&"h_separation", 32)
	_stats.add_theme_constant_override(&"v_separation", 6)
	_stats.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_stats)

	var hints := HBoxContainer.new()
	hints.alignment = BoxContainer.ALIGNMENT_CENTER
	hints.add_theme_constant_override(&"separation", 40)
	hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(hints)
	hints.add_child(_make_hint("Enter", "новый забег"))
	hints.add_child(_make_hint("R", "ещё раз с тем же сидом"))


func _make_hint(key: String, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UiStyle.chip(key, UiStyle.COLOR_TEXT, UiStyle.FONT_BODY))
	row.add_child(UiStyle.label(text, UiStyle.FONT_BODY))
	return row
