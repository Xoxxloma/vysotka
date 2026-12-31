// A storey cut open: its picture with the light off, the lit one over it piece by piece, each by its own clock
// (tower_place.gd). `melt` - the wall still thinning out before it, from the stairwell on.
shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

const int PIECES = 16;

uniform sampler2D dark : hint_default_black, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D lit : hint_default_black, filter_linear_mipmap_anisotropic, repeat_disable;
// The pieces of the light: left, top, right, bottom; their light now; how far their sides fade (0 - none).
uniform vec4 pieces[PIECES];
uniform float levels[PIECES];
uniform int count = 0;
uniform float soft = 0.0;
// The light of the whole picture over the pieces.
uniform float whole = 0.0;
uniform float amount = 1.0;
// The hole in the wall: its middle (metres on the plane), its reach; how open it is at the middle, at `melt_edge`
// of the reach and past it.
uniform vec2 melt_at = vec2(0.0);
uniform float melt_reach = 1.0;
uniform float melt_edge = 0.5;
uniform vec3 melt = vec3(1.0);

varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xy;
}

void fragment() {
	float off = 1.0 - whole;
	for (int i = 0; i < count; i++) {
		vec4 p = pieces[i];
		if (UV.x >= p.x && UV.x < p.z && UV.y >= p.y && UV.y < p.w) {
			float side = soft > 0.0 ? clamp(min(UV.x - p.x, p.z - UV.x) / (2.0 * soft), 0.0, 1.0) : 1.0;
			off *= 1.0 - levels[i] * side;
		}
	}
	float far = distance(place, melt_at) / melt_reach;
	float open = far < melt_edge ? mix(melt.x, melt.y, far / melt_edge) : mix(melt.y, melt.z, clamp((far - melt_edge) / (1.0 - melt_edge), 0.0, 1.0));
	ALBEDO = mix(texture(lit, UV).rgb, texture(dark, UV).rgb, off);
	ALPHA = open * amount;
}
