## Death and victory screens, built from RunDirector.summary(). The restart keys
## are only shown here; main.gd handles them.
class_name EndScreen
extends Control

const PANEL_WIDTH := 780.0
## The floor below the last one of a run: where the player is once he is out.
const EXIT_FLOOR := 40
const LEVELS_EXIT_FLOOR := 47
const VICTORY_TEXT := "Управдом повержен. Этажи 50–41 зачищены."
const LEVELS_VICTORY_TEXT := "Этаж %d. Ты вышел из секции."
const KILLER_NAMES: Dictionary[String, String] = {
	"": "неизвестно",
	"melee": "удар",
	"bullet": "выстрел",
	"contact": "столкновение",
	"area": "удар по площади",
	"dash": "рывок",
}

var _panel: PanelContainer
var _title: Label
var _subtitle: Label
var _stats: GridContainer
var _implants: HFlowContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


## Keys of `summary`: victory, floor, seed, killer, time_sec, kills, implants,
## and levels (true for a run of assembled floors: three of them, left by an exit).
func show_summary(summary: Dictionary) -> void:
	var victory: bool = summary.get("victory", false)
	var color := UiStyle.COLOR_VICTORY if victory else UiStyle.COLOR_DEATH
	_title.text = "ПОБЕДА" if victory else "ТЫ УБИТ"
	_title.add_theme_color_override(&"font_color", color)
	_panel.add_theme_stylebox_override(&"panel", UiStyle.panel_box(color))
	var floor_number: int = summary.get("floor", 0)
	var levels: bool = summary.get("levels", false)
	if victory:
		# The lift went down from the last floor: the player is one floor below it.
		_subtitle.text = LEVELS_VICTORY_TEXT % (floor_number - 1) if levels else VICTORY_TEXT
	else:
		var exit_floor := LEVELS_EXIT_FLOOR if levels else EXIT_FLOOR
		_subtitle.text = "До выхода оставалось этажей: %d" % maxi(floor_number - exit_floor, 0)

	for child in _stats.get_children():
		_stats.remove_child(child)
		child.queue_free()
	_add_stat("Этаж", str(floor_number))
	if not victory:
		_add_stat("Убил", killer_text(summary.get("killer", "")))
	_add_stat("Время боя", UiStyle.clock_text(summary.get("time_sec", 0.0)))
	_add_stat("Убито врагов", str(summary.get("kills", 0)))
	_add_stat("Сид забега", str(summary.get("seed", 0)))

	for child in _implants.get_children():
		_implants.remove_child(child)
		child.queue_free()
	var ids: Array = summary.get("implants", [])
	if ids.is_empty():
		_implants.add_child(UiStyle.label("нет", UiStyle.FONT_BODY, UiStyle.COLOR_TEXT_DIM))
	for id: StringName in ids:
		var implant := ImplantDb.find(id)
		if implant == null:
			_implants.add_child(UiStyle.chip(String(id), UiStyle.COLOR_TEXT_DIM))
		else:
			_implants.add_child(UiStyle.chip(implant.title, UiStyle.tag_color(implant.tag)))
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
	_subtitle = UiStyle.label("", UiStyle.FONT_BODY, UiStyle.COLOR_TEXT_DIM)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_subtitle)

	_stats = GridContainer.new()
	_stats.columns = 2
	_stats.add_theme_constant_override(&"h_separation", 32)
	_stats.add_theme_constant_override(&"v_separation", 6)
	_stats.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_stats)

	var implants_title := UiStyle.label("ИМПЛАНТЫ", UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	implants_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(implants_title)
	_implants = HFlowContainer.new()
	_implants.alignment = FlowContainer.ALIGNMENT_CENTER
	_implants.add_theme_constant_override(&"h_separation", 8)
	_implants.add_theme_constant_override(&"v_separation", 8)
	_implants.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_implants)

	var hints := HBoxContainer.new()
	hints.alignment = BoxContainer.ALIGNMENT_CENTER
	hints.add_theme_constant_override(&"separation", 40)
	hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(hints)
	hints.add_child(_make_hint("R", "ещё раз с тем же сидом"))
	hints.add_child(_make_hint("N", "новый забег"))


func _make_hint(key: String, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UiStyle.chip(key, UiStyle.COLOR_TEXT, UiStyle.FONT_BODY))
	row.add_child(UiStyle.label(text, UiStyle.FONT_BODY))
	return row
