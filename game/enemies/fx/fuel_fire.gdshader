// Task 51.6 (the author on build task-50: «огонь от бомбы дальнобойника крайне
// кривой и нереалистичный»): the burning fuel of the enemy's fire on the floor,
// over the zone's own shape (its UV.y 0 at the centre, 1 on the zone's outline -
// cut by the walls as the zone is). Soot on the floor under it (a light floor
// gives the fire its dark), fire boiling over it in patches by noise in the
// world's metres (no picture stretched, no seam, no grid), hotter by its edge.
// The edge ragged within the zone's last 9 % - never past the outline, never a
// step short of it: where it burns to the eye, it burns. Laid over the floor (blend_mix): added, it
// washed out on a light one. `spread` 0-1 the fuel running out from the centre as
// the bottle breaks; `burn` 1 burning, 0 only embers; `fade` its whole opacity.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 core_color : source_color = vec4(1.0, 0.74, 0.32, 1.0);
uniform vec4 fire_color : source_color = vec4(1.0, 0.44, 0.07, 1.0);
uniform vec4 edge_color : source_color = vec4(0.7, 0.12, 0.03, 1.0);
uniform vec4 soot_color : source_color = vec4(0.05, 0.04, 0.035, 0.82);
uniform float burn = 1.0;
uniform float spread = 1.0;
uniform float fade = 1.0;
// Noise cells a metre.
uniform float scale = 1.9;
uniform float glow = 1.5;

varying vec3 world;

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
	for (int k = 0; k < 4; k++) {
		sum += noise(p) * amp;
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + vec2(13.7, 7.1);
		amp *= 0.5;
	}
	return sum / 0.9375;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float rim = UV.y;
	vec2 p = world.xz * scale;
	float t = TIME;
	// Boiling, not sliding: two layers run against each other, each bent by a third.
	vec2 bend = vec2(noise(p * 0.6 + vec2(3.1, t * 0.45)), noise(p * 0.6 + vec2(t * 0.4, 9.2))) - 0.5;
	float heat = fbm(p + bend * 2.2 + vec2(0.0, -t * 0.7)) * 0.55 + fbm(p * 1.7 - bend * 1.6 + vec2(t * 0.6, 0.0)) * 0.45;
	// Where it ends: within the last 9 % of the way to the outline, licking in
	// and out - a ragged line, no bite a step deep (it burns where it shows).
	float bite = noise(p * 1.7 + vec2(t * 0.5, 4.0)) * 0.6 + noise(p * 4.6 - vec2(1.0, t * 0.9)) * 0.4;
	float reach = spread * (0.91 + 0.09 * bite);
	float inside = 1.0 - smoothstep(reach - 0.035, reach, rim);
	// Hotter by its edge, where the fuel meets the air - in patches, no ring.
	float front = smoothstep(reach - 0.26, reach - 0.04, rim) * (0.35 + 0.65 * noise(p * 1.3 + vec2(7.0, t * 0.5)));
	float lit = clamp(burn, 0.0, 1.0);
	float h = clamp((heat - 0.5) * 2.6 + 0.5 + front * 0.2 - (1.0 - lit) * 0.68, 0.0, 1.0);
	vec3 colour = mix(edge_color.rgb, fire_color.rgb, smoothstep(0.3, 0.6, h));
	colour = mix(colour, core_color.rgb * glow, smoothstep(0.66, 0.92, h));
	float fire = smoothstep(0.22, 0.5, h);
	// Soot where no fire is this moment: the floor burnt under it, thinner to its edge.
	ALBEDO = mix(soot_color.rgb, colour, fire);
	ALPHA = mix(soot_color.a * (1.0 - 0.5 * smoothstep(reach - 0.3, reach, rim)), 0.94, fire) * inside * fade;
}
