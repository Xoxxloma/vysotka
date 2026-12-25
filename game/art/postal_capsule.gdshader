shader_type spatial;
// A capsule of the pneumatic post running along its tube (+Y), round and round: INSTANCE_CUSTOM is the way it runs (in
// the capsule's own units), how many times a second, where it starts (0..1). No script moves it.
render_mode specular_disabled;

uniform vec3 body : source_color = vec3(0.6, 0.61, 0.61);
uniform vec3 band = vec3(0.92, 0.94, 0.95);
uniform float glow = 1.1;

varying float along;

void vertex() {
	along = VERTEX.y;
	VERTEX.y += INSTANCE_CUSTOM.x * fract(INSTANCE_CUSTOM.z + TIME * INSTANCE_CUSTOM.y);
}

void fragment() {
	// Two lit rings by its ends, the felt of its middle dark.
	float ring = step(0.62, abs(along)) * step(abs(along), 0.95);
	ALBEDO = mix(body, body * 0.45, step(abs(along), 0.35));
	EMISSION = band * ring * glow + body * 0.12;
	ROUGHNESS = 0.6;
}
