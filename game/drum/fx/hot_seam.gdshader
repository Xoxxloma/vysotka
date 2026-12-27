// A white-hot seam burnt slantwise across a marked body (drum/exposed_look.gd): the body's meshes drawn once more, all
// of them cut away but a thin ragged line and the heat round it. `left` - an instance's: 1 whole, 0 gone.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform vec3 hot : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 heat : source_color = vec3(1.0, 0.72, 0.36);
// Over the floor at the body's middle, m; its slant across the screen; the line's half width and its heat's, m.
uniform float high = 1.05;
uniform float slant = 0.75;
uniform float line = 0.045;
uniform float glow = 0.16;
uniform float grow = 0.012;
instance uniform float left = 1.0;

varying float off;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 aside = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	float across = dot(at - NODE_POSITION_WORLD, aside);
	off = at.y - high - across * slant;
	VERTEX += NORMAL * grow / max(length(MODEL_MATRIX[1].xyz), 0.0001);
}

void fragment() {
	float ragged = off + 0.02 * sin(SCREEN_UV.x * 420.0) + 0.014 * sin(SCREEN_UV.x * 1130.0);
	float far = abs(ragged);
	float core = 1.0 - smoothstep(line * 0.6, line, far);
	float warm = pow(1.0 - clamp(far / glow, 0.0, 1.0), 2.0) * (0.75 + 0.25 * sin(TIME * 9.0));
	ALBEDO = mix(heat, hot, core);
	ALPHA = clamp(core + warm * 0.8, 0.0, 1.0) * left;
}
