// The closed wall of the storey he comes to, eaten by the static from the stairwell on: whole blocks still stand,
// the ones giving way are black-and-white static in an even white contour (art bible §2), the rest is open.
// `strength` 0 (Settings.GLITCH_OFF): no static, the wall fades.
shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D wall : hint_default_black, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0);
// When each block gives way (0..1), a texel a block; the blocks on the quad; how many of them the wall covers.
uniform sampler2D turns : hint_default_white, filter_nearest, repeat_disable;
uniform vec2 blocks = vec2(1.0);
uniform vec2 wall_blocks = vec2(1.0);
// How far the static has come; the width of its band.
uniform float front = 0.0;
uniform float band = 0.16;
uniform float strength = 1.0;
uniform float fade = 0.0;
uniform float amount = 1.0;
uniform float grain_alpha = 0.74;
uniform float line_alpha = 0.85;
// Px of the 1600 x 900 screen in a block, the screen's height in them.
uniform vec2 block_px = vec2(10.0);
uniform float rows = 900.0;
uniform float cell = 2.0;
uniform float line_px = 1.2;
uniform float tick = 0.0;
uniform vec3 white = vec3(0.9, 0.93, 0.98);

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

// Is the block at `at` giving way now.
bool runs(ivec2 at) {
	float turn = texelFetch(turns, at, 0).r;
	return turn < front && turn >= front - band;
}

void fragment() {
	vec2 grid = UV * blocks;
	vec4 closed = texture(wall, mix(part.xy, part.zw, UV));
	closed.a *= step(grid.x, wall_blocks.x) * step(grid.y, wall_blocks.y);
	if (strength <= 0.0) {
		ALBEDO = closed.rgb;
		ALPHA = closed.a * (1.0 - fade) * amount;
	} else {
		ivec2 at = ivec2(floor(grid));
		ivec2 last = textureSize(turns, 0) - 1;
		bool on = runs(at);
		// The contour: the sides between a block of the static and one that is not, the wall's own edge apart.
		vec2 low = fract(grid) * block_px;
		vec2 high = block_px - low;
		float near = 1000.0;
		if (at.x > 0 && runs(at - ivec2(1, 0)) != on) {
			near = min(near, low.x);
		}
		if (at.x < last.x && runs(at + ivec2(1, 0)) != on) {
			near = min(near, high.x);
		}
		if (at.y > 0 && runs(at - ivec2(0, 1)) != on) {
			near = min(near, low.y);
		}
		if (at.y < last.y && runs(at + ivec2(0, 1)) != on) {
			near = min(near, high.y);
		}
		float dot_px = rows / VIEWPORT_SIZE.y;
		float line = clamp((line_px * 0.5 - near) / dot_px + 0.5, 0.0, 1.0) * line_alpha * strength;
		vec4 under = vec4(closed.rgb, texelFetch(turns, at, 0).r >= front ? closed.a : 0.0);
		if (on) {
			float r = hash(vec3(floor(FRAGCOORD.xy * dot_px / cell), tick));
			float light = r < 0.55 ? 0.055 + r * 0.118 : 0.47 + r * 0.49;
			under = vec4(vec3(light), grain_alpha * strength);
		}
		float rest = under.a * (1.0 - line);
		ALPHA = (line + rest) * amount;
		ALBEDO = (white * line + under.rgb * rest) / max(line + rest, 0.0001);
	}
}
