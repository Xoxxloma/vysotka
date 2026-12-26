// Tier 4's people of light (docs/levels/tier4.md §1.0): the person's own picture in one cold neutral white - his dark
// clothes dim, his face, hands and shirt light - with a soft edge, lines running over him and a small stir of life.
// Solid: half clear, a body drew its own back over its face. No grain, no white contour (the glitch's). HoloPeople.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

uniform sampler2D picture : source_color, hint_default_black, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.94, 0.95, 0.955, 1.0);
// How bright his clothes and his skin are, of the tint.
uniform float cloth = 0.24;
uniform float skin = 0.86;
// What the picture's points between the two are (its brightness as the eye reads it).
uniform vec2 ink = vec2(0.34, 0.72);
uniform float dropout : hint_range(0.0, 1.0) = 0.004;
// A seated one stirs: his breath, his head round `neck` (his mesh's own space). 0: his clips move him.
uniform float living : hint_range(0.0, 1.0) = 0.0;
uniform vec3 neck = vec3(0.0, 1.0, 0.0);
// How much of his light is left: a hall gone dark dims its people too.
instance uniform float lit : hint_range(0.0, 1.0) = 1.0;

varying vec3 world;
varying flat float own;

const float BREATH = 0.006;
const float SWAY = 0.014;
const float TURN = 0.42;
const float NOD = 0.14;
// Seen from above: his chin up, his face to the camera.
const float CHIN_UP = 0.42;
const float LINE = 0.07;
const float LINE_DEEP = 0.2;
const float EDGE = 0.3;

float hash(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	own = hash(floor(MODEL_MATRIX[3].xz * 20.0));
	if (living > 0.0) {
		float t = TIME + own * 60.0;
		VERTEX += NORMAL * BREATH * living * sin(t * 1.5);
		VERTEX.xz += vec2(sin(t * 0.43), sin(t * 0.31 + 2.0)) * SWAY * living * VERTEX.y;
		float head = smoothstep(neck.y - 0.03, neck.y + 0.05, VERTEX.y) * living;
		float turn = TURN * head * sin(t * 0.37) * sin(t * 0.23 + 1.0);
		float nod = head * (NOD * sin(t * 0.61 + 3.0) * sin(t * 0.19) - CHIN_UP);
		mat3 round_y = mat3(vec3(cos(turn), 0.0, -sin(turn)), vec3(0.0, 1.0, 0.0), vec3(sin(turn), 0.0, cos(turn)));
		mat3 round_x = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(nod), sin(nod)), vec3(0.0, -sin(nod), cos(nod)));
		VERTEX = neck + round_y * round_x * (VERTEX - neck);
		NORMAL = round_y * round_x * NORMAL;
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// A thing in his hands has no picture: its own light in v, past the picture in u.
	float light = UV.y;
	if (UV.x < 1.5) {
		float seen = sqrt(dot(texture(picture, UV).rgb, vec3(0.299, 0.587, 0.114)));
		light = mix(cloth, skin, smoothstep(ink.x, ink.y, seen));
	}
	vec3 normal = normalize(NORMAL);
	light *= 0.7 + 0.42 * clamp(dot(normal, normalize(vec3(-0.35, 0.75, 0.55))), 0.0, 1.0);
	light += EDGE * pow(1.0 - clamp(dot(normal, normalize(VIEW)), 0.0, 1.0), 2.5);
	// The lines lie across the camera, running slowly up; now and then one broad and bright.
	float up = dot(world, INV_VIEW_MATRIX[1].xyz);
	light *= 1.0 - LINE_DEEP * (0.5 + 0.5 * sin((up / LINE - TIME * 0.5) * TAU));
	float sweep = fract(up * 0.35 - TIME * 0.11 + own);
	light *= 1.0 + 0.22 * smoothstep(0.86, 0.93, sweep) * (1.0 - smoothstep(0.93, 1.0, sweep));
	light *= 1.0 - 0.1 * step(0.94, hash(vec2(floor(TIME * 9.0), own)));
	// A fault: a piece of him gone, a rectangle, for a moment.
	vec2 cell = floor(vec2((world.x + world.z) * 5.0, world.y * 8.0));
	if (hash(cell + own + floor(TIME * 5.0) * 0.37) < dropout) {
		discard;
	}
	// `light` is as the eye reads it.
	ALBEDO = tint.rgb * pow(clamp(light, 0.0, 1.0) * lit, 2.2);
}
