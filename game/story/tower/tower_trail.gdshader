// His light's way up the stairwell: one line in three strokes, wide and faint to thin and bright, added over the
// house. The line's points and widths are metres on the wall's plane.
shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

const int POINTS = 32;
// Each stroke: its width in the line's, its light.
const vec2 STROKES[3] = {vec2(4.0, 0.10), vec2(1.9, 0.20), vec2(1.0, 0.62)};

uniform vec2 points[POINTS];
uniform int count = 0;
uniform float width = 0.05;
uniform float amount = 1.0;
uniform vec3 tint = vec3(0.32, 0.78, 0.76);

varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xy;
}

void fragment() {
	float near = 1000.0;
	for (int i = 1; i < count; i++) {
		vec2 way = points[i] - points[i - 1];
		float share = clamp(dot(place - points[i - 1], way) / max(dot(way, way), 0.000001), 0.0, 1.0);
		near = min(near, distance(place, points[i - 1] + way * share));
	}
	float dot_m = fwidth(place.x);
	float light = 0.0;
	for (int i = 0; i < 3; i++) {
		light += STROKES[i].y * clamp((STROKES[i].x * width * 0.5 - near) / dot_m + 0.5, 0.0, 1.0);
	}
	ALBEDO = tint * light * amount;
	ALPHA = 1.0;
}
