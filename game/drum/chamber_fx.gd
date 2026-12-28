## Rules §8яб.8, §8яд.5в: the chambers' looks in the art bible's monochrome (TEAL, AMBER only for the old drum's
## traces, preset -1; the glitch's white only in GLITCH_GROUP), each node freeing itself on the tree's clock. Built
## on drum/fx/chamber_blasts_look.gd (the blasts, flash, dust, sparks) over chamber_pieces_look.gd (the pieces).
class_name ChamberFx
extends "res://drum/fx/chamber_blasts_look.gd"

## The glitch's colour under the hero's effects only in this group (checked by the colours test).
const GLITCH_GROUP := &"glitch_fx"
const FLAME_POOL := preload("res://drum/fx/flame_pool.gdshader")
const TEAL := Palette.HERO
const AMBER := Palette.ORANGE
## «Керогаз»'s spilt oil under its flame: dark and neutral (§8яд.5в: no amber
## brown), never a red of danger.
const OIL := Color(0.085, 0.08, 0.075)
const GLITCH := Palette.GLITCH
const SMOKE := Color(0.26, 0.26, 0.28, 0.55)
const GLINT := Color(0.86, 0.87, 0.9, 0.8)
## Lightning: its pieces, how far a piece strays aside, its width; a branch's share.
const BOLT_PIECES := 6
const BOLT_STRAY := 0.32
const BOLT_WIDTH := 0.07
const BRANCH_SHARE := 0.35
## §8яд.5в, the other chambers in the monochrome: «Помеха»'s static
## (cold white), «Таран»'s wet sheen, «Керогаз»'s flame - a white-yellow heat
## with a white core («Панцирь»'s and «Сцепка»'s steel: STEEL).
const STATIC := Color(0.86, 0.87, 0.9)
const WET_SHEEN := Color(0.82, 0.84, 0.87)
const MIST := Color(0.76, 0.78, 0.8, 0.45)
## «Керогаз»'s smoke, a light grey (the room lights the puffs from above: a
## middle grey read as a black blob over the pool).
const FIRE_SMOKE := Color(0.66, 0.66, 0.68, 0.5)
const FLAME_BODY := Color(0.78, 0.72, 0.6)
const FLAME_CORE := Color(1.0, 0.97, 0.9)
## «Разрядник»: its core's width, its glow's.
const DISCHARGE_WIDTH := 0.05
const DISCHARGE_GLOW := 0.18


## Lightning from `from` to `to`: broken pieces straying aside, `branches`
## short ones off it; it fades in `seconds`. `group`: its node and pieces in it.
static func jagged(parent: Node, from: Vector3, to: Vector3, color: Color, seconds: float = 0.2, branches: int = 1, height: float = 1.0, seed_value: int = 0, group: StringName = &"", width: float = BOLT_WIDTH) -> Node3D:
	var holder := _timed(parent, seconds + 0.05, "FxBolt")
	if group != &"":
		holder.add_to_group(group)
	holder.global_position = Vector3.ZERO
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value if seed_value != 0 else hash([from.snappedf(0.01), to.snappedf(0.01)])
	var a := Vector3(from.x, height, from.z)
	var b := Vector3(to.x, height, to.z)
	var material := _unshaded(Color(color.lightened(0.2), color.a))
	var pieces: Array[Transform3D] = []
	var points := _bolt_points(a, b, rng, BOLT_STRAY)
	_line_pieces(pieces, points, width)
	for branch in branches:
		var from_at := points[rng.randi_range(1, maxi(points.size() - 2, 1))]
		var along := b - a
		var side := Vector3(-along.z, 0.0, along.x).normalized() * (1.0 if rng.randf() < 0.5 else -1.0)
		var end := from_at + (along * BRANCH_SHARE * 0.5) + side * along.length() * BRANCH_SHARE * 0.5
		_line_pieces(pieces, _bolt_points(from_at, end, rng, BOLT_STRAY * 0.6), width * 0.6)
	var line := _boxes(pieces, material)
	# One node is sorted by its middle: brought near by half its way it stays over what lies on the floor under its near
	# end, a thin line over the wide glow along it.
	line.sorting_offset = a.distance_to(b) * 0.5 - width
	if group != &"":
		line.add_to_group(group)
	holder.add_child(line)
	_fade(holder, material, seconds)
	return holder


## «Разрядник» (§8яд.5в): a white bolt from `from` to `to` - a thin hot core and a
## wide pale glow along the same broken way, two branches - white sparks bursting
## where it strikes and a short white flash lighting the floor there. `thick`: its widths, its flash and its sparks this
## many times as big.
static func discharge(parent: Node, from: Vector3, to: Vector3, seconds: float, height: float, thick: float = 1.0) -> Node3D:
	var seed_value := hash([from.snappedf(0.01), to.snappedf(0.01)])
	var bolt := jagged(parent, from, to, SPARK, seconds, 2, height, seed_value, &"", DISCHARGE_WIDTH * thick)
	jagged(parent, from, to, Color(STATIC, 0.3), seconds * 0.8, 2, height, seed_value, &"", DISCHARGE_GLOW * thick).name = "FxDischargeGlow"
	var at := Vector3(to.x, height, to.z)
	flash(parent, at - Vector3(0.0, 1.0, 0.0), FLASH_WHITE, 1.6 * thick, 0.12, 3.0)
	sparks_burst(parent, at, roundi(18 * thick), 4.0, 0.4)
	return bolt


static func _bolt_points(a: Vector3, b: Vector3, rng: RandomNumberGenerator, stray: float) -> PackedVector3Array:
	var points := PackedVector3Array([a])
	var along := b - a
	var side := Vector3(-along.z, 0.0, along.x).normalized()
	for index in range(1, BOLT_PIECES):
		var share := float(index) / float(BOLT_PIECES)
		points.append(a + along * share + side * rng.randf_range(-stray, stray) + Vector3.UP * rng.randf_range(-stray, stray) * 0.5)
	points.append(b)
	return points


## The places of the bars, `width` wide, along the broken line of `points`, added to `pieces`.
static func _line_pieces(pieces: Array[Transform3D], points: PackedVector3Array, width: float) -> void:
	for index in range(1, points.size()):
		var a := points[index - 1]
		var b := points[index]
		var length := a.distance_to(b)
		if length < 0.01:
			continue
		var up := Vector3.UP if absf((b - a).normalized().dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
		pieces.append(Transform3D(Basis.looking_at(b - a, up).scaled_local(Vector3(width, width, length)), (a + b) * 0.5))


## «Помеха»: arcs of interference running out along the cone (`half` each side
## of `aim`) to `reach`, one after another - §8яд.5в: cold white, broken (gaps,
## the line jittering as a bad signal does), a faint ghost of each a step behind,
## and white static flickering over the cone. Its arcs are its children "Arc1"...
static func radio_arcs(parent: Node, at: Vector3, aim: Vector3, reach: float, half: float, color: Color = STATIC) -> Node3D:
	var holder := _timed(parent, 0.75, "FxRadio")
	holder.global_position = Vector3(at.x, FLOOR_Y + 0.02, at.z)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([at.snappedf(0.01), aim.snappedf(0.01)])
	var count := 4
	for index in count:
		var radius := reach * float(index + 1) / float(count)
		for ghost in 2:
			var material := _unshaded(Color(color, 0.0))
			var arc := MeshInstance3D.new()
			arc.name = ("Ghost%d" if ghost == 1 else "Arc%d") % (index + 1)
			arc.mesh = _broken_rim(aim, radius - 0.12 * ghost, 0.08 if ghost == 0 else 0.05, half, rng)
			arc.material_override = material
			arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(arc)
			var tween := arc.create_tween()
			tween.tween_interval(0.07 * index + 0.04 * ghost)
			tween.tween_property(material, ^"albedo_color:a", 0.85 if ghost == 0 else 0.35, 0.05)
			tween.tween_property(material, ^"albedo_color:a", 0.0, 0.3)
	holder.add_child(_static(aim, reach, half, rng))
	holder.emit_left = 0.45
	return holder


## The rim of the arc broken: segments dropped and jittered aside.
static func _broken_rim(aim: Vector3, radius: float, width: float, half: float, rng: RandomNumberGenerator) -> ArrayMesh:
	var start := atan2(aim.x, aim.z) - half
	var points := PackedVector3Array()
	var segments := 30
	for index in segments:
		if rng.randf() < 0.28:
			continue
		var a := start + 2.0 * half * float(index) / float(segments)
		var b := start + 2.0 * half * float(index + 1) / float(segments)
		var out := radius + rng.randf_range(-0.09, 0.09)
		var inner := maxf(out - width, 0.0)
		var oa := Vector3(sin(a), 0.0, cos(a))
		var ob := Vector3(sin(b), 0.0, cos(b))
		points.append_array([oa * inner, oa * out, ob * out, oa * inner, ob * out, ob * inner])
	if points.is_empty():
		return _rim(aim, radius, width, half)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## White static over the cone: tiny flecks popping in and out at random points in it.
static func _static(aim: Vector3, reach: float, half: float, rng: RandomNumberGenerator) -> CPUParticles3D:
	var flecks := CPUParticles3D.new()
	flecks.name = "Static"
	var spots := PackedVector3Array()
	var start := atan2(aim.x, aim.z) - half
	for i in 40:
		var angle := start + 2.0 * half * rng.randf()
		var far := reach * sqrt(rng.randf_range(0.05, 1.0))
		spots.append(Vector3(sin(angle), 0.0, cos(angle)) * far + Vector3.UP * rng.randf_range(0.05, 0.6))
	flecks.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	flecks.emission_points = spots
	flecks.amount = 36
	flecks.lifetime = 0.12
	flecks.explosiveness = 0.2
	flecks.gravity = Vector3.ZERO
	flecks.initial_velocity_min = 0.0
	flecks.initial_velocity_max = 0.3
	flecks.scale_amount_min = 0.6
	flecks.scale_amount_max = 1.4
	var fleck := BoxMesh.new()
	fleck.size = Vector3(0.09, 0.02, 0.03)
	flecks.mesh = fleck
	flecks.material_override = _particle_material()
	flecks.color = Color(STATIC, 0.9)
	flecks.emitting = true
	return flecks


## «Таран»: the swing round `aim`, its rim at `reach` - §8яд.5в: a grey-white
## wet sheen (a pale band, a brighter thin edge on it), no amber.
static func swing(parent: Node, at: Vector3, aim: Vector3, reach: float, half: float, color: Color = WET_SHEEN) -> Node3D:
	var holder := _timed(parent, 0.45, "FxSwing")
	holder.global_position = Vector3(at.x, FLOOR_Y + 0.6, at.z)
	var material := _unshaded(Color(color, 0.45))
	var arc := MeshInstance3D.new()
	arc.name = "Sheen"
	arc.mesh = _rim(aim, reach, 0.35, half)
	arc.material_override = material
	arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(arc)
	var edge_material := _unshaded(Color(FLASH_WHITE, 0.85))
	var edge := MeshInstance3D.new()
	edge.name = "Edge"
	edge.mesh = _rim(aim, reach, 0.06, half)
	edge.material_override = edge_material
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(edge)
	_fade(holder, material, 0.35, 0.05)
	_fade(holder, edge_material, 0.3, 0.05)
	return holder


## Splashes off a wet floor: pale drops thrown up along `aim` round `at`, and
## (§8яд.5в) a mist of fine spray drifting and settling after them.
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
	var mist := CPUParticles3D.new()
	mist.name = "Mist"
	mist.one_shot = true
	mist.explosiveness = 0.7
	mist.amount = 10
	mist.lifetime = 0.9
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	mist.emission_sphere_radius = reach * 0.4
	mist.direction = Vector3(aim.x, 0.6, aim.z).normalized()
	mist.spread = 40.0
	mist.initial_velocity_min = 0.6
	mist.initial_velocity_max = 1.4
	mist.damping_min = 0.8
	mist.damping_max = 1.2
	mist.gravity = Vector3(0.0, -0.3, 0.0)
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.6))
	grow.add_point(Vector2(1.0, 1.5))
	mist.scale_amount_curve = grow
	mist.mesh = soft_puff(0.9)
	mist.material_override = soft_smoke()
	mist.color = Color.WHITE
	mist.color_ramp = _fading(MIST)
	holder.add_child(mist)
	mist.emitting = true
	return drops


## «Керогаз»: the flame on noise over its pool of `radius` (FLAME_POOL on a
## square, the shader cuts the disc); fade it by its `fade`.
static func flame_disc(radius: float) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(radius * 2.0, radius * 2.0)
	var material := ShaderMaterial.new()
	material.shader = FLAME_POOL
	# §8яд.5в: a white-yellow heat with a white core - no orange (the shader adds it).
	material.set_shader_parameter(&"flame_color", FLAME_BODY)
	material.set_shader_parameter(&"core_color", FLAME_CORE)
	material.set_shader_parameter(&"scale", maxf(radius, 0.5) * 2.5)
	var disc := MeshInstance3D.new()
	disc.name = "Flame"
	disc.mesh = plane
	disc.material_override = material
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.position = Vector3(0.0, 0.03, 0.0)
	return disc


## «Керогаз»: flames licking up over its pool of `radius` for `seconds` - §8яд.5в:
## white at their root, a white-yellow heat, going grey as they rise into the
## smoke - and grey smoke above, soft, rising and spreading.
static func flames(parent: Node, at: Vector3, radius: float, seconds: float) -> Node3D:
	var holder := _timed(parent, seconds + 1.5, "FxFlames")
	holder.global_position = Vector3(at.x, FLOOR_Y, at.z)
	var fire := _tongues(radius)
	holder.add_child(fire)
	var smoke := _fire_smoke(radius)
	holder.add_child(smoke)
	fire.emitting = true
	smoke.emitting = true
	holder.emit_left = seconds
	return holder


## The flames' tongues over a pool of `radius`: white at their root, a white-yellow heat, grey as they rise.
static func _tongues(radius: float) -> CPUParticles3D:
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
	fire.mesh = _tongue(0.06, 0.55)
	# Heat glows: added to what is under it (the flame's disc, the floor), not laid on.
	fire.material_override = _glow_particles()
	# The ramp is the colour (the particle's colour multiplies it).
	fire.color = Color.WHITE
	var ramp := Gradient.new()
	ramp.set_color(0, Color(FLAME_CORE, 0.45))
	ramp.set_color(1, Color(0.4, 0.4, 0.4, 0.0))
	ramp.add_point(0.35, Color(HEAT, 0.35))
	ramp.add_point(0.7, Color(0.5, 0.48, 0.45, 0.12))
	fire.color_ramp = ramp
	return fire


## The grey smoke over the flames of a pool of `radius`, soft, rising and spreading.
static func _fire_smoke(radius: float) -> CPUParticles3D:
	var smoke := CPUParticles3D.new()
	smoke.name = "Smoke"
	smoke.amount = 20
	smoke.lifetime = 2.0
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	smoke.emission_ring_axis = Vector3.UP
	smoke.emission_ring_radius = radius * 0.7
	# Never on the ring's axis: a puff born there went black (no way round it).
	smoke.emission_ring_inner_radius = 0.2
	smoke.emission_ring_height = 0.2
	smoke.direction = Vector3.UP
	smoke.spread = 18.0
	smoke.initial_velocity_min = 0.7
	smoke.initial_velocity_max = 1.3
	smoke.damping_min = 0.3
	smoke.damping_max = 0.6
	smoke.gravity = Vector3(0.0, 0.3, 0.0)
	smoke.angle_max = 180.0
	smoke.angular_velocity_min = -25.0
	smoke.angular_velocity_max = 25.0
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.5))
	grow.add_point(Vector2(1.0, 1.8))
	smoke.scale_amount_curve = grow
	smoke.mesh = soft_puff(1.1)
	# Its own grey, not the room's light: lit, it read as a black blob over the
	# pool (the room's lamps light little 1-3 m up).
	smoke.material_override = soft_smoke()
	smoke.color = Color.WHITE
	smoke.color_ramp = _fading(FIRE_SMOKE)
	smoke.position.y = 1.0
	return smoke


## «Керогаз»'s canister bursting where it lands (§8яд.5в): thin shards of its tin
## thrown out, falling, bouncing off nothing but spinning down; a gulp of heat
## lighting the floor, white sparks, a grey puff.
static func canister_burst(parent: Node, at: Vector3) -> Node3D:
	var holder := _timed(parent, 1.4, "FxCanister")
	holder.global_position = Vector3(at.x, FLOOR_Y + 0.3, at.z)
	var shards := CPUParticles3D.new()
	shards.name = "Shards"
	shards.one_shot = true
	shards.explosiveness = 1.0
	shards.amount = 12
	shards.lifetime = 1.1
	shards.direction = Vector3.UP
	shards.spread = 70.0
	shards.initial_velocity_min = 2.5
	shards.initial_velocity_max = 5.0
	shards.gravity = Vector3(0.0, -14.0, 0.0)
	shards.angular_velocity_min = -540.0
	shards.angular_velocity_max = 540.0
	shards.scale_amount_min = 0.6
	shards.scale_amount_max = 1.3
	var shard := BoxMesh.new()
	shard.size = Vector3(0.12, 0.015, 0.07)
	shard.material = _steel_material()
	shards.mesh = shard
	holder.add_child(shards)
	shards.emitting = true
	var puff := CPUParticles3D.new()
	puff.name = "Puff"
	puff.one_shot = true
	puff.explosiveness = 0.9
	puff.amount = 6
	puff.lifetime = 0.9
	puff.direction = Vector3.UP
	puff.spread = 60.0
	puff.initial_velocity_min = 0.6
	puff.initial_velocity_max = 1.2
	puff.gravity = Vector3(0.0, 0.3, 0.0)
	puff.mesh = soft_puff(0.8)
	# Its own grey (lit, a puff over the pool read black, as the smoke did).
	puff.material_override = soft_smoke()
	puff.color = Color.WHITE
	puff.color_ramp = _fading(FIRE_SMOKE)
	holder.add_child(puff)
	puff.emitting = true
	flash(parent, at, HEAT, 4.0, 0.2, 4.0)
	sparks_burst(parent, Vector3(at.x, FLOOR_Y + 0.3, at.z), 14, 3.5, 0.45)
	return holder


## A plate of «Панцирь» shattered at `at` (§8яд.5в): steel fragments flying out
## and falling, spinning; white sparks off the blow.
static func shatter(parent: Node, at: Vector3) -> Node3D:
	var holder := _timed(parent, 1.2, "FxShatter")
	holder.global_position = at
	var bits := CPUParticles3D.new()
	bits.name = "Fragments"
	bits.one_shot = true
	bits.explosiveness = 1.0
	bits.amount = 14
	bits.lifetime = 0.9
	bits.direction = Vector3.UP
	bits.spread = 180.0
	bits.initial_velocity_min = 2.0
	bits.initial_velocity_max = 4.5
	bits.gravity = Vector3(0.0, -14.0, 0.0)
	bits.angular_velocity_min = -720.0
	bits.angular_velocity_max = 720.0
	bits.scale_amount_min = 0.5
	bits.scale_amount_max = 1.2
	var bit := BoxMesh.new()
	bit.size = Vector3(0.1, 0.1, 0.03)
	bit.material = _steel_material()
	bits.mesh = bit
	holder.add_child(bits)
	bits.emitting = true
	sparks_burst(parent, at, 16, 4.0, 0.35)
	return holder


## «Панцирь»: steel plates round the hero (§8яд.5в: no amber), as many as the
## blows the casing still takes (Player.get_casing); with each one taken a plate
## shatters (ChamberFx.shatter), all of them with the last.
class Plates:
	extends Node3D

	const RADIUS := 0.85
	const HEIGHT := 1.1
	const TURN := 2.4
	const LEAN := 0.8
	var hero: Hero
	## The plates made: the blows the casing takes as it is put on.
	var count: int = 3
	var _turn: float = 0.0
	var _plates: Array[MeshInstance3D] = []
	## The plates up the last frame (one fewer: one shattered).
	var _up: int = -1
	## The plates shattered so far (tests).
	var shattered: int = 0

	func _ready() -> void:
		name = "FxPlates"
		top_level = true
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		# §8яд.5в: steel, its faint cold sheen (no amber).
		var material := ChamberFx._steel_material()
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
		var left := hero.get_casing()
		# A blow taken: the plates it took shatter where they stand.
		if _up >= 0 and left < _up and get_parent() != null:
			for index in range(maxi(left, 0), mini(_up, _plates.size())):
				if _plates[index].visible:
					ChamberFx.shatter(get_parent(), _plates[index].global_position)
					shattered += 1
		_up = left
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
static func plates(parent: Node, hero: Hero) -> Plates:
	for node in parent.get_children():
		if node is Plates:
			node.queue_free()
	var plates_set := Plates.new()
	plates_set.hero = hero
	plates_set.count = hero.get_casing()
	parent.add_child(plates_set)
	return plates_set
