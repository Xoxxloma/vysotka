## The house speaks: one line of text at the bottom of the screen, where it is
## read without covering the fight. It comes up, stays for a few seconds and
## fades. A new line replaces the old one, but not before the old one has had
## time to be read: lines that come one after another wait their turn, and of
## several that wait only the last is shown. It never blinks.
##
## The time runs in game time: the line waits with the pause.
class_name HouseLine
extends PanelContainer

## Seconds a line stays fully shown.
const SHOW_SEC := 4.5
const FADE_IN_SEC := 0.2
const FADE_OUT_SEC := 0.5
## A line is on the screen at least this long before the next one takes its place.
const MIN_SHOW_SEC := 1.2
const MAX_WIDTH := 900.0

var _label: Label
var _age: float = 0.0
var _shown: bool = false
## The line that waits for the one on the screen to have its minimum time.
var _pending: String = ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := UiStyle.panel_box(Color(UiStyle.COLOR_TEXT_DIM, 0.45), Color(0.02, 0.03, 0.05, 0.72), 1)
	box.content_margin_left = 18.0
	box.content_margin_right = 18.0
	box.content_margin_top = 8.0
	box.content_margin_bottom = 8.0
	add_theme_stylebox_override(&"panel", box)
	_label = UiStyle.label("", UiStyle.FONT_BODY)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_label)
	visible = false


func _ready() -> void:
	set_process(_shown)


func _process(delta: float) -> void:
	advance(delta)


## Shows `text` instead of whatever is shown: at once, or as soon as the line on
## the screen has had MIN_SHOW_SEC. Empty text hides the line at once.
func say(text: String) -> void:
	var clean := text.strip_edges()
	if clean.is_empty():
		clear()
		return
	if _shown and _age < MIN_SHOW_SEC:
		_pending = clean
		return
	_show(clean)


func _show(clean: String) -> void:
	_pending = ""
	_label.text = clean
	# A long line wraps instead of running across the whole screen.
	var one_line := _label.get_theme_font(&"font").get_string_size(
		clean, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _label.get_theme_font_size(&"font_size")
	).x
	if one_line > MAX_WIDTH:
		_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_label.custom_minimum_size.x = MAX_WIDTH
	else:
		_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		_label.custom_minimum_size.x = 0.0
	_age = 0.0
	_shown = true
	visible = true
	modulate.a = 0.0
	# The panel is never sized by hand: it grows from the point it is anchored at
	# to fit the text, so a short line after a long one is short again.
	set_process(true)


func clear() -> void:
	_pending = ""
	_shown = false
	visible = false
	set_process(false)


func is_shown() -> bool:
	return _shown


## The line on the screen now; empty when there is none.
func get_text() -> String:
	return _label.text if _shown else ""


## The line that waits its turn; empty when none does.
func get_pending_text() -> String:
	return _pending


## One step of game time. Called from _process; tests call it directly.
func advance(delta: float) -> void:
	if not _shown:
		return
	_age += delta
	if not _pending.is_empty() and _age >= MIN_SHOW_SEC:
		_show(_pending)
		return
	var total := FADE_IN_SEC + SHOW_SEC + FADE_OUT_SEC
	if _age >= total:
		clear()
		return
	if _age < FADE_IN_SEC:
		modulate.a = _age / FADE_IN_SEC
	elif _age > FADE_IN_SEC + SHOW_SEC:
		modulate.a = 1.0 - (_age - FADE_IN_SEC - SHOW_SEC) / FADE_OUT_SEC
	else:
		modulate.a = 1.0
