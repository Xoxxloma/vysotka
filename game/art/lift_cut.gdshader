// Task 29, §2 (FreightLift): a prop's StandardMaterial3D as a shader - its
// paint (colour and map), roughness, metallic and emission - that dissolves
// above `cut_from` (world metres) over `cut_band` in an ordered 4 x 4 dither, as
// the walls are cut: the lift's cabin, its cables and its load leave the shaft
// and go up without hiding the fight. Opaque: discarded pixels, no blending, so
// nothing sorts wrong. Its uniforms are named as toon.gdshader's where they
// mean the same (albedo_color, albedo_texture, use_texture).
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_texture = false;
uniform float roughness : hint_range(0.0, 1.0) = 0.8;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy : hint_range(0.0, 16.0) = 0.0;
uniform float cut_from = 2.0;
uniform float cut_band : hint_range(0.0, 4.0) = 0.6;

// The 4 x 4 Bayer matrix: each pixel's threshold within the band.
const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void fragment() {
	float height = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y;
	int x = int(FRAGCOORD.x) % 4;
	int y = int(FRAGCOORD.y) % 4;
	float threshold = (BAYER[y * 4 + x] + 0.5) / 16.0;
	if (height > cut_from + cut_band * threshold) {
		discard;
	}
	vec4 paint = albedo_color;
	if (use_texture) {
		paint *= texture(albedo_texture, UV);
	}
	ALBEDO = paint.rgb;
	ROUGHNESS = roughness;
	METALLIC = metallic;
	EMISSION = emission_color * emission_energy;
}
