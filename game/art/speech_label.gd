## The line over a boss's head as he speaks: always to the camera, seen through things, hidden till he does.
## No class_name: preload("res://art/speech_label.gd").
extends RefCounted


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
