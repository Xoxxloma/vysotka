// A monitor of the house (art bible, "Техника 2146 года"): its pictures are
// amber on black, the screen glows dull amber. Between two pictures a short
// static; when the hero's drum glitches, a ripple of black-and-white static (task 57; was violet).
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform vec3 amber = vec3(1.0, 0.62, 0.2);
// Below 1: dull, it never blooms.
uniform float brightness = 0.85;
// 0..1: the static between two pictures.
uniform float noise = 0.0;
// 0..1: the ripple of static of a glitch.
uniform float glitch = 0.0;
uniform vec3 glitch_color = vec3(0.9, 0.93, 0.98);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	uv.x += glitch * 0.05 * sin(UV.y * 70.0 + TIME * 45.0);
	vec3 seen = texture(picture, uv).rgb;
	float light = max(max(seen.r, seen.g), seen.b);
	vec3 color = amber * light * brightness;
	float speck = hash(floor(UV * vec2(160.0, 90.0)) + floor(TIME * 30.0));
	color = mix(color, amber * speck * 0.55, noise);
	float bands = 0.5 + 0.5 * sin(UV.y * 110.0 - TIME * 70.0);
	float grain = hash(floor(UV * vec2(320.0, 180.0)) + floor(TIME * 26.0));
	color = mix(color, glitch_color * grain * (0.35 + 0.55 * bands), glitch);
	// Scan lines of an old tube.
	color *= 0.86 + 0.14 * sin(UV.y * 540.0);
	ALBEDO = color;
}
