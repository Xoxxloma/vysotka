## The hologram over the lens of the holo TV (task 5, the landmark of a family's
## corner): a picture of a face on black, added to what is behind it, always
## facing the camera; it flickers, runs with scanlines, sways a little and now
## and then breaks up (a band of it slips aside). Its light is cold white with
## no blue in it (art bible 2.7: the light of the world's things is amber or cold
## white; blue light is the hero's).
class_name HoloFace
extends MeshInstance3D

const COLOR_HOLO := Color(0.93, 0.95, 0.98)
const LIGHT_ENERGY := 0.7
const LIGHT_REACH := 2.2

const SHADER := """
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D face : source_color, filter_linear;
uniform vec3 tint : source_color = vec3(0.93, 0.95, 0.98);
uniform float strength = 1.2;

float hash(float n) { return fract(sin(n) * 43758.5453); }

void vertex() {
	// Facing the camera, upright; a slow sway.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX.x += sin(TIME * 0.9) * 0.012;
	VERTEX.y += sin(TIME * 0.6) * 0.008;
}

void fragment() {
	vec2 uv = UV;
	// Now and then a band of rows slips aside.
	float tick = floor(TIME * 7.0);
	if (hash(tick) > 0.9) {
		float band = hash(tick + 1.0);
		if (abs(uv.y - band) < 0.08) {
			uv.x += (hash(tick + 2.0) - 0.5) * 0.18;
		}
	}
	vec3 picture = texture(face, uv).rgb;
	float lines = 0.72 + 0.28 * step(0.5, fract(uv.y * 90.0 - TIME * 3.0));
	float flicker = 0.86 + 0.14 * sin(TIME * 31.0) * hash(floor(TIME * 13.0));
	ALBEDO = picture * tint * lines * flicker * strength;
}
"""

static var _shader: Shader


## The hologram of `picture`, `height` m high, its light with it.
static func make(picture: Texture2D, height: float) -> HoloFace:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var holo := HoloFace.new()
	holo.name = "Holo"
	var material := ShaderMaterial.new()
	material.shader = _shader
	material.set_shader_parameter(&"face", picture)
	material.set_shader_parameter(&"tint", COLOR_HOLO)
	var quad := QuadMesh.new()
	var aspect := float(picture.get_width()) / maxf(float(picture.get_height()), 1.0)
	quad.size = Vector2(height * aspect, height)
	quad.material = material
	holo.mesh = quad
	holo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := OmniLight3D.new()
	light.name = "HoloLight"
	light.light_color = COLOR_HOLO
	light.light_energy = LIGHT_ENERGY
	light.omni_range = LIGHT_REACH
	light.light_specular = 0.1
	holo.add_child(light)
	return holo
