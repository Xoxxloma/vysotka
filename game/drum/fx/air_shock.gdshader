// Rules §8яб.8 (task 23): «Импульс»'s shock wave - the air bent along a ring
// (a flattened torus): what is behind it seen shifted outwards, no colour of
// its own. `fade` 1 at the strike, 0 gone (ChamberFx tweens it).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float strength = 0.05;
uniform float fade = 1.0;

void fragment() {
	// The view-space normal's sideways part: outwards across the tube of the ring.
	vec2 bend = NORMAL.xy;
	float across = 1.0 - abs(NORMAL.z);
	vec2 at = SCREEN_UV + bend * strength * fade * across;
	ALBEDO = texture(screen_tex, at).rgb;
	ALPHA = clamp(fade * across * 1.5, 0.0, 1.0);
}
