## Rules §8яп.5, task 35.6 (the author: «гранаты, которые бросают крипы, — это
## просто красные круги без анимаций; нужно сделать красиво, как со взрывом
## смертника»): the shooter's fire bottle seen. In flight its rag burning and a
## smoke trail behind it; as it breaks (BottleBurst: the glass's shards, a short
## glare) a warm flash on the floor, burning fuel splashed out over its circle,
## burning glass flung, a scorch left on the floor; over its puddle the fire
## (FireLook). Its fire the danger's red-orange - never «Керогаз»'s white-yellow
## (the hero's, §8яд.5в). Task 51.6 (the author on build task-50: «огонь от бомбы
## дальнобойника крайне кривой и нереалистичный»): no fireball rising over it (a
## ball floating up off the floor, a second ball inside BottleBurst's) - a bottle
## of fuel splashes: the fuel runs out from where it broke and flares up
## (FireLook's first moment), drops of it fly out and land inside the circle. Its
## sound: Events.bottle_broke (the glass's ring, the fire's whoosh). Nothing of the
## gameplay: the circle, the blow and the puddle's ticks as they were.
extends RefCounted

## The flash as it breaks: warm, short, smaller than the kamikaze's.
const FLASH := Color(1.0, 0.45, 0.15)
const FLASH_ENERGY := 5.0
const FLASH_SEC := 0.12
## The fuel splashed out as it breaks: burning drops flung along the floor, landing
## inside its circle (SPLASH_REACH of its radius at the most), gone in SPLASH_SEC.
const SPLASH := 22
const SPLASH_SEC := 0.45
const SPLASH_REACH := 0.9
const SPLASH_DROP := 0.34
const SPLASH_CORE := Color(1.0, 0.74, 0.32, 0.95)
const SPLASH_FIRE := Color(1.0, 0.44, 0.07, 0.8)
const SPLASH_EDGE := Color(0.7, 0.12, 0.03, 0.0)
## The scorch: this share of the circle, this long after the puddle is out.
const SCORCH_SHARE := 0.9
const SCORCH_AFTER := 4.0
## The burning glass flung as it breaks.
const SPARKS := 26
const SPARK_SPEED := 4.5
const SPARK_LIFE := 0.7
## Its puddle's fire (task 51.6).
const FIRE_LOOK := preload("res://enemies/fire_look.gd")

## Task 35.6 in a window (engineering §7; the bench of 10 Dec: each throw 18 ms of
## CPU, a landing 22-62 ms - none before it): a StandardMaterial3D's shader goes
## with the last material of its kind and compiles again with the next, and its
## trail's and its puddle's went with each bottle. One material of each kind its
## look makes - its trail, its landing, its puddle - kept for the whole game, made
## once at the shooter's warm-up build under the floor (warm, EnemyWarmup: the
## room's build, not its fight); its textures made there too.
static var _kept: Array[Material] = []
## The warm-up's puddle: its radius (m).
const WARM_RADIUS := 1.0


## The danger's fire, root to tip: hot orange, red, a dark smoky red, gone.
static func fire_ramp() -> Gradient:
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.72, 0.32, 0.55))
	ramp.set_color(1, Color(0.3, 0.28, 0.27, 0.0))
	ramp.add_point(0.35, Color(1.0, 0.32, 0.08, 0.42))
	ramp.add_point(0.7, Color(0.45, 0.2, 0.12, 0.14))
	return ramp


## The bottle's rag burning and the smoke it trails, on its `glass` (the spinning
## bottle's holder): the particles left where they were born.
static func trail(glass: Node3D) -> void:
	var fire := CPUParticles3D.new()
	fire.name = "RagFire"
	fire.amount = 28
	fire.lifetime = 0.35
	fire.local_coords = false
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fire.emission_sphere_radius = 0.04
	fire.direction = Vector3.UP
	fire.spread = 25.0
	fire.initial_velocity_min = 0.3
	fire.initial_velocity_max = 0.8
	fire.gravity = Vector3(0.0, 1.2, 0.0)
	fire.scale_amount_min = 0.8
	fire.scale_amount_max = 1.3
	fire.mesh = ChamberFx._tongue(0.05, 0.22)
	fire.material_override = ChamberFx._glow_particles()
	fire.color = Color.WHITE
	fire.color_ramp = fire_ramp()
	fire.position = Vector3(0.0, 0.2, 0.0)
	glass.add_child(fire)
	var smoke := CPUParticles3D.new()
	smoke.name = "Trail"
	smoke.amount = 36
	smoke.lifetime = 0.9
	smoke.local_coords = false
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 0.05
	smoke.initial_velocity_min = 0.0
	smoke.initial_velocity_max = 0.2
	smoke.gravity = Vector3(0.0, 0.4, 0.0)
	smoke.angle_max = 180.0
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.4))
	grow.add_point(Vector2(1.0, 1.6))
	smoke.scale_amount_curve = grow
	smoke.mesh = ChamberFx._soft_puff(0.22)
	smoke.material_override = ChamberFx._soft_smoke()
	smoke.color = Color.WHITE
	smoke.color_ramp = ChamberFx._fading(ChamberFx.FIRE_SMOKE)
	smoke.position = Vector3(0.0, 0.2, 0.0)
	glass.add_child(smoke)
	fire.emitting = true
	smoke.emitting = true


## It breaks at `at` (its circle `radius`), under `parent` (the room's): the flash,
## the fuel splashed out, the burning glass, the scorch, its sound.
static func landing(parent: Node, at: Vector3, radius: float, puddle_sec: float) -> void:
	_landing_look(parent, Vector3(at.x, 0.0, at.z), radius, puddle_sec)
	Events.bottle_broke.emit(Vector3(at.x, 0.0, at.z))


## The materials a bottle's look keeps (warm).
static func kept() -> Array[Material]:
	return _kept


## Makes a bottle's whole look once under `holder` (a warm-up's build under the
## floor, gone with it), lights off, its sound not played, and keeps one material of
## each kind it made for the whole game (_kept), each compiled (get_rid) and drawn
## on a small quad there. Once a game: nothing after the first.
static func warm(holder: Variant) -> void:
	if not _kept.is_empty() or not is_instance_valid(holder) or not (holder is Node3D) or not (holder as Node3D).is_inside_tree():
		return
	_warm(holder as Node3D)


static func _warm(holder: Node3D) -> void:
	var at := holder.global_position
	var parts := Node3D.new()
	parts.name = "BottleLookWarmup"
	parts.top_level = true
	holder.add_child(parts)
	parts.global_transform = Transform3D.IDENTITY
	var glass := Node3D.new()
	parts.add_child(glass)
	glass.global_position = at
	trail(glass)
	_landing_look(parts, at, WARM_RADIUS, 1.0)
	BottleBurst.at_point(at, parts)
	var outline := PackedVector3Array()
	for i in 12:
		outline.append(at + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12.0) * WARM_RADIUS)
	# Its fire lying at the warm-up's depth (FireLook lays itself flat on y 0 + floor_y).
	var fire: Node3D = FIRE_LOOK.new().setup(at, outline, WARM_RADIUS, at.y + 0.03)
	fire.process_mode = Node.PROCESS_MODE_DISABLED
	parts.add_child(fire)
	# ChamberFx puts its scorch, flash and sparks at heights of their own
	# (the floor's), each its own top level: all of it down, as deep as the warm-up.
	var down := Vector3(0.0, minf(at.y, 0.0) - 1.0, 0.0)
	parts.global_position = down
	for node in parts.find_children("*", "Node3D", true, false):
		if (node as Node3D).top_level:
			(node as Node3D).global_position += down
	for node in parts.find_children("*", "", true, false):
		if node is Light3D:
			(node as Light3D).visible = false
		for material in materials_of(node):
			if not _kept.has(material):
				_kept.append(material)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.05)
	for material in _kept:
		var _shader := material.get_rid()
		var shown := MeshInstance3D.new()
		shown.mesh = quad
		shown.material_override = material
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parts.add_child(shown)
		shown.global_position = at


## The materials `node` draws with: its override and overlay, its mesh's (a mesh
## instance's or a particles').
static func materials_of(node: Node) -> Array[Material]:
	var out: Array[Material] = []
	var mesh: Mesh = null
	if node is GeometryInstance3D:
		var geometry := node as GeometryInstance3D
		for material: Material in [geometry.material_override, geometry.material_overlay]:
			if material != null:
				out.append(material)
	if node is MeshInstance3D:
		mesh = (node as MeshInstance3D).mesh
	elif node is CPUParticles3D:
		mesh = (node as CPUParticles3D).mesh
	if mesh != null:
		for surface in mesh.get_surface_count():
			var material := mesh.surface_get_material(surface)
			if material != null:
				out.append(material)
	return out


## The flash, the fuel splashed out, the burning glass and the scorch of a bottle
## breaking at `floor_at` (landing without its sound).
static func _landing_look(parent: Node, floor_at: Vector3, radius: float, puddle_sec: float) -> void:
	ChamberFx.flash(parent, floor_at, FLASH, FLASH_ENERGY, FLASH_SEC, radius * 2.0)
	splash(parent, floor_at, radius)
	var sparks := ChamberFx.sparks_burst(parent, floor_at + Vector3(0.0, 0.3, 0.0), SPARKS, SPARK_SPEED, SPARK_LIFE)
	sparks.name = "FxBottleSparks"
	sparks.color_ramp = fire_ramp()
	ChamberFx.floor_mark(parent, floor_at, radius * SCORCH_SHARE, puddle_sec + SCORCH_AFTER, "FxBottleScorch", ChamberFx.scorch_texture())


## The fuel splashed out of the bottle at `floor_at` over its circle of `radius`:
## burning drops flung low along the floor every way, slowing, landing inside it.
static func splash(parent: Node, floor_at: Vector3, radius: float) -> CPUParticles3D:
	var holder := ChamberFx._timed(parent, SPLASH_SEC + 0.2, "FxBottleSplash")
	holder.global_position = Vector3(floor_at.x, ChamberFx.FLOOR_Y + 0.15, floor_at.z)
	var drops := CPUParticles3D.new()
	drops.name = "Drops"
	drops.emitting = false
	drops.one_shot = true
	drops.explosiveness = 1.0
	drops.amount = SPLASH
	drops.lifetime = SPLASH_SEC
	drops.direction = Vector3(1.0, 0.35, 0.0)
	drops.spread = 180.0
	drops.flatness = 0.8
	# Never past the circle: the farthest flies SPLASH_REACH of its radius in its time.
	var speed := radius * SPLASH_REACH / SPLASH_SEC
	drops.initial_velocity_min = speed * 0.35
	drops.initial_velocity_max = speed
	drops.gravity = Vector3(0.0, -5.0, 0.0)
	drops.scale_amount_min = 0.6
	drops.scale_amount_max = 1.3
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.45))
	drops.scale_amount_curve = shrink
	drops.mesh = ChamberFx._soft_puff(SPLASH_DROP)
	var material := ChamberFx._soft_smoke()
	material.render_priority = FIRE_LOOK.SMOKE_PRIORITY
	drops.material_override = material
	drops.color = Color.WHITE
	var ramp := Gradient.new()
	ramp.set_color(0, SPLASH_CORE)
	ramp.set_color(1, SPLASH_EDGE)
	ramp.add_point(0.5, SPLASH_FIRE)
	drops.color_ramp = ramp
	holder.add_child(drops)
	drops.emitting = true
	return drops
