## Death and victory screens, built from RunDirector.summary(). The restart keys
## are only shown here; RunOverlay handles them.
class_name EndScreen
extends Control

const PANEL_WIDTH := 780.0
## Rules §8н.13 (task 19): the texts are keys of the strings table.
const TITLE_DEATH := &"END_DEATH"
const TITLE_VICTORY := &"END_VICTORY"
## Rules §8яг (the scriptwriter's 56e8391): a pass - the roof core's fall - «ДОМ ПРОЙДЕН».
const TITLE_PASS := &"END_PASS"
## Rules §8яе.0: the Host fallen - the arena won, no pass («ЭФИР ОКОНЧЕН»).
const TITLE_HOST := &"END_HOST"
const PLACE_TEXT := &"END_PLACE"
const PLACE_NAMED_TEXT := &"END_PLACE_NAMED"
## What a hit is called when nobody is to blame for it, by HitInfo kind (keys).
const KILLER_NAMES: Dictionary[String, StringName] = {
	"": &"END_KILLER_NONE",
	"melee": &"END_KILLER_MELEE",
	"throw": &"END_KILLER_THROW",
	"drum": &"END_KILLER_DRUM",
	"glitch": &"END_KILLER_GLITCH",
	"contact": &"END_KILLER_MELEE",
	"area": &"END_KILLER_AREA",
}

var _panel: PanelContainer
var _title: Label
var _stats: GridContainer
## Rules §8яж (A6): the run's results (RunStatsView, FULL).
var _details: RunStatsView


## Rules §8э.3: the keys' row.
var _hints: HBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()
	# Rules §8э.3 (task 21): its keys by the device of the last input.
	Settings.device_changed.connect(func(_gamepad: bool) -> void: _fill_hints())


## Rules §8э.3: «Enter / A — новый забег», «R / X — тот же» - the keys the actions have.
func _fill_hints() -> void:
	if _hints == null:
		return
	for child in _hints.get_children():
		child.queue_free()
	var pad := Settings.is_gamepad()
	_hints.add_child(_make_hint(Settings.key_name(&"confirm", pad), tr(&"END_NEW_RUN")))
	_hints.add_child(_make_hint(Settings.key_name(&"drum_spin", pad), tr(&"END_SAME_SEED")))


## Keys of `summary`: victory, level, room, rooms, seed, killer, time_sec, kills, scrap.
func show_summary(summary: Dictionary) -> void:
	Events.sfx.emit(&"run_end", Vector3.INF)  # Task 47.7b, No. 85.
	var victory: bool = summary.get("victory", false)
	var color := UiStyle.COLOR_VICTORY if victory else UiStyle.COLOR_DEATH
	var won := TITLE_HOST if bool(summary.get("host", false)) else TITLE_PASS if bool(summary.get("pass", false)) else TITLE_VICTORY
	_title.text = tr(won if victory else TITLE_DEATH)
	_title.add_theme_color_override(&"font_color", color)
	_panel.add_theme_stylebox_override(&"panel", UiStyle.panel_box(color))

	for child in _stats.get_children():
		_stats.remove_child(child)
		child.queue_free()
	# Rules §8с.8 (task 21): a tier with a name - «Ярус 2 · Цеха · комната N/M».
	var tier_name := String(summary.get("tier_name", ""))
	if int(summary.get("tier", 0)) >= 2 and not tier_name.is_empty():
		_add_stat(tr(&"END_WHERE"), tr(PLACE_NAMED_TEXT) % [summary.get("level", 1), tier_name, summary.get("room", 1), summary.get("rooms", 1)])
	else:
		_add_stat(tr(&"END_WHERE"), tr(PLACE_TEXT) % [summary.get("level", 1), summary.get("room", 1), summary.get("rooms", 1)])
	if not victory:
		# Rules §8яж.6: with the run's results, the blow that finished him - who and how.
		var last: Dictionary = (summary.get("stats", {}) as Dictionary).get("last_blow", {})
		_add_stat(tr(&"END_KILLED_BY"), RunStatsView.blow_text(last) if not last.is_empty() else killer_text(summary.get("killer", "")))
	_add_stat(tr(&"END_TIME"), UiStyle.clock_text(summary.get("time_sec", 0.0)))
	_add_stat(tr(&"END_KILLS"), str(summary.get("kills", 0)))
	_add_stat(tr(&"END_SCRAP"), str(summary.get("scrap", 0)))
	_add_stat(tr(&"END_SEED"), str(summary.get("seed", 0)))
	# Rules §8яж (A6): the run's results in full under them.
	_details.show_stats(summary, RunStatsView.Mode.FULL, false, false)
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
	return Strings.of(KILLER_NAMES[killer]) if KILLER_NAMES.has(killer) else killer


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

	_details = RunStatsView.new()
	_details.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_details)

	_hints = HBoxContainer.new()
	_hints.name = "Hints"
	_hints.alignment = BoxContainer.ALIGNMENT_CENTER
	_hints.add_theme_constant_override(&"separation", 40)
	_hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_hints)
	_fill_hints()


func _make_hint(key: String, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UiStyle.chip(key, UiStyle.COLOR_TEXT, UiStyle.FONT_BODY))
	row.add_child(UiStyle.label(text, UiStyle.FONT_BODY))
	return row
