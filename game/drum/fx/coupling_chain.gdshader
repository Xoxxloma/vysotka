// Rules §8яф.14 (task 56; the author after build task-55: «цепи которая связывает
// врагов не видно вообще»): «Сцепка»'s chain drawn as links - flat oval rings and
// edge-on bars in turn, the steel's line light grey with a cold white sheen down its
// middle and a dark ink round it: the ink reads on a light floor, the sheen on a dark
// one (task 58). No teal (the hero's), no red (the enemies'), no violet (the glitch).
// Two uses (CouplingLook), one shader - one compile:
//  - a link (`ring` false): a quad stretched between two coupled ones, its length the
//    node's Z scale, turned about its own line to the camera, `width` across;
//  - a cuff (`ring` true): a plane on the floor under a coupled one, a ring of links
//    round it of `radius` (its plane the node's X and Z scale, m), drawn over `left` of its
//    round (the share of its 4 s left), turning slowly.
// `surge` 1..0: a blow on one of the coupled was shared - the steel flares white.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform bool ring = false;
uniform float width = 0.42;
uniform float pitch = 0.3;
uniform float stroke = 0.07;
uniform float ink = 0.04;
uniform vec4 steel : source_color = vec4(0.66, 0.68, 0.72, 1.0);
uniform vec4 sheen : source_color = vec4(0.93, 0.95, 1.0, 1.0);
uniform vec4 ink_color : source_color = vec4(0.035, 0.04, 0.055, 1.0);
uniform float glint_speed = 2.4;
uniform float turn_speed = 0.5;
instance uniform float surge = 0.0;
instance uniform float left = 1.0;
instance uniform float radius = 0.8;

varying vec2 chain_uv;
varying float chain_len;

void vertex() {
	if (!ring) {
		vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		vec3 along = (MODEL_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz;
		float len = max(length(along), 0.0001);
		vec3 to_camera = normalize(CAMERA_POSITION_WORLD - origin);
		vec3 side = cross(along / len, to_camera);
		side = length(side) > 0.0001 ? normalize(side) : vec3(1.0, 0.0, 0.0);
		float wide = width * (1.0 + 0.3 * surge);
		vec3 world = origin + along * VERTEX.y + side * VERTEX.x * wide;
		chain_uv = vec2((VERTEX.y + 0.5) * len, VERTEX.x * wide);
		chain_len = len;
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
	} else {
		chain_uv = VERTEX.xz * vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
		chain_len = 0.0;
		// POSITION written in one branch is used in both: the plane's own place.
		POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	}
}

// Distance to an oval's line (a, b its half sides; iq's approximation).
float oval(vec2 q, vec2 ab) {
	float k = length(q / ab);
	float g = length(q / (ab * ab));
	return abs(k * (k - 1.0) / max(g, 0.0001));
}

// Distance to a bar along x from -a to a.
float bar(vec2 q, float a) {
	return length(vec2(max(abs(q.x) - a, 0.0), q.y));
}

// The links' steel line: its distance at `p` (x along the chain, y across, m).
float links(vec2 p, float step_len, float half_h) {
	float period = 2.0 * step_len;
	float x = mod(p.x, period);
	vec2 ab = vec2(step_len * 0.78, half_h);
	float d = oval(vec2(x - 0.5 * step_len, p.y), ab);
	d = min(d, oval(vec2(x - 2.5 * step_len, p.y), ab));
	d = min(d, bar(vec2(x - 1.5 * step_len, p.y), step_len * 0.7));
	d = min(d, bar(vec2(x + 0.5 * step_len, p.y), step_len * 0.7));
	return d;
}

void fragment() {
	vec2 p = chain_uv;
	float step_len = pitch;
	float half_h = width * 0.5 - stroke * 0.5 - ink;
	float shown = 1.0;
	if (ring) {
		float r = length(p);
		float angle = atan(p.y, p.x) + 3.14159265 + TIME * turn_speed;
		angle = mod(angle, 6.2831853);
		// Whole links round it: the step fitted to the ring's length.
		float round_len = 6.2831853 * radius;
		float count = max(floor(round_len / (2.0 * pitch) + 0.5), 3.0);
		step_len = round_len / (2.0 * count);
		p = vec2(angle * radius, r - radius);
		shown = step(angle / 6.2831853, clamp(left, 0.0, 1.0));
	} else {
		// Out past its two ends: nothing.
		shown = step(0.0, p.x) * step(p.x, chain_len);
	}
	float d = links(p, step_len, half_h);
	float half_s = stroke * 0.5 * (1.0 + 0.4 * surge);
	float aa = max(fwidth(d), 0.0005);
	float outside = smoothstep(half_s + ink - aa, half_s + ink + aa, d);
	float inked = smoothstep(half_s - aa, half_s + aa, d);
	float core = 1.0 - smoothstep(0.0, half_s, d);
	float glint = pow(0.5 + 0.5 * sin((p.x - TIME * glint_speed) * 6.2831853 / 1.4), 10.0);
	vec3 metal = mix(steel.rgb, sheen.rgb, clamp(core * 0.75 + glint * 0.5, 0.0, 1.0));
	metal = mix(metal, vec3(1.0), clamp(surge, 0.0, 1.0));
	ALBEDO = mix(metal, ink_color.rgb, inked);
	ALPHA = (1.0 - outside) * shown;
	if (ALPHA < 0.01) {
		discard;
	}
}
