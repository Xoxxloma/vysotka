## Rules §8г.18-19 (task 12, the author: «главное на стенах, какого-то неона
## добавить»): the rooms' glowing things built in Godot, no new models.
## - A neon sign: its word in amber tubes on a wall («КУХНЯ», «ПРАЧЕЧНАЯ»,
##   «ЭТАЖ 3», «ВЫХОДА НЕТ» - never over a way out), lighting the wall round it.
## - A hologram of the old power's poster: cold white (the only cold white of
##   the world's tech, the echo of the party's AGI, art bible §2.7) - an
##   emblem of rings and rays (no real symbol), a profile's bust, its slogan;
##   scan lines, a flicker, now and then a torn row.
## - A red beacon by a hazard (a board, a pipe, a gas cylinder, a hole): the
##   lamp itself glows and blinks, no light on the floor (red on the floor is
##   an enemy's telegraph).
## Each sign and poster lights the wall about it with a short light, no
## shadow, too short to reach the floor (amber lives on the walls, art bible
## §2.7). On psychosis 40+ half of them (by their place) break into violet
## ripples now and then (NeonGlow).
class_name NeonLook
extends RefCounted

## The world's tech: dim amber (the Housekeeper's eye's).
const AMBER := Color(1.0, 0.62, 0.25)
## The old power's echo only.
const COLD := Color(0.82, 0.9, 1.0)
const BEACON := Palette.DANGER
const SIGNS: Array[String] = ["КУХНЯ", "ПРАЧЕЧНАЯ", "ЭТАЖ 3", "ВЫХОДА НЕТ"]
const NO_WAY_OUT := "ВЫХОДА НЕТ"
const SIGN_HEIGHT := 2.3
const SIGN_FONT := 96
const SIGN_PIXEL := 0.0055
const SIGN_GLOW := 2.4
const POSTER_SIZE := Vector2(1.1, 1.5)
const POSTER_HEIGHT := 1.75
const SLOGAN := "ТРУД · ПОРЯДОК · ДОМ"
## The light on the wall: this far out of it, this short (it never reaches
## the floor from SIGN_HEIGHT), this strong.
const LIGHT_OUT := 0.3
const LIGHT_RANGE := 1.6
const LIGHT_ENERGY := 0.9
const BEACON_HEIGHT := 2.4
const BEACON_RADIUS := 0.07
## A hazard's beacon on the wall over it; a gas cylinder's on its top; a
## hole's on a post at its corner.
const GAS_BEACON_HEIGHT := 1.75
const POST_HEIGHT := 0.9
const POSTER_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(0.82, 0.9, 1.0, 1.0);
uniform vec4 glitch_tint : source_color = vec4(0.66, 0.36, 1.0, 1.0);
uniform float violet = 0.0;
uniform float seed = 0.0;
float ring(vec2 p, float r, float w) { return smoothstep(w, 0.0, abs(length(p) - r)); }
float hash(float n) { return fract(sin(n) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	float t = TIME + seed * 7.0;
	float torn = step(0.93, hash(floor(t * 3.0) + seed)) * step(0.6, hash(floor(uv.y * 24.0) + floor(t * 20.0)));
	uv.x += torn * 0.05 + violet * 0.03 * sin(uv.y * 80.0 + t * 30.0);
	vec2 e = (uv - vec2(0.5, 0.3)) * vec2(1.0, 1.36);
	float angle = atan(e.y, e.x);
	float rays = smoothstep(0.82, 1.0, cos(angle * 12.0)) * step(0.11, length(e)) * step(length(e), 0.19);
	float emblem = ring(e, 0.2, 0.012) + ring(e, 0.25, 0.006) + smoothstep(0.075, 0.06, length(e)) + rays;
	vec2 h = (uv - vec2(0.5, 0.64)) * vec2(1.0, 1.36);
	float head = smoothstep(0.1, 0.09, length(h * vec2(1.0, 0.85)));
	float bust = smoothstep(0.25, 0.24, length((uv - vec2(0.5, 0.96)) * vec2(0.9, 1.6))) * step(uv.y, 0.93);
	float picture = clamp(emblem + head + bust, 0.0, 1.0);
	float frame = 1.0 - step(0.02, uv.x) * step(uv.x, 0.98) * step(0.02, uv.y) * step(uv.y, 0.98);
	float scan = 0.72 + 0.28 * sin(uv.y * 240.0 - t * 6.0);
	float flicker = 0.82 + 0.18 * step(0.4, hash(floor(t * 13.0) + seed));
	vec3 colour = mix(tint.rgb, glitch_tint.rgb, violet);
	ALBEDO = colour * (picture * 0.9 + frame * 0.6 + 0.05) * scan * flicker * 1.3;
}
"""

static var _poster_shader: Shader


## A neon sign of `text` on a wall, its face out along +Z.
static func sign(text: String, seed: int) -> NeonGlow:
	var holder := NeonGlow.new()
	holder.name = "NeonSign"
	holder.seed = seed
	var word := Label3D.new()
	word.name = "Word"
	word.text = text
	word.font_size = SIGN_FONT
	word.pixel_size = SIGN_PIXEL
	word.modulate = Color(AMBER.r * SIGN_GLOW, AMBER.g * SIGN_GLOW, AMBER.b * SIGN_GLOW)
	word.outline_size = 18
	word.outline_modulate = Color(AMBER, 0.35)
	word.shaded = false
	word.double_sided = false
	word.position = Vector3(0.0, SIGN_HEIGHT, 0.04)
	holder.add_child(word)
	holder.word = word
	holder.add_child(_wall_light(AMBER, SIGN_HEIGHT))
	return holder


## The old power's hologram poster on a wall, its face out along +Z.
static func poster(seed: int) -> NeonGlow:
	var holder := NeonGlow.new()
	holder.name = "NeonPoster"
	holder.seed = seed
	var material := ShaderMaterial.new()
	material.shader = _shader()
	material.set_shader_parameter(&"tint", COLD)
	material.set_shader_parameter(&"glitch_tint", Palette.GLITCH)
	material.set_shader_parameter(&"seed", float(seed % 97))
	var quad := QuadMesh.new()
	quad.size = POSTER_SIZE
	quad.material = material
	var plane := MeshInstance3D.new()
	plane.name = "Picture"
	plane.mesh = quad
	plane.position = Vector3(0.0, POSTER_HEIGHT, 0.05)
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(plane)
	var slogan := Label3D.new()
	slogan.name = "Slogan"
	slogan.text = SLOGAN
	slogan.font_size = 48
	slogan.pixel_size = 0.005
	slogan.modulate = Color(COLD.r * 1.6, COLD.g * 1.6, COLD.b * 1.6)
	slogan.shaded = false
	slogan.double_sided = false
	slogan.position = Vector3(0.0, POSTER_HEIGHT - POSTER_SIZE.y * 0.5 - 0.15, 0.05)
	holder.add_child(slogan)
	holder.picture = material
	holder.word = slogan
	holder.add_child(_wall_light(COLD, POSTER_HEIGHT))
	return holder


## A red beacon: a bracket and its blinking lamp at `height`; no light.
static func beacon(height: float) -> NeonGlow:
	var holder := NeonGlow.new()
	holder.name = "Beacon"
	holder.blink = true
	var bracket := BoxMesh.new()
	bracket.size = Vector3(0.06, 0.06, 0.16)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.2, 0.21, 0.23)
	bracket.material = steel
	var arm := MeshInstance3D.new()
	arm.mesh = bracket
	arm.position = Vector3(0.0, height, 0.08)
	holder.add_child(arm)
	var lamp := SphereMesh.new()
	lamp.radius = BEACON_RADIUS
	lamp.height = BEACON_RADIUS * 2.0
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = BEACON
	glow.emission_enabled = true
	glow.emission = BEACON
	glow.emission_energy_multiplier = 3.0
	lamp.material = glow
	var bulb := MeshInstance3D.new()
	bulb.name = "Lamp"
	bulb.mesh = lamp
	bulb.position = Vector3(0.0, height + 0.05, 0.16)
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(bulb)
	holder.lamp = glow
	return holder


## The red beacons of `layout`'s hazards under `look`: over each board and pipe
## on its wall, on each gas cylinder, on a post at each hole's corner.
static func beacons(layout: RoomLayout, look: Node3D) -> int:
	var placed := 0
	for at: Vector2 in Array(layout.panels) + Array(layout.pipes):
		var inward := layout.inward_normal(at)
		placed += _put(look, beacon(BEACON_HEIGHT), at, inward)
	for at in layout.gas:
		placed += _put(look, beacon(GAS_BEACON_HEIGHT), at, Vector2(0.0, 1.0))
	for rect in layout.hatches:
		placed += _put(look, beacon(POST_HEIGHT), rect.position, Vector2(0.0, 1.0))
	return placed


static func _put(look: Node3D, node: Node3D, at: Vector2, inward: Vector2) -> int:
	node.name = "Beacon%d" % look.get_child_count()
	node.position = Vector3(at.x, 0.0, at.y)
	if inward != Vector2.ZERO:
		node.rotation.y = atan2(inward.x, inward.y)
	look.add_child(node)
	return 1


## A short light by the wall over a sign or a poster: no shadow, never the floor.
static func _wall_light(colour: Color, height: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = "WallLight"
	light.light_color = colour
	light.light_energy = LIGHT_ENERGY
	light.omni_range = LIGHT_RANGE
	light.shadow_enabled = false
	light.light_specular = 0.1
	light.position = Vector3(0.0, height, LIGHT_OUT)
	return light


static func _shader() -> Shader:
	if _poster_shader == null:
		_poster_shader = Shader.new()
		_poster_shader.code = POSTER_CODE
	return _poster_shader
