## Task 51.6 (the author on build task-50: «баллон (проп) взрывается тоже крайне
## плохо»): how a barrel or a gas cylinder (EnvTarget.KIND_BARREL) blows up -
## nothing of its rules (the reach, the damage, the push are EnvTarget's). What it
## was: punched open by the hero, nothing at all - the prop vanished with a sound;
## an enemy thrown into it, a pale flat ball 0.35 m swelling to 1.1 m for a third
## of a second in a blast that reaches 3 m. Now, in its order:
## - a warm flash on the floor and the walls, a short glare;
## - the fireball: three lobes of boiling fire (ChamberFx.FIREBALL, the kamikaze's
##   colours) out to BALL_SHARE of the reach in GROW_SEC, burning down to soot in
##   BURN_SEC, rising and thinning, gone by BALL_SEC - a fast hit, a quick fall;
## - the air's shock ring and a skirt of dust out to the blast's reach (where it
##   hurts), burning scraps thrown up and falling, chips flung;
## - dark smoke rising from where it stood a few seconds;
## - what is left: a scorch on the floor and its torn bottom with plates of its
##   wall round it, sooty - till the room ends; the prop itself is gone.
## Its colours the fire's red-orange (a danger), soot and steel; no teal, no
## violet, no gold. Engineering §7: one material of each kind kept for the game,
## the whole look drawn once under the floor as the room is built (warm).
extends RefCounted

## The flash: warm, short, lighting the blast's floor.
const FLASH := Color(1.0, 0.62, 0.3)
const FLASH_ENERGY := 10.0
const FLASH_SEC := 0.12
const FLASH_REACH := 2.5
## The glare where it stood: a soft sprite, this share of the reach across at its
## largest, out in GLARE_SEC.
const GLARE := Color(1.0, 0.86, 0.6, 0.95)
const GLARE_SHARE := 1.1
const GLARE_SEC := 0.14
## The fireball's colours (the kamikaze's fire; its smoke soot, not light grey: a
## light floor shows a dark smoke).
const CORE := Color(1.0, 0.86, 0.55)
const FIRE := Color(1.0, 0.45, 0.1)
const SOOT := Color(0.15, 0.14, 0.14)
const BALL_LIGHT := Color(1.0, 0.5, 0.2)
const BALL_LIGHT_ENERGY := 8.0
## Its lobes: [where (shares of the main lobe's radius), its size's share, its delay s].
const LOBES: Array[Array] = [
	[Vector3(0.0, 0.0, 0.0), 1.0, 0.0],
	[Vector3(0.6, 0.3, 0.25), 0.62, 0.04],
	[Vector3(-0.5, 0.45, -0.4), 0.55, 0.07],
]
## The main lobe's radius at the end of its fast growth, a share of the reach.
const BALL_SHARE := 0.4
const BALL_HEIGHT := 0.9
const BALL_RISE := 1.1
const GROW_SEC := 0.13
const BURN_SEC := 0.5
const BALL_SEC := 1.15
## The smoke after it: dark puffs rising for SMOKE_EMIT_SEC, the last gone by SMOKE_SEC.
const SMOKE := Color(0.12, 0.11, 0.11, 0.62)
const SMOKE_EMIT_SEC := 0.9
const SMOKE_SEC := 3.2
## Burning scraps thrown up: hot, orange, dying dark.
const SCRAP_HOT := Color(1.0, 0.86, 0.5, 1.0)
const SCRAP_FIRE := Color(1.0, 0.48, 0.12, 0.9)
const SCRAP_COLD := Color(0.3, 0.26, 0.24, 0.0)
## Chips flung (ChamberFx.chips): how many, out and up (m/s).
const CHIPS := 10
const CHIP_OUT := 5.5
const CHIP_UP := 5.0
const SHAKE := 0.4
## What is left: the scorch (a share of the reach across), its torn bottom (a share
## of its height), PLATES plates of its wall lying within PLATE_REACH of it.
const SCORCH_SHARE := 0.6
const STUMP_SHARE := 0.14
const PLATES := 4
const PLATE_REACH := Vector2(0.5, 1.0)
const STEEL_BURNT := Color(0.11, 0.11, 0.12)
const SCORCH := Color(0.04, 0.035, 0.03)
const SCORCH_ALPHA := 0.8
const REMAINS := "Remains"
const WARMUP := "BarrelBlastWarmup"
## The warm-up's depth under the floor and its time.
const WARM_DEPTH := 6.0
const WARM_SEC := 0.6

## One material of each kind its look draws with, kept for the game (warm).
static var _kept: Array[Material] = []
static var _steel: StandardMaterial3D
static var _scorch: StandardMaterial3D


## `target` (the barrel, standing in its room) blows up: `radius` the blast's
## reach, `size` the prop's own (its width, its height).
static func play(target: Node3D, radius: float, size: Vector3) -> void:
	var parent := target.get_parent()
	if parent == null or not target.is_inside_tree():
		return
	var at := Vector3(target.global_position.x, 0.0, target.global_position.z)
	_fire(parent, at, radius)
	ChamberFx.chips(parent, at, CHIPS, CHIP_OUT, CHIP_UP)
	remains(target, radius, size)
	Events.camera_shake_requested.emit(SHAKE)


## The materials its look keeps (warm).
static func kept() -> Array[Material]:
	return _kept


## The blast's look made once under the floor below `target` as its room is built
## (no sound, no shake, its lights off), one material of each kind kept for the
## game; gone in WARM_SEC. Once a game: nothing after the first.
static func warm(target: Node3D) -> void:
	if not _kept.is_empty() or not is_instance_valid(target) or not target.is_inside_tree():
		return
	var parts := ChamberFx._timed(target, WARM_SEC, WARMUP)
	parts.global_transform = Transform3D.IDENTITY
	var at := Vector3(target.global_position.x, 0.0, target.global_position.z)
	_fire(parts, at, 3.0)
	var left := Node3D.new()
	parts.add_child(left)
	left.global_position = at
	_lay_remains(left, 3.0, Vector3(0.6, 0.9, 0.6), null)
	var down := Vector3(0.0, -WARM_DEPTH, 0.0)
	for node in parts.find_children("*", "Node3D", true, false):
		if (node as Node3D).top_level or node.get_parent() == parts:
			(node as Node3D).global_position += down
	for node in parts.find_children("*", "", true, false):
		if node is Light3D:
			(node as Light3D).visible = false
		for material in FireBottle.BOTTLE_LOOK.materials_of(node):
			if not _kept.has(material):
				_kept.append(material)


## What is left of `target` where it stood, under it (gone with its room): the
## scorch, its torn bottom, plates of its wall. `radius` the blast's reach, `size`
## the prop's own.
static func remains(target: Node3D, radius: float, size: Vector3) -> Node3D:
	var holder := Node3D.new()
	holder.name = REMAINS
	target.add_child(holder)
	# Lying on the floor whatever way the prop faced.
	holder.global_transform = Transform3D(Basis.IDENTITY, Vector3(target.global_position.x, 0.0, target.global_position.z))
	_lay_remains(holder, radius, size, target.get_world_3d())
	return holder


## The flash, the glare, the fireball, the shock, the dust, the scraps and the
## smoke of a blast of `radius` at `at` (flat), under `parent`.
static func _fire(parent: Node, at: Vector3, radius: float) -> void:
	ChamberFx.flash(parent, at, FLASH, FLASH_ENERGY, FLASH_SEC, radius * FLASH_REACH)
	_glare(parent, at, radius)
	_ball(parent, at, radius)
	ChamberFx.shock(parent, at, radius)
	ChamberFx.dust_ring(parent, at, radius)
	var scraps := ChamberFx.sparks_fall(parent, at)
	var ramp := Gradient.new()
	ramp.set_color(0, SCRAP_HOT)
	ramp.set_color(1, SCRAP_COLD)
	ramp.add_point(0.45, SCRAP_FIRE)
	scraps.color_ramp = ramp
	scraps.color = Color.WHITE
	_smoke(parent, at)


static func _glare(parent: Node, at: Vector3, radius: float) -> void:
	var holder := ChamberFx._timed(parent, GLARE_SEC + 0.05, "FxBarrelGlare")
	holder.global_position = Vector3(at.x, BALL_HEIGHT, at.z)
	var material := BottleBurst.glare_material()
	material.albedo_color = GLARE
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	var glare := MeshInstance3D.new()
	glare.name = "Glare"
	glare.mesh = card
	glare.material_override = material
	glare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glare.scale = Vector3.ONE * radius * GLARE_SHARE * 0.4
	holder.add_child(glare)
	var tween := glare.create_tween().set_parallel()
	tween.tween_property(glare, ^"scale", Vector3.ONE * radius * GLARE_SHARE, GLARE_SEC).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(material, ^"albedo_color:a", 0.0, GLARE_SEC)


## The fireball: its lobes out fast, burning down to soot, rising, thinning; its
## warm light dying with its heat.
static func _ball(parent: Node, at: Vector3, radius: float) -> Node3D:
	var holder := ChamberFx._timed(parent, BALL_SEC + 0.1, "FxBarrelBall")
	holder.global_position = Vector3(at.x, BALL_HEIGHT, at.z)
	var size := radius * BALL_SHARE
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 24
	sphere.rings = 12
	for index in LOBES.size():
		var lobe: Array = LOBES[index]
		var material := ShaderMaterial.new()
		material.shader = ChamberFx.FIREBALL
		material.set_shader_parameter(&"core_color", CORE)
		material.set_shader_parameter(&"fire_color", FIRE)
		material.set_shader_parameter(&"smoke_color", SOOT)
		material.set_shader_parameter(&"heat", 1.0)
		material.set_shader_parameter(&"fade", 1.0)
		var ball := MeshInstance3D.new()
		ball.name = "Lobe%d" % index
		ball.mesh = sphere
		ball.material_override = material
		ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ball.position = (lobe[0] as Vector3) * size
		ball.scale = Vector3.ONE * size * float(lobe[1]) * 0.2
		holder.add_child(ball)
		var delay := float(lobe[2])
		var full := Vector3.ONE * size * float(lobe[1])
		var grow := ball.create_tween()
		grow.tween_interval(delay + 0.001)
		grow.tween_property(ball, ^"scale", full, GROW_SEC).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
		grow.tween_property(ball, ^"scale", full * 1.3, BALL_SEC - GROW_SEC - delay).set_ease(Tween.EASE_OUT)
		var burn := ball.create_tween().set_parallel()
		burn.tween_method(func(value: float) -> void: material.set_shader_parameter(&"heat", value), 1.0, 0.0, BURN_SEC).set_delay(delay + GROW_SEC * 0.5)
		burn.tween_method(func(value: float) -> void: material.set_shader_parameter(&"fade", value), 1.0, 0.0, BALL_SEC - BURN_SEC).set_delay(BURN_SEC * 0.8)
	var light := OmniLight3D.new()
	light.name = "FireLight"
	light.light_color = BALL_LIGHT
	light.light_energy = BALL_LIGHT_ENERGY
	light.omni_range = radius * 2.4
	light.shadow_enabled = false
	holder.add_child(light)
	var tween := holder.create_tween().set_parallel()
	tween.tween_property(holder, ^"position:y", BALL_HEIGHT + BALL_RISE, BALL_SEC).set_ease(Tween.EASE_OUT)
	tween.tween_property(light, ^"light_energy", 0.0, BURN_SEC + 0.2).set_ease(Tween.EASE_IN)
	return holder


## Dark smoke rising from where it stood, swirling, growing, thinning.
static func _smoke(parent: Node, at: Vector3) -> Node3D:
	var holder := ChamberFx._timed(parent, SMOKE_SEC, "FxBarrelSmoke")
	holder.global_position = Vector3(at.x, 0.5, at.z)
	var column := CPUParticles3D.new()
	column.name = "Column"
	column.emitting = false
	column.amount = 28
	column.lifetime = SMOKE_SEC - SMOKE_EMIT_SEC - 0.3
	column.explosiveness = 0.2
	column.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	column.emission_sphere_radius = 0.45
	column.direction = Vector3.UP
	column.spread = 14.0
	column.initial_velocity_min = 1.2
	column.initial_velocity_max = 2.4
	column.damping_min = 0.5
	column.damping_max = 0.9
	column.gravity = Vector3(0.0, 0.35, 0.0)
	column.tangential_accel_min = -1.2
	column.tangential_accel_max = 1.2
	column.angle_max = 180.0
	column.angular_velocity_min = -30.0
	column.angular_velocity_max = 30.0
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.5))
	grow.add_point(Vector2(1.0, 2.2))
	column.scale_amount_curve = grow
	column.mesh = ChamberFx._soft_puff(1.0)
	# Its own dark, unshaded: lit, a puff a few metres up reads black or is lost.
	column.material_override = ChamberFx._soft_smoke()
	column.color = Color.WHITE
	var ramp := Gradient.new()
	ramp.set_color(0, Color(SMOKE, 0.0))
	ramp.set_color(1, Color(SMOKE, 0.0))
	ramp.add_point(0.2, SMOKE)
	column.color_ramp = ramp
	holder.add_child(column)
	# After the fireball's fast growth: the smoke is what it burns down to.
	holder.start_left = GROW_SEC
	holder.emit_left = GROW_SEC + SMOKE_EMIT_SEC
	return holder


## The scorch, the torn bottom and the plates under `holder` (at the prop's place,
## flat). `world`: its plates keep off the walls and the things round it (null: no check).
static func _lay_remains(holder: Node3D, radius: float, size: Vector3, world: World3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(holder.global_position.snappedf(0.01))
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * SCORCH_SHARE * 2.0
	var mark := MeshInstance3D.new()
	mark.name = "Scorch"
	mark.mesh = plane
	mark.material_override = _scorch_material()
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.position.y = ChamberFx.FLOOR_Y + 0.012
	mark.rotation.y = rng.randf() * TAU
	holder.add_child(mark)
	# Its bottom, torn open: a low ring of its wall, a little splayed, no lid.
	var ring := CylinderMesh.new()
	ring.bottom_radius = size.x * 0.5
	ring.top_radius = size.x * 0.62
	ring.height = maxf(size.y * STUMP_SHARE, 0.08)
	ring.radial_segments = 14
	ring.rings = 1
	ring.cap_top = false
	var stump := MeshInstance3D.new()
	stump.name = "Stump"
	stump.mesh = ring
	stump.material_override = _steel_material()
	stump.position.y = ring.height * 0.5
	stump.rotation = Vector3(rng.randf_range(-0.08, 0.08), rng.randf() * TAU, rng.randf_range(-0.08, 0.08))
	holder.add_child(stump)
	var from := holder.global_position
	for index in PLATES:
		var angle := TAU * (float(index) + rng.randf_range(0.1, 0.9)) / float(PLATES)
		var way := Vector3(cos(angle), 0.0, sin(angle))
		var reach := rng.randf_range(PLATE_REACH.x, PLATE_REACH.y)
		if world != null:
			var query := PhysicsRayQueryParameters3D.create(from + Vector3(0.0, 0.3, 0.0), from + way * (reach + 0.4) + Vector3(0.0, 0.3, 0.0), Layers.WORLD)
			var hit := world.direct_space_state.intersect_ray(query)
			if hit.has("position"):
				reach = Enemy.flat((hit["position"] as Vector3) - from).length() - 0.4
		if reach < size.x * 0.5:
			continue
		var sheet := BoxMesh.new()
		sheet.size = Vector3(size.x * rng.randf_range(0.5, 0.85), 0.025, size.y * rng.randf_range(0.25, 0.45))
		var plate := MeshInstance3D.new()
		plate.name = "Plate%d" % index
		plate.mesh = sheet
		plate.material_override = _steel_material()
		plate.position = way * reach + Vector3(0.0, 0.04, 0.0)
		# Bent sheets lying where they fell: flat, one edge lifted a little.
		plate.rotation = Vector3(rng.randf_range(-0.22, 0.22), rng.randf() * TAU, rng.randf_range(-0.12, 0.12))
		holder.add_child(plate)


## Burnt steel: dull, dark, both its sides seen (the torn bottom is open).
static func _steel_material() -> StandardMaterial3D:
	if _steel == null:
		_steel = StandardMaterial3D.new()
		_steel.albedo_color = STEEL_BURNT
		_steel.roughness = 0.85
		_steel.metallic = 0.2
		_steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _steel


## The scorch: soot burnt into the floor, its own dark whatever lights the room
## (lit, ChamberFx's mark was lost on a light floor), ragged at its edge.
static func _scorch_material() -> StandardMaterial3D:
	if _scorch == null:
		_scorch = StandardMaterial3D.new()
		_scorch.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_scorch.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_scorch.albedo_texture = _scorch_texture()
	return _scorch


## The scorch's picture (once a game): darkest and whole in its middle, thinning
## out in rays of uneven reach.
static func _scorch_texture() -> ImageTexture:
	var size := 128
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5106
	var rays := PackedFloat32Array()
	for i in 24:
		rays.append(rng.randf_range(0.62, 1.0))
	var middle := Vector2(size, size) * 0.5
	for y in size:
		for x in size:
			var off := Vector2(x, y) - middle
			var turn := fposmod(atan2(off.y, off.x) / TAU, 1.0) * 24.0
			var reach := lerpf(rays[int(turn) % 24], rays[(int(turn) + 1) % 24], smoothstep(0.0, 1.0, turn - floorf(turn)))
			var share := clampf(1.0 - off.length() / (size * 0.5 * reach), 0.0, 1.0)
			var alpha := SCORCH_ALPHA * smoothstep(0.0, 0.55, share) * (0.9 + rng.randf_range(-0.1, 0.1))
			image.set_pixel(x, y, Color(SCORCH.r, SCORCH.g, SCORCH.b, clampf(alpha, 0.0, 1.0)))
	return ImageTexture.create_from_image(image)
