// The crumbs of concrete that hop as the wave's front goes under them (drum/fx/wave_dust_look.gd): one mesh of small
// boxes, a crumb's INSTANCE_CUSTOM its angle, its place on the wave's way, how high it hops, its size. `way` and `look`
// as the dust's (wave_dust.gdshader).
shader_type spatial;
render_mode cull_back, shadows_disabled, specular_disabled;

uniform vec3 colour : source_color = vec3(0.45, 0.45, 0.44);
uniform float weight = 13.0;
instance uniform float age = 0.0;
instance uniform vec4 way = vec4(0.0, 5.0, 0.2, 0.8);
instance uniform vec4 look = vec4(0.3, 0.5, 0.8, 0.0);

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	float tremble = look.w;
	float share = own.y;
	// The moment the front is under it.
	float met = way.z * (1.0 - pow(1.0 - share, 1.0 / 3.0)) * (1.0 - tremble);
	float t = age - met;
	float up = 1.7 + 1.9 * own.z;
	float air = 2.0 * up / weight;
	float flown = clamp(t, 0.0, air);
	float high = up * flown - 0.5 * weight * flown * flown;
	// A second, small hop.
	float again = clamp(t - air, 0.0, air * 0.4);
	high += up * 0.4 * again - 0.5 * weight * again * again;
	float shiver = abs(sin(age * (22.0 + 9.0 * own.z) + own.x * 17.0)) * 0.3 * clamp(age / way.z, 0.0, 1.0);
	high = mix(high, shiver, tremble);
	float off = max(mix(way.x, way.y, share) + 0.35 * (flown / air) * (1.0 - tremble) - 0.4, 0.05);
	float turn = own.x * 9.0 + mix((flown + again) * 16.0, shiver * 6.0, tremble);
	mat3 spin = mat3(vec3(cos(turn), sin(turn), 0.0), vec3(-sin(turn), cos(turn), 0.0), vec3(0.0, 0.0, 1.0));
	float size = mix(0.07, 0.16, own.w) * step(0.0, t) * (1.0 - smoothstep(mix(0.85, 0.95, tremble), 1.0, age / way.w));
	VERTEX = spin * (VERTEX * vec3(1.0, 0.7, 0.85) * size) + vec3(sin(own.x) * off, high + size * 0.5, cos(own.x) * off);
	NORMAL = spin * NORMAL;
}

void fragment() {
	ALBEDO = colour;
	ROUGHNESS = 1.0;
}
