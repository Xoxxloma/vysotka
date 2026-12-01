## The dark screen of the blindness glitch: covers its whole rect for as long as
## Events.blind_requested asks. A request during the dark keeps the longer of
## the two times. Put it above the world and below the HUD, on the full screen.
## Rules: docs/features/drum-brawl/design.md, section 6.
class_name BlindOverlay
extends ColorRect

## Near black with the violet of a glitch in it.
const COLOR_DARK := Color(0.06, 0.02, 0.1, 0.97)

var _left: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = COLOR_DARK
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	Events.blind_requested.connect(blind)


func _process(delta: float) -> void:
	advance(delta)


## Darkens the screen for `seconds`.
func blind(seconds: float) -> void:
	_left = maxf(_left, seconds)
	visible = _left > 0.0


## Moves the timer by `delta` seconds.
func advance(delta: float) -> void:
	if _left <= 0.0:
		return
	_left = maxf(_left - delta, 0.0)
	if _left <= 0.0:
		visible = false


func is_blind() -> bool:
	return _left > 0.0


func time_left() -> float:
	return _left
