## Rules §8яд.5в, «Импульс» and «Синтез» real - debris with weight, dust kicked low and settling, smoke
## rising, the flash and the fire lighting the room - and the flash, shock, dust and sparks of every chamber.
extends "res://drum/fx/chamber_pieces_look.gd"

const FLOOR_Y := 0.06
const WAVE_DUST := preload("res://drum/fx/wave_dust_look.gd")
const AIR_SHOCK := preload("res://drum/fx/air_shock.gdshader")
const DUST := Color(0.55, 0.55, 0.56, 0.7)
## Lighter than the floor under the camera (it read as nothing at 0.56).
const DUST_GREY := Color(0.76, 0.75, 0.73, 0.95)
const DUST_HAZE := Color(0.68, 0.68, 0.68, 0.5)
const CHIP := Color(0.17, 0.17, 0.18)
const SMOKE_DARK := Color(0.2, 0.2, 0.21, 0.85)
const FLASH_WHITE := Color(1.0, 0.97, 0.92)
## The heat's white-yellow (low saturation: no orange), its light.
const HEAT := Color(1.0, 0.93, 0.76)
const SPARK := Color(1.0, 0.98, 0.94)
const FIREBALL := preload("res://drum/fx/fireball.gdshader")
const IMPULSE_SHAKE := 0.35
const IMPULSE_HIT_STOP := 0.05
const SYNTH_SHAKE := 0.6
const SYNTH_HIT_STOP := 0.07
## The fireball's radius over the blast's: at once, and at its end.
const FIREBALL_FAST := 0.3
const FIREBALL_LAST := 0.4
static var _cracks_texture: ImageTexture
static var _scorch_texture: ImageTexture


## A flash of `color` light at `at`, `energy` falling to nothing in `seconds`.
static func flash(parent: Node, at: Vector3, color: Color = FLASH_WHITE, energy: float = 5.0, seconds: float = 0.3, reach: float = 7.0) -> OmniLight3D:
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


## White sparks thrown out of `at` in every way, falling, gone grey in `life`.
static func sparks_burst(parent: Node, at: Vector3, amount: int, speed: float, life: float) -> CPUParticles3D:
	var holder := _timed(parent, life + 0.3, "FxSparkBurst")
	holder.global_position = at
	var sparks := CPUParticles3D.new()
	sparks.name = "Sparks"
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.amount = maxi(amount, 1)
	sparks.lifetime = life
	sparks.direction = Vector3.UP
	sparks.spread = 180.0
	sparks.initial_velocity_min = speed * 0.5
	sparks.initial_velocity_max = speed
	sparks.gravity = Vector3(0.0, -12.0, 0.0)
	sparks.particle_flag_align_y = true
	var streak := BoxMesh.new()
	streak.size = Vector3(0.025, 0.14, 0.025)
	sparks.mesh = streak
	sparks.material_override = _particle_material()
	var ramp := Gradient.new()
	ramp.set_color(0, Color(SPARK, 1.0))
	ramp.set_color(1, Color(0.55, 0.55, 0.56, 0.0))
	sparks.color_ramp = ramp
	sparks.color = SPARK
	holder.add_child(sparks)
	sparks.emitting = true
	return sparks


## «Синтез»: white sparks drawn from `radius` to the core at `at` for `seconds`.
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
	# §8яд.5в: streaks drawn in along their way, white (no amber).
	sparks.particle_flag_align_y = true
	var streak := BoxMesh.new()
	streak.size = Vector3(0.035, 0.35, 0.035)
	sparks.mesh = streak
	sparks.material_override = _particle_material()
	sparks.color = SPARK
	sparks.color_ramp = _fading(SPARK)
	holder.add_child(sparks)
	sparks.emitting = true
	holder.emit_left = seconds
	return sparks


## «Импульс» (§8яд.5в): the fist's white flash, the air bent, the floor's grey dust rolled out by the wave's front to
## `radius` and settling, crumbs hopping under it (WAVE_DUST), dark chips flying out and bouncing, cracks on the floor
## 2.5 s; a hit-stop and a shake.
static func impulse(parent: Node, at: Vector3, radius: float) -> void:
	flash(parent, at + Vector3(0.0, 0.3, 0.0), FLASH_WHITE, 6.0, 0.18, 6.0)
	shock(parent, at, radius)
	WAVE_DUST.roll(parent, at, radius)
	chips(parent, at, 10, 4.5, 4.0)
	cracks(parent, at, 2.6, 2.5)
	Events.hit_stop_requested.emit(IMPULSE_HIT_STOP)
	Events.camera_shake_requested.emit(IMPULSE_SHAKE)


## Dust kicked off the floor round `at`: a fast thin layer and a slow heavy one,
## low and wide (to `reach`), lit by the room; a haze left settling after them.
static func dust_ring(parent: Node, at: Vector3, reach: float) -> Node3D:
	var holder := _timed(parent, 3.0, "FxDust")
	# Soft sprites half their size over the floor: none sunk in it.
	holder.global_position = Vector3(at.x, FLOOR_Y + 0.35, at.z)
	for layer: Array in [[56, 0.3, reach * 2.2, 0.8], [28, 0.55, reach * 1.2, 1.6]]:
		_dust_layer(holder, layer[0] as int, layer[1] as float, layer[2] as float, layer[3] as float)
	_dust_haze(holder, reach)
	return holder


## A layer of the dust: `amount` puffs `size` big thrown out at up to `speed`, settling in `life`.
static func _dust_layer(holder: Node3D, amount: int, size: float, speed: float, life: float) -> void:
	var puffs := CPUParticles3D.new()
	puffs.name = "Dust"
	puffs.one_shot = true
	puffs.explosiveness = 1.0
	puffs.amount = amount
	puffs.lifetime = life
	puffs.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	puffs.emission_ring_axis = Vector3.UP
	puffs.emission_ring_radius = 0.7
	puffs.emission_ring_inner_radius = 0.4
	puffs.emission_ring_height = 0.05
	puffs.direction = Vector3(1.0, 0.08, 0.0)
	puffs.spread = 180.0
	puffs.flatness = 0.92
	puffs.initial_velocity_min = speed * 0.6
	puffs.initial_velocity_max = speed
	puffs.damping_min = speed * 1.1
	puffs.damping_max = speed * 1.5
	# It settles: down a little, slower and slower.
	puffs.gravity = Vector3(0.0, -0.6, 0.0)
	puffs.angle_max = 180.0
	puffs.angular_velocity_min = -40.0
	puffs.angular_velocity_max = 40.0
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.5))
	grow.add_point(Vector2(1.0, 1.6))
	puffs.scale_amount_curve = grow
	puffs.mesh = soft_puff(size * 2.8)
	puffs.material_override = soft_particles()
	puffs.color = DUST_GREY
	puffs.color_ramp = _fading(DUST_GREY)
	holder.add_child(puffs)
	puffs.emitting = true


## The haze that stays and settles, wide (to `reach`) and thin.
static func _dust_haze(holder: Node3D, reach: float) -> void:
	var haze := CPUParticles3D.new()
	haze.name = "Haze"
	haze.one_shot = true
	haze.explosiveness = 0.8
	haze.amount = 14
	haze.lifetime = 2.6
	haze.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	haze.emission_ring_axis = Vector3.UP
	haze.emission_ring_radius = reach * 0.8
	haze.emission_ring_inner_radius = reach * 0.3
	haze.emission_ring_height = 0.05
	haze.direction = Vector3(1.0, 0.0, 0.0)
	haze.spread = 180.0
	haze.flatness = 1.0
	haze.initial_velocity_min = 0.3
	haze.initial_velocity_max = 0.8
	haze.gravity = Vector3(0.0, -0.1, 0.0)
	var spread := Curve.new()
	spread.add_point(Vector2(0.0, 0.8))
	spread.add_point(Vector2(1.0, 2.2))
	haze.scale_amount_curve = spread
	haze.mesh = soft_puff(1.4)
	haze.material_override = soft_particles()
	haze.color = DUST_HAZE
	haze.color_ramp = _fading(DUST_HAZE)
	holder.add_child(haze)
	haze.emitting = true


## `count` chips of the floor thrown out of `at` - bodies of their own that fall,
## bounce on the floor and the walls and spin, then lie a moment and go.
static func chips(parent: Node, at: Vector3, count: int, out: float, up: float) -> Node3D:
	var holder := _timed(parent, 1.8, "FxChips")
	holder.global_position = Vector3.ZERO
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([at.snappedf(0.01), count])
	var bounce := PhysicsMaterial.new()
	bounce.bounce = 0.35
	bounce.friction = 0.8
	var material := StandardMaterial3D.new()
	material.albedo_color = CHIP
	material.roughness = 0.9
	for i in count:
		var body := RigidBody3D.new()
		body.name = "Chip"
		# Only the world's floor and walls: nobody else is touched by them.
		body.collision_layer = 0
		body.collision_mask = Layers.WORLD
		body.physics_material_override = bounce
		body.mass = 0.3
		var size := Vector3(rng.randf_range(0.07, 0.18), rng.randf_range(0.05, 0.12), rng.randf_range(0.07, 0.18))
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
		var mesh := MeshInstance3D.new()
		var cube := BoxMesh.new()
		cube.size = size
		cube.material = material
		mesh.mesh = cube
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(mesh)
		holder.add_child(body)
		var angle := rng.randf() * TAU
		var way := Vector3(cos(angle), 0.0, sin(angle))
		body.global_position = Vector3(at.x, FLOOR_Y + 0.25, at.z) + way * 0.4
		body.linear_velocity = way * rng.randf_range(out * 0.5, out) + Vector3.UP * rng.randf_range(up * 0.5, up)
		body.angular_velocity = Vector3(rng.randf_range(-12.0, 12.0), rng.randf_range(-12.0, 12.0), rng.randf_range(-12.0, 12.0))
	return holder


## The floor cracked round `at` (`size` m), dark, for `seconds`, fading out.
static func cracks(parent: Node, at: Vector3, size: float, seconds: float) -> Node3D:
	return floor_mark(parent, at, size, seconds, "FxCracks", _cracks())


## «Синтез»'s blast (§8яд.5в), a mini atomic one in stages: a white flash of two frames lighting the room, the
## fireball (white core, white-yellow heat on boiling noise, darker at its edges, growing and darkening, its own
## light), the
## air bent and a skirt of dust along the floor, a dark smoke column rising with
## a cap spreading, swirling, thinning (2-3 s), sparks falling, chips of the
## floor flying, the scorch left; a hit-stop and a shake.
static func synth_blast(parent: Node, at: Vector3, radius: float) -> void:
	flash(parent, at, FLASH_WHITE, 14.0, 0.07, radius * 3.2)
	fireball(parent, at, radius)
	shock(parent, at, radius)
	dust_ring(parent, at, radius * 1.1)
	smoke_column(parent, at)
	sparks_fall(parent, at)
	chips(parent, at, 14, 6.5, 6.0)
	floor_mark(parent, at, radius * 0.9, 6.0, "FxScorch", scorch_texture())
	Events.hit_stop_requested.emit(SYNTH_HIT_STOP)
	Events.camera_shake_requested.emit(SYNTH_SHAKE)


## The fireball over `at`: growing fast, darkening slow, rising; its heat's light on the floor and the walls
## dying with it.
static func fireball(parent: Node, at: Vector3, radius: float) -> Node3D:
	var holder := _timed(parent, 1.8, "FxFireball")
	holder.global_position = Vector3(at.x, 1.0, at.z)
	var material := ShaderMaterial.new()
	material.shader = FIREBALL
	material.set_shader_parameter(&"heat", 1.0)
	material.set_shader_parameter(&"fade", 1.0)
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 24
	sphere.rings = 12
	var ball := MeshInstance3D.new()
	ball.name = "Ball"
	ball.mesh = sphere
	ball.material_override = material
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ball.scale = Vector3.ONE * 0.3
	holder.add_child(ball)
	var light := OmniLight3D.new()
	light.name = "FireLight"
	light.light_color = HEAT
	light.light_energy = 7.0
	light.omni_range = radius * 2.4
	light.shadow_enabled = false
	holder.add_child(light)
	# Out fast to a third of the blast's reach, then on slowly as it rises and burns
	# out (a fast hit, a slow settle): white-hot to soot in 0.8 s, gone by 1.4 s.
	var grow := ball.create_tween()
	grow.tween_property(ball, ^"scale", Vector3.ONE * radius * FIREBALL_FAST, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	grow.tween_property(ball, ^"scale", Vector3.ONE * radius * FIREBALL_LAST, 1.2).set_ease(Tween.EASE_OUT)
	var tween := ball.create_tween().set_parallel()
	tween.tween_property(holder, ^"position:y", 2.6, 1.6).set_ease(Tween.EASE_OUT)
	tween.tween_property(light, ^"light_energy", 0.0, 0.9).set_ease(Tween.EASE_IN)
	tween.tween_method(func(value: float) -> void: material.set_shader_parameter(&"heat", value), 1.0, 0.0, 0.8)
	tween.tween_method(func(value: float) -> void: material.set_shader_parameter(&"fade", value), 1.0, 0.0, 0.7).set_delay(0.7)
	return holder


## The smoke column over `at`: dark grey puffs rising, swirling round the
## column and growing; its cap after them, spreading out and thinning.
static func smoke_column(parent: Node, at: Vector3) -> Node3D:
	var holder := _timed(parent, 4.0, "FxSmoke")
	holder.global_position = Vector3(at.x, 0.6, at.z)
	var column := _smoke_rising()
	holder.add_child(column)
	column.emitting = true
	holder.add_child(_smoke_cap())
	holder.start_left = 0.45
	holder.emit_left = 1.4
	return holder


## The column's dark grey puffs rising, swirling round it and growing.
static func _smoke_rising() -> CPUParticles3D:
	var column := CPUParticles3D.new()
	column.name = "Column"
	column.amount = 36
	column.lifetime = 2.6
	column.explosiveness = 0.35
	column.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	column.emission_sphere_radius = 0.6
	column.direction = Vector3.UP
	column.spread = 12.0
	column.initial_velocity_min = 1.8
	column.initial_velocity_max = 3.0
	column.damping_min = 0.6
	column.damping_max = 1.0
	column.gravity = Vector3(0.0, 0.4, 0.0)
	# Swirling: turned round the column as they rise.
	column.tangential_accel_min = -1.5
	column.tangential_accel_max = 1.5
	column.angle_max = 180.0
	column.angular_velocity_min = -30.0
	column.angular_velocity_max = 30.0
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.5))
	grow.add_point(Vector2(1.0, 2.4))
	column.scale_amount_curve = grow
	column.mesh = soft_puff(1.0)
	column.material_override = soft_particles()
	column.color = SMOKE_DARK
	column.color_ramp = _fading(SMOKE_DARK)
	return column


## The column's cap after them, spreading out and thinning (it starts with the holder's start_left).
static func _smoke_cap() -> CPUParticles3D:
	var cap := CPUParticles3D.new()
	cap.name = "Cap"
	cap.amount = 22
	cap.lifetime = 2.2
	cap.explosiveness = 0.5
	cap.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	cap.emission_ring_axis = Vector3.UP
	cap.emission_ring_radius = 0.7
	cap.emission_ring_inner_radius = 0.2
	cap.emission_ring_height = 0.3
	cap.position = Vector3(0.0, 2.8, 0.0)
	cap.direction = Vector3(1.0, 0.25, 0.0)
	cap.spread = 180.0
	cap.flatness = 0.7
	cap.initial_velocity_min = 1.2
	cap.initial_velocity_max = 2.4
	cap.damping_min = 0.8
	cap.damping_max = 1.2
	cap.tangential_accel_min = -1.0
	cap.tangential_accel_max = 1.0
	var spread := Curve.new()
	spread.add_point(Vector2(0.0, 1.0))
	spread.add_point(Vector2(1.0, 3.0))
	cap.scale_amount_curve = spread
	cap.mesh = soft_puff(1.1)
	cap.material_override = soft_particles()
	cap.color = SMOKE_DARK
	cap.color_ramp = _fading(SMOKE_DARK)
	cap.emitting = false
	return cap


## Sparks thrown up from `at` falling back under their weight, white, dying grey.
static func sparks_fall(parent: Node, at: Vector3) -> CPUParticles3D:
	var holder := _timed(parent, 1.8, "FxSparks")
	holder.global_position = Vector3(at.x, 1.0, at.z)
	var sparks := CPUParticles3D.new()
	sparks.name = "Sparks"
	sparks.one_shot = true
	sparks.explosiveness = 0.95
	sparks.amount = 44
	sparks.lifetime = 1.5
	sparks.direction = Vector3.UP
	sparks.spread = 75.0
	sparks.initial_velocity_min = 5.0
	sparks.initial_velocity_max = 10.0
	sparks.gravity = Vector3(0.0, -14.0, 0.0)
	sparks.damping_min = 0.5
	sparks.damping_max = 1.5
	sparks.particle_flag_align_y = true
	var streak := BoxMesh.new()
	streak.size = Vector3(0.03, 0.22, 0.03)
	sparks.mesh = streak
	sparks.material_override = _particle_material()
	var ramp := Gradient.new()
	ramp.set_color(0, Color(SPARK, 1.0))
	ramp.set_color(1, Color(0.55, 0.55, 0.56, 0.0))
	ramp.add_point(0.5, Color(HEAT, 0.9))
	sparks.color_ramp = ramp
	sparks.color = SPARK
	holder.add_child(sparks)
	sparks.emitting = true
	return sparks


static func floor_mark(parent: Node, at: Vector3, size: float, seconds: float, mark_name: String, texture: Texture2D) -> Node3D:
	var holder := _timed(parent, seconds, mark_name)
	holder.global_position = Vector3(at.x, FLOOR_Y + 0.012, at.z)
	var plane := PlaneMesh.new()
	plane.size = Vector2(size * 2.0, size * 2.0)
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = texture
	material.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	material.roughness = 1.0
	plane.material = material
	var mark := MeshInstance3D.new()
	mark.name = "Mark"
	mark.mesh = plane
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.rotation.y = randf() * TAU
	holder.add_child(mark)
	_fade(holder, material, minf(1.2, seconds * 0.5), seconds - minf(1.2, seconds * 0.5))
	return holder


## The cracks' picture (once a process): dark jagged lines out from the middle.
static func _cracks() -> ImageTexture:
	if _cracks_texture != null:
		return _cracks_texture
	var size := 256
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	var middle := Vector2(size, size) * 0.5
	for ray in 9:
		var angle := TAU * float(ray) / 9.0 + rng.randf_range(-0.25, 0.25)
		var at := middle + Vector2(cos(angle), sin(angle)) * 10.0
		var reach := rng.randf_range(0.55, 0.95) * size * 0.5
		var walked := 0.0
		while walked < reach:
			angle += rng.randf_range(-0.5, 0.5)
			var step := Vector2(cos(angle), sin(angle)) * 6.0
			_line(image, at, at + step, 1.0 + 1.6 * (1.0 - walked / reach), Color(0.05, 0.05, 0.06, 0.9))
			at += step
			walked += 6.0
			if rng.randf() < 0.08:
				var twig := angle + rng.randf_range(0.6, 1.2) * (1.0 if rng.randf() < 0.5 else -1.0)
				_line(image, at, at + Vector2(cos(twig), sin(twig)) * rng.randf_range(10.0, 24.0), 1.0, Color(0.05, 0.05, 0.06, 0.8))
	_cracks_texture = ImageTexture.create_from_image(image)
	return _cracks_texture


## The scorch's picture (once a process): a dark burn, darkest in its middle,
## ragged at its edge.
static func scorch_texture() -> ImageTexture:
	if _scorch_texture != null:
		return _scorch_texture
	var size := 128
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1952
	var middle := Vector2(size, size) * 0.5
	for y in size:
		for x in size:
			var off := Vector2(x, y) - middle
			var edge := size * 0.5 * (0.8 + 0.2 * sin(atan2(off.y, off.x) * 7.0 + 1.3))
			var share := clampf(1.0 - off.length() / edge, 0.0, 1.0)
			var alpha := share * share * (0.85 + rng.randf_range(-0.1, 0.1))
			image.set_pixel(x, y, Color(0.05, 0.045, 0.04, clampf(alpha, 0.0, 0.9)))
	_scorch_texture = ImageTexture.create_from_image(image)
	return _scorch_texture


static func _line(image: Image, from: Vector2, to: Vector2, width: float, color: Color) -> void:
	var steps := maxi(int(from.distance_to(to)), 1)
	var half := maxi(int(width * 0.5), 0)
	for i in steps + 1:
		var at := from.lerp(to, float(i) / float(steps))
		for dx in range(-half, half + 1):
			for dy in range(-half, half + 1):
				var x := int(at.x) + dx
				var y := int(at.y) + dy
				if x >= 0 and y >= 0 and x < image.get_width() and y < image.get_height():
					image.set_pixel(x, y, color)
