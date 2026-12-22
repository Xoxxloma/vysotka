## Rules §8ю.4 (task 21, the rooms' transitions after §8н.6): a door taken, the
## screen goes dark, the next room is built in the dark, the dark stays while the
## new room draws its first frames (the build's and DRAWN_FRAMES more), then
## lifts - the build's frozen frame and the slow frames after it are not seen.
## `room/fade` (RunDirector) the whole of it: half the dark coming, half going.
## 0 - none, the room at once as before §8ю (TestCase pins 0).
##
## Task 27, §8: a run's start under it too (cover) - the scene built in the full
## dark, the shelter's enemies warmed in it, lifted once the director says all is
## ready and SETTLED_FRAMES frames in a row came under SETTLED_SEC (the first
## frames' shaders and loads not seen); never later than its `max_sec`. Nothing
## paused, no input waited for.
class_name RoomFade
extends CanvasLayer

## Over the HUD (50) and the discharge's flash (60, CursedFlash), under the pause (90) and F1 (100).
const LAYER := 80
## The new room's frames drawn in the full dark after its build's own.
const DRAWN_FRAMES := 2
## Task 27, §8: a covered start lifts after this many smooth frames in a row.
const SETTLED_FRAMES := 3
const SETTLED_SEC := 0.034
## The loads' bar at the bottom (LoadingScreen's and this dark's): its size, how far from the
## bottom of the screen, its colour and its back.
const BAR_SIZE := Vector2(360.0, 3.0)
const BAR_BOTTOM := 96.0
const BAR_COLOR := Color(1.0, 1.0, 1.0, 0.6)
const BAR_BACK := Color(1.0, 1.0, 1.0, 0.12)

## The dark: black (no signal colour), over the whole screen, never a click.
var dark: ColorRect
## Task 27, §8: a covered start's bar - the loading screen's (LoadingScreen),
## full, breathing while it holds.
var bar: ColorRect
var _age: float = 0.0
## True from a door to the next room's build (the old room is being left).
var coming: bool = false
var _tween: Tween
## Frames left in the full dark after the build (-1: not holding).
var _hold: int = -1
var _lift_sec: float = 0.0
## Task 27, §8: a covered start - what says the scene is ready (empty: none),
## the seconds it may still hold, the smooth frames in a row since it was ready.
var _ready_check := Callable()
var _cover_left: float = 0.0
var _settled: int = 0


func _ready() -> void:
	layer = LAYER
	# A pause in the middle neither holds the dark nor the room's build.
	process_mode = Node.PROCESS_MODE_ALWAYS
	dark = ColorRect.new()
	dark.name = "Dark"
	dark.color = Color(0.0, 0.0, 0.0, 0.0)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dark)
	bar = ColorRect.new()
	bar.name = "Bar"
	bar.color = BAR_COLOR
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.visible = false
	add_child(bar)
	visible = false


## Calls `then` (the next room's build) in the dark of `total` seconds; with 0
## at the end of this frame, nothing shown (as before §8ю). A door taken while
## the last dark still lifts: the dark comes back from where it is.
func through(then: Callable, total: float) -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	_hold = -1
	_ready_check = Callable()
	bar.visible = false
	if total <= 0.0:
		_clear()
		then.call_deferred()
		return
	visible = true
	coming = true
	_lift_sec = total * 0.5
	_tween = create_tween()
	_tween.tween_property(dark, ^"color:a", 1.0, total * 0.5 * (1.0 - dark.color.a))
	_tween.tween_callback(_in_the_dark.bind(then))


## Task 27, §8: the full dark at once, held while `ready` is false and then
## SETTLED_FRAMES smooth frames, at most `max_sec`; then it lifts over `lift`.
func cover(ready: Callable, lift: float, max_sec: float) -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	visible = true
	coming = false
	dark.color.a = 1.0
	_hold = -1
	_lift_sec = lift
	_ready_check = ready
	_cover_left = max_sec
	_settled = 0
	bar.visible = true


## True while a covered start holds its dark.
func is_covering() -> bool:
	return _ready_check.is_valid()


## True from a door to the dark lifted.
func is_on() -> bool:
	return visible


func _in_the_dark(then: Callable) -> void:
	_tween = null
	coming = false
	then.call()
	_hold = DRAWN_FRAMES + 1


func _process(delta: float) -> void:
	if _ready_check.is_valid():
		_age += delta
		_place_bar()
		_cover_left -= delta
		if _cover_left > 0.0:
			if not bool(_ready_check.call()):
				_settled = 0
				return
			_settled = _settled + 1 if delta < SETTLED_SEC else 0
			if _settled < SETTLED_FRAMES:
				return
		_ready_check = Callable()
		bar.visible = false
		_hold = 1
	if _hold < 0:
		return
	_hold -= 1
	if _hold > 0:
		return
	_hold = -1
	_tween = create_tween()
	_tween.tween_property(dark, ^"color:a", 0.0, _lift_sec)
	_tween.tween_callback(_clear)


func _clear() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	_hold = -1
	_ready_check = Callable()
	bar.visible = false
	dark.color.a = 0.0
	visible = false
	coming = false


## The covered start's bar where the loading screen had it, breathing.
func _place_bar() -> void:
	var view := get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1600.0, 900.0)
	bar.position = Vector2((view.x - BAR_SIZE.x) * 0.5, view.y - BAR_BOTTOM)
	bar.size = BAR_SIZE
	bar.color.a = BAR_COLOR.a * (0.75 + 0.25 * sin(_age * 5.0))
