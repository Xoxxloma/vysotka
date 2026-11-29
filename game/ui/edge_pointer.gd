## An arrow at the edge of the screen towards something outside the frame, on
## the line from the screen centre to it, with a word next to it. Nothing is
## drawn while the thing is in the frame.
##
## The arrow keeps clear of the HUD blocks it was told about (add_keep_out): it
## steps aside instead of lying on them. A thing that is in the frame but under
## such a block counts as out of sight, and the arrow stands next to the block.
##
## A thing is more than the point it stands on: with `aim_height` set, the part
## that high above its origin (a lamp, a body) must be in sight as well. The
## camera looks down at an angle, so that part is drawn higher on the screen and
## can be under a HUD block while the foot of the thing is not.
##
## The camera moves, so the arrow is placed every frame, but only while a
## subclass keeps _process on.
class_name EdgePointer
extends Control

## Distance from the screen edge to the arrow centre.
const EDGE_MARGIN := 64.0
## A point closer to the edge than this still counts as outside the frame.
const FRAME_INSET := 24.0
const ARROW_SIZE := 30.0
## Free space between the back of the arrow and its word.
const LABEL_GAP := 8.0
const PULSE_HZ := 2.5
## Free space kept between the arrow centre and a HUD block.
const KEEP_OUT_PAD := ARROW_SIZE * 1.2 + LABEL_GAP

## Metres above the origin of the pointed thing that must be in sight too; 0: only the origin.
var aim_height: float = 0.0

var _pointed: Node3D
var _keep_out: Array[Control] = []
var _color: Color = UiStyle.COLOR_TEXT
var _arrow_shown: bool = false
var _arrow_at: Vector2 = Vector2.ZERO
var _arrow_direction: Vector2 = Vector2.RIGHT
var _time: float = 0.0
var _label: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = UiStyle.label("", UiStyle.FONT_SMALL, _color)
	_label.visible = false
	add_child(_label)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The engine turns _process on when the node becomes ready; a subclass turns
	# it on only for the time it has something to point at.
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	_update(delta)


## One frame of the pointer. A subclass that chooses its target itself overrides this.
func _update(_delta: float) -> void:
	refresh()


func set_label_text(text: String) -> void:
	_label.text = text


func get_label_text() -> String:
	return _label.text


func set_color(color: Color) -> void:
	_color = color
	_label.add_theme_color_override(&"font_color", color)
	queue_redraw()


func get_color() -> Color:
	return _color


## A HUD block the arrow must not lie on. Only blocks that are visible count.
func add_keep_out(control: Control) -> void:
	_keep_out.append(control)


## True when a screen point is in the frame and not under a HUD block.
func is_point_seen(point: Vector2) -> bool:
	if not is_in_frame(point, size, FRAME_INSET):
		return false
	for rect in _keep_out_rects():
		if rect.has_point(point):
			return false
	return true


## True when the thing is in sight: its origin and the part `aim_height` above
## it are both in the frame and not under a HUD block.
func is_in_sight(node: Node3D) -> bool:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null or not is_instance_valid(node) or not node.is_inside_tree():
		return false
	for probe in _probes(node.global_position):
		# A point behind the camera is never projected: the engine reports an error for one in its plane.
		if camera.is_position_behind(probe) or not is_point_seen(camera.unproject_position(probe)):
			return false
	return true


## Points at `node` from now on (null: at nothing) and places the arrow at once.
func point_at(node: Node3D) -> void:
	_pointed = node
	refresh()


func get_pointed() -> Node3D:
	return _pointed if is_instance_valid(_pointed) else null


func is_arrow_visible() -> bool:
	return _arrow_shown


func get_arrow_position() -> Vector2:
	return _arrow_at


## Unit vector on the screen from the arrow towards what it points at.
func get_arrow_direction() -> Vector2:
	return _arrow_direction


## Screen rectangle of the word next to the arrow.
func get_label_rect() -> Rect2:
	return Rect2(_label.global_position, _label.get_combined_minimum_size())


## Places the arrow for the current camera.
func refresh() -> void:
	if not is_instance_valid(_pointed) or not _pointed.is_inside_tree() or not is_inside_tree():
		_set_arrow(false, _arrow_at, _arrow_direction)
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		_set_arrow(false, _arrow_at, _arrow_direction)
		return
	# The arrow aims at the first part of the thing that is out of sight.
	var world := Vector3.ZERO
	var point := Vector2.ZERO
	var behind := false
	var hidden := false
	for probe in _probes(_pointed.global_position):
		world = probe
		behind = camera.is_position_behind(world)
		# A point behind the camera is never projected: the engine reports an error for one in its plane.
		if behind:
			hidden = true
			break
		point = camera.unproject_position(world)
		if not is_point_seen(point):
			hidden = true
			break
	if not hidden:
		_set_arrow(false, _arrow_at, _arrow_direction)
		return
	if not behind and is_in_frame(point, size, FRAME_INSET):
		# In the frame but under a HUD block: the arrow stands next to the block.
		var beside := _clear_of_blocks(point)
		var towards := point - beside
		_set_arrow(true, beside, towards.normalized() if towards.length_squared() > 0.0001 else Vector2.UP)
		return
	var centre := size * 0.5
	var offset := point - centre
	if behind:
		# Where it lies to the side of the view axis: right is +x, up is +y for the camera.
		var local := camera.global_transform.affine_inverse() * world
		offset = Vector2(local.x, -local.y)
	if offset.length_squared() < 0.0001:
		offset = Vector2.DOWN
	_set_arrow(true, _clear_of_blocks(edge_point(centre + offset, size, EDGE_MARGIN)), offset.normalized())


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


## The points of a thing that must be in sight, the upper one first.
func _probes(origin: Vector3) -> Array[Vector3]:
	if aim_height > 0.0:
		return [origin + Vector3.UP * aim_height, origin]
	return [origin]


## Rectangles of the visible HUD blocks, in this control's coordinates.
func _keep_out_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for control in _keep_out:
		if is_instance_valid(control) and control.is_visible_in_tree():
			var rect := control.get_global_rect()
			rect.position -= global_position
			rects.append(rect)
	return rects


## `at`, moved out of any HUD block it lies on: to the nearest side of the block
## that is still inside the frame the arrows live in.
func _clear_of_blocks(at: Vector2) -> Vector2:
	var allowed := Rect2(Vector2.ZERO, size).grow(-EDGE_MARGIN + 0.5)
	for rect in _keep_out_rects():
		var block := rect.grow(KEEP_OUT_PAD)
		if not block.has_point(at):
			continue
		var best := at
		var best_distance := INF
		for candidate: Vector2 in [
			Vector2(block.position.x, at.y), Vector2(block.end.x, at.y),
			Vector2(at.x, block.position.y), Vector2(at.x, block.end.y),
		]:
			var distance := candidate.distance_to(at)
			if allowed.has_point(candidate) and distance < best_distance:
				best_distance = distance
				best = candidate
		at = best
	return at


## The corner of the word, moved off any HUD block it would lie on: sideways
## or up and down, whichever is nearer and stays on the screen.
func _label_clear_of_blocks(corner: Vector2, label_size: Vector2) -> Vector2:
	var limit := (size - label_size).max(Vector2.ZERO)
	for rect in _keep_out_rects():
		var block := rect.grow(LABEL_GAP)
		if not block.intersects(Rect2(corner, label_size)):
			continue
		var best := corner
		var best_distance := INF
		for candidate: Vector2 in [
			Vector2(block.position.x - label_size.x, corner.y), Vector2(block.end.x, corner.y),
			Vector2(corner.x, block.position.y - label_size.y), Vector2(corner.x, block.end.y),
		]:
			var distance := candidate.distance_to(corner)
			var on_screen := candidate.x >= 0.0 and candidate.y >= 0.0 and candidate.x <= limit.x and candidate.y <= limit.y
			if on_screen and distance < best_distance:
				best_distance = distance
				best = candidate
		corner = best
	return corner


func _set_arrow(shown: bool, at: Vector2, direction: Vector2) -> void:
	_arrow_shown = shown
	_arrow_at = at
	_arrow_direction = direction
	_label.visible = shown and not _label.text.is_empty()
	if shown:
		# The word sits on the inner side of the arrow, so it never leaves the screen.
		# It is pushed back by its own extent along the arrow, so the two never overlap.
		var label_size := _label.get_combined_minimum_size()
		var extent := absf(direction.x) * label_size.x * 0.5 + absf(direction.y) * label_size.y * 0.5
		var label_centre := at - direction * (ARROW_SIZE * 0.7 + LABEL_GAP + extent)
		var corner := (label_centre - label_size * 0.5).clamp(Vector2.ZERO, (size - label_size).max(Vector2.ZERO))
		_label.position = _label_clear_of_blocks(corner, label_size)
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
	var color := _color.lerp(UiStyle.COLOR_TEXT, pulse * 0.6)
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, Color(0.0, 0.0, 0.0, 0.85), 3.0)
