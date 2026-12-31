## What a test sees of the paper under a poster's slogan (art/poster_slogan.gd). No class_name: preload it.
extends RefCounted


## The light behind the strip of the slogan in sight on `poster` (or on its picture); 0 with none.
static func light_on(poster: Node) -> float:
	for node: Node in poster.find_children("*", "Label3D", true, false):
		var strip := node.get_parent() as MeshInstance3D
		if strip.is_visible_in_tree():
			var light: Variant = strip.get_instance_shader_parameter(&"light")
			return light if light != null else 0.0
	return 0.0
