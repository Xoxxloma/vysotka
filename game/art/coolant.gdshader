// Task 77.6 (docs/tasks/77_playtest_task76.md; the author: «проп охлаждения в игре увы смотрится
// плохо, толи жидкость внутри не видна толи ее и нет и она запеклась на этапе 3д - но все такие же
// водопроводные трубы»): the coolant's tubes (art/coolant_look.gd). Its model (Meshy) holds no
// liquid: its glass tubes are a light grey painted into its picture, one opaque mesh. Here the
// light of its picture (the tubes) is dark glass round a liquid glowing amber (the author, 18
// December 2026: «янтарной»; tier3.md §4; the world's tech light - art bible §2.7), brightest where a tube faces the
// eye (its middle), a thin glint at its rim, bubbles rising through it and a slow pulse running
// along; the rest of the model (steel, pump, cables) as every prop - its picture times `tint`
// (PropLight.lift's 1.8).
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
// The prop's own colour (its lift).
uniform vec4 tint : source_color = vec4(1.0);
// The liquid's light and how strong.
uniform vec3 liquid : source_color = vec3(1.0, 0.62, 0.25);
uniform float glow = 1.6;
// The glass round it, dark: the liquid reads by it.
uniform vec3 glass : source_color = vec3(0.09, 0.095, 0.1);
// Where the picture's grey is a tube's (its brightness, linear: the picture is sRGB - its
// tubes 0.6-0.9 there, its steel under 0.45): from, to.
uniform float tube_from = 0.3;
uniform float tube_to = 0.45;
// Bubbles: a cell this many metres, rising this fast (m/s), in this share of cells.
uniform float bubble_cell = 0.12;
uniform float rise = 0.35;
uniform float bubble_share = 0.4;
// The liquid's level over the floor (m; the tubes above it empty glass), its sway.
uniform float level = 1.0;
uniform float sway = 0.03;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 hash3(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453123);
}

// How far the nearest bubble's middle is, in its own sizes (under ~0.25 inside it).
float bubble_field(vec3 p) {
	vec3 cell = floor(p);
	vec3 inner = fract(p);
	float best = 8.0;
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec3 offset = vec3(float(x), float(y), float(z));
				vec3 h = hash3(cell + offset);
				if (h.x > bubble_share) {
					continue;
				}
				vec3 to = offset + hash3(cell + offset + 17.0) - inner;
				best = min(best, length(to) / (0.6 + 0.8 * h.y));
			}
		}
	}
	return best;
}

void fragment() {
	vec3 base = texture(albedo_tex, UV).rgb;
	float tube = smoothstep(tube_from, tube_to, dot(base, vec3(0.299, 0.587, 0.114)));
	float facing = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	// The liquid through the tube's middle, thinner to its sides.
	float core = smoothstep(0.2, 0.85, facing);
	vec3 p = world_pos / bubble_cell;
	p.y -= TIME * rise / bubble_cell;
	p.x += sin(TIME * 0.7 + world_pos.y * 3.0) * 0.3;
	float bubble = 1.0 - smoothstep(0.2, 0.3, bubble_field(p));
	float pulse = 0.7 + 0.3 * sin((world_pos.x + world_pos.y + world_pos.z) * 7.0 - TIME * 2.2);
	float rim = pow(1.0 - facing, 5.0);
	// Filled to its level (it sways a little): below it the liquid, above it empty glass, a
	// bright line where it meets the glass.
	float surface = level + sway * sin(TIME * 1.3 + world_pos.x * 2.0 + world_pos.z * 1.7);
	float filled = 1.0 - smoothstep(surface - 0.015, surface + 0.015, world_pos.y);
	float meniscus = 1.0 - smoothstep(0.0, 0.03, abs(world_pos.y - surface));
	float lit = filled * core;
	// The liquid itself dim, its bubbles and its level bright: they move, and that is what
	// tells it from a painted pipe.
	vec3 tube_albedo = mix(glass, liquid * 0.3, lit * 0.5);
	ALBEDO = mix(base * tint.rgb, tube_albedo, tube);
	ROUGHNESS = mix(1.0, 0.1, tube);
	SPECULAR = mix(0.5, 0.9, tube);
	EMISSION = tube * (liquid * glow * (lit * pulse * 0.25 + bubble * lit * 1.4 + meniscus * 1.2) + liquid * rim * 0.3);
}
