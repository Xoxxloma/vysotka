// Task 47.8 (design.md «Запуск, меню, пауза» p. 2): the main menu's key art alive -
// the holograms' neon hums and now and then fails (each its own rhythm), windows
// and lamps go out and on, the searchlights' beams sway about their feet, two
// layers of thin slanted rain, three of drifting fog, drones' lights, a slow
// push of the camera and, rarely, a short ripple of static (task 57; was violet). Everything a function of
// `t` (ui/menu_backdrop.gd's clock): no loop point. The masks: tools/art/menu_keyart.py.
shader_type canvas_item;

uniform sampler2D masks : filter_linear, repeat_disable;
uniform sampler2D mask_ids : filter_nearest, repeat_disable;
uniform sampler2D beams : filter_linear, repeat_disable;
uniform sampler2D beam_ids : filter_nearest, repeat_disable;
uniform vec2 art_size = vec2(1920.0, 1080.0);
uniform float t = 0.0;
// 0: the neon steady, the drones' lights steady (Settings' «мерцание неона» off).
uniform float flicker = 1.0;
// Seconds since a ripple began (large: none) and its strength (0 none).
uniform float ripple_age = 100.0;
uniform float ripple_strength = 0.0;
uniform float ripple_sec = 0.55;
// The beams: feet (px), sway (radians either way), periods (s); the art stores
// their light BEAM_GAIN times over.
uniform vec2 beam_feet[3];
uniform vec3 beam_sway = vec3(0.07, 0.06, 0.06);
uniform vec3 beam_period = vec3(23.0, 31.0, 27.0);
uniform float beam_gain = 3.0;
uniform vec3 beam_tint : source_color = vec3(0.78, 0.84, 0.95);
// The camera's push: its least zoom, how much more, the period (s).
uniform float zoom_base = 1.008;
uniform float zoom_amount = 0.015;
uniform float zoom_period = 90.0;
uniform float drift = 0.003;
// The neon: its hum, how often a sign fails (a share of its quarter-seconds).
uniform float hum = 0.05;
uniform float fail_rate = 0.006;
uniform float stutter_rate = 0.006;
// The windows and lamps: how many lit at a time (a share), the dark one's light left.
uniform float lit_share = 0.75;
uniform float dark_left = 0.2;
// Rain and fog.
uniform vec3 rain_tint : source_color = vec3(0.62, 0.68, 0.78);
uniform float rain_alpha = 0.1;
uniform vec3 fog_tint : source_color = vec3(0.36, 0.40, 0.47);
uniform float fog_alpha = 0.16;
// The drones: the hovering ones' lights (px) on the art's silhouettes.
uniform vec2 hover_lights[3];
uniform vec3 drone_tint : source_color = vec3(0.86, 0.9, 1.0);

const float TAU_ = 6.28318530718;

// Dave Hoskins' hash12: even on whole inputs (the cells, the ids).
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.03 + 7.1) * 0.3 + noise(p * 4.1 + 3.7) * 0.15;
}

// A hologram's light now: its hum, and a failure (out) or a stutter now and then.
float neon(float group) {
	float level = 1.0 + hum * sin(t * 6.1 + group * 2.3) * sin(t * 2.7 + group * 1.1);
	float cell = floor(t * 4.0 + group * 0.37);
	float roll = hash(vec2(cell, group * 7.0));
	if (roll < fail_rate) {
		level = 0.12;
	} else if (roll < fail_rate + stutter_rate) {
		level *= 0.55 + 0.45 * step(0.5, fract(t * 16.0));
	}
	return mix(1.0, level, flicker);
}

// A window or a lamp: lit or dark, each its own period.
float lamp(float id) {
	float period = 7.0 + 11.0 * hash(vec2(id, 1.7));
	float turn = floor((t + period * hash(vec2(id, 3.1))) / period);
	return hash(vec2(turn, id)) < lit_share ? 1.0 : dark_left;
}

float rain(vec2 uv, float density, float speed, float length, float seed) {
	vec2 p = vec2(uv.x * art_size.x / art_size.y + uv.y * 0.2, uv.y);
	float column = p.x * density;
	float id = floor(column);
	float h = hash(vec2(id, seed));
	if (h < 0.6) {
		return 0.0;
	}
	float y = fract(p.y * 1.3 - t * speed * (0.8 + 0.4 * h) + h * 7.0);
	float line = 1.0 - smoothstep(0.0, 0.14, abs(fract(column) - 0.5));
	return line * smoothstep(0.0, 0.01, y) * (1.0 - smoothstep(length * 0.5, length, y));
}

float light_dot(vec2 px, vec2 at, float core, float glow) {
	float d = length(px - at);
	return exp(-d * d / (core * core)) + 0.35 * exp(-d * d / (glow * glow));
}

void fragment() {
	// The camera's slow push and drift.
	float zoom = zoom_base + zoom_amount * (0.5 - 0.5 * cos(TAU_ * t / zoom_period));
	vec2 uv = (UV - 0.5) / zoom + 0.5;
	uv.x += drift * sin(TAU_ * t / (zoom_period * 1.37));
	// The ripple: a short wave of static across the picture.
	float wave = ripple_strength * step(0.0, ripple_age) * (1.0 - smoothstep(0.0, ripple_sec, ripple_age));
	uv.x += wave * 0.0012 * sin(uv.y * 160.0 + t * 55.0);
	vec3 col = texture(TEXTURE, uv).rgb;
	// The neon and the lamps.
	float light = texture(masks, uv).r;
	vec3 ids = texture(mask_ids, uv).rgb * 255.0;
	float group = floor(ids.g + 0.5);
	float blink = floor(ids.b + 0.5);
	float level = 1.0;
	if (group > 0.5) {
		level = neon(group);
	} else if (blink > 0.5) {
		level = lamp(blink);
	}
	col *= mix(1.0, level, light);
	// The beams: the art's own light taken off, each beam's turned about its foot put back.
	col = max(col - texture(beams, uv).r / beam_gain * beam_tint, vec3(0.0));
	vec2 px = uv * art_size;
	for (int i = 0; i < 3; i++) {
		float angle = beam_sway[i] * sin(TAU_ * t / beam_period[i] + float(i) * 1.7);
		vec2 d = px - beam_feet[i];
		float c = cos(-angle);
		float s = sin(-angle);
		vec2 back = (vec2(c * d.x - s * d.y, s * d.x + c * d.y) + beam_feet[i]) / art_size;
		if (floor(texture(beam_ids, back).g * 255.0 + 0.5) == float(i + 1)) {
			col += texture(beams, back).r / beam_gain * beam_tint;
		}
	}
	// Fog: three layers drifting through the city's middle.
	float band = smoothstep(0.5, 0.64, uv.y) * (1.0 - smoothstep(0.84, 0.97, uv.y));
	float fog = fbm(vec2(uv.x * 3.0 + t * 0.011, uv.y * 7.0)) * 0.45
		+ fbm(vec2(uv.x * 5.0 - t * 0.017, uv.y * 10.0 + 3.0)) * 0.35
		+ fbm(vec2(uv.x * 1.6 + t * 0.006, uv.y * 4.0 + 9.0)) * 0.2;
	col = mix(col, fog_tint, band * smoothstep(0.35, 0.8, fog) * fog_alpha * 2.0);
	// Rain: a far layer and a near one.
	float drops = rain(UV, 340.0, 1.2, 0.08, 1.0) * 0.6 + rain(UV, 170.0, 1.9, 0.12, 2.0);
	col = mix(col, rain_tint, clamp(drops, 0.0, 1.0) * rain_alpha);
	// The drones: the hovering ones' lights blink, two cross the sky slowly.
	float strobe = mix(1.0, 0.35 + 0.65 * step(fract(t * 0.8), 0.12), flicker);
	float drone = 0.0;
	for (int i = 0; i < 3; i++) {
		// A hovering drone's tail light (the art's silhouettes stand): its own beat.
		drone += light_dot(px, hover_lights[i], 1.6, 6.0) * mix(1.0, 0.25 + 0.75 * step(fract(t * 0.8 + float(i) * 0.31), 0.1), flicker);
	}
	float k1 = fract(t / 83.0);
	vec2 a1 = mix(vec2(1.04, 0.27), vec2(-0.04, 0.33), k1) * art_size;
	float k2 = fract(t / 117.0 + 0.4);
	vec2 a2 = mix(vec2(-0.04, 0.41), vec2(1.04, 0.36), k2) * art_size;
	drone += light_dot(px, a1, 1.8, 6.0) * strobe + light_dot(px, a2, 1.6, 5.0) * strobe * 0.8;
	col += drone_tint * drone * 0.55;
	// The ripple's static: the picture's light in black-and-white grain (task 57).
	float speck = hash(floor(FRAGCOORD.xy / 2.0) + vec2(floor(TIME * 26.0), 0.0));
	col = mix(col, vec3(dot(col, vec3(0.2126, 0.7152, 0.0722))) * (0.55 + 0.9 * speck), wave * 0.4);
	COLOR = vec4(col, 1.0);
}
