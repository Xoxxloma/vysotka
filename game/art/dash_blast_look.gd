## Task 70.4 (the author: «нужно доработать более красиво взрыв в точке рывка и взрыв
## в точке окончания рывка (перки) визуально это сейчас просто круг»): the looks of
## the dash's two blasts, which were the hero's flat teal ring (ModuleEffects._ring).
##
##   «Кинетик» (kinetic())  - the air slapped out where the dash starts: a two-toned
##     ring of dust running out to the wave's radius (white crest, grey trail), the air
##     bent behind it (ChamberFx.shock), floor dust thrown out low, light chips, a short
##     white flash;
##   «Жёсткая посадка» (landing()) - a blow into the floor where it ends: a white flash
##     on the floor and in the air, dark cracks in a star out to most of its radius
##     (longer and more at level 3, whose floor cracks and stuns), heavier dust two-toned,
##     chips jumping, a short ring of dust, a light shake.
##
## Art bible §2: no signal colour - white light, grey dust, dark cracks and chips (the
## hero's teal stays on him, red is the enemies'). Everything scales with the radius it
## is given (the cards' and modules' levels grow it). Engineering §7: one material of a
## kind for the whole game (static), never freed; warm() draws each once under the
## floor before a fight needs it. A dash comes often: no light bodies, no hit-stop.
## No class_name: preload("res://art/dash_blast_look.gd").
extends RefCounted

## The wall's blow's cracks: their dark and pale materials and box, shared.
const WALL_SLAM := preload("res://art/wall_slam_look.gd")
const KINETIC_NAME := "FxKineticWave"
const LANDING_NAME := "FxHardLanding"
## Over the floor (m): the ring and the flash a hair over the floor's marks.
const FLOOR_Y := 0.07
## The ring: its band's width over its radius; how fast it runs out and fades (s).
const RIM_BAND := 0.24
const KINETIC_RIM_SEC := 0.26
const KINETIC_RIM_FADE := 0.42
const LANDING_RIM_SEC := 0.18
const LANDING_RIM_FADE := 0.32
## The flash: its light (energy, s, reach over the radius), its floor disc (size over the radius).
const KINETIC_LIGHT := Vector3(3.0, 0.14, 2.0)
const LANDING_LIGHT := Vector3(5.5, 0.12, 2.4)
const KINETIC_DISC := 0.55
const LANDING_DISC := 0.8
const DISC_SEC := 0.14
## Shakes (trauma): light - a dash is frequent.
const KINETIC_SHAKE := 0.1
const LANDING_SHAKE := 0.18
## The cracks: rays, their length over the radius (min, max); at level 3 more and longer.
const RAYS := 9
const RAYS_HEAVY := 13
const RAY_REACH := Vector2(0.35, 0.85)
const RAY_REACH_HEAVY := Vector2(0.45, 0.98)
## Thick enough to read from the fight camera (0.07, the wall's, was a hair there).
const RAY_WIDTH := 0.12
const KINK := 0.5
const CRUMBS := 10
const FLAT := 0.025
const CRACK_SEC := 1.4
const CRACK_SEC_HEAVY := 2.2
const SINK_SEC := 0.4
## Dust: light and dark grey (one tone is lost on any floor, as the wall's blow found).
const DUST_LIGHT := Color(0.8, 0.79, 0.77, 0.95)
const DUST_DARK := Color(0.4, 0.39, 0.38, 0.9)
const CHIP_DARK := Color(0.16, 0.16, 0.17)
const CHIP_PALE := Color(0.62, 0.61, 0.58)
const FLASH := Color(1.0, 0.97, 0.92)
## The radius every size is made for (a level-1 wave): sizes scale by radius / this.
const BASE_RADIUS := 2.5
## Warm-up: this far under the floor, gone after this long.
const WARM_DEPTH := 4.0
const WARM_SEC := 0.3

static var _rim_material: StandardMaterial3D
static var _disc_material: StandardMaterial3D
static var _dust_material: StandardMaterial3D
static var _chip_material: StandardMaterial3D
static var _rim_mesh: ArrayMesh
static var _disc_mesh: QuadMesh
static var _chip_mesh: BoxMesh
static var _warmed := false


## «Кинетик»'s wave at `at` (the floor's point) out to `radius`, under `parent`.
static func kinetic(parent: Node, at: Vector3, radius: float) -> Node3D:
	if not _can(parent):
		return null
	var r := maxf(radius, 0.1)
	var k := r / BASE_RADIUS
	var holder := ChamberFx._timed(parent, 1.6, KINETIC_NAME)
	holder.global_position = Vector3(at.x, 0.0, at.z)
	_light(holder, KINETIC_LIGHT, r)
	_disc(holder, r * KINETIC_DISC)
	_rim(holder, r, KINETIC_RIM_SEC, KINETIC_RIM_FADE, 0.25)
	ChamberFx.shock(holder, holder.global_position, r)
	# Short: a dash comes often, its dust must not lie over the floor.
	_dust(holder, "Dust", DUST_LIGHT, 20, r * 0.9, 0.65, 1.1 * k)
	_dust(holder, "DustDark", DUST_DARK, 14, r * 0.7, 0.85, 1.0 * k)
	_chips(holder, 9, 4.6 * sqrt(k), 0.5, 0.8)
	Events.camera_shake_requested.emit(KINETIC_SHAKE)
	return holder


## «Жёсткая посадка»'s blow at `at` over `radius`; `heavy` - level 3's cracked floor.
static func landing(parent: Node, at: Vector3, radius: float, heavy: bool = false) -> Node3D:
	if not _can(parent):
		return null
	var r := maxf(radius, 0.1)
	var k := r / BASE_RADIUS
	var stays := CRACK_SEC_HEAVY if heavy else CRACK_SEC
	var holder := ChamberFx._timed(parent, stays + SINK_SEC + 0.1, LANDING_NAME)
	holder.global_position = Vector3(at.x, 0.0, at.z)
	_light(holder, LANDING_LIGHT, r)
	_disc(holder, r * LANDING_DISC)
	_cracks(holder, r, heavy, stays)
	_rim(holder, r, LANDING_RIM_SEC, LANDING_RIM_FADE, 0.15)
	_dust(holder, "Dust", DUST_LIGHT, 24, r * 0.9, 1.0, 1.35 * k)
	_dust(holder, "DustDark", DUST_DARK, 18, r * 0.75, 1.3, 1.3 * k)
	_chips(holder, 16 if heavy else 12, 5.4 * sqrt(k), 0.6, 1.1)
	Events.camera_shake_requested.emit(LANDING_SHAKE * (1.4 if heavy else 1.0))
	return holder


## Every kind of the two drawn once under the floor below `at`, clear, gone in
## WARM_SEC (engineering §7: the first dash of a fight compiles nothing). Once a game.
static func warm(parent: Node, at: Vector3) -> void:
	if _warmed or not _can(parent):
		return
	_warmed = true
	var holder := ChamberFx._timed(parent, WARM_SEC, "DashBlastWarmup")
	holder.global_position = Vector3(at.x, -WARM_DEPTH, at.z)
	_rim(holder, 0.1, 0.1, 0.1, 1.0).transparency = 0.5
	_disc(holder, 0.1).transparency = 0.5
	_dust(holder, "Dust", Color(DUST_LIGHT, 0.0), 1, 0.1, 0.2, 0.1)
	_chips(holder, 1, 0.1, 0.2, 0.1)
	ChamberFx.shock(holder, holder.global_position, 0.1)
	var crack := Node3D.new()
	holder.add_child(crack)
	_piece(crack, WALL_SLAM.material(), Vector3.ZERO, Vector3(0.05, FLAT, 0.05), 0.0)


static func _can(parent: Node) -> bool:
	return is_instance_valid(parent) and parent.is_inside_tree()


## A short white flash: `light` (energy, seconds, reach over the radius).
static func _light(holder: Node3D, light: Vector3, radius: float) -> void:
	var flash := ChamberFx.flash(holder, holder.global_position + Vector3(0.0, 0.2, 0.0), FLASH, light.x, light.y, radius * light.z)
	flash.get_parent().name = "Flash"


## The flash's white on the floor: `size` m across at once, gone in DISC_SEC.
static func _disc(holder: Node3D, size: float) -> MeshInstance3D:
	var disc := MeshInstance3D.new()
	disc.name = "Disc"
	disc.mesh = _disc_quad()
	disc.material_override = disc_material()
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(disc)
	disc.position = Vector3(0.0, FLOOR_Y + 0.01, 0.0)
	disc.rotation.x = -PI * 0.5
	disc.scale = Vector3.ONE * maxf(size, 0.01)
	var tween := disc.create_tween().set_parallel()
	tween.tween_property(disc, ^"transparency", 1.0, DISC_SEC).set_ease(Tween.EASE_IN)
	tween.tween_property(disc, ^"scale", Vector3.ONE * maxf(size, 0.01) * 1.3, DISC_SEC)
	return disc


## The ring of dust out to `radius` in `run` s from `from` of it, fading by `fade` s.
static func _rim(holder: Node3D, radius: float, run: float, fade: float, from: float) -> MeshInstance3D:
	var rim := MeshInstance3D.new()
	rim.name = "Rim"
	rim.mesh = rim_mesh()
	rim.material_override = rim_material()
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(rim)
	rim.position = Vector3(0.0, FLOOR_Y, 0.0)
	rim.scale = Vector3(radius * from, 1.0, radius * from)
	var tween := rim.create_tween().set_parallel()
	tween.tween_property(rim, ^"scale", Vector3(radius, 1.0, radius), run).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(rim, ^"transparency", 1.0, fade - run * 0.5).set_delay(run * 0.5).set_ease(Tween.EASE_IN)
	return rim


## Dust thrown out low along the floor to about `reach` m, settling; puffs `size` m.
static func _dust(holder: Node3D, node_name: String, color: Color, amount: int, reach: float, life: float, size: float) -> CPUParticles3D:
	var puffs := CPUParticles3D.new()
	puffs.name = node_name
	# A new emitter fires as it enters the tree: off till it stands where it should.
	puffs.emitting = false
	puffs.one_shot = true
	puffs.explosiveness = 1.0
	puffs.amount = maxi(amount, 1)
	puffs.lifetime = life
	puffs.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	puffs.emission_ring_axis = Vector3.UP
	# Born on a ring already open (a third of its way): it reads as a ring running out.
	puffs.emission_ring_radius = maxf(reach * 0.3, 0.3)
	puffs.emission_ring_inner_radius = maxf(reach * 0.18, 0.15)
	puffs.emission_ring_height = 0.05
	puffs.direction = Vector3(1.0, 0.1, 0.0)
	puffs.spread = 180.0
	puffs.flatness = 0.9
	# Out from the middle (a kick of radial push in its first tenth of life, then the
	# floor's drag): v²/(2·damping) ≈ the rest of `reach`; a little stray besides.
	var speed := maxf(reach, 0.05) * 1.9
	puffs.initial_velocity_min = speed * 0.1
	puffs.initial_velocity_max = speed * 0.3
	var kick := Curve.new()
	kick.add_point(Vector2(0.0, 1.0))
	kick.add_point(Vector2(0.1, 0.0))
	puffs.radial_accel_curve = kick
	puffs.radial_accel_min = speed / (0.05 * life) * 0.8
	puffs.radial_accel_max = speed / (0.05 * life)
	puffs.damping_min = speed * 1.1
	puffs.damping_max = speed * 1.4
	puffs.gravity = Vector3(0.0, -0.4, 0.0)
	puffs.angle_max = 180.0
	puffs.angular_velocity_min = -50.0
	puffs.angular_velocity_max = 50.0
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.5))
	grow.add_point(Vector2(1.0, 1.5))
	puffs.scale_amount_curve = grow
	puffs.mesh = ChamberFx._soft_puff(maxf(size, 0.05))
	puffs.material_override = dust_material()
	puffs.color = color
	puffs.color_ramp = ChamberFx._fading(color)
	puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(puffs)
	# Half a puff over the floor: its soft edge (proximity fade) eats one lying lower.
	puffs.position = Vector3(0.0, FLOOR_Y + 0.5 * size, 0.0)
	puffs.emitting = true
	return puffs


## `count` chips of the floor jumping out of it and falling back (`speed` m/s, in a
## cone `life` s long), dark and pale; they shrink to nothing as they land.
static func _chips(holder: Node3D, count: int, speed: float, life: float, size: float) -> CPUParticles3D:
	var chips := CPUParticles3D.new()
	chips.name = "Chips"
	chips.emitting = false
	chips.one_shot = true
	chips.explosiveness = 1.0
	chips.amount = maxi(count, 1)
	chips.lifetime = life
	chips.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	chips.emission_sphere_radius = 0.3
	chips.direction = Vector3.UP
	chips.spread = 70.0
	chips.initial_velocity_min = speed * 0.6
	chips.initial_velocity_max = speed
	chips.gravity = Vector3(0.0, -18.0, 0.0)
	chips.angle_max = 180.0
	chips.angular_velocity_min = -720.0
	chips.angular_velocity_max = 720.0
	chips.scale_amount_min = 0.6 * size
	chips.scale_amount_max = 1.3 * size
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(0.8, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	chips.scale_amount_curve = shrink
	var tones := Gradient.new()
	tones.set_color(0, CHIP_DARK)
	tones.set_color(1, CHIP_PALE)
	chips.color_initial_ramp = tones
	chips.mesh = _chip_box()
	chips.material_override = chip_material()
	chips.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(chips)
	chips.position = Vector3(0.0, FLOOR_Y + 0.1, 0.0)
	chips.emitting = true
	return chips


## The floor cracked in a star round the holder: rays out to RAY_REACH of `radius`, each
## a thick part and a thinner one bent off it, crumbs among them; they lie `stays` s,
## then sink into the floor. Dark (the wall's blow's material, the room's own shader).
static func _cracks(holder: Node3D, radius: float, heavy: bool, stays: float) -> Node3D:
	var mark := Node3D.new()
	mark.name = "Cracks"
	holder.add_child(mark)
	var dark := WALL_SLAM.material()
	var pale := WALL_SLAM.crumb_material()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([snappedf(holder.global_position.x, 0.01), snappedf(holder.global_position.z, 0.01)])
	var rays := RAYS_HEAVY if heavy else RAYS
	var reach := RAY_REACH_HEAVY if heavy else RAY_REACH
	var width := RAY_WIDTH * clampf(radius / BASE_RADIUS, 0.8, 1.4) * (1.25 if heavy else 1.0)
	var turn0 := rng.randf() * TAU
	for index in rays:
		# Uneven: some short, some long; each broken three times, thinner each time.
		var length := radius * lerpf(reach.x, reach.y, pow(rng.randf(), 0.7))
		var angle := turn0 + TAU * (float(index) + rng.randf_range(-0.35, 0.35)) / float(rays)
		var at := Vector3.ZERO
		var shares: Array[float] = [KINK * rng.randf_range(0.7, 1.1), 0.0, 0.0]
		shares[1] = (1.0 - shares[0]) * rng.randf_range(0.45, 0.65)
		shares[2] = 1.0 - shares[0] - shares[1]
		for part in 3:
			var piece := length * shares[part]
			var step := _way(angle) * piece
			_piece(mark, dark, at + step * 0.5, Vector3(width * [1.0, 0.65, 0.4][part], FLAT, piece), angle)
			at += step
			if part == 0 and rng.randf() < 0.55:
				var twig := angle + rng.randf_range(0.55, 1.0) * (1.0 if rng.randf() < 0.5 else -1.0)
				var twig_length := length * rng.randf_range(0.15, 0.28)
				_piece(mark, dark, at + _way(twig) * twig_length * 0.5, Vector3(width * 0.4, FLAT, twig_length), twig)
			angle += rng.randf_range(-0.5, 0.5)
	# The middle broken in: a dark patch where he landed.
	_piece(mark, dark, Vector3.ZERO, Vector3(width * 4.0, FLAT, width * 4.0), turn0)
	for index in CRUMBS:
		var size := rng.randf_range(0.06, 0.13)
		_piece(mark, pale, _way(rng.randf() * TAU) * radius * rng.randf_range(0.15, 0.7), Vector3(size, FLAT * 1.4, size * rng.randf_range(0.6, 1.0)), rng.randf() * TAU)
	var fade := mark.create_tween()
	fade.tween_interval(stays)
	fade.tween_property(mark, ^"position:y", -FLAT * 3.0, SINK_SEC).set_ease(Tween.EASE_IN)
	return mark


## Along the floor, `angle` round up from -Z.
static func _way(angle: float) -> Vector3:
	return Vector3(sin(angle), 0.0, -cos(angle))


## A flat box of `size` on the floor in `mark` at `at`, turned `turn` round up.
static func _piece(mark: Node3D, look: Material, at: Vector3, size: Vector3, turn: float) -> void:
	var piece := MeshInstance3D.new()
	piece.mesh = WALL_SLAM.box()
	piece.material_override = look
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.transform = Transform3D(Basis(Vector3.UP, -turn) * Basis.from_scale(size), Vector3(at.x, size.y * 0.5, at.z))
	mark.add_child(piece)


## The ring's look (once a game): unshaded, its band's picture two-toned across - a
## white crest outside, a grey trail of dust inside (rim_texture()).
static func rim_material() -> StandardMaterial3D:
	if _rim_material == null:
		_rim_material = StandardMaterial3D.new()
		_rim_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_rim_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_rim_material.albedo_texture = rim_texture()
		_rim_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_rim_material.disable_receive_shadows = true
	return _rim_material


static func disc_material() -> StandardMaterial3D:
	if _disc_material == null:
		_disc_material = StandardMaterial3D.new()
		_disc_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_disc_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_disc_material.albedo_texture = ChamberFx._soft()
		_disc_material.albedo_color = Color(FLASH, 0.85)
		_disc_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_disc_material.disable_receive_shadows = true
	return _disc_material


static func dust_material() -> StandardMaterial3D:
	if _dust_material == null:
		_dust_material = ChamberFx._soft_particles()
	return _dust_material


static func chip_material() -> StandardMaterial3D:
	if _chip_material == null:
		_chip_material = StandardMaterial3D.new()
		_chip_material.vertex_color_use_as_albedo = true
		_chip_material.roughness = 0.9
	return _chip_material


## A flat ring of radius 1 lying on the floor, its band RIM_BAND wide; u across the
## band (0 inside, 1 at its outer edge).
static func rim_mesh() -> ArrayMesh:
	if _rim_mesh != null:
		return _rim_mesh
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments := 64
	var inner := 1.0 - RIM_BAND
	for i in segments:
		var a := TAU * float(i) / float(segments)
		var b := TAU * float(i + 1) / float(segments)
		var corners := [
			[Vector3(cos(a) * inner, 0.0, sin(a) * inner), Vector2(0.0, 0.0)],
			[Vector3(cos(a), 0.0, sin(a)), Vector2(1.0, 0.0)],
			[Vector3(cos(b), 0.0, sin(b)), Vector2(1.0, 1.0)],
			[Vector3(cos(b) * inner, 0.0, sin(b) * inner), Vector2(0.0, 1.0)],
		]
		for index: int in [0, 1, 2, 0, 2, 3]:
			tool.set_normal(Vector3.UP)
			tool.set_uv(corners[index][1])
			tool.add_vertex(corners[index][0])
	_rim_mesh = tool.commit()
	return _rim_mesh


## The band's picture: grey dust trailing inside, rising to a white crest at the
## outer edge, soft both ways.
static func rim_texture() -> ImageTexture:
	var width := 64
	var image := Image.create(width, 4, false, Image.FORMAT_RGBA8)
	for x in width:
		var u := (float(x) + 0.5) / float(width)
		var crest := smoothstep(0.5, 0.88, u)
		var alpha := (0.38 + 0.6 * crest) * smoothstep(0.0, 0.4, u) * (1.0 - smoothstep(0.9, 1.0, u))
		var tone := Color(0.3, 0.3, 0.3).lerp(FLASH, crest)
		for y in 4:
			image.set_pixel(x, y, Color(tone, clampf(alpha, 0.0, 1.0)))
	return ImageTexture.create_from_image(image)


static func _disc_quad() -> QuadMesh:
	if _disc_mesh == null:
		_disc_mesh = QuadMesh.new()
		_disc_mesh.size = Vector2.ONE
	return _disc_mesh


static func _chip_box() -> BoxMesh:
	if _chip_mesh == null:
		_chip_mesh = BoxMesh.new()
		_chip_mesh.size = Vector3(0.17, 0.09, 0.14)
	return _chip_mesh
