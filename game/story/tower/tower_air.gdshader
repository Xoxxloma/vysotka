// The show's last pass: the house's picture on the screen, before it the wet street with the house upside down in
// it, the banks of mist, the vignette, one grain over all. The numbers are the pictures' own (tower_picture.gdshader).
shader_type canvas_item;

const int BANKS = 9;
const vec3 EDGE = vec3(0.012, 0.016, 0.027);

uniform sampler2D house : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D street : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D mist : hint_default_transparent, filter_linear, repeat_disable;
uniform sampler2D grain : hint_default_white, filter_linear, repeat_enable;
uniform vec2 canvas_size = vec2(1600.0, 900.0);
// The street: the row of its far edge, how much of it is there, its second (the water moves).
uniform float street_y = 900.0;
uniform float street_amount = 0.0;
uniform float t = 0.0;
uniform float reflection = 0.4;
// The banks: middle x, y, reach, thickness; how flat each lies.
uniform vec4 banks[BANKS];
uniform float flats[BANKS];
// The vignette: where it starts and ends from the middle (px), its dark.
uniform vec3 vignette = vec3(315.0, 992.0, 0.72);
uniform vec2 grain_at = vec2(0.0);
uniform float grain_px = 512.0;
uniform float grain_amount = 0.15;

vec3 mirror(vec2 px, float deep, float up) {
	// In strips, each swaying: a strip's blur is the 400 x 60 picture the mirror is made of.
	float strips = max(8.0, round((canvas_size.y - street_y) / 3.0));
	float strip = floor(deep * strips) / strips;
	vec2 at = vec2(px.x - sin(strip * 31.0 + t * 2.2) * strip * 5.0, street_y - deep * up);
	vec2 blur = vec2(canvas_size.x / 400.0, up / 60.0) * 0.75;
	vec3 sum = vec3(0.0);
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 from = at + vec2(float(i), float(j)) * blur;
			from.y = min(from.y, street_y);
			sum += texture(house, from / canvas_size).rgb;
		}
	}
	return clamp(sum / 9.0, 0.0, 1.0);
}

void fragment() {
	vec2 px = UV * canvas_size;
	vec3 col = clamp(texture(house, UV).rgb, 0.0, 1.0);
	if (street_amount > 0.01 && px.y >= street_y) {
		float high = max(canvas_size.y - street_y, 1.0);
		float deep = (px.y - street_y) / high;
		col = mix(col, texture(street, vec2(0.5, deep)).rgb, street_amount);
		col += mirror(px, deep, min(street_y, high * 2.6)) * reflection * street_amount;
	}
	for (int i = 0; i < BANKS; i++) {
		if (banks[i].w > 0.004) {
			vec2 at = (px - banks[i].xy) / (banks[i].z * vec2(1.0, flats[i]));
			if (abs(at.x) < 1.0 && abs(at.y) < 1.0) {
				vec4 puff = texture(mist, at * 0.5 + 0.5);
				col = mix(col, puff.rgb, puff.a * banks[i].w);
			}
		}
	}
	float edge = clamp((distance(px, canvas_size * 0.5) - vignette.x) / (vignette.y - vignette.x), 0.0, 1.0);
	col = clamp(mix(col, EDGE, edge * vignette.z), 0.0, 1.0);
	float g = texture(grain, (px - grain_at) / grain_px).r;
	col = mix(col, mix(2.0 * col * g, 1.0 - 2.0 * (1.0 - col) * (1.0 - g), step(0.5, col)), grain_amount);
	COLOR = vec4(col, 1.0);
}
