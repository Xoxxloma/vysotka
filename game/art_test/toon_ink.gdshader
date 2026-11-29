// The ink line round a character of the art test: thin, dark, not glowing and
// of no colour (the glowing coloured outline was rejected by the author as
// noisy close up). An inverted hull: the back faces of the mesh pushed out
// along their normals on the screen, by the same number of pixels whatever
// the distance, so the line is as thin close up as from the game's camera.
// It is the next pass of toon.gdshader; the mesh is skinned before it gets here.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

uniform vec4 ink_color : source_color = vec4(0.02, 0.02, 0.03, 1.0);
// Width of the line in pixels of the viewport.
uniform float width_px : hint_range(0.0, 8.0) = 2.0;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec3 view_normal = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	// The normal on the screen, in pixels: the viewport is not square.
	vec2 on_screen = (PROJECTION_MATRIX * vec4(view_normal, 0.0)).xy * VIEWPORT_SIZE;
	float length_px = length(on_screen);
	if (length_px > 1e-5) {
		clip.xy += on_screen / length_px * width_px * 2.0 / VIEWPORT_SIZE * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	ALBEDO = ink_color.rgb;
}
