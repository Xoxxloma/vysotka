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
## - Task 48.9 (the author: the ring alone read as an attack's red floor): inside
##   the ring its pluses (aura_pluses.gd, PLUSES.NAME, the ring's child) - thin red
##   pluses near the floor floating up a little, on the room's floor alone; its
##   death blows them out with the torn ring.
class_name AuraLook
extends RefCounted

const PLUSES := preload("res://art/aura_pluses.gd")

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
// The room's floor (world x, z: min.x, min.z, max.x, max.z) and its holes - the
// shaft, the hatches, the drops (HOLES of them): no ring over them nor past the walls.
uniform vec4 floor_rect = vec4(-1e6, -1e6, 1e6, 1e6);
uniform vec4 holes[4];
varying vec3 local;
varying vec2 world_xz;
void vertex() {
	local = VERTEX;
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	if (world_xz.x < floor_rect.x || world_xz.y < floor_rect.y || world_xz.x > floor_rect.z || world_xz.y > floor_rect.w) {
		discard;
	}
	for (int i = 0; i < 4; i++) {
		vec4 hole = holes[i];
		if (hole.z > hole.x && world_xz.x > hole.x && world_xz.y > hole.y && world_xz.x < hole.z && world_xz.y < hole.w) {
			discard;
		}
	}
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
## The polish tail (engineering §7): the ring's shader, made once - a new Shader of
## RING_SHADER for every ring compiled on each healer's spawn (~10 ms of it).
static var _ring_shader: Shader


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
	if _ring_shader == null:
		_ring_shader = Shader.new()
		_ring_shader.code = RING_SHADER
	# Its own material (its radius, its cut), the shader everyone's.
	var material := ShaderMaterial.new()
	material.shader = _ring_shader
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


## `healer`'s ring (RING_NAME): under it, its aura's reach (its aura_radius() -
## the healer's, the fused's, §8як.9); seen while it lives. An elite's thicker
## and brighter (ELITE_WIDTH, ELITE_ALPHA). Task 48.9: its pluses inside it (a
## child: seen and hidden with it), their pattern turned its own way.
static func ring_of(healer: Enemy) -> MeshInstance3D:
	var ring := healer.get_node_or_null(NodePath(RING_NAME)) as MeshInstance3D
	if ring == null:
		var radius := _aura_radius_of(healer)
		ring = ring_mesh(radius)
		ring.name = RING_NAME
		if healer.is_elite:
			var material := ring.material_override as ShaderMaterial
			material.set_shader_parameter(&"width_m", RING_WIDTH * ELITE_WIDTH)
			material.set_shader_parameter(&"alpha", ELITE_ALPHA)
		var pluses := PLUSES.new()
		pluses.setup(radius, healer.is_elite, float(healer.get_instance_id() % 6283) * 0.001)
		ring.add_child(pluses)
		healer.add_child(ring)
	return ring


## The reach of `healer`'s aura: the healer's, the fused's (§8як.9); 0 for any other.
static func _aura_radius_of(healer: Enemy) -> float:
	if healer is Support:
		return (healer as Support).aura_radius()
	if healer is Fused:
		return (healer as Fused).aura_radius()
	return 0.0


## The pluses of `owner`'s aura (its ring's), null when it has none.
static func pluses_of(owner: Node) -> PLUSES:
	var ring := owner.get_node_or_null(NodePath(RING_NAME))
	return ring.get_node_or_null(NodePath(PLUSES.NAME)) as PLUSES if ring != null else null


## How many of a room's holes the ring is cut over (the shaft first).
const HOLES := 4


## `ring` cut to `layout`'s floor (the room at `origin`): its bounds, the shaft,
## its hatches and drops (HOLES at most) - the critic: no arc hangs over a pit or
## past the near wall's cut.
static func clip(ring: MeshInstance3D, layout: RoomLayout, origin: Vector3) -> void:
	var material := ring.material_override as ShaderMaterial
	if material == null or layout == null:
		return
	# Task 48.9: its pluses on the floor alone too (cut again as it moves).
	var pluses := ring.get_node_or_null(NodePath(PLUSES.NAME)) as PLUSES
	if pluses != null:
		pluses.cut(layout, origin)
	var shift := Vector2(origin.x, origin.z)
	var bounds := layout.bounds()
	material.set_shader_parameter(&"floor_rect", Vector4(bounds.position.x + shift.x, bounds.position.y + shift.y, bounds.end.x + shift.x, bounds.end.y + shift.y))
	var holes: Array[Rect2] = []
	if layout.has_shaft():
		holes.append(layout.shaft)
	holes.append_array(layout.hatches)
	holes.append_array(layout.drops)
	var packed: Array[Vector4] = []
	for index in HOLES:
		if index < holes.size():
			var hole := holes[index]
			packed.append(Vector4(hole.position.x + shift.x, hole.position.y + shift.y, hole.end.x + shift.x, hole.end.y + shift.y))
		else:
			packed.append(Vector4.ZERO)
	material.set_shader_parameter(&"holes", packed)


## The ring's reach now (its shader's radius_m).
static func radius_of(ring: MeshInstance3D) -> float:
	var material := ring.material_override as ShaderMaterial
	return float(material.get_shader_parameter(&"radius_m")) if material != null else 0.0


## The aura popped at `at` (its healer's death): BURST_NAME in `room` - the ring
## flung out and fading in BURST_SEC, a flash of red light; gone after. Task 48.9:
## its `pluses` (pluses_of its owner; null none) blown out with it, fading as fast.
static func burst(room: Node, at: Vector3, radius: float, pluses: MultiMeshInstance3D = null) -> Node3D:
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
	if pluses is PLUSES:
		var blown := (pluses as PLUSES).blown()
		node.add_child(blown)
		var blow := blown.material_override as ShaderMaterial
		tween.tween_method(func(value: float) -> void: blow.set_shader_parameter(&"burst", value), 0.001, 1.0, BURST_SEC)
	tween.chain().tween_callback(node.queue_free)
	return node
