// Rules §8яо.4 (task 34.4): «Хронослед»'s strip of distorted time - the air over
// the dash's way rippling hard, thick bands of the screen behind it torn sideways
// and some of them lit (the poster 4's interference), its two sides bright lines;
// a breath of the hero's teal, no violet (that is psychosis). Its box's own
// coordinates make it soft to its ends and keep its sides and ends unseen.
// `fade` 1 as it is laid, 0 gone.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float fade = 1.0;
uniform float ripple = 0.014;
uniform float slide = 0.09;
uniform float bands = 38.0;
uniform float jumps = 12.0;
uniform float torn = 0.45;
uniform float band_light = 0.22;
uniform float rim_light = 0.9;
uniform vec4 tint : source_color = vec4(0.82, 1.0, 1.0, 1.0);
uniform vec4 rim_color : source_color = vec4(0.78, 1.0, 0.97, 1.0);

varying vec3 local;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void vertex() {
	local = VERTEX;
}

void fragment() {
	// The box is 1 m each way, scaled: across it 0 in the middle, 0.5 at its sides.
	float across = abs(local.x);
	float ends = smoothstep(0.5, 0.42, abs(local.z));
	float body = smoothstep(0.5, 0.3, across) * ends;
	float rim = (smoothstep(0.3, 0.43, across) - smoothstep(0.45, 0.5, across)) * ends;
	vec2 uv = SCREEN_UV;
	float band = floor(uv.y * bands);
	float jump = floor(TIME * jumps);
	// A share of the bands torn aside, a new pick many times a second; some lit.
	float pick = step(1.0 - torn, hash(band * 3.1 + jump));
	float shift = (hash(band + jump * 7.0) - 0.5) * slide * pick;
	float lit = step(0.82, hash(band * 5.7 + jump * 1.3)) * band_light;
	vec2 wave = vec2(sin(uv.y * 160.0 + TIME * 9.0), cos(uv.x * 140.0 - TIME * 8.0)) * ripple;
	vec3 seen = texture(screen_tex, uv + (wave + vec2(shift, 0.0)) * fade * body).rgb;
	vec3 color = mix(seen, seen * tint.rgb, 0.25 * fade) + tint.rgb * lit * body * fade;
	color += rim_color.rgb * rim * rim_light * fade;
	ALBEDO = color;
	ALPHA = clamp(fade * max(body, rim), 0.0, 1.0);
}
