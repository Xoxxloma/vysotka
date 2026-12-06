## Rules §8н.8, 15а-б (task 19): the run's summary over the shelter after a
## return - «Ярус 1 · комнат N · лом +N · психоз N» (the strings' SUMMARY_LINE;
## the rooms done, R-85; the psychosis as the run ended), no word «смерть». It
## stays SHOW_SEC or till E, a punch or Esc after its first LOCK_SEC; moving never
## closes it.
## Rules §8яж (A6) with §8яж.6: the run's results under the line (RunStatsView,
## SHORT: «Добил», the three that hurt most, the shots with the misfires, the
## psychosis) and «{interact} — дальше» under them; with them it never closes by
## itself - only E, a punch or Esc after LOCK_SEC.
class_name SummaryPlate
extends CanvasLayer

signal closed

const SHOW_SEC := 6.0
const LOCK_SEC := 1.0
const LAYER := 40
const LINE_KEY := "SUMMARY_LINE"
const LINE := "Ярус %d · комнат %d · лом +%d · психоз %d"
## Rules §8с.8 (task 21): the line of a tier with a name (SUMMARY_LINE_NAMED).
const NAMED_KEY := "SUMMARY_LINE_NAMED"
const NAMED := "Ярус %d · %s · комнат %d · лом +%d · психоз %d"
const CLOSE_ACTIONS: Array[StringName] = [&"interact", &"punch", &"pause"]
## §8яж: its last line, how to shut it (the key by the device).
const CLOSE_KEY := &"STATS_CLOSE"

var panel: PanelContainer
var label: Label
## §8яж: the results and the line how to shut it (hidden with no results).
var stats: RunStatsView
var close_hint: Label
var _open: bool = false
var _age: float = 0.0
## §8яж: results shown - it waits for the player, no SHOW_SEC.
var _held: bool = false


func _ready() -> void:
	layer = LAYER
	name = "SummaryPlate"
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel = PanelContainer.new()
	panel.name = "Panel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	panel.position.y = 96.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.035, 0.05, 0.86)
	style.set_content_margin_all(18.0)
	style.set_corner_radius_all(4)
	panel.add_theme_stylebox_override(&"panel", style)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", 10)
	panel.add_child(column)
	label = Label.new()
	label.name = "Line"
	label.add_theme_font_size_override(&"font_size", 30)
	label.add_theme_color_override(&"font_color", Color(0.86, 0.88, 0.9))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	stats = RunStatsView.new()
	stats.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(stats)
	close_hint = UiStyle.label("", UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	close_hint.name = "Close"
	close_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(close_hint)
	add_child(panel)
	panel.visible = false


## The line of `summary` (RunDirector.summary()).
static func line_of(summary: Dictionary) -> String:
	var text := String(TranslationServer.translate(LINE_KEY))
	if text == LINE_KEY or text.is_empty():
		text = LINE
	# Rules §8с.8 (task 21): a tier with a name - «Ярус 2 · Цеха · комнат N ...».
	var tier_name := String(summary.get("tier_name", ""))
	if int(summary.get("tier", 0)) >= 2 and not tier_name.is_empty():
		var named := String(TranslationServer.translate(NAMED_KEY))
		if named.is_empty() or named == String(NAMED_KEY):
			named = NAMED
		return named % [int(summary.get("level", 1)), tier_name, int(summary.get("rooms_done", 0)), int(summary.get("scrap", 0)), roundi(float(summary.get("psychosis", 0.0)))]
	return text % [int(summary.get("level", 1)), int(summary.get("rooms_done", 0)), int(summary.get("scrap", 0)), roundi(float(summary.get("psychosis", 0.0)))]


func show_summary(summary: Dictionary) -> void:
	label.text = line_of(summary)
	# §8яж: the results under it, short; with them it waits for the player.
	stats.show_stats(summary, RunStatsView.Mode.SHORT)
	_held = stats.visible
	close_hint.visible = _held
	close_hint.text = Strings.hint(CLOSE_KEY, Settings.is_gamepad())
	panel.visible = true
	# A Label never shrinks below its text: centred again on it.
	panel.reset_size()
	panel.position.x = (panel.get_viewport_rect().size.x - panel.size.x) * 0.5
	_open = true
	_age = 0.0


func is_open() -> bool:
	return _open


## The summary's line (§8н.8), as before the results.
func text() -> String:
	return label.text if label != null else ""


## §8яж: the results under it, row by row; "" with none.
func stats_text() -> String:
	return stats.get_text() if stats != null and stats.visible else ""


## §8яж: it waits for E, a punch or Esc (results shown).
func is_held() -> bool:
	return _held


func close() -> void:
	if not _open:
		return
	_open = false
	panel.visible = false
	closed.emit()


func _process(delta: float) -> void:
	if not _open:
		return
	_age += delta
	if _age >= SHOW_SEC and not _held:
		close()
		return
	if _age < LOCK_SEC:
		return
	for action in CLOSE_ACTIONS:
		if Input.is_action_just_pressed(action):
			close()
			return


func _unhandled_input(event: InputEvent) -> void:
	# Esc after the first second shuts the summary, not the game into its pause.
	if _open and _age >= LOCK_SEC and event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		close()
