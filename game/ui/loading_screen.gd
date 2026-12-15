## Task 27, §8 («Продолжить» froze the menu's picture 4 s: the game's scene built
## at once, its props' models and pictures read on the main thread): the menu's
## «Продолжить» / «Новая игра» go through it - the menu goes dark over FADE_SEC,
## a thin bar at the bottom shows the props' loads (PropPreload, begun with the
## menu) going on in the loader's threads, the screen alive; once they are done
## and DRAWN_FRAMES were drawn full, `done` - the game's scene is changed to in
## the dark, its own start covered (RoomFade.cover) till it is ready. Never
## longer than MAX_SEC. No signal colour: a dim white bar on black.
class_name LoadingScreen
extends CanvasLayer

signal done

## Over the menu and the settings.
const LAYER := 95
const FADE_SEC := 0.25
const DRAWN_FRAMES := 2
const MAX_SEC := 20.0
const BAR_SIZE := Vector2(360.0, 3.0)
## From the bottom of the screen.
const BAR_BOTTOM := 96.0
const BAR_COLOR := Color(1.0, 1.0, 1.0, 0.6)
const BAR_BACK := Color(1.0, 1.0, 1.0, 0.12)
## The bar's fill goes to the loads' share this fast (a share a second).
const FILL_SPEED := 1.5

var dark: ColorRect
var bar_back: ColorRect
var bar: ColorRect
var _ready_check := Callable()
var _progress := Callable()
var _open: bool = false
var _faded: bool = false
var _left: float = 0.0
var _hold: int = -1
var _shown: float = 0.0
var _age: float = 0.0


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	dark = ColorRect.new()
	dark.name = "Dark"
	dark.color = Color(0.0, 0.0, 0.0, 0.0)
	dark.mouse_filter = Control.MOUSE_FILTER_STOP
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dark)
	bar_back = _bar_rect("BarBack", BAR_BACK)
	bar = _bar_rect("Bar", BAR_COLOR)
	visible = false


## The dark comes; `ready` (the loads done) and `progress` (their share, 0-1) read
## every frame after it.
func open(ready: Callable, progress: Callable) -> void:
	_ready_check = ready
	_progress = progress
	_open = true
	_faded = false
	_hold = -1
	_left = MAX_SEC
	_shown = 0.0
	visible = true
	dark.color.a = 0.0
	bar_back.visible = false
	bar.visible = false
	var tween := create_tween()
	tween.tween_property(dark, ^"color:a", 1.0, FADE_SEC)
	tween.tween_callback(_on_dark)


func is_open() -> bool:
	return _open


## The bar's fill shown now (0-1).
func shown() -> float:
	return _shown


func _on_dark() -> void:
	_faded = true
	bar_back.visible = true
	bar.visible = true


func _process(delta: float) -> void:
	if not _open:
		return
	_age += delta
	var share := clampf(float(_progress.call()), 0.0, 1.0) if _progress.is_valid() else 1.0
	_shown = move_toward(_shown, maxf(share, _shown), delta * FILL_SPEED)
	_place_bar()
	if _hold >= 0:
		_hold -= 1
		if _hold < 0:
			_open = false
			done.emit()
		return
	if not _faded:
		return
	_left -= delta
	if _left > 0.0 and _ready_check.is_valid() and not bool(_ready_check.call()):
		return
	_shown = 1.0
	_place_bar()
	_hold = DRAWN_FRAMES


func _place_bar() -> void:
	var view := get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1600.0, 900.0)
	var at := Vector2((view.x - BAR_SIZE.x) * 0.5, view.y - BAR_BOTTOM)
	bar_back.position = at
	bar_back.size = BAR_SIZE
	bar.position = at
	bar.size = Vector2(BAR_SIZE.x * _shown, BAR_SIZE.y)
	# Alive while it waits: the fill breathes a little.
	bar.color.a = BAR_COLOR.a * (0.75 + 0.25 * sin(_age * 5.0))


func _bar_rect(name_of: String, color: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.name = name_of
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.visible = false
	add_child(rect)
	return rect
