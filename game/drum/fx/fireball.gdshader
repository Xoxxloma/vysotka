// Rules §8яд.5в (task 25, the author: «взрыв Корчатова… не похож ни на какой
// атомный мини-взрыв»; «там вообще не должно быть бирюзового цвета героя или
// оранжевого»): «Синтез»'s fireball - a sphere of boiling noise, white-hot at
// its core, a pale white-yellow heat in its body (no orange, no red), soot
// boiling through it and darker at its edges, turning to smoke grey as `heat`
// falls (1 at the blast, 0 burnt out); its rim soft, never a hard disc.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform vec4 core_color : source_color = vec4(1.0, 0.97, 0.9, 1.0);
uniform vec4 fire_color : source_color = vec4(1.0, 0.93, 0.76, 1.0);
uniform vec4 smoke_color : source_color = vec4(0.22, 0.21, 0.2, 1.0);
uniform float heat = 1.0;
uniform float fade = 1.0;
uniform float speed = 1.6;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash(i), hash(i + vec3(1, 0, 0)), u.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), u.x), u.y);
	float b = mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), u.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), u.x), u.y);
	return mix(a, b, u.z);
}

// Three octaves: big billows, their lumps, fine grain.
float fbm(vec3 p) {
	return 0.55 * noise(p) + 0.3 * noise(p * 2.3 + 7.1) + 0.15 * noise(p * 5.1 + 3.7);
}

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
	// The surface boils: pushed out along its normal by the billows.
	float n = fbm(VERTEX * 2.2 + vec3(0.0, -TIME * speed, 0.0));
	VERTEX += NORMAL * (n - 0.5) * 0.45;
}

void fragment() {
	float n = fbm(local_pos * 3.0 + vec3(TIME * speed * 0.6, -TIME * speed, 0.0));
	// Facing the camera: its middle; the rim: its edge, darker and thinner.
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float body = heat * (0.25 + 0.75 * pow(facing, 1.5));
	// The billows break the heat up: soot through the fire, hot cracks in it.
	float hot = clamp(body + (n - 0.5) * 1.2, 0.0, 1.0);
	vec3 colour = mix(smoke_color.rgb, fire_color.rgb, smoothstep(0.25, 0.65, hot));
	colour = mix(colour, core_color.rgb, smoothstep(0.8, 1.0, hot));
	// Soot gathers at its edge, the more the cooler it is.
	colour = mix(colour, smoke_color.rgb, (1.0 - facing) * (0.75 - 0.35 * heat));
	ALBEDO = colour;
	ALPHA = clamp(fade * (0.55 + 0.45 * n) * smoothstep(0.0, 0.35, facing), 0.0, 1.0);
}
