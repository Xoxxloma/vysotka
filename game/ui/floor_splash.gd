## The opening of a floor: its number and name over the upper part of the
## screen for a moment, and, on request, a short fade from black that covers
## the seam where the floor is rebuilt under the player.
##
## It never takes input and never stops the game.
class_name FloorSplash
extends Control

## Seconds the screen stays black before it starts to clear.
const BLACK_HOLD_SEC := 0.12
const BLACK_FADE_SEC := 0.45
## Seconds the name stays fully shown, then fades.
const TITLE_SEC := 1.8
const TITLE_FADE_SEC := 0.5

var _black: ColorRect
var _box: VBoxContainer
var _number: Label
var _title: Label
var _age: float = 0.0
var _running: bool = false
var _blackout: bool = false
var _titled: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Over everything of the HUD, the large plan included.
	z_index = 10
	_black = ColorRect.new()
	_black.name = "Black"
	_black.color = Color(0.0, 0.0, 0.01)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.visible = false
	add_child(_black)
	_box = VBoxContainer.new()
	_box.name = "Title"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_constant_override(&"separation", 2)
	_box.visible = false
	add_child(_box)
	_number = UiStyle.label("", UiStyle.FONT_HEADING, UiStyle.COLOR_TEXT_DIM)
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(_number)
	_title = UiStyle.label("", UiStyle.FONT_TITLE)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(_title)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The upper third: the player in the middle of the screen stays in view.
	_box.anchor_left = 0.0
	_box.anchor_right = 1.0
	_box.anchor_top = 0.2
	_box.anchor_bottom = 0.2
	_box.offset_left = 0.0
	_box.offset_right = 0.0
	set_process(_running)


func _process(delta: float) -> void:
	advance(delta)


## Opens floor `number`. `title` empty: no name is shown. `blackout`: the screen
## starts black and clears.
func show_floor(number: int, title: String, blackout: bool) -> void:
	_blackout = blackout
	_titled = not title.is_empty()
	_number.text = "ЭТАЖ %d" % number
	_title.text = title.to_upper()
	_age = 0.0
	_running = _blackout or _titled
	set_process(_running)
	_apply()


func clear() -> void:
	_running = false
	_blackout = false
	_titled = false
	set_process(false)
	_apply()


## True while anything of the opening is on the screen.
func is_running() -> bool:
	return _running


## 0..1: how black the screen is now.
func blackness() -> float:
	return _black.color.a if _black.visible else 0.0


## The name on the screen now; empty when none is shown.
func get_title_text() -> String:
	return _title.text if _box.visible else ""


func get_number_text() -> String:
	return _number.text if _box.visible else ""


## One step of time. Called from _process; tests call it directly.
func advance(delta: float) -> void:
	if not _running:
		return
	_age += delta
	if _age >= maxf(_black_end(), _title_end()):
		clear()
		return
	_apply()


func _black_end() -> float:
	return BLACK_HOLD_SEC + BLACK_FADE_SEC if _blackout else 0.0


func _title_end() -> float:
	return TITLE_SEC + TITLE_FADE_SEC if _titled else 0.0


func _apply() -> void:
	var black := 0.0
	if _running and _blackout and _age < _black_end():
		black = 1.0 if _age <= BLACK_HOLD_SEC else 1.0 - (_age - BLACK_HOLD_SEC) / BLACK_FADE_SEC
	_black.visible = black > 0.0
	_black.color.a = black
	var title := 0.0
	if _running and _titled and _age < _title_end():
		title = 1.0 if _age <= TITLE_SEC else 1.0 - (_age - TITLE_SEC) / TITLE_FADE_SEC
	_box.visible = title > 0.0
	_box.modulate.a = title
