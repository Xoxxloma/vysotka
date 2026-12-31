// All that lies behind the house, over the whole screen: the city straight before the eye on its own horizon, its
// haze, the glow behind the house, the searchlights; before the roof the sky breaks up in static for a moment.
shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

const int BEAMS = 4;
const vec3 HAZE = vec3(0.145, 0.176, 0.22);
const vec3 NIGHT = vec3(0.024, 0.031, 0.043);
const vec3 GLOW = vec3(0.408, 0.475, 0.573);
const vec3 GLOW_FAR = vec3(0.329, 0.388, 0.475);
const vec3 BEAM = vec3(0.745, 0.804, 0.91);

uniform sampler2D city : hint_default_black, filter_linear, repeat_disable;
// Px of the game's canvas; the city's left, top, width and height there.
uniform vec2 canvas_size = vec2(1600.0, 900.0);
uniform vec4 city_at = vec4(0.0, 0.0, 1600.0, 900.0);
uniform float haze = 0.0;
uniform float night = 0.0;
// The glow: its middle, its reach; its light at the middle and half way.
uniform vec3 glow_at = vec3(800.0, 450.0, 420.0);
uniform vec2 glow = vec2(0.0);
// The searchlights: foot x, y, angle, light; their length and half a width at the foot.
uniform vec4 beams[BEAMS];
uniform vec2 beam_sizes[BEAMS];
uniform float beam_spread = 0.075;
uniform float static_alpha = 0.0;
uniform float cell = 2.0;
uniform float tick = 0.0;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 0.5, 1.0);
}

void fragment() {
	vec2 px = SCREEN_UV * canvas_size;
	vec2 at = (px - city_at.xy) / city_at.zw;
	// Over the picture its top row goes on up; under it there is the dark.
	vec3 col = texture(city, clamp(at, 0.0, 1.0)).rgb * step(at.y, 1.0);
	col = mix(col, HAZE, haze);
	col = mix(col, NIGHT, night);
	float far = distance(px, glow_at.xy) / glow_at.z;
	float light = far < 0.5 ? mix(glow.x, glow.y, far * 2.0) : glow.y * clamp(2.0 - far * 2.0, 0.0, 1.0);
	col = mix(col, mix(GLOW, GLOW_FAR, clamp(far * 2.0, 0.0, 1.0)), light);
	float r = hash(vec3(floor(px / cell), tick));
	float grain = (r < 0.55 ? 0.055 + r * 0.118 : 0.47 + r * 0.49) * static_alpha;
	col += grain * (1.0 - col);
	for (int i = 0; i < BEAMS; i++) {
		vec2 way = px - beams[i].xy;
		vec2 along = vec2(cos(beams[i].z), sin(beams[i].z));
		float u = dot(way, along) / max(beam_sizes[i].x, 1.0);
		if (u > 0.0 && u < 1.0) {
			float across = abs(way.y * along.x - way.x * along.y);
			float inside = clamp(1.0 - across / mix(beam_sizes[i].y, beam_sizes[i].x * beam_spread, u), 0.0, 1.0);
			float fade = u < 0.55 ? mix(1.25, 0.45, u / 0.55) : mix(0.45, 0.0, (u - 0.55) / 0.45);
			col += BEAM * beams[i].w * fade * inside;
		}
	}
	ALBEDO = min(col, vec3(1.0));
	ALPHA = 1.0;
}
