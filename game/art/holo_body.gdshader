// A part of a body that is a failing signal (the deputy's left arm and half of his face, rules §8ш): white by itself, no
// light of the room on it. It holds as a clear ghost of a limb: the floor is seen through it, big black-and-white grain
// lives in it, its outline is brighter, a light line of the scan goes slowly down it, its edge pours off in squares. Then
// it breaks: its bands jump aside, some are gone for a moment, a copy of it stands beside it (`ghost`, the next pass).
// Neutral white: teal is the hero's.
// UV2 (tools/models/deputy.py): x how far inside the edge (m), y the number of its band + 0.5.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled, world_vertex_coords;

// The body's own picture (its light alone) under the grain: the eye and the mouth of the half face. Such a part is not
// clear (the flesh would be seen under it): the dark it would let through is painted.
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform bool pictured = false;
uniform float white = 1.3;
uniform float black = 0.02;
// How badly it holds: the whole of the fault (0 a still shape).
uniform float power : hint_range(0.0, 2.0) = 1.0;
// A grain's cell: this many pixels of the 900 lines at least, this wide by him (m).
uniform float cell_pixels = 3.0;
uniform float cell_size = 0.03;
// The signal holding: the shares of the white and of the black grain, how solid they and the clear rest are.
uniform float white_share = 0.38;
uniform float black_share = 0.16;
uniform float white_solid = 0.8;
uniform float black_solid = 0.7;
uniform float clear_solid = 0.07;
// The share of black grain while it is broken.
uniform float grain_broken = 0.3;
// The gaps across it while it is broken: a gap's and a line's height (pixels of the 900 lines).
uniform float gap_pixels = 2.0;
uniform float line_pixels = 10.0;
// The scan's line: its height (m), the time of its way down (s), from how high it starts (m).
uniform float scan_height = 0.07;
uniform float scan_time = 2.6;
uniform float scan_from = 1.85;
// A broken band's furthest jump aside (m), the share of the bands gone, the copy's place aside (m; 0 the body itself).
uniform float jump = 0.09;
uniform float gone = 0.2;
uniform float ghost = 0.0;
// The edge falls apart over so much (m).
uniform float crumble = 0.16;
// A breakdown a slot (s) at a time of its own in it.
uniform float slot = 1.7;

varying flat float band;
varying flat float broken;
varying flat float beat;
varying float height;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

// 1 while the signal is down: one long fall a slot and a short one after it, no two slots alike.
float fault(float time) {
	float turn = floor(time / slot);
	float at = fract(time / slot);
	float from = hash(vec3(turn, 3.0, 7.0)) * 0.5;
	float len = 0.1 + 0.2 * hash(vec3(turn, 11.0, 5.0));
	return max(step(from, at) * step(at, from + len), step(from + len + 0.08, at) * step(at, from + len + 0.13));
}

void vertex() {
	band = floor(UV2.y);
	broken = fault(TIME) * step(0.001, power);
	beat = floor(TIME * 13.0);
	height = VERTEX.y - MODEL_MATRIX[3].y;
	float way = hash(vec3(band, beat, 1.0)) * 2.0 - 1.0;
	float aside = way * jump * power * step(0.4, hash(vec3(band, beat, 2.0))) * broken;
	// While it holds, a band alone slips a little now and then.
	aside += way * 0.02 * power * step(0.94, hash(vec3(band, floor(TIME * 6.0), 4.0))) * (1.0 - broken);
	VERTEX += INV_VIEW_MATRIX[0].xyz * (aside + ghost * (hash(vec3(beat, 8.0, 8.0)) > 0.5 ? 1.0 : -1.0));
}

void fragment() {
	float time = TIME * step(0.001, power);
	float pixel = -VERTEX.z * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float cell = max(1.0, round(max(cell_pixels * VIEWPORT_SIZE.y / 900.0, cell_size / pixel)));
	vec2 at = floor(FRAGCOORD.xy / cell);
	float tick = floor(time * mix(9.0, 18.0, broken));
	bool hole = hash(vec3(band, beat, 6.0)) < gone * power * broken;
	// The squares pour down off the edge.
	hole = hole || hash(vec3(at.x, at.y - floor(time * 9.0), 60.0)) > smoothstep(-0.05, crumble, UV2.x) + 0.02;
	float fine = max(VIEWPORT_SIZE.y / 900.0, cell / cell_pixels);
	hole = hole || (broken > 0.5 && !pictured && mod(floor(FRAGCOORD.y / fine) + floor(time * 7.0), gap_pixels + line_pixels) < gap_pixels);
	if (ghost != 0.0) {
		// The copy: for a part of the breakdown alone, half of its cells.
		hole = hole || broken < 0.5 || hash(vec3(beat, 9.0, 4.0)) > 0.35 + 0.25 * power || hash(vec3(at, tick + 30.0)) < 0.45;
	}
	if (hole) {
		discard;
	}
	float grain = hash(vec3(at, tick));
	float light = white;
	float solid = 1.0;
	if (broken > 0.5) {
		light = grain < grain_broken * min(power, 1.5) ? black : white;
	} else {
		bool dark = grain < black_share;
		light = dark ? black : white;
		solid = dark ? black_solid : (grain > 1.0 - white_share ? white_solid : clear_solid);
		float rim = 1.0 - smoothstep(0.3, 0.62, abs(dot(normalize(NORMAL), normalize(VIEW))));
		float scan = step(abs(height - scan_from * (1.0 - fract(time / scan_time))), scan_height * 0.5);
		light = mix(light, white, max(rim, scan));
		solid = max(solid, max(rim * 0.92, scan));
	}
	if (pictured) {
		float paint = dot(texture(picture, UV, -1.0).rgb, vec3(0.299, 0.587, 0.114));
		light = mix(0.1, light, solid) * mix(0.06, 1.0, smoothstep(0.12, 0.4, paint));
		solid = 1.0;
	}
	ALBEDO = vec3(light);
	ALPHA = solid;
}
