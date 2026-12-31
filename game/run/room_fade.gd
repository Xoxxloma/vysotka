## Rules §8ю.4: a door taken, the screen goes dark, the next room is built in the dark and the dark
## holds while it draws its first frames (DRAWN_FRAMES) - the build's frozen frames not seen; a run's
## start too (cover()). `room/fade` the whole of it, half coming, half going; 0 none (TestCase pins 0).
class_name RoomFade
extends CanvasLayer

## Over the HUD (50) and the discharge's flash (60, CursedFlash), under the pause (90) and F1 (100).
const LAYER := 80
## The new room's frames drawn in the full dark after its build's own.
const DRAWN_FRAMES := 2
const WAIT_MAX_SEC := 10.0
## The new room's dark holds this long at most while `settled` of through() is false.
const SETTLE_MAX_SEC := 0.8
## A covered start lifts after this many smooth frames in a row.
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
## A covered start's bar - the loading screen's (LoadingScreen),
## full, breathing while it holds.
var bar: ColorRect
var _age: float = 0.0
## True from a door to the next room's build (the old room is being left).
var coming: bool = false
var _tween: Tween
## Frames left in the full dark after the build (-1: not holding).
var _hold: int = -1
var _lift_sec: float = 0.0
## The next room's build put off in the full dark till what it is made of is loaded (`loaded` of through()), at most
## the seconds of WAIT_MAX_SEC.
var _due := Callable()
var _due_ready := Callable()
var _wait_left: float = 0.0
## What says the room just built may be seen (empty: its drawn frames are enough), the seconds it may still hold.
var _room_settled := Callable()
var _settle_left: float = 0.0
## A covered start - what says the scene is ready (empty: none),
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
## at the end of this frame, nothing shown. A door taken while
## the last dark still lifts: the dark comes back from where it is. The full dark waits, its bar at the bottom,
## while `loaded` is false; the new room's holds past its drawn frames while `settled` is, SETTLE_MAX_SEC at most.
## `first` - what plays over the full dark before all that: called with what it calls once it is over (0: not called).
func through(then: Callable, total: float, loaded := Callable(), settled := Callable(), first := Callable()) -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	_hold = -1
	_ready_check = Callable()
	_due = Callable()
	bar.visible = false
	if total <= 0.0:
		_clear()
		then.call_deferred()
		return
	visible = true
	coming = true
	_room_settled = settled
	_settle_left = SETTLE_MAX_SEC
	_lift_sec = total * 0.5
	_tween = create_tween()
	_tween.tween_property(dark, ^"color:a", 1.0, total * 0.5 * (1.0 - dark.color.a))
	var on := _in_the_dark.bind(then, loaded)
	_tween.tween_callback(first.bind(on) if first.is_valid() else on)


## The full dark at once, held while `settled` is false and then
## SETTLED_FRAMES smooth frames, at most `max_sec`; then it lifts over `lift`. A run's start under
## it: the scene built and the shelter's enemies warmed in the dark, the first frames' shaders and
## loads not seen. Nothing paused, no input waited for.
func cover(settled: Callable, lift: float, max_sec: float) -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	visible = true
	coming = false
	dark.color.a = 1.0
	_hold = -1
	_lift_sec = lift
	_due = Callable()
	_room_settled = Callable()
	_ready_check = settled
	_cover_left = max_sec
	_settled = 0
	bar.visible = true


## True while a covered start holds its dark.
func is_covering() -> bool:
	return _ready_check.is_valid()


## True while the dark is full.
func is_dark() -> bool:
	return visible and is_equal_approx(dark.color.a, 1.0)


## True from a door to the dark lifted.
func is_on() -> bool:
	return visible


func _in_the_dark(then: Callable, loaded: Callable) -> void:
	_tween = null
	if loaded.is_valid() and not _says(loaded):
		_due = then
		_due_ready = loaded
		_wait_left = WAIT_MAX_SEC
		bar.visible = true
		return
	_build(then)


func _build(then: Callable) -> void:
	coming = false
	then.call()
	_hold = DRAWN_FRAMES + 1


func _process(delta: float) -> void:
	if _due.is_valid():
		_age += delta
		_place_bar()
		_wait_left -= delta
		if _wait_left > 0.0 and not _says(_due_ready):
			return
		var then := _due
		_due = Callable()
		bar.visible = false
		_build(then)
		return
	if _ready_check.is_valid():
		_age += delta
		_place_bar()
		_cover_left -= delta
		if _cover_left > 0.0:
			if not _says(_ready_check):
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
	if _room_settled.is_valid() and _settle_left > 0.0 and not _says(_room_settled):
		_settle_left -= delta
		_hold = 1
		return
	_room_settled = Callable()
	_hold = -1
	_tween = create_tween()
	_tween.tween_property(dark, ^"color:a", 0.0, _lift_sec)
	_tween.tween_callback(_clear)


## What `check` (a func() -> bool) answers.
static func _says(check: Callable) -> bool:
	var answer: bool = check.call()
	return answer


func _clear() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	_hold = -1
	_ready_check = Callable()
	_due = Callable()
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
