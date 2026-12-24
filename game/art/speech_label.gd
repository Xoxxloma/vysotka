## The line over a boss's head as he speaks: always to the camera, seen through things, hidden till he does.
## No class_name: preload("res://art/speech_label.gd").
extends RefCounted

## The view's margins a line keeps clear of, in shares of its size: the sides; the top - the HUD's row of the room.
const SIDE := 0.02
const TOP := 0.075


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
	var view := line.get_viewport().get_visible_rect().size
	var centre := camera.unproject_position(at)
	var up := camera.global_basis.y
	var px := centre.distance_to(camera.unproject_position(at + up))
	var size := _size(line) * px
	# Rows that end at its spot grow up off it, the others lie round it.
	var up_from := size.y if line.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM else size.y * 0.5
	var down := maxf(view.y * TOP - (centre.y - up_from), 0.0)
	var aside := maxf(view.x * SIDE - (centre.x - size.x * 0.5), 0.0) - maxf(centre.x + size.x * 0.5 - view.x * (1.0 - SIDE), 0.0)
	if down > 0.0 or aside != 0.0:
		var depth := -(camera.global_transform.affine_inverse() * at).z
		line.global_position = camera.project_position(centre + Vector2(aside, down), depth)


## The text's own size (m); the label's box is a ball round it, as it turns to the camera.
static func _size(line: Label3D) -> Vector2:
	var font := line.font if line.font != null else ThemeDB.get_default_theme().default_font
	if font == null:
		font = ThemeDB.fallback_font
	var row := line.width if line.autowrap_mode != TextServer.AUTOWRAP_OFF else -1.0
	return font.get_multiline_string_size(line.text, HORIZONTAL_ALIGNMENT_CENTER, row, line.font_size) * line.pixel_size
