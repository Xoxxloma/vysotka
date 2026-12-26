shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

// The rings of sound round the Conductor's podium (art/sound_rings.gd): cold white lines that shiver as a string does.
uniform vec3 radii;
// How much of each is there, and how far it has flown apart (0..1).
uniform vec3 shown;
uniform vec3 burst;
uniform float beat;
uniform vec3 color : source_color;

varying vec2 place;

void vertex() {
	place = VERTEX.xz;
}

void fragment() {
	float r = length(place);
	float turn = atan(place.y, place.x);
	float light = 0.0;
	for (int i = 0; i < 3; i++) {
		float way = i == 1 ? -1.0 : 1.0;
		// A travelling shiver, strongest on the beat.
		float shiver = (0.012 + 0.03 * beat) * sin(turn * (18.0 + float(i) * 6.0) + way * TIME * 9.0);
		float far = abs(r - radii[i] - shiver - burst[i] * 0.9);
		float line = smoothstep(0.045, 0.012, far) + 0.35 * smoothstep(0.17, 0.0, far);
		light += line * shown[i] * (1.0 - burst[i]);
	}
	ALBEDO = color;
	ALPHA = clamp(light, 0.0, 1.0) * 0.85;
}
