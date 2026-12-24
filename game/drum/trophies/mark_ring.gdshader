// Rules §8яф.24: «Метка»'s ring on the floor - a thin teal line, whole as the mark is laid and going out clockwise
// from the top by its time; a dark hair round it keeps it on a light floor, what is gone stays as a faint trace.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 tone : source_color = vec4(0.25, 0.88, 0.82, 1.0);
uniform vec4 ink : source_color = vec4(0.03, 0.05, 0.07, 1.0);
uniform float stroke = 0.055;
uniform float hair = 0.03;
uniform float trace = 0.22;
instance uniform float left = 1.0;
instance uniform float radius = 0.7;

varying vec2 at;

void vertex() {
	at = VERTEX.xz * vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
}

void fragment() {
	float off = abs(length(at) - radius);
	float soft = max(fwidth(off), 0.0005);
	float line = 1.0 - smoothstep(stroke * 0.5 - soft, stroke * 0.5 + soft, off);
	float all = 1.0 - smoothstep(stroke * 0.5 + hair - soft, stroke * 0.5 + hair + soft, off);
	float turn = fract(atan(at.x, -at.y) / 6.2831853 + 1.0);
	float lit = step(1.0 - left, turn);
	ALBEDO = mix(ink.rgb, tone.rgb, line);
	ALPHA = all * mix(trace, 1.0, lit);
}
