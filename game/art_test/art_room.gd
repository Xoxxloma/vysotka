## The arena of the workers' tier for the art test, by the art bible (sections
## 1-2): a modular kit of plain boxes (no Meshy): slabs of wet dark stone, walls
## with a plinth, pilasters and a cornice, two columns; cold grey-blue light,
## fog, heavy shadows; red only in three small lamps. The floor is lighter than
## the characters by a tone. The near (south) wall is low, as in the prototype,
## so the camera sees over it.
extends RefCounted

const WALL_HEIGHT := 3.0
const WALL_THICKNESS := 0.6
## The prototype's near wall: low, so it never hides the hero.
const NEAR_WALL_HEIGHT := 0.3
const SLAB := 2.0
const SLAB_GAP := 0.04
const SLAB_THICKNESS := 0.08
const PILASTER_STEP := 4.0
const PILASTER_WIDTH := 0.6
const PILASTER_DEPTH := 0.25
const PROP_MARGIN := 0.08

const COLOR_BACKGROUND := Color(0.02, 0.025, 0.035)
const COLOR_FLOOR := Color(0.27, 0.3, 0.35)
## Water is the floor gone dark and glossy: a black patch would read as the lift shaft.
const COLOR_PUDDLE := Color(0.25, 0.275, 0.32)
const COLOR_WALL := Color(0.21, 0.23, 0.28)
const COLOR_PLINTH := Color(0.15, 0.16, 0.2)
const COLOR_TRIM := Color(0.29, 0.31, 0.36)
const COLOR_KEY_LIGHT := Color(0.65, 0.75, 1.0)
const COLOR_POOL_LIGHT := Color(0.72, 0.82, 1.0)
## The only red of the room: small lamps (art bible, section 2).
const COLOR_RED_LAMP := Color(1.0, 0.12, 0.08)


## Builds the room into `parent`: floor, walls, columns, lights, environment.
## `size` is the floor (x, z), centred on the origin.
static func build(parent: Node3D, size: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2146
	var half := size * 0.5
	_environment(parent)
	_lights(parent, half)
	# The floor: one body to stand on, slabs to look at. The body's top is a
	# little below the slabs': two faces in one plane flicker in stripes.
	_block(parent, "FloorBody", Vector3(0.0, -0.53, 0.0), Vector3(size.x, 1.0, size.y), COLOR_PLINTH, 0.8, true)
	var slabs := Node3D.new()
	slabs.name = "Slabs"
	parent.add_child(slabs)
	var columns := int(size.x / SLAB)
	var rows := int(size.y / SLAB)
	for i in columns:
		for j in rows:
			var shade := rng.randf_range(-0.035, 0.035)
			var color := Color(COLOR_FLOOR.r + shade, COLOR_FLOOR.g + shade, COLOR_FLOOR.b + shade)
			var centre := Vector3(-half.x + SLAB * (i + 0.5), -SLAB_THICKNESS * 0.5, -half.y + SLAB * (j + 0.5))
			_block(slabs, "Slab", centre, Vector3(SLAB - SLAB_GAP, SLAB_THICKNESS, SLAB - SLAB_GAP), color, rng.randf_range(0.22, 0.4), false)
	# Water on the floor: flat ellipses, a little darker, near mirror.
	for puddle: Rect2 in [Rect2(-7.0, 1.0, 3.2, 1.6), Rect2(3.0, -5.5, 2.4, 1.2), Rect2(5.5, 3.5, 1.6, 2.2), Rect2(-2.5, -2.5, 1.4, 0.9)]:
		_puddle(slabs, Vector3(puddle.get_center().x, 0.002, puddle.get_center().y), puddle.size)
	_walls(parent, size)
	for x in [-5.0, 5.0]:
		_column(parent, Vector3(x, 0.0, -2.5))


## Places on the floor along the walls where props stand, each facing into the
## room: {position, facing (radians about Y; the props look along +Z), wall}.
## The far wall first, then the left and the right one, between the pilasters.
static func prop_slots(size: Vector2) -> Array[Dictionary]:
	var half := size * 0.5
	var slots: Array[Dictionary] = []
	var along_x := -half.x + PILASTER_STEP
	while along_x < half.x - 0.1:
		slots.append({"position": Vector3(along_x, 0.0, -half.y), "facing": 0.0, "wall": &"north"})
		along_x += PILASTER_STEP
	var along_z := -half.y + PILASTER_STEP * 0.5
	while along_z < half.y - 0.1:
		slots.append({"position": Vector3(-half.x, 0.0, along_z), "facing": PI * 0.5, "wall": &"west"})
		slots.append({"position": Vector3(half.x, 0.0, along_z), "facing": -PI * 0.5, "wall": &"east"})
		along_z += PILASTER_STEP
	return slots


## The point a prop of `depth` stands on at `slot`: off the wall by half its depth.
static func slot_point(slot: Dictionary, depth: float) -> Vector3:
	var inward := Vector3(sin(slot["facing"]), 0.0, cos(slot["facing"]))
	return (slot["position"] as Vector3) + inward * (depth * 0.5 + PROP_MARGIN)


static func _environment(parent: Node3D) -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = COLOR_BACKGROUND
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.16, 0.19, 0.25)
	environment.ambient_light_energy = 0.45
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.9
	environment.glow_hdr_threshold = 1.0
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.14, 0.17, 0.23)
	environment.fog_density = 0.018
	environment.ssao_enabled = true
	environment.ssao_intensity = 2.5
	environment.ssr_enabled = true
	environment.ssr_max_steps = 48
	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	world.environment = environment
	parent.add_child(world)


static func _lights(parent: Node3D, half: Vector2) -> void:
	var key := DirectionalLight3D.new()
	key.name = "KeyLight"
	key.rotation_degrees = Vector3(-62.0, 28.0, 0.0)
	key.light_color = COLOR_KEY_LIGHT
	key.light_energy = 0.55
	key.shadow_enabled = true
	# Without these the slabs shade themselves in stripes (shadow acne).
	key.shadow_bias = 0.08
	key.shadow_normal_bias = 3.0
	key.directional_shadow_blend_splits = true
	parent.add_child(key)
	# Pools of cold light from lamps under the ceiling: the floor reads in them.
	for at: Vector3 in [Vector3(-6.0, 2.8, 0.5), Vector3(6.0, 2.8, 0.5), Vector3(0.0, 2.8, -4.5)]:
		var pool := OmniLight3D.new()
		pool.name = "PoolLight"
		pool.position = at
		pool.light_color = COLOR_POOL_LIGHT
		pool.light_energy = 1.6
		# A glossy floor turns a full highlight into a white disc that outshines the hero.
		pool.light_specular = 0.3
		pool.omni_range = 7.5
		pool.shadow_enabled = true
		pool.shadow_bias = 0.2
		pool.shadow_normal_bias = 2.0
		parent.add_child(pool)
	# Red: small lamps only.
	for at: Vector3 in [
		Vector3(-half.x + 3.0, 2.2, -half.y + 0.1), Vector3(half.x - 3.0, 2.2, -half.y + 0.1),
		Vector3(half.x - 0.1, 2.0, 4.0),
	]:
		var bulb := MeshInstance3D.new()
		bulb.name = "RedLamp"
		var sphere := SphereMesh.new()
		sphere.radius = 0.07
		sphere.height = 0.14
		bulb.mesh = sphere
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = Color(COLOR_RED_LAMP.r * 3.0, COLOR_RED_LAMP.g * 3.0, COLOR_RED_LAMP.b * 3.0)
		bulb.material_override = glow
		bulb.position = at
		parent.add_child(bulb)
		var light := OmniLight3D.new()
		light.name = "RedLampLight"
		light.position = at
		light.light_color = COLOR_RED_LAMP
		light.light_energy = 1.2
		light.omni_range = 2.2
		parent.add_child(light)


static func _walls(parent: Node3D, size: Vector2) -> void:
	var half := size * 0.5
	var t := WALL_THICKNESS
	var walls := Node3D.new()
	walls.name = "Walls"
	parent.add_child(walls)
	# The far wall and the two side walls, full height; the near wall low.
	_wall(walls, "North", Vector3(0.0, 0.0, -half.y - t * 0.5), Vector3(size.x + 2.0 * t, WALL_HEIGHT, t), Vector3.BACK)
	_wall(walls, "West", Vector3(-half.x - t * 0.5, 0.0, 0.0), Vector3(t, WALL_HEIGHT, size.y), Vector3.RIGHT)
	_wall(walls, "East", Vector3(half.x + t * 0.5, 0.0, 0.0), Vector3(t, WALL_HEIGHT, size.y), Vector3.LEFT)
	_block(walls, "South", Vector3(0.0, NEAR_WALL_HEIGHT * 0.5, half.y + t * 0.5),
		Vector3(size.x + 2.0 * t, NEAR_WALL_HEIGHT, t), COLOR_PLINTH, 0.5, true)
	# Pilasters every PILASTER_STEP metres, between the places of the props.
	var x := -half.x + PILASTER_STEP * 0.5
	while x < half.x:
		_pilaster(walls, Vector3(x, 0.0, -half.y), Vector3.BACK)
		x += PILASTER_STEP
	var z := -half.y + PILASTER_STEP
	while z < half.y - 0.1:
		_pilaster(walls, Vector3(-half.x, 0.0, z), Vector3.RIGHT)
		_pilaster(walls, Vector3(half.x, 0.0, z), Vector3.LEFT)
		z += PILASTER_STEP


## A wall with its plinth and cornice; `inward` points into the room.
static func _wall(parent: Node3D, label: String, centre: Vector3, extent: Vector3, inward: Vector3) -> void:
	_block(parent, "Wall" + label, centre + Vector3(0.0, extent.y * 0.5, 0.0), extent, COLOR_WALL, 0.55, true)
	var along := Vector3(absf(inward.z), 0.0, absf(inward.x))
	var length := extent.x if along.x > 0.5 else extent.z
	var face := centre + inward * (WALL_THICKNESS * 0.5)
	var plinth := along * length + Vector3(0.0, 0.35, 0.0) + Vector3(absf(inward.x), 0.0, absf(inward.z)) * 0.16
	_block(parent, "Plinth" + label, face + Vector3(0.0, 0.175, 0.0), plinth, COLOR_PLINTH, 0.5, false)
	var cornice := along * length + Vector3(0.0, 0.22, 0.0) + Vector3(absf(inward.x), 0.0, absf(inward.z)) * 0.3
	_block(parent, "Cornice" + label, face + Vector3(0.0, WALL_HEIGHT - 0.11, 0.0), cornice, COLOR_TRIM, 0.6, false)


static func _pilaster(parent: Node3D, at_wall: Vector3, inward: Vector3) -> void:
	var across := Vector3(absf(inward.z), 0.0, absf(inward.x))
	var depth := Vector3(absf(inward.x), 0.0, absf(inward.z))
	var shaft := across * PILASTER_WIDTH + depth * PILASTER_DEPTH * 2.0 + Vector3(0.0, WALL_HEIGHT, 0.0)
	_block(parent, "Pilaster", at_wall + Vector3(0.0, WALL_HEIGHT * 0.5, 0.0), shaft, COLOR_TRIM, 0.5, false)
	var capital := across * (PILASTER_WIDTH + 0.2) + depth * (PILASTER_DEPTH + 0.15) * 2.0 + Vector3(0.0, 0.25, 0.0)
	_block(parent, "Capital", at_wall + Vector3(0.0, WALL_HEIGHT - 0.45, 0.0), capital, COLOR_TRIM, 0.5, false)


static func _puddle(parent: Node3D, centre: Vector3, extent: Vector2) -> void:
	var puddle := MeshInstance3D.new()
	puddle.name = "Puddle"
	var disc := CylinderMesh.new()
	disc.top_radius = 0.5
	disc.bottom_radius = 0.5
	disc.height = 0.004
	disc.radial_segments = 24
	puddle.mesh = disc
	puddle.scale = Vector3(extent.x, 1.0, extent.y)
	puddle.position = centre
	var water := StandardMaterial3D.new()
	water.albedo_color = COLOR_PUDDLE
	water.roughness = 0.12
	water.metallic_specular = 0.55
	puddle.material_override = water
	parent.add_child(puddle)


static func _column(parent: Node3D, at: Vector3) -> void:
	var column := Node3D.new()
	column.name = "Column"
	column.position = at
	parent.add_child(column)
	_block(column, "Base", Vector3(0.0, 0.15, 0.0), Vector3(1.05, 0.3, 1.05), COLOR_PLINTH, 0.45, true)
	_block(column, "Shaft", Vector3(0.0, WALL_HEIGHT * 0.5, 0.0), Vector3(0.7, WALL_HEIGHT, 0.7), COLOR_TRIM, 0.4, true)
	_block(column, "Capital", Vector3(0.0, WALL_HEIGHT - 0.35, 0.0), Vector3(1.0, 0.3, 1.0), COLOR_TRIM, 0.45, false)


## A box of stone. `solid`: something walks into it (a static body with its shape).
static func _block(parent: Node3D, label: String, centre: Vector3, extent: Vector3, color: Color, roughness: float, solid: bool) -> Node3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = label
	var box := BoxMesh.new()
	box.size = extent
	mesh_instance.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic_specular = 0.6
	mesh_instance.material_override = material
	if not solid:
		mesh_instance.position = centre
		parent.add_child(mesh_instance)
		return mesh_instance
	var body := StaticBody3D.new()
	body.name = label + "Body"
	body.position = centre
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = extent
	shape.shape = box_shape
	body.add_child(shape)
	body.add_child(mesh_instance)
	parent.add_child(body)
	return body
