// Rules §8ям.6 (task 31.11, «Капремонт»): a fallen section seen down into - the
// shaft of a floor down, not a black hole. A quad over the floor's hole; each
// pixel follows the eye's ray into a box under it (interior mapping): the slab's
// broken thickness, the shaft's concrete walls darkening down, the floor below
// lit by the hole over it.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec2 size = vec2(4.0, 4.0);
uniform float depth = 3.2;
uniform float slab = 0.35;
uniform vec3 slab_color : source_color = vec3(0.46, 0.45, 0.43);
uniform vec3 wall_color : source_color = vec3(0.30, 0.29, 0.28);
uniform vec3 floor_color : source_color = vec3(0.22, 0.21, 0.2);
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

varying vec3 obj_pos;
varying vec3 obj_cam;

void vertex() {
	obj_pos = VERTEX;
	obj_cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec3 dir = normalize(obj_pos - obj_cam);
	vec2 half_size = size * 0.5;
	float tx = abs(dir.x) > 0.0001 ? (sign(dir.x) * half_size.x - obj_pos.x) / dir.x : 1e6;
	float tz = abs(dir.z) > 0.0001 ? (sign(dir.z) * half_size.y - obj_pos.z) / dir.z : 1e6;
	float ty = dir.y < -0.0001 ? (-depth - obj_pos.y) / dir.y : 1e6;
	float t = min(min(tx, tz), ty);
	vec3 hit = obj_pos + dir * t;
	float down = clamp(-hit.y / depth, 0.0, 1.0);
	vec3 colour;
	if (ty <= tx && ty <= tz) {
		float g = texture(grain, hit.xz * 0.35).r;
		colour = floor_color * (0.7 + 0.6 * g);
		// The light of the hole over it, a pool on the floor below.
		vec2 c = hit.xz / max(half_size, vec2(0.01));
		colour *= 0.45 + 0.55 * (1.0 - clamp(length(c) * 0.75, 0.0, 1.0));
	} else {
		bool side_x = tx <= tz;
		vec2 uv = side_x ? hit.zy : hit.xy;
		float g = texture(grain, uv * 0.5).r;
		bool in_slab = -hit.y < slab;
		colour = (in_slab ? slab_color : wall_color) * (0.8 + 0.4 * g);
		colour *= mix(1.0, 0.3, down);
		// The slab's broken lip a dark line; the walls lit unequally.
		if (abs(-hit.y - slab) < 0.035) {
			colour *= 0.45;
		}
		colour *= side_x ? 0.86 : 1.0;
	}
	ALBEDO = colour;
}
