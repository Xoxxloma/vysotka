## Rules §8як.18 (the author 7 December): the healer's aura seen.
## - Its ring (RING_NAME "AuraRing", a child of the healer on the floor): a thin
##   contour of the danger's red at `support/aura_radius`, never filled (the
##   telegraphs of attacks are filled - never one of them), pulsing every
##   `support/aura_pulse` s.
## - The enemies in it (CharacterVisual's overlay while Enemy.in_aura): a red rim
##   pulsing with the ring - the same TIME, the same period - never the elite's
##   steady glow.
## - Its death (BURST_NAME "AuraBurst", in the room where it stood): the ring
##   torn - a red ring flung out and gone in BURST_SEC, a flash of red light.
class_name AuraLook
extends RefCounted

const RING_NAME := "AuraRing"
const BURST_NAME := "AuraBurst"
const COLOR := Palette.DANGER
## The ring: its line's width (m), its height over the floor, its alpha low and high.
const RING_WIDTH := 0.09
const RING_LIFT := 0.035
const RING_ALPHA := Vector2(0.35, 0.95)
## An elite healer's ring (the lead: the elite is more red - gold is ours): this
## many times as thick, its alpha this low and high.
const ELITE_WIDTH := 2.0
const ELITE_ALPHA := Vector2(0.6, 1.0)
## The rim's strength on the enemies in the aura, low and high of the pulse.
const GLOW := Vector2(0.15, 0.7)
## The burst: how long, how far past the aura it flies, its light.
const BURST_SEC := 0.4
const BURST_GROW := 1.35
const BURST_LIGHT := 3.0

const RING_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 ring_color : source_color = vec4(0.95, 0.13, 0.1, 1.0);
uniform float radius_m = 5.0;
uniform float width_m = 0.09;
uniform float period = 1.2;
uniform vec2 alpha = vec2(0.35, 0.95);
// The burst's: 0 a ring of the aura, then 0..1 its flight out and fading.
uniform float burst = 0.0;
uniform float burst_grow = 1.35;
varying vec3 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	float reach = radius_m * mix(1.0, burst_grow, burst);
	float d = length(local.xz);
	float edge = abs(d - reach);
	float half_width = width_m * 0.5 * (1.0 + burst * 2.0);
	float line = 1.0 - smoothstep(half_width, half_width + fwidth(d) * 1.5, edge);
	float pulse = 0.5 + 0.5 * sin(TIME * 6.2831853 / period);
	float shown = burst > 0.0 ? (1.0 - burst) : mix(alpha.x, alpha.y, pulse);
	ALBEDO = ring_color.rgb;
	ALPHA = line * shown;
}
"""
const GLOW_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform vec4 glow_color : source_color = vec4(0.95, 0.13, 0.1, 1.0);
uniform float period = 1.2;
uniform vec2 strength = vec2(0.15, 0.7);
void fragment() {
	float pulse = 0.5 + 0.5 * sin(TIME * 6.2831853 / period);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = glow_color.rgb;
	ALPHA = rim * mix(strength.x, strength.y, pulse);
}
"""

static var _glow: ShaderMaterial


## The pulse's period (s): support/aura_pulse.
static func period() -> float:
	return Tuning.f(&"support/aura_pulse", Support.TUNING[&"support/aura_pulse"])


## The rim of the enemies in an aura (one for all: they pulse together).
static func glow() -> ShaderMaterial:
	if _glow == null:
		var shader := Shader.new()
		shader.code = GLOW_SHADER
		_glow = ShaderMaterial.new()
		_glow.shader = shader
		_glow.set_shader_parameter(&"glow_color", COLOR)
		_glow.set_shader_parameter(&"strength", GLOW)
	_glow.set_shader_parameter(&"period", period())
	return _glow


## A ring of `radius` (m) on the floor: a plane of its size drawn by RING_SHADER.
static func ring_mesh(radius: float, burst: bool = false) -> MeshInstance3D:
	var shader := Shader.new()
	shader.code = RING_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"ring_color", COLOR)
	material.set_shader_parameter(&"radius_m", radius)
	material.set_shader_parameter(&"width_m", RING_WIDTH)
	material.set_shader_parameter(&"period", period())
	material.set_shader_parameter(&"alpha", RING_ALPHA)
	material.set_shader_parameter(&"burst_grow", BURST_GROW)
	var plane := PlaneMesh.new()
	var reach := radius * (BURST_GROW if burst else 1.0) + RING_WIDTH * 4.0
	plane.size = Vector2(reach, reach) * 2.0
	var mesh := MeshInstance3D.new()
	mesh.mesh = plane
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.position = Vector3(0.0, RING_LIFT, 0.0)
	return mesh


## `healer`'s ring (RING_NAME): under it, its aura's reach; seen while it lives.
## An elite's thicker and brighter (ELITE_WIDTH, ELITE_ALPHA).
static func ring_of(healer: Support) -> MeshInstance3D:
	var ring := healer.get_node_or_null(NodePath(RING_NAME)) as MeshInstance3D
	if ring == null:
		ring = ring_mesh(healer.aura_radius())
		ring.name = RING_NAME
		if healer.is_elite:
			var material := ring.material_override as ShaderMaterial
			material.set_shader_parameter(&"width_m", RING_WIDTH * ELITE_WIDTH)
			material.set_shader_parameter(&"alpha", ELITE_ALPHA)
		healer.add_child(ring)
	return ring


## The ring's reach now (its shader's radius_m).
static func radius_of(ring: MeshInstance3D) -> float:
	var material := ring.material_override as ShaderMaterial
	return float(material.get_shader_parameter(&"radius_m")) if material != null else 0.0


## The aura popped at `at` (its healer's death): BURST_NAME in `room` - the ring
## flung out and fading in BURST_SEC, a flash of red light; gone after.
static func burst(room: Node, at: Vector3, radius: float) -> Node3D:
	var node := Node3D.new()
	node.name = BURST_NAME
	room.add_child(node)
	node.global_position = Vector3(at.x, 0.0, at.z)
	var ring := ring_mesh(radius, true)
	node.add_child(ring)
	var material := ring.material_override as ShaderMaterial
	material.set_shader_parameter(&"burst", 0.001)
	var light := OmniLight3D.new()
	light.light_color = COLOR
	light.light_energy = BURST_LIGHT
	light.omni_range = radius
	light.shadow_enabled = false
	light.position = Vector3(0.0, 1.0, 0.0)
	node.add_child(light)
	var tween := node.create_tween()
	tween.set_parallel(true)
	tween.tween_method(func(value: float) -> void: material.set_shader_parameter(&"burst", value), 0.001, 1.0, BURST_SEC)
	tween.tween_property(light, ^"light_energy", 0.0, BURST_SEC)
	tween.chain().tween_callback(node.queue_free)
	return node
