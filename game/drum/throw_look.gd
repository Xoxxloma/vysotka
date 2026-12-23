## The look of the drum's thrown things (rules §8яб.2, §8яб.4, §8яд.5в): «Синтез»'s core white-hot on dark steel and
## «Керогаз»'s dark tin canister in the air, the core's pulse as it draws, and its timer on the floor (SynthTimer:
## §8яд section 2 - a delayed effect shows its point and time from the throw). No class_name:
## preload("res://drum/throw_look.gd").
extends RefCounted

## The colour of the throws: the amber of the technics (§8яб.8: not the hero's teal, not the allies' gold).
const THROW_COLOR := Palette.ORANGE


## The thing in the air: the core (`core`) or the canister.
static func body(core: bool) -> MeshInstance3D:
	var body_node := MeshInstance3D.new()
	if core:
		var sphere := SphereMesh.new()
		sphere.radius = 0.22
		sphere.height = 0.44
		body_node.mesh = sphere
	else:
		var can := CylinderMesh.new()
		can.top_radius = 0.14
		can.bottom_radius = 0.14
		can.height = 0.38
		body_node.mesh = can
	var material := StandardMaterial3D.new()
	material.albedo_color = THROW_COLOR.darkened(0.4)
	material.emission_enabled = true
	material.emission = THROW_COLOR
	material.emission_energy_multiplier = 1.5 if core else 0.4
	if core:
		# §8яд.5в: no orange - the core white-hot, its steel dark.
		material.albedo_color = Color(0.3, 0.3, 0.32)
		material.emission = ChamberFx.HEAT
	else:
		# §8яд.5в: the canister dark tin, no glow of its own.
		material.albedo_color = Color(0.3, 0.31, 0.33)
		material.metallic = 0.6
		material.roughness = 0.4
		material.emission_enabled = false
	body_node.material_override = material
	body_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body_node.top_level = true
	return body_node


## §8яд.5в: the core pulses as it draws - faster and brighter as its blast nears (`due` 0 to 1), `clock` its beat's
## seconds.
static func pulse(node: MeshInstance3D, due: float, clock: float) -> void:
	var beat := 0.5 + 0.5 * sin(clock * TAU * lerpf(4.0, 12.0, due))
	node.scale = Vector3.ONE * (1.0 + 0.25 * beat * (0.5 + due))
	var material := node.material_override as StandardMaterial3D
	if material != null:
		material.emission_energy_multiplier = lerpf(1.5, 5.0, due) * (0.6 + 0.4 * beat)


## Rules §8яд section 2 with §8яд.5в: «Синтез»'s point and time from its throw - a thin white circle of its blast's
## radius on the floor at the landing, and over the core's spot a thin white ring emptying till the blast (the flight
## and the pull, `total`). Its own clock; gone at the blast (or freed with the core).
class SynthTimer:
	extends Node3D

	const RING_RADIUS := 0.7
	const WIDTH := 0.04
	const HEIGHT := 0.06
	const SEGMENTS := 48

	var total: float = 1.0
	var left: float = 1.0
	var _circle: MeshInstance3D
	var _arc: MeshInstance3D
	var _arc_mesh: ImmediateMesh

	static func make(at: Vector3, radius: float, seconds: float) -> SynthTimer:
		return SynthTimer.new(at, radius, seconds)

	func _init(at: Vector3 = Vector3.ZERO, radius: float = 1.0, seconds: float = 1.0) -> void:
		name = "SynthTimer"
		top_level = true
		total = maxf(seconds, 0.05)
		left = total
		position = Vector3(at.x, HEIGHT, at.z)
		_build(radius)

	## The share of its time left (tests): 1 at the throw, 0 at the blast.
	func share() -> float:
		return clampf(left / total, 0.0, 1.0)

	func circle_radius() -> float:
		return _circle.scale.x if _circle != null else 0.0

	func _build(radius: float) -> void:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = Color(ChamberFx.FLASH_WHITE, 0.7)
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_circle = MeshInstance3D.new()
		_circle.name = "BlastCircle"
		var torus := TorusMesh.new()
		torus.inner_radius = 1.0 - WIDTH / maxf(radius, 0.1)
		torus.outer_radius = 1.0
		torus.rings = 64
		torus.ring_segments = 4
		_circle.mesh = torus
		_circle.material_override = material
		_circle.scale = Vector3(radius, 0.05, radius)
		_circle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_circle)
		_arc_mesh = ImmediateMesh.new()
		_arc = MeshInstance3D.new()
		_arc.name = "TimerArc"
		_arc.mesh = _arc_mesh
		_arc.material_override = material
		_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_arc)
		_draw_arc()

	func _process(delta: float) -> void:
		left -= delta
		if left <= 0.0:
			queue_free()
			return
		_draw_arc()

	## The ring left: a flat strip round the core's spot, from 12 o'clock on.
	func _draw_arc() -> void:
		_arc_mesh.clear_surfaces()
		var count := maxi(roundi(SEGMENTS * share()), 1)
		_arc_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for step: int in count + 1:
			var angle := -PI * 0.5 + TAU * share() * float(step) / float(count)
			var along := Vector3(cos(angle), 0.0, sin(angle))
			_arc_mesh.surface_add_vertex(along * (RING_RADIUS - WIDTH * 2.0))
			_arc_mesh.surface_add_vertex(along * (RING_RADIUS + WIDTH * 2.0))
		_arc_mesh.surface_end()
