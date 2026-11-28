## A row of pips: `current` filled out of `maximum`. Read at a glance, no numbers.
## The shape differs per resource so the three bars are told apart without colour.
##
## Two short animations draw the eye to a change: flash_gain() pops the pips that
## were just filled, alert() shakes the row and tints it. _process runs only
## while one of them plays.
class_name PipBar
extends Control

enum Shape { BLOCK, SLIM, DIAMOND }

const FLASH_SEC := 0.35
const FLASH_GROW := 5.0
const ALERT_SEC := 0.3
const ALERT_SHAKE := 5.0

var shape: Shape = Shape.BLOCK
var pip_size: Vector2 = Vector2(22.0, 30.0)
var gap: float = 6.0
var color_full: Color = UiStyle.COLOR_ACCENT
var color_empty: Color = UiStyle.COLOR_PIP_EMPTY
var color_alert: Color = UiStyle.COLOR_HEALTH_LOW

var current: int = 0
var maximum: int = 0

var _flash_left: float = 0.0
var _flash_from: int = 0
var _flash_to: int = 0
var _alert_left: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func _process(delta: float) -> void:
	_flash_left = maxf(_flash_left - delta, 0.0)
	_alert_left = maxf(_alert_left - delta, 0.0)
	if _flash_left <= 0.0 and _alert_left <= 0.0:
		set_process(false)
	queue_redraw()


func set_values(new_current: int, new_maximum: int) -> void:
	new_maximum = maxi(new_maximum, 0)
	new_current = clampi(new_current, 0, new_maximum)
	if new_current == current and new_maximum == maximum:
		return
	current = new_current
	maximum = new_maximum
	update_minimum_size()
	queue_redraw()


func set_color(color: Color) -> void:
	if color == color_full:
		return
	color_full = color
	queue_redraw()


## Pops the pips with indices from `from_index` up to, not including, `to_index`.
func flash_gain(from_index: int, to_index: int) -> void:
	if to_index <= from_index:
		return
	_flash_from = from_index
	_flash_to = to_index
	_flash_left = FLASH_SEC
	set_process(true)
	queue_redraw()


## Shakes the whole row and tints it: "there is nothing here".
func alert() -> void:
	_alert_left = ALERT_SEC
	set_process(true)
	queue_redraw()


func is_flashing() -> bool:
	return _flash_left > 0.0


func is_alerting() -> bool:
	return _alert_left > 0.0


func flashing_range() -> Vector2i:
	return Vector2i(_flash_from, _flash_to) if is_flashing() else Vector2i.ZERO


func _get_minimum_size() -> Vector2:
	if maximum <= 0:
		return Vector2(0.0, pip_size.y)
	return Vector2(maximum * pip_size.x + (maximum - 1) * gap, pip_size.y)


func _draw() -> void:
	var alert_amount := _alert_left / ALERT_SEC
	var shake := sin(_alert_left * 70.0) * ALERT_SHAKE * alert_amount
	var flash_amount := _flash_left / FLASH_SEC
	for i in maximum:
		var rect := Rect2(Vector2(i * (pip_size.x + gap) + shake, 0.0), pip_size)
		var filled := i < current
		var full := color_full
		var empty := color_empty.lerp(color_alert, alert_amount)
		if flash_amount > 0.0 and i >= _flash_from and i < _flash_to:
			rect = rect.grow(FLASH_GROW * flash_amount)
			full = color_full.lerp(Color.WHITE, flash_amount)
		match shape:
			Shape.DIAMOND:
				_draw_diamond(rect, filled, full, empty)
			_:
				_draw_block(rect, filled, full, empty)


func _draw_block(rect: Rect2, filled: bool, full: Color, empty: Color) -> void:
	if filled:
		draw_rect(rect, full)
	else:
		draw_rect(rect, Color(empty, empty.a * 0.35))
		draw_rect(rect.grow(-1.0), empty, false, 2.0)


func _draw_diamond(rect: Rect2, filled: bool, full: Color, empty: Color) -> void:
	var centre := rect.get_center()
	var half := rect.size * 0.5
	var points := PackedVector2Array([
		centre + Vector2(0.0, -half.y), centre + Vector2(half.x, 0.0),
		centre + Vector2(0.0, half.y), centre + Vector2(-half.x, 0.0),
	])
	if filled:
		draw_colored_polygon(points, full)
	else:
		draw_colored_polygon(points, Color(empty, empty.a * 0.35))
		points.append(points[0])
		draw_polyline(points, empty, 2.0)
