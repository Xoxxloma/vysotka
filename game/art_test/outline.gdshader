// The glowing outline of a character (art bible, section 2.2): red for enemies,
// turquoise for the hero, nothing for the room and the props.
// An inverted hull: the back faces of the mesh, pushed out along the normals,
// drawn as the material overlay. The mesh is already skinned when it gets here.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

uniform vec4 outline_color : source_color = vec4(1.0, 0.15, 0.1, 1.0);
// Thickness in metres of the world, whatever the scale of the node.
uniform float width = 0.03;
// Above 1 the colour is brighter than white and the glow of the environment picks it up.
uniform float glow = 2.5;

void vertex() {
	float node_scale = max(length(MODEL_MATRIX[0].xyz), 0.0001);
	VERTEX += NORMAL * width / node_scale;
}

void fragment() {
	ALBEDO = outline_color.rgb * glow;
}
