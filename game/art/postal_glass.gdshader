shader_type spatial;
// A clear tube seen from above: its middle almost nothing, its edges a pale rim. Unlit: the post's tubes read the same
// under a lamp and off it, and never outshine the floor.
render_mode blend_mix, depth_draw_never, cull_back, unshaded, shadows_disabled;

uniform vec3 tint = vec3(0.62, 0.66, 0.67);
uniform float middle = 0.1;
uniform float edge = 0.62;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.8);
	// A thin streak of light along the top of the tube.
	float streak = smoothstep(0.955, 0.985, dot(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), normalize(vec3(0.0, 1.0, 0.25))));
	ALBEDO = tint * mix(0.55, 1.0, rim) + vec3(streak * 0.18);
	ALPHA = clamp(mix(middle, edge, rim) + streak * 0.25, 0.0, 1.0);
}
