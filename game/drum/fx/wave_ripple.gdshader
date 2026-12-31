// The floor dented by the wave as it runs (drum/fx/wave_dust_look.gd): behind the front a light crest and a dark trough
// after it, dying away; `ring` m wide a white ring on the front itself (0: none). A flat square on the floor.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 crest : source_color = vec3(0.86, 0.86, 0.85);
uniform vec3 trough : source_color = vec3(0.04, 0.04, 0.045);
uniform vec3 band : source_color = vec3(1.0, 0.97, 0.92);
// From one crest to the next, m.
uniform float length_of = 1.1;
instance uniform float age = 0.0;
instance uniform vec4 way = vec4(0.0, 5.0, 0.2, 0.8);
instance uniform vec4 look = vec4(0.3, 0.5, 0.8, 0.0);
instance uniform float ring = 0.0;

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xz;
}

void fragment() {
	float run = clamp(age / way.z, 0.0, 1.0);
	float front = mix(way.x, way.y, 1.0 - pow(1.0 - run, 3.0));
	float behind = front - length(at);
	float inside = step(0.0, behind);
	float wave = sin(behind * TAU / length_of) * exp(-behind * 0.9) * inside;
	float left = 1.0 - smoothstep(0.15, 0.75, age / way.w);
	float dent = abs(wave) * 0.45 * left;
	// Thin as it starts: a full ring by the spot is a white disc.
	float thick = ring * clamp(front / 3.5, 0.0, 1.0);
	float on_ring = inside * (1.0 - smoothstep(thick * 0.35, thick + 0.001, behind)) * step(0.001, ring);
	float shown = on_ring * 0.6 * left;
	ALBEDO = mix(wave > 0.0 ? crest : trough, band, shown / max(shown + dent, 0.001));
	ALPHA = max(shown, dent);
}
