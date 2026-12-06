## Rules §8яб.8 (task 23, slice B): the chambers' looks - each its own shape on
## the screen, so two shots never read alike. Plain materials, CPU particles and
## two shaders of res://drum/fx (QA's colours read them: the air's bend has no
## colour, the flame's uniforms are amber), in the signals' three colours only -
## teal the hero's (TEAL), amber the technics' (AMBER: hue ≤ 0.09, never the
## elite's gold), violet the glitch's (VIOLET, its nodes in GLITCH_GROUP) - and
## the world's neutrals (dust, smoke, water's glints).
##
##   «Импульс»  - shock(): the air bent along a ring past the wave's, dust() round the feet;
##   «Синтез»   - funnel(): sparks drawn to the core while it pulls; flash() and shock() at its blast;
##   cursed     - jagged() violet discharges, the screen's tear (PsychosisLoop.tear);
##   «Помеха»   - radio_arcs(): teal arcs of interference running out along the cone;
##   «Керогаз»  - flame_disc() (flame on noise) and flames() with smoke over its pool;
##   «Таран»    - swing(): the amber arc of the swing, splash() off the wet floor;
##   «Разрядник» - jagged() amber lightning with branches;
##   «Панцирь»  - Plates: amber plates round the hero, one gone with each blow it takes.
## Every node frees itself (its own clock: the tree's pause stops it too).
class_name ChamberFx
extends RefCounted

## QA's colours: violet under the hero's effects only in this group (a glitch's).
const GLITCH_GROUP := &"glitch_fx"
const AIR_SHOCK := preload("res://drum/fx/air_shock.gdshader")
const FLAME_POOL := preload("res://drum/fx/flame_pool.gdshader")
const TEAL := Palette.HERO
const AMBER := Palette.ORANGE
const AMBER_DEEP := Color(0.9, 0.42, 0.1)
## The flame's hot middle: still amber (hue 0.083), not the elite's gold.
const AMBER_CORE := Color(1.0, 0.7, 0.4)
## «Керогаз»'s spilt oil under its flame: dark, never a red of danger.
const OIL := Color(0.32, 0.15, 0.05)
const VIOLET := Palette.GLITCH
const DUST := Color(0.55, 0.55, 0.56, 0.7)
const SMOKE := Color(0.26, 0.26, 0.28, 0.55)
const GLINT := Color(0.86, 0.87, 0.9, 0.8)
const FLOOR_Y := 0.06
## Lightning: its pieces, how far a piece strays aside, its width; a branch's share.
const BOLT_PIECES := 6
const BOLT_STRAY := 0.32
const BOLT_WIDTH := 0.07
const BRANCH_SHARE := 0.35


## A node that frees itself after `seconds` (the tree's own clock).
class Timed:
	extends Node3D

	var left: float = 1.0
	## Its particles stop emitting once this is down to 0 (-1: as they were made).
	var emit_left: float = -1.0

	func _process(delta: float) -> void:
		if emit_left > 0.0:
			emit_left -= delta
			if emit_left <= 0.0:
				for node in find_children("*", "CPUParticles3D", true, false):
					(node as CPUParticles3D).emitting = false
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


## A flat ring (a torus pressed to the floor) of `radius`, `width` wide.
static func _ring_mesh(radius: float, width: float) -> TorusMesh:
	var torus := TorusMesh.new()
	torus.outer_radius = maxf(radius, width)
	torus.inner_radius = maxf(radius - width, 0.01)
	torus.rings = 48
	torus.ring_segments = 4
	return torus


## A shock wave: the air bent along a ring (AIR_SHOCK, no colour of its own)
## running out from `at` past `radius`.
static func shock(parent: Node, at: Vector3, radius: float) -> Node3D:
	var holder := _timed(parent, 0.4, "FxShock")
	holder.global_position = Vector3(at.x, FLOOR_Y + 0.3, at.z)
	var material := ShaderMaterial.new()
	material.shader = AIR_SHOCK
	var ring := MeshInstance3D.new()
	ring.name = "Air"
	ring.mesh = _ring_mesh(1.0, 0.18)
	ring.material_override = material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.scale = Vector3(0.3, 0.6, 0.3)
	holder.add_child(ring)
	var tween := ring.create_tween().set_parallel()
	tween.tween_property(ring, ^"scale", Vector3(radius * 1.15, 0.6, radius * 1.15), 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	# By the setter: a shader not compiled (headless) lists no uniform to tween.
	material.set_shader_parameter(&"fade", 1.0)
	tween.tween_method(func(value: float) -> void: material.set_shader_parameter(&"fade", value), 1.0, 0.0, 0.36)
	return holder


## Dust thrown out round `at` along the floor.
static func dust(parent: Node, at: Vector3, speed: float = 6.0) -> CPUParticles3D:
	var holder := _timed(parent, 1.0, "FxDust")
	holder.global_position = Vector3(at.x, FLOOR_Y + 0.1, at.z)
	var puffs := CPUParticles3D.new()
	puffs.name = "Dust"
	puffs.one_shot = true
	puffs.explosiveness = 1.0
	puffs.amount = 28
	puffs.lifetime = 0.7
	puffs.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	puffs.emission_ring_axis = Vector3.UP
	puffs.emission_ring_radius = 0.4
	puffs.emission_ring_inner_radius = 0.2
	puffs.emission_ring_height = 0.05
	puffs.direction = Vector3(1.0, 0.15, 0.0)
	puffs.spread = 180.0
	puffs.flatness = 0.9
	puffs.initial_velocity_min = speed * 0.6
	puffs.initial_velocity_max = speed
	puffs.damping_min = speed * 1.2
	puffs.damping_max = speed * 1.6
	puffs.gravity = Vector3.ZERO
	puffs.scale_amount_min = 0.8
	puffs.scale_amount_max = 1.6
	puffs.mesh = _puff(0.18)
	puffs.material_override = _particle_material()
	puffs.color = DUST
	puffs.color_ramp = _fading(DUST)
	holder.add_child(puffs)
	puffs.emitting = true
	return puffs


## «Синтез»: amber sparks drawn from `radius` to the core at `at` for `seconds`.
static func funnel(parent: Node, at: Vector3, radius: float, seconds: float) -> CPUParticles3D:
	var holder := _timed(parent, seconds + 0.8, "FxFunnel")
	holder.global_position = Vector3(at.x, FLOOR_Y + 0.4, at.z)
	var sparks := CPUParticles3D.new()
	sparks.name = "Funnel"
	sparks.amount = 110
	sparks.lifetime = 0.7
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	sparks.emission_ring_axis = Vector3.UP
	sparks.emission_ring_radius = radius
	sparks.emission_ring_inner_radius = radius * 0.8
	sparks.emission_ring_height = 0.3
	sparks.gravity = Vector3.ZERO
	sparks.initial_velocity_min = 0.0
	sparks.initial_velocity_max = 0.0
	# Inward: from the rim to the core in its lifetime.
	sparks.radial_accel_min = -2.0 * radius / (0.7 * 0.7)
	sparks.radial_accel_max = -1.6 * radius / (0.7 * 0.7)
	sparks.scale_amount_min = 0.8
	sparks.scale_amount_max = 1.4
	sparks.mesh = _puff(0.09)
	sparks.material_override = _particle_material()
	sparks.color = AMBER
	sparks.color_ramp = _fading(AMBER)
	holder.add_child(sparks)
	sparks.emitting = true
	holder.emit_left = seconds
	return sparks


## A flash of `color` light at `at`, `energy` falling to nothing in `seconds`.
static func flash(parent: Node, at: Vector3, color: Color = AMBER, energy: float = 5.0, seconds: float = 0.3, reach: float = 7.0) -> OmniLight3D:
	var holder := _timed(parent, seconds + 0.05, "FxFlash")
	holder.global_position = at + Vector3(0.0, 1.2, 0.0)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.shadow_enabled = false
	holder.add_child(light)
	light.create_tween().tween_property(light, ^"light_energy", 0.0, seconds)
	return light


## Lightning from `from` to `to`: broken pieces straying aside, `branches`
## short ones off it; it fades in `seconds`. `group`: its node and pieces in it.
static func jagged(parent: Node, from: Vector3, to: Vector3, color: Color, seconds: float = 0.2, branches: int = 1, height: float = 1.0, seed_value: int = 0, group: StringName = &"") -> Node3D:
	var holder := _timed(parent, seconds + 0.05, "FxBolt")
	if group != &"":
		holder.add_to_group(group)
	holder.global_position = Vector3.ZERO
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value if seed_value != 0 else hash([from.snappedf(0.01), to.snappedf(0.01)])
	var a := Vector3(from.x, height, from.z)
	var b := Vector3(to.x, height, to.z)
	var material := _unshaded(color.lightened(0.2))
	var points := _bolt_points(a, b, rng, BOLT_STRAY)
	for index in range(1, points.size()):
		_piece(holder, points[index - 1], points[index], material, BOLT_WIDTH)
	for branch in branches:
		var from_at := points[rng.randi_range(1, maxi(points.size() - 2, 1))]
		var along := b - a
		var side := Vector3(-along.z, 0.0, along.x).normalized() * (1.0 if rng.randf() < 0.5 else -1.0)
		var end := from_at + (along * BRANCH_SHARE * 0.5) + side * along.length() * BRANCH_SHARE * 0.5
		var twigs := _bolt_points(from_at, end, rng, BOLT_STRAY * 0.6)
		for index in range(1, twigs.size()):
			_piece(holder, twigs[index - 1], twigs[index], material, BOLT_WIDTH * 0.6)
	if group != &"":
		for piece in holder.get_children():
			piece.add_to_group(group)
	_fade(holder, material, seconds)
	return holder


static func _bolt_points(a: Vector3, b: Vector3, rng: RandomNumberGenerator, stray: float) -> PackedVector3Array:
	var points := PackedVector3Array([a])
	var along := b - a
	var side := Vector3(-along.z, 0.0, along.x).normalized()
	for index in range(1, BOLT_PIECES):
		var share := float(index) / float(BOLT_PIECES)
		points.append(a + along * share + side * rng.randf_range(-stray, stray) + Vector3.UP * rng.randf_range(-stray, stray) * 0.5)
	points.append(b)
	return points


static func _piece(holder: Node3D, a: Vector3, b: Vector3, material: StandardMaterial3D, width: float) -> void:
	var length := a.distance_to(b)
	if length < 0.01:
		return
	var box := BoxMesh.new()
	box.size = Vector3(width, width, length)
	var piece := MeshInstance3D.new()
	piece.mesh = box
	piece.material_override = material
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(piece)
	var up := Vector3.UP if absf((b - a).normalized().dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	piece.global_transform = Transform3D(Basis.looking_at(b - a, up), (a + b) * 0.5)


## «Помеха»: arcs of interference running out along the cone (`half` each side
## of `aim`) to `reach`, one after another, teal.
static func radio_arcs(parent: Node, at: Vector3, aim: Vector3, reach: float, half: float, color: Color = TEAL) -> Node3D:
	var holder := _timed(parent, 0.75, "FxRadio")
	holder.global_position = Vector3(at.x, FLOOR_Y + 0.02, at.z)
	var count := 4
	for index in count:
		var radius := reach * float(index + 1) / float(count)
		var material := _unshaded(Color(color, 0.0))
		var arc := MeshInstance3D.new()
		arc.mesh = _rim(aim, radius, 0.09, half)
		arc.material_override = material
		arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(arc)
		var tween := arc.create_tween()
		tween.tween_interval(0.07 * index)
		tween.tween_property(material, ^"albedo_color:a", 0.85, 0.05)
		tween.tween_property(material, ^"albedo_color:a", 0.0, 0.3)
	return holder


## «Таран»: the amber arc of the swing round `aim`, its rim at `reach` drawn
## from one side to the other.
static func swing(parent: Node, at: Vector3, aim: Vector3, reach: float, half: float, color: Color = AMBER) -> Node3D:
	var holder := _timed(parent, 0.45, "FxSwing")
	holder.global_position = Vector3(at.x, FLOOR_Y + 0.6, at.z)
	var material := _unshaded(Color(color, 0.8))
	var arc := MeshInstance3D.new()
	arc.mesh = _rim(aim, reach, 0.35, half)
	arc.material_override = material
	arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(arc)
	_fade(holder, material, 0.35, 0.05)
	return holder


## Splashes off a wet floor: pale drops thrown up along `aim` round `at`.
static func splash(parent: Node, at: Vector3, aim: Vector3, reach: float) -> CPUParticles3D:
	var holder := _timed(parent, 1.0, "FxSplash")
	holder.global_position = Vector3(at.x, FLOOR_Y + 0.1, at.z) + Vector3(aim.x, 0.0, aim.z) * reach * 0.5
	var drops := CPUParticles3D.new()
	drops.name = "Splash"
	drops.one_shot = true
	drops.explosiveness = 0.9
	drops.amount = 36
	drops.lifetime = 0.6
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	drops.emission_sphere_radius = reach * 0.45
	drops.direction = Vector3(aim.x, 1.4, aim.z).normalized()
	drops.spread = 35.0
	drops.initial_velocity_min = 2.0
	drops.initial_velocity_max = 4.0
	drops.gravity = Vector3(0.0, -12.0, 0.0)
	drops.scale_amount_min = 0.5
	drops.scale_amount_max = 1.0
	drops.mesh = _puff(0.05)
	drops.material_override = _particle_material()
	drops.color = GLINT
	drops.color_ramp = _fading(GLINT)
	holder.add_child(drops)
	drops.emitting = true
	return drops


## «Керогаз»: the flame on noise over its pool of `radius` (FLAME_POOL on a
## square, the shader cuts the disc); fade it by its `fade`.
static func flame_disc(radius: float) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(radius * 2.0, radius * 2.0)
	var material := ShaderMaterial.new()
	material.shader = FLAME_POOL
	material.set_shader_parameter(&"flame_color", AMBER_DEEP)
	material.set_shader_parameter(&"core_color", AMBER_CORE)
	material.set_shader_parameter(&"scale", maxf(radius, 0.5) * 2.5)
	var disc := MeshInstance3D.new()
	disc.name = "Flame"
	disc.mesh = plane
	disc.material_override = material
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.position = Vector3(0.0, 0.03, 0.0)
	return disc


## «Керогаз»: amber flames licking up over its pool of `radius` for `seconds`, smoke above.
static func flames(parent: Node, at: Vector3, radius: float, seconds: float) -> Node3D:
	var holder := _timed(parent, seconds + 1.5, "FxFlames")
	holder.global_position = Vector3(at.x, FLOOR_Y, at.z)
	var fire := CPUParticles3D.new()
	fire.name = "Flames"
	fire.amount = 90
	fire.lifetime = 0.55
	# A disc: a ring from the middle out to the pool's rim, flat.
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	fire.emission_ring_axis = Vector3.UP
	fire.emission_ring_radius = radius * 0.9
	fire.emission_ring_inner_radius = 0.0
	fire.emission_ring_height = 0.05
	fire.direction = Vector3.UP
	fire.spread = 10.0
	fire.initial_velocity_min = 0.8
	fire.initial_velocity_max = 2.0
	fire.gravity = Vector3(0.0, 1.5, 0.0)
	fire.scale_amount_min = 0.7
	fire.scale_amount_max = 1.3
	# Tongues: tall and thin, shrinking as they rise.
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.15))
	fire.scale_amount_curve = shrink
	fire.mesh = _tongue(0.07, 0.42)
	fire.material_override = _particle_material()
	fire.color = AMBER
	var ramp := Gradient.new()
	ramp.set_color(0, Color(AMBER.lightened(0.3), 0.9))
	ramp.set_color(1, Color(AMBER_DEEP, 0.0))
	ramp.add_point(0.5, Color(AMBER, 0.75))
	fire.color_ramp = ramp
	holder.add_child(fire)
	var smoke := CPUParticles3D.new()
	smoke.name = "Smoke"
	smoke.amount = 24
	smoke.lifetime = 1.4
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	smoke.emission_ring_axis = Vector3.UP
	smoke.emission_ring_radius = radius * 0.8
	smoke.emission_ring_inner_radius = 0.0
	smoke.emission_ring_height = 0.2
	smoke.direction = Vector3.UP
	smoke.spread = 20.0
	smoke.initial_velocity_min = 0.6
	smoke.initial_velocity_max = 1.2
	smoke.gravity = Vector3(0.0, 0.4, 0.0)
	smoke.scale_amount_min = 1.5
	smoke.scale_amount_max = 2.6
	smoke.mesh = _puff(0.2)
	smoke.material_override = _particle_material()
	smoke.color = SMOKE
	smoke.color_ramp = _fading(SMOKE)
	smoke.position.y = 1.0
	holder.add_child(smoke)
	fire.emitting = true
	smoke.emitting = true
	holder.emit_left = seconds
	return holder


## «Панцирь»: amber plates round the hero, as many as the blows the casing
## still takes (Player.get_casing); one gone with each, all gone with the last.
class Plates:
	extends Node3D

	const RADIUS := 0.85
	const HEIGHT := 1.1
	const TURN := 2.4
	const LEAN := 0.8
	var hero: Node3D
	## The plates made: the blows the casing takes as it is put on.
	var count: int = 3
	var _turn: float = 0.0
	var _plates: Array[MeshInstance3D] = []

	func _ready() -> void:
		name = "FxPlates"
		top_level = true
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var material := StandardMaterial3D.new()
		material.albedo_color = AMBER.darkened(0.35)
		material.metallic = 0.7
		material.roughness = 0.35
		material.emission_enabled = true
		# The deep amber glows: lit, a plain amber read as the elite's gold on the frame.
		material.emission = AMBER_DEEP
		material.emission_energy_multiplier = 1.2
		for index in maxi(count, 1):
			var box := BoxMesh.new()
			box.size = Vector3(0.44, 0.5, 0.06)
			var plate := MeshInstance3D.new()
			plate.name = "Plate%d" % index
			plate.mesh = box
			plate.material_override = material
			plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(plate)
			_plates.append(plate)

	func _process(delta: float) -> void:
		if not is_instance_valid(hero):
			queue_free()
			return
		var left: int = hero.call(&"get_casing") if hero.has_method(&"get_casing") else 0
		if left <= 0:
			queue_free()
			return
		_turn = wrapf(_turn + TURN * delta, 0.0, TAU)
		global_position = hero.global_position + Vector3(0.0, HEIGHT, 0.0)
		for index in _plates.size():
			var plate := _plates[index]
			plate.visible = index < left
			var angle := _turn + TAU * float(index) / float(_plates.size())
			plate.position = Vector3(cos(angle), 0.0, sin(angle)) * RADIUS
			# Facing out and leaning back, so the camera above sees their faces.
			plate.rotation = Vector3(-LEAN, -angle + PI * 0.5, 0.0)

	## The plates seen now (tests).
	func shown() -> int:
		return _plates.filter(func(plate: MeshInstance3D) -> bool: return plate.visible).size()


## «Панцирь»'s plates round `hero` (one set: an old one goes).
static func plates(parent: Node, hero: Node3D) -> Plates:
	for node in parent.get_children():
		if node is Plates:
			node.queue_free()
	var plates_set := Plates.new()
	plates_set.hero = hero
	plates_set.count = hero.call(&"get_casing") if hero.has_method(&"get_casing") else 3
	parent.add_child(plates_set)
	return plates_set


# --- the pieces -----------------------------------------------------------------

## A rim of the arc of `half` each side of `aim` at `radius`, `width` wide (flat triangles).
static func _rim(aim: Vector3, radius: float, width: float, half: float) -> ArrayMesh:
	var start := atan2(aim.x, aim.z) - half
	var points := PackedVector3Array()
	var segments := 24
	var inner := maxf(radius - width, 0.0)
	for index in segments:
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
