// Boiling water on the floor (rules §7а.12, §8яф.13): the cook's, and calmer - the hero's «Термоконтур» (one shader,
// two sets: enemies/boil_look.gd). A cool body of its own colour, bubbles that swell and burst, froth gathered at its
// edge - the edge is where it burns. Unshaded: a warm lamp on a grey lit body made it sand. No red (§7а.2), no teal
// (the hero's); the froth is lumps, never a steady white line (the glitch's).
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 body_color : source_color = vec4(0.27, 0.34, 0.42, 0.72);
uniform vec4 foam_color : source_color = vec4(0.75, 0.81, 0.89, 0.9);
// How much its bubbles are seen, 0-1; `calm` 0 it boils all over, 1 only here and there.
uniform float bubbles = 0.95;
uniform float calm = 0.0;
// The froth's band at the edge, a share of the radius (0: none).
uniform float rim = 0.2;
// The body's last share of the radius that fades out.
uniform float soft = 0.03;
instance uniform float puddle_radius = 1.0;
// How much of it is there: 1 - lies, 0 - dried up.
instance uniform float there = 1.0;

varying vec2 local;
varying vec2 world;

void vertex() {
	local = VERTEX.xz;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// Gradient noise, 0-1.
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = dot(hash2(i) * 2.0 - 1.0, f);
	float b = dot(hash2(i + vec2(1.0, 0.0)) * 2.0 - 1.0, f - vec2(1.0, 0.0));
	float c = dot(hash2(i + vec2(0.0, 1.0)) * 2.0 - 1.0, f - vec2(0.0, 1.0));
	float d = dot(hash2(i + vec2(1.0, 1.0)) * 2.0 - 1.0, f - vec2(1.0, 1.0));
	return clamp(0.5 + mix(mix(a, b, u.x), mix(c, d, u.x), u.y), 0.0, 1.0);
}

// Bubbles of one size, one to a cell of a grid of `cells` a metre, each born, swelling and burst at its own time and in
// a new place: x their bright skin, y their inside.
vec2 bubble(vec2 p, float cells, float rate) {
	p *= cells;
	vec2 base = floor(p);
	vec2 seen = vec2(0.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 cell = base + vec2(float(x), float(y));
			vec2 own = hash2(cell);
			float time = TIME * rate * (0.7 + 0.6 * own.y) + own.x * 7.0;
			float life = fract(time);
			vec2 at = cell + 0.2 + 0.6 * hash2(cell + floor(time) * 3.7);
			float size = 0.46 * smoothstep(0.0, 0.75, life) * (0.55 + 0.45 * own.y);
			float burst = smoothstep(0.78, 1.0, life);
			size *= 1.0 + 0.35 * burst;
			float d = distance(p, at);
			float skin = smoothstep(size - 0.13, size - 0.03, d) * (1.0 - smoothstep(size - 0.01, size + 0.05, d));
			// The light on its top.
			float spark = 1.0 - smoothstep(0.03, 0.09, distance(p, at + vec2(-0.32, -0.36) * size));
			seen.x = max(seen.x, max(skin, spark * step(0.12, size)) * (1.0 - burst));
			seen.y = max(seen.y, (1.0 - smoothstep(size - 0.1, size, d)) * (1.0 - burst));
		}
	}
	return seen;
}

void fragment() {
	float r = length(local) / max(puddle_radius, 0.01);
	float slow = noise(world * 2.3 + vec2(TIME * 0.25, -TIME * 0.18));
	// Uneven inside the radius, never past it.
	float edge = r + slow * 0.05;
	float foam = 0.0;
	if (rim > 0.0) {
		vec2 froth = bubble(world + 2.1, 6.0, 0.35);
		float fine = noise(world * 7.0 - vec2(TIME * 0.5, TIME * 0.35));
		edge += (1.0 - froth.y) * 0.035;
		float band = smoothstep(1.0 - rim, 1.0 - rim * 0.3, edge + (fine - 0.5) * 0.12);
		foam = band * mix(0.35 + 0.65 * froth.y, 1.0, 0.5 * smoothstep(0.3, 0.6, fine));
	}
	float body = 1.0 - smoothstep(1.0 - soft, 1.02, edge);
	// It boils in places that wander: bubbles come in bunches.
	float bunch = smoothstep(0.38, 0.62, noise(world * 1.5 + vec2(-TIME * 0.12, TIME * 0.16)) + 0.12 - calm * 0.14);
	vec2 big = bubble(world + slow * 0.12, 2.2, 0.8) * bubbles * mix(0.35 * (1.0 - calm), 1.0, bunch);
	vec2 small = bubble(world + 5.3, 4.6, 1.2) * bubbles * bunch;
	float white = clamp(max(foam, max(big.x * 0.85, small.x * 0.6)), 0.0, 1.0);
	vec3 water = body_color.rgb * (0.84 + 0.32 * slow) * (1.0 - 0.18 * max(big.y, small.y));
	ALBEDO = mix(water, foam_color.rgb, white);
	ALPHA = mix(body_color.a, foam_color.a, white) * body * there;
}
