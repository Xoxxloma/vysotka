// The dust «Импульс» rolls along the floor (drum/fx/wave_dust_look.gd): one mesh of puffs, each turned to the camera,
// low and flattened, carried out by the wave's front and settling where it is dropped. A puff's own numbers are its
// INSTANCE_CUSTOM: its angle, how far behind the front it goes, its size, where it is dropped. No physics, nothing of
// it counted off the graphics card but `age`.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled, skip_vertex_transform;

uniform sampler2D puff : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 colour : source_color = vec3(0.7, 0.69, 0.68);
// A puff brought this near the camera, m: the floor under it cuts no hard line across it.
uniform float near = 0.35;
// Seconds since the wave went.
instance uniform float age = 0.0;
// The front: from, to (m off the middle), the seconds it runs, the seconds the last puff lies.
instance uniform vec4 way = vec4(0.0, 5.0, 0.2, 0.8);
// How high it is thrown (m), its strength (alpha), a puff's size (m), how hard it trembles (1: gathering, not rolling).
instance uniform vec4 look = vec4(0.3, 0.5, 0.8, 0.0);

varying float there;

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	float tremble = look.w;
	float run = clamp((age - own.y * way.z * 0.35) / way.z, 0.0, 1.0);
	float gone = mix(1.0 - pow(1.0 - run, 3.0), run, tremble);
	// Half of them to the very rim, the rest dropped on the way.
	float share = min(gone, min(0.4 + own.w * 1.2, 1.0));
	float t = clamp(age / (way.w * (0.72 + 0.28 * own.w)), 0.0, 1.0);
	vec2 half_size = look.z * (0.7 + 0.6 * own.z) * mix(0.6, 1.15, sqrt(t)) * vec2(0.5, 0.31);
	float off = mix(way.x, way.y, share);
	// Its outer edge on the front, never past it; the bank as thick as its puffs trail.
	off = max(off - (way.y > way.x ? half_size.x + own.y * look.z * 0.8 : 0.0), 0.0);
	vec3 at = vec3(sin(own.x) * off, 0.0, cos(own.x) * off);
	at.y = half_size.y * 0.5 + look.x * sin(PI * pow(t, 0.6)) * (0.45 + 0.55 * own.z);
	at.xz += tremble * 0.045 * vec2(sin(age * 71.0 + own.x * 40.0), cos(age * 83.0 + own.x * 57.0));
	vec4 seen = VIEW_MATRIX * MODEL_MATRIX * vec4(at, 1.0);
	seen.xy += VERTEX.xy * 2.0 * half_size;
	seen.xyz *= 1.0 - near / max(length(seen.xyz), 1.0);
	VERTEX = seen.xyz;
	// Lit as the floor it lies on.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float turn = own.z * TAU;
	vec2 uv = UV - 0.5;
	UV = vec2(uv.x * cos(turn) - uv.y * sin(turn), uv.x * sin(turn) + uv.y * cos(turn)) * 1.1 + 0.5;
	there = look.y * smoothstep(0.0, 0.05, age) * (1.0 - smoothstep(mix(0.4, 0.85, tremble), 1.0, t)) * mix(1.0, 0.25 + 0.75 * run, tremble);
}

void fragment() {
	ALBEDO = colour;
	ROUGHNESS = 1.0;
	ALPHA = clamp(texture(puff, UV).a * there, 0.0, 1.0);
}
