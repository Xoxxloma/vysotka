// A flat picture of the house (docs/tasks/139_tower_between_tiers.md): unlit, its order by render_priority. All the
// show's pictures are mixed as their sRGB numbers - none is `source_color`, the viewport keeps them as they are.
shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D picture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
// The part of the picture on the quad: left, top, right, bottom.
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec3 tint = vec3(1.0);
uniform float amount = 1.0;

void fragment() {
	vec4 c = texture(picture, mix(part.xy, part.zw, UV));
	ALBEDO = c.rgb * tint;
	ALPHA = c.a * amount;
}
