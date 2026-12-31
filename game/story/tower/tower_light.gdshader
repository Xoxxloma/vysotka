// Light of the house laid over it (its windows, the stair lit by him): tower_picture.gdshader, added.
// A material has one blend, so this is a shader of its own.
shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D picture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
// The part of the picture on the quad: left, top, right, bottom.
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0);
uniform float amount = 1.0;

void fragment() {
	vec4 c = texture(picture, mix(part.xy, part.zw, UV));
	ALBEDO = c.rgb;
	ALPHA = c.a * amount;
}
