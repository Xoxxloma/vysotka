// A paper poster on a wall (art bible, section 2.4): faded, its red muted so it
// never reads as the signal red of enemies and danger.
shader_type spatial;
render_mode cull_back;

uniform sampler2D poster : source_color, filter_linear_mipmap;
// How much of the red above the other channels is taken away.
uniform float red_mute = 0.7;
// How far the whole poster is faded toward its grey.
uniform float fade = 0.35;

void fragment() {
	vec3 color = texture(poster, UV).rgb;
	float red = max(color.r - max(color.g, color.b), 0.0);
	color.r -= red * red_mute;
	float grey = dot(color, vec3(0.299, 0.587, 0.114));
	ALBEDO = mix(color, vec3(grey), fade);
	ROUGHNESS = 0.92;
}
