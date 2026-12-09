// Rules §8яо.4 (task 34.4): «Хронослед»'s strip of distorted time - the air over
// the dash's way rippling, its bands of the screen sliding sideways as the
// poster's interference; what is behind it seen through it, a breath of the
// hero's teal (no violet: that is psychosis). Soft to its sides and ends (its box's
// own coordinates: no hard slab), its sides unseen. `fade` 1 as it is laid, 0 gone.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float fade = 1.0;
uniform float ripple = 0.006;
uniform float slide = 0.03;
uniform float bands = 70.0;
uniform float jumps = 14.0;
uniform vec4 tint : source_color = vec4(0.82, 1.0, 1.0, 1.0);

varying vec3 local;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void vertex() {
	local = VERTEX;
}

void fragment() {
	// The box is 1 m each way, scaled: its middle strong, nothing at its sides and ends.
	float edge = smoothstep(0.5, 0.28, abs(local.x)) * smoothstep(0.5, 0.4, abs(local.z));
	vec2 uv = SCREEN_UV;
	float band = floor(uv.y * bands);
	float jump = floor(TIME * jumps);
	// Some bands slide aside, a new pick of them many times a second.
	float shift = (hash(band + jump * 7.0) - 0.5) * slide * step(0.55, hash(band * 3.1 + jump));
	vec2 wave = vec2(sin(uv.y * 160.0 + TIME * 9.0), cos(uv.x * 140.0 - TIME * 8.0)) * ripple;
	vec3 seen = texture(screen_tex, uv + (wave + vec2(shift, 0.0)) * fade * edge).rgb;
	ALBEDO = mix(seen, seen * tint.rgb, 0.25 * fade);
	ALPHA = clamp(fade * edge, 0.0, 1.0);
}
