shader_type spatial;
// The armoured glass of an enemy's shield: almost clear, two flat glares across it as drawn glass has, a ring running
// from a blow it held, cracks as it breaks. Plain see-through, never the screen's picture: a glass that redraws what is
// behind it hides the red of a blow on the floor. UV in metres: along the pane, up it.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

const vec3 GLASS = vec3(0.93, 0.95, 0.98);
const float CLEAR = 0.13;

// The last blow: where on the pane (m), how long ago (s).
instance uniform vec2 hit_at = vec2(0.0);
instance uniform float hit_t = 9.0;
instance uniform float crack = 0.0;

varying vec2 at;

void vertex() {
	at = UV;
}

// The way from the nearest crack's line, by the two nearest of scattered points.
float cell(vec2 p) {
	vec2 g = floor(p);
	vec2 f = fract(p);
	float near = 9.0;
	float next = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 h = fract(sin(vec2(dot(g + o, vec2(127.1, 311.7)), dot(g + o, vec2(269.5, 183.3)))) * 43758.5);
			float d = length(o + h - f);
			if (d < near) {
				next = near;
				near = d;
			} else if (d < next) {
				next = d;
			}
		}
	}
	return next - near;
}

float stripe(float s, float a, float b) {
	return step(a, s) * step(s, b);
}

void fragment() {
	float s = at.x + at.y * 0.55;
	float tint = CLEAR + (stripe(s, 0.36, 0.62) + stripe(s, 0.70, 0.77)) * 0.34 + stripe(s, 1.52, 1.66) * 0.24;
	float left = clamp(1.4 - hit_t / 0.25, 0.0, 1.0);
	if (left > 0.0) {
		float r = length(at - hit_at);
		float ring = smoothstep(0.075, 0.05, abs(r - 0.1 - hit_t * 2.6)) + smoothstep(0.045, 0.03, abs(r - 0.02 - hit_t * 1.4)) + smoothstep(0.13, 0.09, r);
		tint = max(tint, ring * left * 0.95);
	}
	if (crack > 0.0) {
		tint = max(tint, crack * (1.0 - smoothstep(0.03, 0.06, cell(at * 5.0))));
	}
	ALBEDO = GLASS;
	ALPHA = clamp(tint, 0.0, 1.0);
}
