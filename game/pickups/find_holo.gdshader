// Task 35.8, slice 1: a find's hologram card (FindHolo) - its picture's brightness
// in one colour, `tint` (amber, the hero's teal, dim or cold white - never a poster's
// own red: red is the enemies' alone), scan lines drifting up it; added (it glows).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0, 0.66, 0.2, 1.0);
uniform float strength = 2.0;
uniform float lines = 60.0;

void fragment() {
	vec4 texel = texture(picture, UV);
	float light = dot(texel.rgb, vec3(0.299, 0.587, 0.114));
	float scan = 0.8 + 0.2 * sin((UV.y * lines + TIME * 2.0) * 6.2831853);
	ALBEDO = tint.rgb * light * strength * scan;
	ALPHA = texel.a * tint.a;
}
