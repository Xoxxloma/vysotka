// Rules §8яб.8 (task 23): «Керогаз»'s pool - flame on moving noise over a disc
// (its UV the disc's top), the rim ragged. §8яд.5в (task 25, the author: no
// orange in the chambers' effects): a white-yellow heat (flame_color) with a
// white core (core_color), set by ChamberFx.flame_disc; the defaults the same.
// `fade` 1 burning, 0 out (ModuleEffects fades the zone).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 flame_color : source_color = vec4(0.78, 0.72, 0.6, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.97, 0.9, 1.0);
uniform float fade = 1.0;
uniform float speed = 1.4;
uniform float scale = 5.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float sum = 0.0;
	float amp = 0.5;
	for (int k = 0; k < 4; k++) {
		sum += noise(p) * amp;
		p *= 2.03;
		amp *= 0.5;
	}
	return sum;
}

void fragment() {
	// The disc's middle at the UV's middle; out to its rim at 0.5.
	vec2 from_middle = UV - vec2(0.5);
	float rim = length(from_middle) * 2.0;
	float t = TIME * speed;
	float licks = fbm(UV * scale + vec2(t * 0.3, -t));
	float flicker = fbm(UV * scale * 2.0 - vec2(-t * 0.5, t * 1.3));
	float heat = licks * 0.7 + flicker * 0.5 - rim * 0.55;
	float body = smoothstep(0.2, 0.55, heat);
	vec3 colour = mix(flame_color.rgb, core_color.rgb, smoothstep(0.45, 0.8, heat));
	ALBEDO = colour;
	ALPHA = body * fade * (1.0 - smoothstep(0.85, 1.0, rim));
}
