shader_type spatial;
// The prompter's glass: clear, a pale rim, lines of light strokes - no letters - running up it a row at a time.
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

uniform vec3 tint = vec3(0.70, 0.72, 0.74);
uniform float clear : hint_range(0.0, 1.0) = 0.07;
// Two or three points of the screen a stroke from the game's camera: thinner ones shimmer.
uniform float rows = 3.6;
uniform float stroke : hint_range(0.0, 1.0) = 0.42;
// The strokes run in this top share of the glass alone: under it his eyes are seen.
uniform float written = 0.56;
uniform float light = 1.5;
uniform float row_time = 0.9;

float hash(vec2 at) {
	return fract(sin(dot(at, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	// It waits, then runs up a row.
	float run = floor(TIME / row_time) + smoothstep(0.75, 1.0, fract(TIME / row_time));
	float height = UV.y * rows + run;
	float row = floor(height);
	// A row: words of its own lengths with gaps, begun and ended off the edges.
	float along = UV.x * 9.0 + hash(vec2(row, 1.0)) * 7.0;
	float word = floor(along);
	float ends = 0.55 + 0.4 * hash(vec2(word, row));
	bool lit = fract(along) < ends && hash(vec2(row, word + 40.0)) > 0.22 && UV.x > 0.08 && UV.x < 0.72 + 0.2 * hash(vec2(row, 3.0));
	lit = lit && fract(height) > (1.0 - stroke) * 0.5 && fract(height) < (1.0 + stroke) * 0.5;
	lit = lit && UV.y < written;
	ALBEDO = lit ? vec3(light) : tint;
	ALPHA = lit ? 0.95 : clear;
}
