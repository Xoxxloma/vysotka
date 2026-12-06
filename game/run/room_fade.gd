## Rules §8ю.4 (task 21, the rooms' transitions after §8н.6): a door taken, the
## screen goes dark, the next room is built in the dark, the dark stays while the
## new room draws its first frames (the build's and DRAWN_FRAMES more), then
## lifts - the build's frozen frame and the slow frames after it are not seen.
## `room/fade` (RunDirector) the whole of it: half the dark coming, half going.
## 0 - none, the room at once as before §8ю (TestCase pins 0).
class_name RoomFade
extends CanvasLayer

## Over the HUD (50) and the cursed flash (60), under the pause (90) and F1 (100).
const LAYER := 80
## The new room's frames drawn in the full dark after its build's own.
const DRAWN_FRAMES := 2

## The dark: black (no signal colour), over the whole screen, never a click.
var dark: ColorRect
## True from a door to the next room's build (the old room is being left).
var coming: bool = false
var _tween: Tween
## Frames left in the full dark after the build (-1: not holding).
var _hold: int = -1
var _lift_sec: float = 0.0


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
	visible = false


## Calls `then` (the next room's build) in the dark of `total` seconds; with 0
## at the end of this frame, nothing shown (as before §8ю). A door taken while
## the last dark still lifts: the dark comes back from where it is.
func through(then: Callable, total: float) -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	_hold = -1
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


## True from a door to the dark lifted.
func is_on() -> bool:
	return visible


func _in_the_dark(then: Callable) -> void:
	_tween = null
	coming = false
	then.call()
	_hold = DRAWN_FRAMES + 1


func _process(_delta: float) -> void:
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
	dark.color.a = 0.0
	visible = false
	coming = false
