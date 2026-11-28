## The hunt line of the HUD. While the house is only looking for the player it
## shows how close the next call for reinforcements is. While a loudspeaker is
## calling it changes its look and counts down the time left to stop the call.
## While a snitch runs to a loudspeaker it says so, with no bar and no countdown:
## how far the snitch still has to go is seen on the snitch itself.
## Hidden when the level is 0, nobody is calling and no snitch is running.
##
## The countdown runs in game time: it stops with the pause and slows with a
## hit-stop, like the call itself. _process runs only during a call.
class_name HuntMeter
extends VBoxContainer

const BAR_WIDTH := 280.0
const BAR_HEIGHT := 10.0
## The bar is thicker during a call: the change is read without colour.
const CALL_BAR_HEIGHT := 16.0
const CAPTION_IDLE := "РОЗЫСК"
const CAPTION_CALL := "ВЫЗОВ"
const CAPTION_RUNNER := "СТУКАЧ БЕЖИТ"
const BLINK_HZ := 3.0
## Levels below this are "no hunt": the meter is hidden.
const LEVEL_EPSILON := 0.001

## 0..1: how close the next call is.
var level: float = 0.0

var _calling: bool = false
var _runner: bool = false
var _call_duration: float = 0.0
var _call_left: float = 0.0
var _caption: Label
var _bar: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 2)
	_caption = UiStyle.label(CAPTION_IDLE, UiStyle.FONT_SMALL, UiStyle.COLOR_HUNT)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_caption)
	_bar = Control.new()
	_bar.name = "Bar"
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bar.draw.connect(_draw_bar)
	add_child(_bar)
	_refresh()


func _ready() -> void:
	# The engine turns _process on when the node becomes ready; it is needed only during a call.
	set_process(_calling)


func _process(delta: float) -> void:
	advance(delta)


func set_level(value: float) -> void:
	level = clampf(value, 0.0, 1.0)
	_refresh()


## A snitch is on its way to a loudspeaker (or no longer is). A call in progress
## is shown instead: its countdown matters more.
func set_runner(running: bool) -> void:
	_runner = running
	_refresh()


## True while the line says that a snitch is running.
func is_runner_shown() -> bool:
	return _runner and not _calling


## A loudspeaker started calling: count `duration_sec` of game time down from now.
func start_call(duration_sec: float) -> void:
	_calling = true
	_call_duration = maxf(duration_sec, 0.001)
	_call_left = maxf(duration_sec, 0.0)
	set_process(true)
	_refresh()


## The call is over (stopped by a shot, or it ran out). The level line comes back.
func end_call() -> void:
	_calling = false
	_call_left = 0.0
	set_process(false)
	_refresh()


## No hunt at all: no call, no snitch and an empty level.
func reset() -> void:
	level = 0.0
	_runner = false
	end_call()


## One step of game time for the countdown. Called from _process; tests call it directly.
func advance(delta: float) -> void:
	if not _calling:
		return
	_call_left = maxf(_call_left - delta, 0.0)
	_refresh()


func is_calling() -> bool:
	return _calling


## Game seconds until the call runs out; 0 when nobody is calling.
func time_left() -> float:
	return _call_left if _calling else 0.0


## The filled share of the bar: the level, or during a call the time that is left.
func fill() -> float:
	if _calling:
		return clampf(_call_left / _call_duration, 0.0, 1.0)
	return level


func get_caption_text() -> String:
	return _caption.text


func _refresh() -> void:
	visible = _calling or _runner or level > LEVEL_EPSILON
	var text := CAPTION_IDLE
	var color := UiStyle.COLOR_HUNT
	var height := BAR_HEIGHT
	if _calling:
		# The decimal comma would read as a list here; one digit after the point is enough.
		text = "%s · %.1f" % [CAPTION_CALL, _call_left]
		var lit := fposmod(_call_left * BLINK_HZ, 1.0) < 0.5
		color = UiStyle.COLOR_HUNT_CALL if lit else UiStyle.COLOR_TEXT
		height = CALL_BAR_HEIGHT
	elif _runner:
		text = CAPTION_RUNNER
		color = UiStyle.COLOR_HUNT_CALL
	# A running snitch has nothing to measure: the caption stands alone.
	_bar.visible = _calling or not _runner
	if _caption.text != text:
		_caption.text = text
	_caption.add_theme_color_override(&"font_color", color)
	_bar.custom_minimum_size = Vector2(BAR_WIDTH, height)
	_bar.queue_redraw()


func _draw_bar() -> void:
	var rect := Rect2(Vector2.ZERO, _bar.size)
	var color := UiStyle.COLOR_HUNT_CALL if _calling else UiStyle.COLOR_HUNT
	_bar.draw_rect(rect, Color(0.0, 0.0, 0.0, 0.55))
	_bar.draw_rect(Rect2(rect.position, Vector2(rect.size.x * fill(), rect.size.y)), color)
	_bar.draw_rect(rect.grow(-1.0), Color(color, 0.7), false, 2.0)
