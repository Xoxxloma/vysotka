shader_type spatial;
// A treadmill's belt: a slat every so often and an arrow ahead (+z) painted on it, all of it running back under the
// runner by `travel` metres (running_belt.gd).
render_mode diffuse_lambert, specular_disabled;

uniform vec3 rubber = vec3(0.045, 0.047, 0.052);
uniform vec3 slat = vec3(0.16, 0.17, 0.185);
uniform vec3 paint = vec3(0.92, 0.94, 0.95);
uniform vec2 size = vec2(0.8, 1.6);
uniform float slat_step = 0.2;
uniform float slat_wide = 0.022;
// The arrow repeats at this many metres of the belt.
uniform float arrow_step = 1.2;
uniform float light = 0.5;
uniform float travel = 0.0;

float inside(float edge) {
	return smoothstep(-fwidth(edge), fwidth(edge), edge);
}

void fragment() {
	float x = abs((UV.x - 0.5) * size.x);
	float z = (UV.y - 0.5) * size.y + travel;
	float line = inside(slat_wide * 0.5 - abs(mod(z, slat_step) - slat_step * 0.5));
	// The arrow's own place on the belt: its tip ahead at 0.25, its stem behind it.
	float at = mod(z, arrow_step) - arrow_step * 0.5;
	float head = min(0.25 - at - x, at + x - 0.13);
	float stem = min(min(0.045 - x, 0.16 - at), at + 0.28);
	float arrow = inside(max(min(head, 0.2 - x), stem));
	ALBEDO = mix(mix(rubber, slat, line), paint, arrow);
	EMISSION = paint * arrow * light;
	ROUGHNESS = 1.0;
}
