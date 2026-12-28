## A line round the hero's shape in the frame, no ink inside (his own silhouette line's shaders, HeroLook), for the
## looks of «Стриж»'s passives. No class_name: preload("res://drum/passives/lunge/contour_look.gd").
extends RefCounted


## The line alone, drawn off his own body's mask; under his teal one.
static func line(color: Color, width_px: float) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = Shader.new()
	out.shader.code = HeroLook.OUTLINE_SHADER
	out.render_priority = HeroLook.OUTLINE_PRIORITY - 1
	out.set_shader_parameter(&"line_color", color)
	out.set_shader_parameter(&"width_px", width_px)
	return out


## The line of a body that is not drawn: its own mask before it (line_of() - the line).
static func alone(color: Color, width_px: float) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = Shader.new()
	out.shader.code = HeroLook.MASK_SHADER
	out.render_priority = HeroLook.MASK_PRIORITY
	out.next_pass = line(color, width_px)
	return out


static func line_of(shape: ShaderMaterial) -> ShaderMaterial:
	return shape.next_pass as ShaderMaterial
