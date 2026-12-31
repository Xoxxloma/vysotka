// His light itself: a wide spot, a near one and its white heart, added over the house.
shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

const vec3 HEART = vec3(0.745, 0.965, 0.941);
const vec3 STRENGTH = vec3(0.26, 0.42, 0.95);

// The quad's half, metres; the reach of the three.
uniform float half_size = 3.6;
uniform vec3 reach = vec3(3.6, 1.3, 0.34);
uniform float amount = 1.0;
uniform vec3 tint = vec3(0.32, 0.78, 0.76);

void fragment() {
	float far = length(UV - 0.5) * 2.0 * half_size;
	vec3 fall = clamp(1.0 - far / reach, 0.0, 1.0) * STRENGTH;
	ALBEDO = (tint * (fall.x + fall.y) + mix(tint, HEART, clamp(1.0 - far / reach.z, 0.0, 1.0)) * fall.z) * amount;
	ALPHA = 1.0;
}
