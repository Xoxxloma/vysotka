## The pieces ChamberFx's effects are made of: a node that frees itself on its own clock, meshes, the
## particles' materials, the soft puff's picture, the chambers' steel (§8яд.5в).
extends RefCounted

## «Панцирь»'s and «Сцепка»'s steel.
const STEEL := Color(0.62, 0.64, 0.68)
## Its own cold glow: the frames of a fight read a plainly lit steel as dark as the creeps.
const STEEL_SHEEN := Color(0.56, 0.58, 0.63)
const STEEL_SHEEN_ENERGY := 1.0
static var _soft_texture: ImageTexture
## The box of _boxes, a metre a side (once a process).
static var _unit_box: BoxMesh


## A node that frees itself after `seconds` (the tree's own clock).
class Timed:
	extends Node3D

	var left: float = 1.0
	## Its particles stop emitting once this is down to 0 (-1: as they were made).
	var emit_left: float = -1.0
	## Its particles start emitting once this is down to 0 (-1: from the start).
	var start_left: float = -1.0
	## Its particles, in its children's order (the effects put them straight under it).
	var _particles: Array[CPUParticles3D] = []

	func _init() -> void:
		child_entered_tree.connect(_on_child_entered)
		child_exiting_tree.connect(_on_child_exiting)

	func _on_child_entered(node: Node) -> void:
		var particles := node as CPUParticles3D
		if particles != null:
			_particles.append(particles)

	func _on_child_exiting(node: Node) -> void:
		var particles := node as CPUParticles3D
		if particles != null:
			_particles.erase(particles)

	func _process(delta: float) -> void:
		if start_left > 0.0:
			start_left -= delta
			if start_left <= 0.0:
				for particles: CPUParticles3D in _particles:
					particles.emitting = true
		if emit_left > 0.0:
			emit_left -= delta
			if emit_left <= 0.0:
				for particles: CPUParticles3D in _particles:
					particles.emitting = false
		left -= delta
		if left <= 0.0:
			queue_free()


static func _timed(parent: Node, seconds: float, node_name: String) -> Timed:
	var holder := Timed.new()
	holder.name = node_name
	holder.left = seconds
	holder.top_level = true
	# Appears in place: interpolation would smear it from the origin.
	holder.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(holder)
	return holder


static func _unshaded(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


static func _fade(node: Node, material: StandardMaterial3D, seconds: float, delay: float = 0.0) -> void:
	var tween := node.create_tween()
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.tween_property(material, ^"albedo_color:a", 0.0, maxf(seconds, 0.01))


## Boxes a metre a side, one at each of `places` (a place's scale is its box's size), all of one node: a mesh and a node
## for each cost a many-bolted shot a long frame.
static func _boxes(places: Array[Transform3D], material: Material) -> MultiMeshInstance3D:
	if _unit_box == null:
		_unit_box = BoxMesh.new()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _unit_box
	many.instance_count = places.size()
	for index in places.size():
		many.set_instance_transform(index, places[index])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## A flat ring (a torus pressed to the floor) of `radius`, `width` wide.
static func _ring_mesh(radius: float, width: float) -> TorusMesh:
	var torus := TorusMesh.new()
	torus.outer_radius = maxf(radius, width)
	torus.inner_radius = maxf(radius - width, 0.01)
	torus.rings = 48
	torus.ring_segments = 4
	return torus


## A rim of the arc of `half` each side of `aim` at `radius`, `width` wide (flat triangles).
static func _rim(aim: Vector3, radius: float, width: float, half: float) -> ArrayMesh:
	var start := atan2(aim.x, aim.z) - half
	var points := PackedVector3Array()
	var segments := 24
	var inner := maxf(radius - width, 0.0)
	for index: int in segments:
		var a := start + 2.0 * half * float(index) / float(segments)
		var b := start + 2.0 * half * float(index + 1) / float(segments)
		var oa := Vector3(sin(a), 0.0, cos(a))
		var ob := Vector3(sin(b), 0.0, cos(b))
		points.append_array([oa * inner, oa * radius, ob * radius, oa * inner, ob * radius, ob * inner])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## A tongue of flame: a sphere drawn up `height` tall.
static func _tongue(radius: float, height: float) -> SphereMesh:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = height
	sphere.radial_segments = 6
	sphere.rings = 4
	return sphere


static func _puff(radius: float) -> SphereMesh:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 8
	sphere.rings = 4
	return sphere


## Soft smoke of its own grey (§8яд.5в «Керогаз», «Таран»'s mist): as
## soft_particles (its scale kept), unshaded - lit, a puff 1-3 m up read dark
## in a room whose lamps light little up there.
static func soft_smoke() -> StandardMaterial3D:
	var material := soft_particles()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


## Particles of heat (§8яд.5в «Керогаз»'s tongues): unshaded, added - they glow.
static func _glow_particles() -> StandardMaterial3D:
	var material := _particle_material()
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return material


static func _particle_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	return material


static func _fading(color: Color) -> Gradient:
	var ramp := Gradient.new()
	ramp.set_color(0, color)
	ramp.set_color(1, Color(color, 0.0))
	return ramp


## A soft puff of dust or smoke `size` m across: a quad turned to the camera.
static func soft_puff(size: float) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	return quad


## Dust and smoke (§8яд.5в): soft round sprites turned to the camera, the room's lights on them, their colour
## the particle's - lit balls read as white bubbles.
static func soft_particles() -> StandardMaterial3D:
	var material := _lit_particles()
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	# The particle's scale kept: without it the slots not yet emitted (scale 0, colour 0) drew as full-size
	# black squares at the emitter, and the scale curves did nothing.
	material.billboard_keep_scale = true
	material.albedo_texture = _soft()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	# No one's shadow on a puff (the hero's made a dark square of the dust behind
	# him), and soft where it meets the floor or a wall - no hard line across it.
	material.disable_receive_shadows = true
	material.proximity_fade_enabled = true
	material.proximity_fade_distance = 0.6
	return material


## The soft puff's picture (once a process): white, its alpha falling off from
## the middle, lumpy at its edge.
static func _soft() -> ImageTexture:
	if _soft_texture != null:
		return _soft_texture
	var size := 64
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1931
	var lumps: Array[Vector3] = []
	for i: int in 7:
		lumps.append(Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.35, 0.35), rng.randf_range(0.25, 0.45)))
	for y in size:
		for x in size:
			var at := (Vector2(x, y) + Vector2(0.5, 0.5)) / float(size) - Vector2(0.5, 0.5)
			var alpha := 0.0
			for lump: Vector3 in lumps:
				var off := at.distance_to(Vector2(lump.x, lump.y) * 0.6) / lump.z
				alpha = maxf(alpha, clampf(1.0 - off, 0.0, 1.0))
			alpha = alpha * alpha * (3.0 - 2.0 * alpha) * clampf(1.0 - at.length() * 2.0, 0.0, 1.0) * 1.6
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(alpha, 0.0, 1.0)))
	_soft_texture = ImageTexture.create_from_image(image)
	return _soft_texture


## Particles the room's lights fall on (dust, smoke): their colour, shaded.
static func _lit_particles() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	return material


## Steel (§8яд.5в: «Панцирь»'s plates, the canister's shards, «Сцепка»'s chain):
## a lit grey metal, a faint cold sheen of its own so it reads on a dark floor.
static func _steel_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = STEEL
	material.metallic = 0.7
	material.roughness = 0.32
	material.emission_enabled = true
	material.emission = STEEL_SHEEN
	material.emission_energy_multiplier = STEEL_SHEEN_ENERGY
	return material
