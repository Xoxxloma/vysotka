## Points at the calling loudspeaker while it is outside the frame: an arrow at
## the edge of the screen on the line from the screen centre to the speaker.
## Rooms are wider than the frame, so without it the player cannot know where
## to shoot. Nothing is drawn while the speaker is in the frame.
##
## The camera moves, so the arrow is placed every frame, but only during a call:
## _process is off the rest of the time.
class_name HuntPointer
extends Control

## Distance from the screen edge to the arrow centre.
const EDGE_MARGIN := 64.0
## A speaker closer to the edge than this still counts as outside the frame.
const FRAME_INSET := 24.0
const ARROW_SIZE := 30.0
const LABEL_TEXT := "ДИНАМИК"
## Free space between the back of the arrow and its word.
const LABEL_GAP := 8.0
const PULSE_HZ := 2.5

var _speaker: Node3D
var _arrow_shown: bool = false
var _arrow_at: Vector2 = Vector2.ZERO
var _arrow_direction: Vector2 = Vector2.RIGHT
var _time: float = 0.0
var _label: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = UiStyle.label(LABEL_TEXT, UiStyle.FONT_SMALL, UiStyle.COLOR_HUNT_CALL)
	_label.visible = false
	add_child(_label)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The engine turns _process on when the node becomes ready; it is needed only during a call.
	set_process(is_tracking())


func _process(delta: float) -> void:
	_time += delta
	refresh()


func track(speaker: Node3D) -> void:
	_speaker = speaker
	_time = 0.0
	set_process(true)
	refresh()


func clear() -> void:
	_speaker = null
	set_process(false)
	_set_arrow(false, _arrow_at, _arrow_direction)


func is_tracking() -> bool:
	return is_instance_valid(_speaker)


func is_arrow_visible() -> bool:
	return _arrow_shown


func get_arrow_position() -> Vector2:
	return _arrow_at


## Unit vector on the screen from the arrow towards the speaker.
func get_arrow_direction() -> Vector2:
	return _arrow_direction


## Screen rectangle of the word next to the arrow.
func get_label_rect() -> Rect2:
	return Rect2(_label.global_position, _label.get_combined_minimum_size())


## Places the arrow for the current camera. Called every frame during a call.
func refresh() -> void:
	if not is_instance_valid(_speaker) or not _speaker.is_inside_tree() or not is_inside_tree():
		_set_arrow(false, _arrow_at, _arrow_direction)
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		_set_arrow(false, _arrow_at, _arrow_direction)
		return
	var world := _speaker.global_position
	var point := camera.unproject_position(world)
	var behind := camera.is_position_behind(world)
	if not behind and is_in_frame(point, size, FRAME_INSET):
		_set_arrow(false, _arrow_at, _arrow_direction)
		return
	var centre := size * 0.5
	var offset := point - centre
	if behind:
		offset = -offset  # a point behind the camera is projected mirrored
	if offset.length_squared() < 0.0001:
		offset = Vector2.DOWN
	_set_arrow(true, edge_point(centre + offset, size, EDGE_MARGIN), offset.normalized())


## True when a screen point is inside the frame, `inset` away from every edge.
static func is_in_frame(point: Vector2, view_size: Vector2, inset: float) -> bool:
	return Rect2(Vector2.ZERO, view_size).grow(-inset).has_point(point)


## Where the line from the screen centre to `point` crosses the frame drawn
## `margin` inside the screen edges.
static func edge_point(point: Vector2, view_size: Vector2, margin: float) -> Vector2:
	var centre := view_size * 0.5
	var half := (centre - Vector2(margin, margin)).max(Vector2.ONE)
	var offset := point - centre
	var scale_x := half.x / absf(offset.x) if absf(offset.x) > 0.0001 else INF
	var scale_y := half.y / absf(offset.y) if absf(offset.y) > 0.0001 else INF
	var factor := minf(scale_x, scale_y)
	if is_inf(factor):
		return centre
	return centre + offset * factor


func _set_arrow(shown: bool, at: Vector2, direction: Vector2) -> void:
	_arrow_shown = shown
	_arrow_at = at
	_arrow_direction = direction
	_label.visible = shown
	if shown:
		# The word sits on the inner side of the arrow, so it never leaves the screen.
		# It is pushed back by its own extent along the arrow, so the two never overlap.
		var label_size := _label.get_combined_minimum_size()
		var extent := absf(direction.x) * label_size.x * 0.5 + absf(direction.y) * label_size.y * 0.5
		var label_centre := at - direction * (ARROW_SIZE * 0.7 + LABEL_GAP + extent)
		_label.position = (label_centre - label_size * 0.5).clamp(Vector2.ZERO, (size - label_size).max(Vector2.ZERO))
	queue_redraw()


func _draw() -> void:
	if not _arrow_shown:
		return
	var pulse := 0.5 + 0.5 * sin(_time * PULSE_HZ * TAU)
	var reach := ARROW_SIZE * (1.0 + 0.18 * pulse)
	var side := _arrow_direction.orthogonal()
	var tip := _arrow_at + _arrow_direction * reach
	var back := _arrow_at - _arrow_direction * reach * 0.55
	var points := PackedVector2Array([tip, back + side * reach * 0.75, back - side * reach * 0.75])
	var color := UiStyle.COLOR_HUNT_CALL.lerp(UiStyle.COLOR_TEXT, pulse * 0.6)
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, Color(0.0, 0.0, 0.0, 0.85), 3.0)
