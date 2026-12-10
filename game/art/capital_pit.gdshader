// Rules §8ям.6, task 35.5 (the author on 31.11's well: «под ним какая-то непонятная
// серая масса ... ещё и со стенами»): a fallen section seen down into as a hole in
// a floor - no shaft. A quad over the floor's hole; each pixel follows the eye's
// ray: the slab's broken top round the hole (torn, `broken`), its cut by its
// thickness, then the storey below open under the slab - its floor (the room's
// own picture, `below`) lit by the hole over it and dark past it, the ceiling's
// pipes under the slab crossing the light with their shadows, the fallen slab's
// rubble on it; no fog on it (the workshops' haze greyed its dark). A side with a
// fallen neighbour (`open_sides`) has no edge: the two one hole. Pipes and rubble
// by the world's coordinates, so neighbours join. No signal colour.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform vec2 size = vec2(4.0, 4.0);
uniform float depth = 3.2;
uniform float slab = 0.3;
uniform vec3 slab_color : source_color = vec3(0.52, 0.5, 0.47);
uniform vec3 wall_color : source_color = vec3(0.4, 0.38, 0.35);
uniform vec3 floor_color : source_color = vec3(0.45, 0.45, 0.45);
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D below : source_color, hint_default_white, repeat_enable, filter_linear_mipmap;
uniform float below_scale = 0.5;
uniform float broken = 1.0;
// The sides -x, +x, -z, +z: 1 where a fallen neighbour goes on.
uniform vec4 open_sides = vec4(0.0);

const float PIPE_STEP = 4.4;
const float PIPE_RADIUS = 0.09;
const float PIPE_DOWN = 0.75;
// The floor below's light by the hole and past it (linear: the screen's sRGB lifts them).
const float LIT = 0.1;
const float DARK = 0.006;

varying vec3 obj_pos;
varying vec3 obj_cam;
varying vec2 origin;

void vertex() {
	obj_pos = VERTEX;
	obj_cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	origin = MODEL_MATRIX[3].xz;
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(float x, float salt) {
	float i = floor(x);
	float f = fract(x);
	return mix(hash(vec2(i, salt)), hash(vec2(i + 1.0, salt)), f * f * (3.0 - 2.0 * f));
}

// How far side `k`'s broken top reaches into the hole at `along` (world metres).
float torn(float along, float k) {
	return broken * (0.05 + 0.24 * (0.65 * noise(along * 2.1, k * 13.0 + 1.0) + 0.35 * noise(along * 6.3, k * 7.0 + 3.0)));
}

// The light through the hole at `q` below (the hole's rect, open sides past it): 0..1.
float pool(vec2 q, vec2 half_size) {
	float left = open_sides.x > 0.5 ? 1e3 : q.x + half_size.x;
	float right = open_sides.y > 0.5 ? 1e3 : half_size.x - q.x;
	float back = open_sides.z > 0.5 ? 1e3 : q.y + half_size.y;
	float front = open_sides.w > 0.5 ? 1e3 : half_size.y - q.y;
	return smoothstep(-0.2, 1.1, min(min(left, right), min(back, front)));
}

// The shade the pipes cast straight down at world `w` (1 none).
float shade(vec2 w) {
	float pipe_z = PIPE_STEP * round((w.y - 1.1) / PIPE_STEP) + 1.1;
	float pipe = abs(w.y - pipe_z) < PIPE_RADIUS * 1.2 ? 0.45 : 1.0;
	return pipe;
}

// What the eye's ray from `eye_at` (on the quad) along `dir` meets (the pit's space).
vec3 look(vec3 eye_at, vec3 dir, float time) {
	vec2 half_size = size * 0.5;
	vec2 p = eye_at.xz;
	vec2 w = p + origin;
	// Each closed side's broken top by its own along: where the hole begins.
	float lo_x = -half_size.x + (1.0 - open_sides.x) * torn(w.y, 0.0);
	float hi_x = half_size.x - (1.0 - open_sides.y) * torn(w.y, 1.0);
	float lo_z = -half_size.y + (1.0 - open_sides.z) * torn(w.x, 2.0);
	float hi_z = half_size.y - (1.0 - open_sides.w) * torn(w.x, 3.0);
	vec3 colour;
	float inside = min(min(p.x - lo_x, hi_x - p.x), min(p.y - lo_z, hi_z - p.y));
	if (inside < 0.0) {
		// The slab's broken top: its screed bare, cracked, darker at the lip.
		float g = texture(grain, w * 0.9).r;
		colour = wall_color * (0.8 + 0.4 * g);
		float crack = noise(w.x * 9.0 + w.y * 3.0, 5.0) * noise(w.y * 9.0 - w.x * 2.0, 9.0);
		colour *= crack > 0.55 ? 0.6 : 1.0;
		colour *= mix(0.6, 1.0, smoothstep(0.0, 0.05, -inside));
		return colour;
	}
	// The slab's cut on each closed side the ray goes toward, above its thickness.
	float best = 1e6;
	float face_along = 0.0;
	float face_lit = 1.0;
	if (open_sides.x < 0.5 && dir.x < -0.0001) {
		float t = (lo_x - eye_at.x) / dir.x;
		if (-(eye_at.y + dir.y * t) < slab && t < best) { best = t; face_along = eye_at.z + dir.z * t; face_lit = 0.86; }
	}
	if (open_sides.y < 0.5 && dir.x > 0.0001) {
		float t = (hi_x - eye_at.x) / dir.x;
		if (-(eye_at.y + dir.y * t) < slab && t < best) { best = t; face_along = eye_at.z + dir.z * t; face_lit = 0.86; }
	}
	if (open_sides.z < 0.5 && dir.z < -0.0001) {
		float t = (lo_z - eye_at.z) / dir.z;
		if (-(eye_at.y + dir.y * t) < slab && t < best) { best = t; face_along = eye_at.x + dir.x * t; face_lit = 1.0; }
	}
	if (open_sides.w < 0.5 && dir.z > 0.0001) {
		float t = (hi_z - eye_at.z) / dir.z;
		if (-(eye_at.y + dir.y * t) < slab && t < best) { best = t; face_along = eye_at.x + dir.x * t; face_lit = 1.0; }
	}
	if (best < 1e5) {
		float down = -(eye_at.y + dir.y * best);
		float g = texture(grain, vec2(face_along, down) * 1.3).r;
		colour = slab_color * (0.8 + 0.4 * g) * face_lit;
		// The floor's covering and screed a darker band on top, the slab's lower
		// edge spalled darker; its rebar cut ends a dotted line.
		colour *= down < 0.05 ? 0.7 : 1.0;
		colour *= mix(1.0, 0.55, smoothstep(slab * 0.6, slab, down));
		vec2 rod = vec2(fract(face_along / 0.17) - 0.5, (down - slab * 0.7) / 0.17);
		colour *= length(rod) < 0.12 ? 0.35 : 1.0;
		return colour;
	}
	// Under the slab: the ceiling's pipes (along x; no beams - from above they read
	// as a grate to stand on), the floor below.
	vec3 hit_normal = vec3(0.0, 1.0, 0.0);
	float kind = 0.0;
	float t_floor = dir.y < -0.0001 ? (-depth - eye_at.y) / dir.y : 1e6;
	best = t_floor;
	{
		float t_under = (-slab - PIPE_DOWN - eye_at.y) / min(dir.y, -0.0001);
		float z_under = eye_at.z + dir.z * t_under + origin.y;
		for (float k = -1.0; k <= 1.0; k += 1.0) {
			float centre_z = PIPE_STEP * (round((z_under - 1.1) / PIPE_STEP) + k) + 1.1 - origin.y;
			float centre_y = -slab - PIPE_DOWN;
			vec2 o = vec2(eye_at.y - centre_y, eye_at.z - centre_z);
			vec2 d = vec2(dir.y, dir.z);
			float a = dot(d, d);
			float b = dot(o, d);
			float c = dot(o, o) - PIPE_RADIUS * PIPE_RADIUS;
			float disc = b * b - a * c;
			if (a > 0.000001 && disc > 0.0) {
				float t = (-b - sqrt(disc)) / a;
				if (t > 0.0 && t < best) {
					best = t;
					kind = 1.0;
					vec2 n = normalize(o + d * t);
					hit_normal = vec3(0.0, n.x, n.y);
				}
			}
		}
	}
	vec3 hit = eye_at + dir * best;
	vec2 hit_w = hit.xz + origin;
	float light = pool(hit.xz, half_size);
	float facing = clamp(hit_normal.y, 0.0, 1.0);
	if (kind > 0.5) {
		colour = slab_color * 0.4 * (0.3 + 0.7 * facing);
	} else {
		vec3 picture = texture(below, hit_w * below_scale).rgb;
		float g = texture(grain, hit_w * 0.35).r;
		colour = floor_color * picture * (0.85 + 0.3 * g);
		// The fallen slab's rubble where the slab came down: broken concrete pieces,
		// their gaps dark.
		vec2 cell = hit_w * 3.0;
		vec2 home = floor(cell);
		float near = 9.0;
		float second = 9.0;
		vec2 piece = home;
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 here = home + vec2(float(x), float(y));
				vec2 seed_at = here + vec2(hash(here), hash(here + 17.0));
				float dist = length(cell - seed_at);
				if (dist < near) { second = near; near = dist; piece = here; }
				else if (dist < second) { second = dist; }
			}
		}
		float strewn = broken * smoothstep(-0.2, 0.3, min(half_size.x - abs(hit.x), half_size.y - abs(hit.z)));
		if (hash(piece + 5.0) < 0.45 * strewn) {
			colour = slab_color * (0.6 + 0.5 * hash(piece + 9.0));
			colour *= second - near < 0.08 ? 0.35 : 1.0;
		}
		light *= shade(hit_w);
	}
	colour *= mix(DARK, LIT, light);
	// The hole's light on the dust in it: a little haze in the shaft of light.
	float haze = pool(mix(eye_at.xz, hit.xz, 0.5), half_size);
	colour += vec3(0.018, 0.018, 0.017) * haze * (0.6 + 0.4 * noise(hit_w.x * 1.7 + time * 0.15, 2.0));
	return colour;
}

void fragment() {
	ALBEDO = look(obj_pos, normalize(obj_pos - obj_cam), TIME);
}
