## Rules §8яп.5, task 35.6 (the author: «гранаты, которые бросают крипы, — это
## просто красные круги без анимаций; нужно сделать красиво, как со взрывом
## смертника»): the shooter's fire bottle seen. In flight its rag burning and a
## smoke trail behind it; as it breaks (BottleBurst: the glass's shards) a warm
## flash, a small fireball (the kamikaze's, smaller), a scorch left on the floor;
## over its puddle flames and smoke all its time. Its fire the danger's
## red-orange - never «Керогаз»'s white-yellow (the hero's, §8яд.5в). The lead on
## its frames (§7а, the critic: «красным — только удар, который вот-вот придёт;
## лежащие зоны — материалом»): the puddle burning fuel (fuel()), a thin ring where
## it burns - no red fill; the fireball 0.7 of its circle, burning glass flung. Its sound:
## Events.bottle_broke (the glass's ring, the fire's whoosh). Nothing of the
## gameplay: the circle, the blow and the puddle's ticks as they were.
extends RefCounted

## The flash as it breaks: warm, short, smaller than the kamikaze's.
const FLASH := Color(1.0, 0.45, 0.15)
const FLASH_ENERGY := 5.0
const FLASH_SEC := 0.12
## The fireball's share of the bottle's circle; its colours (the kamikaze's).
const BALL_SHARE := 0.7
const BALL_CORE := Color(1.0, 0.82, 0.5)
const BALL_FIRE := Color(1.0, 0.42, 0.1)
## The scorch: this share of the circle, this long after the puddle is out.
const SCORCH_SHARE := 0.9
const SCORCH_AFTER := 4.0
## The puddle's flames over this share of its circle, denser and taller than
## «Керогаз»'s (the whole of it alight).
const FLAMES_SHARE := 0.9
const FLAMES := 170
## The lead on 52cfadb9's frames (the tongues pale beige oblongs, not fire): each a
## soft tongue - a camera-facing sprite narrowing to its tip, no straight edge
## (tongue_texture) - this wide and tall; yellow-orange at its root, orange above,
## bright (TONGUE_RAMP).
const TONGUE := Vector2(0.42, 0.75)
## Its fuel: dark orange, a hot orange core (flame_pool.gdshader); its rim a thin
## warm ring where it burns.
const FUEL_BODY := Color(0.9, 0.42, 0.08)
const FUEL_CORE := Color(1.0, 0.74, 0.32)
## Its light on the floor: warm, flickering with it.
const FUEL_LIGHT := Color(1.0, 0.55, 0.2)
const FUEL_LIGHT_ENERGY := 2.6
const FUEL_LIGHT_UP := 0.7
const RIM_COLOR := Color(1.0, 0.5, 0.12, 0.75)
const RIM_WIDTH := 0.06
## The burning glass flung as it breaks.
const SPARKS := 26
const SPARK_SPEED := 4.5
const SPARK_LIFE := 0.7

static var _tongue: ImageTexture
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
## the fireball, the scorch, its sound.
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
	flames(parts, at, WARM_RADIUS, 1.0)
	var puddle := Node3D.new()
	parts.add_child(puddle)
	var outline := PackedVector3Array()
	for i in 12:
		outline.append(at + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12.0) * WARM_RADIUS)
	fuel(puddle, at, outline, WARM_RADIUS, at.y + 0.03)
	# ChamberFx puts its fireball, scorch, flash and flames at heights of their own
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


## The flash, the fireball, the burning glass and the scorch of a bottle breaking at
## `floor_at` (landing without its sound).
static func _landing_look(parent: Node, floor_at: Vector3, radius: float, puddle_sec: float) -> void:
	ChamberFx.flash(parent, floor_at, FLASH, FLASH_ENERGY, FLASH_SEC, radius * 2.0)
	var ball := ChamberFx.fireball(parent, floor_at, radius * BALL_SHARE)
	var fire := ball.get_node_or_null(^"Ball") as MeshInstance3D
	if fire != null and fire.material_override is ShaderMaterial:
		(fire.material_override as ShaderMaterial).set_shader_parameter(&"core_color", BALL_CORE)
		(fire.material_override as ShaderMaterial).set_shader_parameter(&"fire_color", BALL_FIRE)
	var light := ball.get_node_or_null(^"FireLight") as OmniLight3D
	if light != null:
		light.light_color = FLASH
	var sparks := ChamberFx.sparks_burst(parent, floor_at + Vector3(0.0, 0.3, 0.0), SPARKS, SPARK_SPEED, SPARK_LIFE)
	sparks.name = "FxBottleSparks"
	sparks.color_ramp = fire_ramp()
	ChamberFx.floor_mark(parent, floor_at, radius * SCORCH_SHARE, puddle_sec + SCORCH_AFTER, "FxBottleScorch", ChamberFx.scorch_texture())


## Flames and smoke over a puddle of `radius` at `at` for `seconds`, under `parent`
## (the puddle: they go with it): «Керогаз»'s, in the danger's red-orange.
static func flames(parent: Node, at: Vector3, radius: float, seconds: float) -> Node3D:
	var holder := ChamberFx.flames(parent, at, radius * FLAMES_SHARE, seconds)
	var fire := holder.get_node_or_null(^"Flames") as CPUParticles3D
	if fire != null:
		fire.color_ramp = tongue_ramp()
		fire.amount = FLAMES
		var quad := QuadMesh.new()
		quad.size = TONGUE
		quad.center_offset = Vector3(0.0, TONGUE.y * 0.5, 0.0)
		fire.mesh = quad
		fire.material_override = tongue_material()
	var smoke := holder.get_node_or_null(^"Smoke") as CPUParticles3D
	if smoke != null:
		smoke.amount = 34
	return holder


## The puddle's tongues' colour, root to tip: bright yellow-orange, orange, a
## dark red-orange fading out.
static func tongue_ramp() -> Gradient:
	var ramp := Gradient.new()
	# Added over each other: their alpha low, or many grow white.
	ramp.set_color(0, Color(1.0, 0.8, 0.3, 0.6))
	ramp.set_color(1, Color(0.55, 0.14, 0.04, 0.0))
	ramp.add_point(0.45, Color(1.0, 0.48, 0.1, 0.5))
	ramp.add_point(0.8, Color(0.85, 0.26, 0.05, 0.22))
	return ramp


## A tongue sprite: facing the camera (its scale kept: the particles' own), added
## (it glows), its colour the particle's, its shape tongue_texture's.
static func tongue_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.vertex_color_use_as_albedo = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.albedo_texture = tongue_texture()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


## A flame's tongue, white on clear: wide and soft at its root, narrowing to its
## tip, its edges soft - made once (a texture a puddle would cost a frame).
static func tongue_texture() -> ImageTexture:
	if _tongue != null:
		return _tongue
	var size := Vector2i(32, 64)
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y in size.y:
		var up := 1.0 - float(y) / float(size.y - 1)
		var half := lerpf(0.48, 0.04, pow(up, 1.15))
		var fade := smoothstep(0.0, 0.14, up) * (1.0 - smoothstep(0.7, 1.0, up))
		for x in size.x:
			var across := absf(float(x) / float(size.x - 1) - 0.5)
			var alpha := (1.0 - smoothstep(half * 0.35, half, across)) * fade
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	_tongue = ImageTexture.create_from_image(image)
	return _tongue


## The puddle's fire flickering (0..1): its fuel's fade, its light.
static func flicker(puddle: Node3D, material: ShaderMaterial, share: float) -> void:
	if material != null:
		material.set_shader_parameter(&"fade", lerpf(0.8, 1.0, share))
	var light := puddle.get_node_or_null(^"FuelLight") as OmniLight3D
	if light != null:
		light.light_energy = FUEL_LIGHT_ENERGY * lerpf(0.75, 1.0, share)


## The puddle's fuel burning over `outline` (round `centre`, `radius`) under
## `puddle`: the outline's shape (cut by the walls) in flame_pool.gdshader's dark
## orange (its UV from the centre: the shader's disc), and a thin warm ring along the
## outline - where it burns. Its material (the puddle flickers it by "fade").
static func fuel(puddle: Node3D, centre: Vector3, outline: PackedVector3Array, radius: float, floor_y: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = ChamberFx.FLAME_POOL
	material.set_shader_parameter(&"flame_color", FUEL_BODY)
	material.set_shader_parameter(&"core_color", FUEL_CORE)
	material.set_shader_parameter(&"scale", maxf(radius, 0.5) * 2.5)
	if outline.size() < 3:
		return material
	var span := maxf(radius, 0.01) * 2.0
	var shape := ImmediateMesh.new()
	shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in outline.size():
		var next := outline[(i + 1) % outline.size()]
		for point: Vector3 in [centre, outline[i], next]:
			shape.surface_set_uv(Vector2((point.x - centre.x) / span + 0.5, (point.z - centre.z) / span + 0.5))
			shape.surface_add_vertex(Vector3(point.x, floor_y, point.z))
	shape.surface_end()
	var fire := MeshInstance3D.new()
	fire.name = "Fire"
	fire.mesh = shape
	fire.material_override = material
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puddle.add_child(fire)
	var ring := ImmediateMesh.new()
	ring.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in outline.size() + 1:
		var point := outline[i % outline.size()]
		var out := Vector3(point.x - centre.x, 0.0, point.z - centre.z).normalized()
		ring.surface_add_vertex(Vector3(point.x, floor_y + 0.005, point.z))
		ring.surface_add_vertex(Vector3(point.x, floor_y + 0.005, point.z) - out * RIM_WIDTH)
	ring.surface_end()
	var rim_material := StandardMaterial3D.new()
	rim_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rim_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rim_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	rim_material.albedo_color = RIM_COLOR
	var rim := MeshInstance3D.new()
	rim.name = "Rim"
	rim.mesh = ring
	rim.material_override = rim_material
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puddle.add_child(rim)
	var light := OmniLight3D.new()
	light.name = "FuelLight"
	light.light_color = FUEL_LIGHT
	light.light_energy = FUEL_LIGHT_ENERGY
	light.omni_range = radius * 2.2
	light.shadow_enabled = false
	light.position = Vector3(centre.x, floor_y + FUEL_LIGHT_UP, centre.z)
	puddle.add_child(light)
	return material
