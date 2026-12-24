## The line over a boss's head as he speaks: always to the camera, seen through things, hidden till he does.
## No class_name: preload("res://art/speech_label.gd").
extends RefCounted

## The view's margins a line keeps clear of, in shares of its size: the sides; the top - the HUD's row of the room.
const SIDE := 0.02
const TOP := 0.075
## A line under the feet starts this far below them, in shares of its own height.
const UNDER := 0.4


static func make(height: float) -> Label3D:
	var line := Label3D.new()
	line.name = "Line"
	line.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	line.no_depth_test = true
	line.font_size = 52
	line.outline_size = 12
	line.pixel_size = 0.01
	line.position = Vector3(0.0, height, 0.0)
	line.visible = false
	return line


## `line` at `at` (the world), moved on the screen just as far as it takes to lie in the view whole: a boss by the far
## wall says it over his chest, not past the frame's edge.
static func place(line: Label3D, at: Vector3) -> void:
	line.global_position = at
	var camera := line.get_viewport().get_camera_3d()
	if camera == null or camera.is_position_behind(at):
		return
	var box := _box(line, camera, at)
	_shift(line, camera, at, Vector2(_aside(line, box), _down(line, box)))


## `line` `over` (m) above a `head`; with no room there between the head and the view's top - under his `feet`: it
## never lies across him.
static func place_clear(line: Label3D, head: Vector3, over: float, feet: Vector3) -> void:
	var at := head + Vector3.UP * over
	var camera := line.get_viewport().get_camera_3d()
	if camera != null and not camera.is_position_behind(at):
		var box := _box(line, camera, at)
		if box.end.y + _down(line, box) > camera.unproject_position(head).y:
			line.global_position = feet
			box = _box(line, camera, feet)
			var below := camera.unproject_position(feet).y + box.size.y * UNDER - box.position.y
			_shift(line, camera, feet, Vector2(_aside(line, box), below))
			return
	place(line, at)


## How far down and aside (px) `box` moves to lie in the view.
static func _down(line: Label3D, box: Rect2) -> float:
	return maxf(line.get_viewport().get_visible_rect().size.y * TOP - box.position.y, 0.0)


static func _aside(line: Label3D, box: Rect2) -> float:
	var wide := line.get_viewport().get_visible_rect().size.x
	return maxf(wide * SIDE - box.position.x, 0.0) - maxf(box.end.x - wide * (1.0 - SIDE), 0.0)


static func _shift(line: Label3D, camera: Camera3D, at: Vector3, by: Vector2) -> void:
	if by != Vector2.ZERO:
		var depth := -(camera.global_transform.affine_inverse() * at).z
		line.global_position = camera.project_position(camera.unproject_position(at) + by, depth)


## The text's box on the screen (px) with the line at `at`: rows that end at its spot grow up off it, the others lie
## round it.
static func _box(line: Label3D, camera: Camera3D, at: Vector3) -> Rect2:
	var centre := camera.unproject_position(at)
	var size := _size(line) * centre.distance_to(camera.unproject_position(at + camera.global_basis.y))
	var up_from := size.y if line.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM else size.y * 0.5
	return Rect2(centre - Vector2(size.x * 0.5, up_from), size)


## The text's own size (m); the label's box is a ball round it, as it turns to the camera.
static func _size(line: Label3D) -> Vector2:
	var font := line.font if line.font != null else ThemeDB.get_default_theme().default_font
	if font == null:
		font = ThemeDB.fallback_font
	var row := line.width if line.autowrap_mode != TextServer.AUTOWRAP_OFF else -1.0
	return font.get_multiline_string_size(line.text, HORIZONTAL_ALIGNMENT_CENTER, row, line.font_size) * line.pixel_size
