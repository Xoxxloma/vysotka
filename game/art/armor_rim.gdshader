// The cold grey rim over an armour's steel (BruteArmor, ArmorWreck), no signal colour. Needs the plates' normals: without
// them every point counts as an edge. Its materials go at render priority -1, before the see-through sheets over the
// same plate (the cracks, the flash): at one priority the renderer sorts them anew each frame, and the cracks blinked.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

uniform vec4 rim : source_color = vec4(0.62, 0.64, 0.66, 1.0);
uniform float power = 3.0;
// The least of it off the edges: 1 - the whole plate as light as its rim.
uniform float fill : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	ALBEDO = rim.rgb * max(pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), power), fill);
}
