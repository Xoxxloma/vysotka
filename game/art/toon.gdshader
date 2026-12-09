// The characters of the art test in the dark graphic noir of the art bible
// (section 1): big flat shapes, hard steps of light, cold grey, the signal
// colours bright. The texture of Meshy stays the source of colour; art_toon.gd
// puts this material in place of the model's own.
//
// - Light: every light falls on the body in steps (the lit side, the half
//   tone, the shadow) with a hard border, and no highlight at all: the
//   highlight is what makes a painted model look like plastic. On top, a key
//   light of the character's own from above and in front (key_*), in the same
//   steps: the room is dark and its lamps reach few places, and a body lit
//   only by the cold ambient light is one dark patch with no forms to read.
// - Colour: the texture is read blurred and its brightness is pulled towards
//   the average of the patch round it, so the small noise of the paint
//   (seams, folds, scratches, the shading Meshy baked in) goes and the big
//   patches (skin, cloth, iron) keep their tone; the hue is pulled towards a
//   cold grey. The blur is a least mip level, not a bias: far away the screen
//   blurs already, and more would mix the colours of neighbouring pieces of
//   the texture. The brightness is not cut into levels: the texture of Meshy
//   is cut into many small pieces, and levels turn the small differences
//   between them into blotches; the hard steps come from the light.
// - Signals: a strongly saturated red (an enemy's eyes and iron) or turquoise
//   (the hero's lenses and drum) is read from the sharp texture, kept as it is
//   and lit from within, so the steps of light never dim it.
// - Ink (ink_rim, ink_lines > 0): where the surface turns away from the eye it
//   darkens to ink, which draws the inner edges of the forms, and the small
//   details of the paint that are darker than the patch round them (seams,
//   straps, creases) become ink strokes. The outer line is the second pass,
//   toon_ink.gdshader.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 albedo_color : source_color = vec4(1.0);
// False: the colour is albedo_color alone (a model without a texture).
uniform bool use_texture = true;

// The least mip level the colour is read at (0: the full texture, each level
// halves it). Needs a texture with mipmaps (art_toon.gd makes them).
uniform float detail_lod : hint_range(0.0, 6.0) = 1.0;
// The brightness is pulled this much towards the average of a patch, read at
// least at patch_lod.
uniform float flatten : hint_range(0.0, 1.0) = 0.85;
uniform float patch_lod : hint_range(0.0, 8.0) = 4.0;
// How much of its own hue a colour keeps; the rest turns to cold grey.
uniform float keep_hue : hint_range(0.0, 1.0) = 0.25;
// Rules §8як.14 (the author, task 28): a window of pure yellow a material may
// keep whole - its hue and saturation, no glow (it is paint, not a signal).
// Off (0) for every material; the shock worker's pack turns it on
// (shock/yellow_hold). yellow_hue +- yellow_width*0.6 is kept whole: 0.155-0.175,
// clear of the allies' ochre (<= 0.145).
uniform float yellow_hold : hint_range(0.0, 1.0) = 0.0;
uniform float yellow_hue = 0.165;
uniform float yellow_width : hint_range(0.0, 0.2) = 0.0167;
uniform float yellow_saturation : hint_range(0.0, 1.0) = 0.35;
uniform vec3 grey_tint : source_color = vec3(0.92, 0.95, 1.0);

// Steps of light: below band_low the shadow, up to band_high the half tone
// (band_mid of the full light), above it the lit side. band_soft: the
// half-width of a border; small, but not 0, or the border crawls.
uniform float band_low : hint_range(0.0, 1.0) = 0.08;
uniform float band_high : hint_range(0.0, 1.0) = 0.6;
uniform float band_mid : hint_range(0.0, 1.0) = 0.45;
uniform float band_soft : hint_range(0.0, 0.2) = 0.02;
// Extra light on the lit side above Lambert, so a step reads as a flat patch.
uniform float lit_gain : hint_range(0.5, 2.0) = 1.15;

// The character's key light: the direction it comes from (world, towards the
// light), its colour and strength. Cast by nothing, it only shows the forms.
uniform vec3 key_direction = vec3(-0.8, 1.0, 0.4);
uniform vec3 key_color : source_color = vec3(0.86, 0.9, 1.0);
uniform float key_energy : hint_range(0.0, 2.0) = 0.9;

// The signals: hues (0..1), their half-width, the saturation and the
// brightness from which a colour is a signal, and the light it gives.
uniform float red_hue = 0.0;
uniform float teal_hue = 0.5;
uniform float hue_width : hint_range(0.0, 0.2) = 0.06;
uniform float signal_saturation : hint_range(0.0, 1.0) = 0.45;
uniform float signal_value : hint_range(0.0, 1.0) = 0.22;
uniform float signal_glow : hint_range(0.0, 4.0) = 1.4;

// The inner ink: 0 off. Facing (|N.V|) below ink_rim_to darkens towards ink.
// Task 28, §3: the red of eyes, visors and lamps a map of its own (the model's
// emission texture, ArtToon): it glows by the map at emission_energy (the knob
// light/enemy_emission), and that material's signal_glow is lowered (ArtToon) so
// the texture's rust and dull reds stay dull. Without a map, as ever.
uniform sampler2D emission_map : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;
uniform bool use_emission_map = false;
uniform float emission_energy : hint_range(0.0, 8.0) = 0.0;
uniform float ink_rim : hint_range(0.0, 1.0) = 0.0;
uniform float ink_rim_from : hint_range(0.0, 1.0) = 0.12;
uniform float ink_rim_to : hint_range(0.0, 1.0) = 0.32;
// The ink strokes of the paint: how dark they are (0 off), by how much darker
// than the patch round it a detail has to be to become one, and the least mip
// level a detail is looked for at (above 0 the specks of the paint are no strokes).
uniform float ink_lines : hint_range(0.0, 1.0) = 0.0;
uniform float ink_line_from : hint_range(0.0, 0.5) = 0.08;
uniform float ink_line_soft : hint_range(0.0, 0.5) = 0.06;
uniform float ink_line_lod : hint_range(0.0, 4.0) = 0.75;
uniform vec3 ink_color : source_color = vec3(0.02, 0.02, 0.03);
// The lead after task 33's full check (the freight lift's meat proxy): an optional
// cut - over `cut_from` (world metres) the body dissolves over `cut_band` in the
// lift's 4 x 4 dither (lift_cut.gdshader). 1000 by default: no cut; only the copies
// of the figure's materials in the lift's cabin set it (FreightLift.cut_material).
uniform float cut_from = 1000.0;
uniform float cut_band : hint_range(0.0, 4.0) = 0.6;
const float CUT_BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

vec3 to_srgb(vec3 c) {
	c = max(c, vec3(0.0));
	return mix(12.92 * c, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}

vec3 to_linear(vec3 c) {
	c = max(c, vec3(0.0));
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

vec3 rgb_to_hsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-6)), d / (q.x + 1e-6), q.x);
}

// 1 at `centre`, 0 beyond `width`, on the circle of hues.
float hue_window(float hue, float centre, float width) {
	float distance = abs(fract(hue - centre + 0.5) - 0.5);
	return 1.0 - smoothstep(width * 0.6, width, distance);
}

// The steps of light for a lit amount `lit` (0..1): 0, band_mid or `top`.
float light_step(float lit, float top) {
	float level = band_mid * smoothstep(band_low - band_soft, band_low + band_soft, lit);
	return mix(level, top, smoothstep(band_high - band_soft, band_high + band_soft, lit));
}

void fragment() {
	if (cut_from < 999.0) {
		float height = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y;
		int cut_x = int(FRAGCOORD.x) % 4;
		int cut_y = int(FRAGCOORD.y) % 4;
		if (height > cut_from + cut_band * (CUT_BAYER[cut_y * 4 + cut_x] + 0.5) / 16.0) {
			discard;
		}
	}
	vec3 sharp = albedo_color.rgb;
	vec3 blurred = albedo_color.rgb;
	vec3 patch = albedo_color.rgb;
	vec3 detail = albedo_color.rgb;
	if (use_texture) {
		float lod = textureQueryLod(albedo_texture, UV).x;
		sharp *= texture(albedo_texture, UV).rgb;
		blurred *= textureLod(albedo_texture, UV, max(lod, detail_lod)).rgb;
		patch *= textureLod(albedo_texture, UV, max(lod, patch_lod)).rgb;
		detail *= textureLod(albedo_texture, UV, max(lod, ink_line_lod)).rgb;
	}
	vec3 sharp_srgb = to_srgb(sharp);
	vec3 hsv = rgb_to_hsv(sharp_srgb);
	float hue = max(hue_window(hsv.x, red_hue, hue_width), hue_window(hsv.x, teal_hue, hue_width));
	float signal = hue
		* smoothstep(signal_saturation - 0.1, signal_saturation + 0.1, hsv.y)
		* smoothstep(signal_value - 0.08, signal_value + 0.08, hsv.z);

	vec3 colour = to_srgb(blurred);
	float brightness = dot(colour, vec3(0.299, 0.587, 0.114));
	float patch_brightness = dot(to_srgb(patch), vec3(0.299, 0.587, 0.114));
	float detail_brightness = dot(to_srgb(detail), vec3(0.299, 0.587, 0.114));
	float flat_brightness = mix(brightness, patch_brightness, flatten);
	float stroke = ink_lines * smoothstep(ink_line_from, ink_line_from + ink_line_soft, patch_brightness - detail_brightness);
	vec3 grey = vec3(flat_brightness) * grey_tint;
	vec3 hued = colour * (flat_brightness / max(brightness, 0.001));
	float yellow = yellow_hold * hue_window(hsv.x, yellow_hue, yellow_width)
		* smoothstep(yellow_saturation - 0.1, yellow_saturation + 0.1, hsv.y);
	vec3 shaped = mix(grey, hued, max(keep_hue, yellow));
	vec3 final_srgb = mix(shaped, sharp_srgb, signal);

	vec3 normal = normalize(NORMAL);
	float facing = abs(dot(normal, normalize(VIEW)));
	float rim = ink_rim * (1.0 - smoothstep(ink_rim_from, ink_rim_to, facing));
	float paint = max(rim, stroke) * (1.0 - signal);
	vec3 albedo = mix(to_linear(final_srgb), ink_color, paint);
	vec3 key_view = normalize((VIEW_MATRIX * vec4(normalize(key_direction), 0.0)).xyz);
	float key = light_step(clamp(dot(normal, key_view), 0.0, 1.0), 1.0);
	ALBEDO = albedo;
	EMISSION = albedo * key_color * key_energy * key * (1.0 - paint)
		+ to_linear(sharp_srgb) * signal * signal_glow;
	if (use_emission_map) {
		EMISSION += texture(emission_map, UV).rgb * emission_energy;
	}
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
}

void light() {
	float lit = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * light_step(lit, lit_gain);
}
