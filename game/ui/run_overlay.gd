## Run UI: the floor line at the top, the implant choice and the end screens.
## It only listens to the RunDirector and calls choose_index(); it owns no rules.
class_name RunOverlay
extends CanvasLayer

const COLOR_ACCENT := Color(0.1, 0.9, 1.0)
const COLOR_DANGER := Color(1.0, 0.35, 0.2)
const TAG_NAMES: Dictionary[StringName, String] = {
	&"gun": "СТВОЛ", &"melee": "УДАР", &"dash": "РЫВОК", &"body": "ТЕЛО",
}

var _director: RunDirector
var _floor_label: Label
var _panel: PanelContainer
var _title: Label
var _body: Label
var _wave_text: String = ""
var _floor_text: String = ""


func _ready() -> void:
	layer = 50
	_build_ui()
	Events.wave_started.connect(_on_wave_started)


## Call once, before the director begins a run.
func bind(director: RunDirector) -> void:
	_director = director
	director.floor_started.connect(_on_floor_started)
	director.offer_ready.connect(_on_offer_ready)
	director.implant_taken.connect(_on_implant_taken)
	director.run_ended.connect(_on_run_ended)


func _unhandled_input(event: InputEvent) -> void:
	if _director == null:
		return
	for index in 3:
		if event.is_action_pressed(StringName("choose_%d" % (index + 1))):
			if _director.choose_index(index):
				get_viewport().set_input_as_handled()
			return


func is_panel_visible() -> bool:
	return _panel.visible


func get_panel_text() -> String:
	return _title.text + "\n" + _body.text


func get_floor_text() -> String:
	return _floor_label.text


func _build_ui() -> void:
	_floor_label = Label.new()
	_floor_label.name = "FloorLabel"
	_floor_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_floor_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_floor_label.offset_top = 8.0
	_floor_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_floor_label.add_theme_font_size_override(&"font_size", 22)
	_floor_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_floor_label)

	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.custom_minimum_size = Vector2(720.0, 0.0)
	_panel.visible = false
	add_child(_panel)

	var margin := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		margin.add_theme_constant_override(side, 24)
	_panel.add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 14)
	margin.add_child(column)

	_title = Label.new()
	_title.name = "Title"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override(&"font_size", 30)
	column.add_child(_title)

	_body = Label.new()
	_body.name = "Body"
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_theme_font_size_override(&"font_size", 20)
	column.add_child(_body)


func _show_panel(title: String, body: String, color: Color) -> void:
	_title.text = title
	_title.modulate = color
	_body.text = body
	_panel.visible = true


func _refresh_floor_label() -> void:
	_floor_label.text = _floor_text + ("   " + _wave_text if not _wave_text.is_empty() else "")


func _on_floor_started(plan: FloorPlan) -> void:
	_panel.visible = false
	_floor_text = "ЭТАЖ %d" % plan.number
	if plan.is_boss:
		_floor_text += " · УПРАВДОМ"
	_wave_text = ""
	_refresh_floor_label()


func _on_wave_started(index: int, total: int) -> void:
	_wave_text = "волна %d/%d" % [index + 1, total] if total > 1 else ""
	_refresh_floor_label()


func _on_offer_ready(implants: Array[ImplantDef]) -> void:
	var lines := PackedStringArray()
	for index in implants.size():
		var implant := implants[index]
		lines.append("[%d]  %s  ·  %s\n       %s" % [
			index + 1, implant.title, TAG_NAMES.get(implant.tag, ""), implant.text,
		])
	_show_panel("ЭТАЖ ЗАЧИЩЕН — ВЫБЕРИ ИМПЛАНТ", "\n\n".join(lines), COLOR_ACCENT)


func _on_implant_taken(_implant: ImplantDef) -> void:
	_panel.visible = false


func _on_run_ended(summary: Dictionary) -> void:
	var seconds: int = roundi(summary["time_sec"])
	var lines := PackedStringArray()
	if summary["victory"]:
		lines.append("Управдом повержен. Этажи 50–41 зачищены.")
	else:
		lines.append("Этаж %d.  Убил: %s" % [summary["floor"], _killer_text(summary["killer"])])
	@warning_ignore("integer_division")
	lines.append("Время боя %d:%02d   ·   убито врагов: %d" % [seconds / 60, seconds % 60, summary["kills"]])
	lines.append("Импланты: %s" % _implants_text(summary["implants"]))
	lines.append("Сид забега: %d" % summary["seed"])
	lines.append("")
	lines.append("[R] ещё раз с тем же сидом      [N] новый забег")
	if summary["victory"]:
		_show_panel("ПОБЕДА", "\n".join(lines), COLOR_ACCENT)
	else:
		_show_panel("ТЫ УБИТ", "\n".join(lines), COLOR_DANGER)


static func _killer_text(killer: String) -> String:
	match killer:
		"":
			return "неизвестно"
		"melee":
			return "удар"
		"bullet":
			return "выстрел"
		"area":
			return "удар по площади"
	return killer


static func _implants_text(ids: Array) -> String:
	if ids.is_empty():
		return "нет"
	var titles := PackedStringArray()
	for id: StringName in ids:
		var implant := ImplantDb.find(id)
		titles.append(implant.title if implant != null else String(id))
	return ", ".join(titles)
