// The game's water (rules §8ям.9, «Затопление»: the flood's ankle-deep water,
// dark and murky, its ripples and glints; task 47.5: the Triple-Faced's puddles
// too - the cleaner's wet zones and the cook's boiling water, «из готовой воды»).
// One shader for all of it, compiled once with the game (a Shader made at run
// time compiled at each use). A puddle's round edge: its last `edge` share of
// its radius (an instance's `puddle_radius`, the disc's own) fades, a little
// uneven by the ripples; 0 none - the flood's whole floor.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;

uniform vec4 water_color : source_color;
uniform sampler2D ripples : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float scale = 0.18;
uniform float speed = 0.05;
uniform float edge = 0.0;
// How deep the ripples and how sharp their glints (the flood's 0.6 and 0.12).
uniform float normal_depth = 0.6;
uniform float roughness = 0.12;
instance uniform float puddle_radius = 1.0;
// How much of it is there: 1 - lies, 0 - dried up (a puddle going).
instance uniform float there = 1.0;

varying vec2 local;

void vertex() {
	local = VERTEX.xz;
}

void fragment() {
	vec2 at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz * scale;
	vec3 a = texture(ripples, at + vec2(TIME * speed, TIME * speed * 0.6)).rgb;
	vec3 b = texture(ripples, at * 1.7 - vec2(TIME * speed * 0.7, -TIME * speed)).rgb;
	ALBEDO = water_color.rgb;
	float alpha = water_color.a;
	if (edge > 0.0) {
		float r = length(local) / max(puddle_radius, 0.01);
		float wobble = (a.r - 0.5) * edge * 0.8;
		alpha *= 1.0 - smoothstep(1.0 - edge + wobble, 1.0, r);
	}
	ALPHA = alpha * there;
	NORMAL_MAP = normalize(mix(a, b, 0.5));
	NORMAL_MAP_DEPTH = normal_depth;
	ROUGHNESS = roughness;
	SPECULAR = 0.7;
	METALLIC = 0.0;
}
