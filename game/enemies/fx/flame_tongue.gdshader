// Task 51.6 (the author on build task-50: «огонь от бомбы дальнобойника крайне
// кривой и нереалистичный»): a standing body of the enemy's fire - a card turned
// to the camera, its foot on the floor, flame drawn on it by noise rising through
// a soft mound: hot and whole at its root, torn into tongues and loose licks up
// it, thinning to nothing - no outline, no straight edge. Each card on its own
// clock (its place its seed), its height breathing. Laid over what is behind it
// (blend_mix): added, a warm colour washes out on a light floor. `burn` 1
// burning, above 1 a flare (as the bottle breaks), 0 out; `fade` its whole opacity.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 core_color : source_color = vec4(1.0, 0.74, 0.32, 1.0);
uniform vec4 fire_color : source_color = vec4(1.0, 0.44, 0.07, 1.0);
uniform vec4 edge_color : source_color = vec4(0.7, 0.12, 0.03, 1.0);
uniform float burn = 1.0;
uniform float fade = 1.0;
uniform float speed = 1.0;
// The core over 1: the room's glow takes it (a dark floor), the tone map holds it.
uniform float glow = 1.7;
// A card that moves keeps its own clock (0-1); below 0 - its place its seed.
instance uniform float own_seed = -1.0;

varying float seed;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453) * 2.0 - 1.0;
}

// Gradient noise, 0-1: no squares on its grid (a value noise shows them).
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = dot(hash2(i), f);
	float b = dot(hash2(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0));
	float c = dot(hash2(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0));
	float d = dot(hash2(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y) * 0.7 + 0.5;
}

float fbm(vec2 p) {
	float sum = 0.0;
	float amp = 0.5;
	for (int k = 0; k < 3; k++) {
		sum += noise(p) * amp;
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + vec2(13.7, 7.1);
		amp *= 0.5;
	}
	return sum / 0.875;
}

void vertex() {
	seed = own_seed >= 0.0 ? own_seed : fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9898, 78.233))) * 43758.5453);
	// Turned to the camera, its scale kept (a billboard's own lines).
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = UV.x - 0.5;
	float t = TIME * speed + seed * 37.0;
	float lit = clamp(burn, 0.0, 1.5);
	// The air rising through it bends it, the more the higher: its root stands.
	float bend = (fbm(vec2(x * 2.5 + seed * 17.0, y * 2.0 - t * 1.8)) - 0.5) * 0.5 * y;
	float xs = x + bend;
	// How high its tongues reach at each place across it: tall ones and short ones
	// side by side, each coming and going on its own clock.
	float ridge = noise(vec2(xs * 5.2 + seed * 29.0, t * 1.5));
	float swell = noise(vec2(xs * 2.5 - seed * 11.0, t * 0.7 + 5.0));
	float side = 1.0 - smoothstep(0.16, 0.44, abs(x));
	float top = min(lit * 0.9 * (0.3 + 0.7 * smoothstep(0.22, 0.8, ridge)) * (0.7 + 0.5 * swell) * (0.3 + 0.7 * side), 0.94) + 0.001;
	float up = y / top;
	// Hot low in it, cooling to the tip; licks torn off it up there.
	float fine = fbm(vec2(xs * 9.0 - seed * 5.0, y * 5.0 - t * 4.5));
	float heat = clamp(1.0 - up - (1.0 - fine) * 0.55 * smoothstep(0.2, 1.0, up), 0.0, 1.0);
	// Its root the fuel's own orange (no bright line where the card begins).
	float rooted = smoothstep(0.02, 0.2 + 0.12 * swell, y);
	vec3 colour = mix(edge_color.rgb, fire_color.rgb, smoothstep(0.0, 0.26, heat));
	colour = mix(colour, core_color.rgb * glow, smoothstep(0.4, 0.8, heat) * side * rooted);
	float alpha = smoothstep(0.0, 0.3, heat) * side;
	// Its root melts into the fuel under it; the card's top never a straight edge.
	alpha *= rooted * (1.0 - smoothstep(0.88, 1.0, y));
	ALBEDO = colour;
	ALPHA = alpha * fade * clamp(burn * 4.0, 0.0, 1.0);
}
