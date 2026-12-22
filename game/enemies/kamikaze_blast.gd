## Task 33.12a (rules §8ян.11; the author's pick E of the critic's frames, and of
## 33.12b «искры, обломки, тёплый шар»: «сейчас вообще непонятно, что он
## взрывается»): the kamikaze's blast seen and heard - a warm flash (never
## «Синтез»'s white), a red-orange fireball rising with its own warm light and a
## light smoke, the shock ring over the blast's reach, a skirt of dust, the scorch
## on the floor; the two tanks of its belt, its detonator and scraps of the bomb
## flung 3-4 m, lying where they land till the room ends; its own sound
## (Events.kamikaze_blasted). No hit-stop, no smoke column: those are the hero's.
extends RefCounted

## The flash: warm, short, lighting the blast's floor.
const FLASH := Color(1.0, 0.45, 0.15)
const FLASH_ENERGY := 8.0
const FLASH_SEC := 0.1
const FLASH_REACH := 2.5
## The fireball (ChamberFx.fireball's shader): its hot core and body red-orange,
## its smoke the shader's own light grey (not darkened to soot); its light warm.
const CORE := Color(1.0, 0.82, 0.5)
const FIRE := Color(1.0, 0.42, 0.1)
const BALL_LIGHT := Color(1.0, 0.5, 0.2)
const BALL_SHARE := 0.6
## The scorch: this share of the reach across, fading after this long.
const SCORCH_SHARE := 0.8
const SCORCH_SEC := 6.0
## The parts flung: out at OUT m/s and up at UP m/s (from the belly's height,
## BELLY) - 3-4 m away as they land; spinning. Still bodies after REST s (a part
## fallen through, under the floor, gone then).
const BELLY := 0.9
const OUT := Vector2(3.2, 4.2)
const UP := Vector2(3.0, 4.0)
const SPIN := 12.0
const REST := 4.0
## Rough, dull: they land and stop, the tanks not rolling off (their spin damped).
const GRIP := 1.0
const BOUNCE := 0.05
const SPIN_DAMP := 3.0
const SLIDE_DAMP := 0.1
const SCRAPS := 4
const TANK := Vector2(0.09, 0.42)
const TANK_COLOR := Color(0.3, 0.33, 0.28)
const DETONATOR := Vector3(0.08, 0.16, 0.06)
const DETONATOR_COLOR := Color(0.55, 0.56, 0.58)
const SCRAP_COLOR := Color(0.24, 0.24, 0.26)
const PARTS := "KamikazeParts"


## The blast of `kamikaze` at `centre` (flat), `radius` its reach.
static func play(kamikaze: Node3D, centre: Vector3, radius: float) -> void:
	var parent := kamikaze.get_parent()
	if parent == null:
		return
	var at := Vector3(centre.x, 0.0, centre.z)
	ChamberFx.flash(parent, at, FLASH, FLASH_ENERGY, FLASH_SEC, radius * FLASH_REACH)
	warm(ChamberFx.fireball(parent, at, radius * BALL_SHARE))
	ChamberFx.shock(parent, at, radius)
	ChamberFx.dust_ring(parent, at, radius)
	ChamberFx.floor_mark(parent, at, radius * SCORCH_SHARE, SCORCH_SEC, "FxScorch", ChamberFx.scorch_texture())
	parts(kamikaze, at)
	Events.kamikaze_blasted.emit(at)


## ChamberFx's fireball made the kamikaze's: red-orange, a warm light.
static func warm(ball: Node3D) -> void:
	var fire := ball.get_node_or_null(^"Ball") as MeshInstance3D
	if fire != null and fire.material_override is ShaderMaterial:
		var material := fire.material_override as ShaderMaterial
		material.set_shader_parameter(&"core_color", CORE)
		material.set_shader_parameter(&"fire_color", FIRE)
	var light := ball.get_node_or_null(^"FireLight") as OmniLight3D
	if light != null:
		light.light_color = BALL_LIGHT


## Its parts flung from `at` into the room's geometry (gone with the room): the two
## tanks, the detonator, SCRAPS scraps - by the blast's spot's own draw.
static func parts(kamikaze: Node3D, at: Vector3) -> Node3D:
	var arena := kamikaze.get_tree().get_first_node_in_group(Groups.ARENA) if kamikaze.is_inside_tree() else null
	var holder: Node = arena.get_node_or_null(^"Geometry") if arena != null else null
	if holder == null:
		holder = kamikaze.get_parent()
	var pile := Node3D.new()
	pile.name = PARTS
	holder.add_child(pile)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(at.snappedf(0.01))
	for i in 3 + SCRAPS:
		var size := Vector3(rng.randf_range(0.1, 0.2), 0.03, rng.randf_range(0.06, 0.12))
		var color := SCRAP_COLOR
		if i < 2:
			size = Vector3(TANK.x * 2.0, TANK.y, TANK.x * 2.0)
			color = TANK_COLOR
		elif i == 2:
			size = DETONATOR
			color = DETONATOR_COLOR
		var body := _part(size, color, i < 2)
		pile.add_child(body)
		var angle := rng.randf() * TAU
		var way := Vector3(cos(angle), 0.0, sin(angle))
		body.global_position = Vector3(at.x, BELLY, at.z) + way * 0.3
		body.linear_velocity = way * rng.randf_range(OUT.x, OUT.y) + Vector3.UP * rng.randf_range(UP.x, UP.y)
		body.angular_velocity = Vector3(rng.randf_range(-SPIN, SPIN), rng.randf_range(-SPIN, SPIN), rng.randf_range(-SPIN, SPIN))
	pile.add_to_group(WorldTime.BODIES)  # §8яо.2: the wreck falls slower in «Четвёртое измерение».
	# Its own timer: gone with the pile (the room's end) before it rings.
	var timer := Timer.new()
	timer.one_shot = true
	timer.wait_time = REST
	timer.autostart = true
	pile.add_child(timer)
	timer.timeout.connect(_settle.bind(pile))
	return pile


## A part: a body of the world's floor and walls only (nobody stands on it).
static func _part(size: Vector3, color: Color, round_one: bool) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.collision_layer = 0
	body.collision_mask = Layers.WORLD
	body.mass = 1.0
	var surface := PhysicsMaterial.new()
	surface.friction = GRIP
	surface.rough = true
	surface.bounce = BOUNCE
	body.physics_material_override = surface
	body.angular_damp = SPIN_DAMP
	body.linear_damp = SLIDE_DAMP
	var mesh := MeshInstance3D.new()
	var shape := CollisionShape3D.new()
	if round_one:
		var tank := CylinderMesh.new()
		tank.top_radius = size.x * 0.5
		tank.bottom_radius = size.x * 0.5
		tank.height = size.y
		mesh.mesh = tank
		var cylinder := CylinderShape3D.new()
		cylinder.radius = size.x * 0.5
		cylinder.height = size.y
		shape.shape = cylinder
	else:
		var box := BoxMesh.new()
		box.size = size
		mesh.mesh = box
		var block := BoxShape3D.new()
		block.size = size
		shape.shape = block
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.6
	mesh.material_override = material
	body.add_child(shape)
	body.add_child(mesh)
	return body


## The parts lying where they came to rest: still bodies from now; one fallen out
## of the room (no floor under it) gone.
static func _settle(pile: Node3D) -> void:
	if not is_instance_valid(pile):
		return
	for child in pile.get_children():
		var body := child as RigidBody3D
		if body == null:
			child.queue_free()
			continue
		if body.global_position.y < -2.0:
			body.queue_free()
		else:
			body.freeze = true
