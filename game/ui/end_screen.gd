## Death and victory screens, built from RunDirector.summary(). The restart keys
## are only shown here; RunOverlay handles them.
## Task 48.5 (the author: «карточка, которая после игры отображается, её бы тоже в
## общем дизайне отрисовать»): drawn as the pause and its «Прокачка» - the pause's
## dim and plate (PauseOverlay.panel_box), the title in our ochre's heavy face,
## cream words, no white, no signal colour (a death no longer orange, a victory no
## longer green). The run's results on the left (RunStatsView, FULL); where, the
## killer, the time, the kills, the scrap and the seed on the right over the run's
## cards (RunCards, as «Прокачка» shows them); the keys' row under them.
class_name EndScreen
extends Control

const RunCards := preload("res://ui/run_cards.gd")
const PANEL_WIDTH := 780.0
## Task 48.5: the results' values' width, the cards' row and most.
const VALUE_WIDTH := 540.0
const CARD_COLUMNS := 6
const CARDS_MOST := 12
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
	"contact": &"END_KILLER_MELEE",
	"area": &"END_KILLER_AREA",
}

var _panel: PanelContainer
var _title: Label
var _stats: GridContainer
## Rules §8яж (A6): the run's results (RunStatsView, FULL).
var _details: RunStatsView
## Task 48.5: the run's cards.
var _cards: RunCards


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
	var won := TITLE_HOST if bool(summary.get("host", false)) else TITLE_PASS if bool(summary.get("pass", false)) else TITLE_VICTORY
	_title.text = tr(won if victory else TITLE_DEATH)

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
	# Rules §8яж (A6): the run's results in full beside them.
	_details.show_stats(summary, RunStatsView.Mode.FULL, false, false)
	# Task 48.5: the run's cards under them.
	# Task 55: the trophies' slots as the run ended, read off the drum.
	preload("res://ui/trophy_slots.gd").into_summary(summary, get_tree())
	_cards.show_cards(summary.get("cards", {}), summary.get("trophies", []))
	visible = true


func close() -> void:
	visible = false


func is_open() -> bool:
	return visible


func get_panel() -> PanelContainer:
	return _panel


## Task 48.5: the run's cards on it.
func cards_view() -> RunCards:
	return _cards


## All the text on the screen, for tests.
func get_text() -> String:
	var parts := PackedStringArray()
	for node in find_children("*", "Label", true, false):
		parts.append((node as Label).text)
	return "\n".join(parts)


static func killer_text(killer: String) -> String:
	return Strings.of(KILLER_NAMES[killer]) if KILLER_NAMES.has(killer) else killer


func _add_stat(caption: String, value: String) -> void:
	_stats.add_child(PauseOverlay.ink_label(caption, UiStyle.FONT_BODY, PauseOverlay.PAPER_DIM))
	_stats.add_child(PauseOverlay.ink_label(value, UiStyle.FONT_BODY, PauseOverlay.PAPER))


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.0, 0.0, 0.02, 0.75)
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
	_panel.add_theme_stylebox_override(&"panel", PauseOverlay.panel_box())
	centre.add_child(_panel)

	var margin := UiStyle.margin(30)
	_panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 16)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)

	_title = PauseOverlay.ink_label("", UiStyle.FONT_TITLE, PauseOverlay.INK_HEAD, true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)
	var rule := ColorRect.new()
	rule.name = "Rule"
	rule.color = Color(PauseOverlay.INK_HEAD, 0.35)
	rule.custom_minimum_size.y = 2.0
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(rule)

	var body := HBoxContainer.new()
	body.name = "Body"
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_theme_constant_override(&"separation", 44)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(body)

	_details = RunStatsView.new()
	_details.value_width = VALUE_WIDTH
	_details.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	body.add_child(_details)

	var right := VBoxContainer.new()
	right.name = "Right"
	right.add_theme_constant_override(&"separation", 22)
	right.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(right)

	_stats = GridContainer.new()
	_stats.columns = 2
	_stats.add_theme_constant_override(&"h_separation", 32)
	_stats.add_theme_constant_override(&"v_separation", 6)
	_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(_stats)

	_cards = RunCards.new()
	_cards.columns = CARD_COLUMNS
	_cards.most = CARDS_MOST
	right.add_child(_cards)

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
	var chip := UiStyle.chip(key, PauseOverlay.INK_HEAD, UiStyle.FONT_BODY)
	chip.add_theme_color_override(&"font_color", PauseOverlay.PAPER)
	row.add_child(chip)
	row.add_child(PauseOverlay.ink_label(text, UiStyle.FONT_BODY, PauseOverlay.PAPER))
	return row
