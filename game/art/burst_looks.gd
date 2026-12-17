## Task 71 (the author on the blasts: «визуально это сейчас просто круг»; 70.4 did the
## dash's two): the looks of three more blasts that were ModuleEffects.wave_at's flat
## ring in the hero's teal.
##
##   «Манекен», level 3 (decoy()) - the projection bursts as it goes: a white flash in
##     the air and on the floor, the air bent, a ring of dust running out to the
##     radius, its shards (grey chips) thrown up and falling, floor dust;
##   «Картечь» (buckshot()) - the blow round the hero: a hard white flash, a fast ring
##     of dust, white-hot pellets flying out flat to the radius and greying, dark pock
##     marks where they strike the floor (most of the way out), dust;
##   «Шёпот», level 3 (whisper()) - a phantom bursts: a white flash, a white ring, the
##     air bent, white static flecks popping over its circle (a phantom is the hero's
##     psychosis: the art bible's white noise is its own), no dust - nothing of it is
##     made of the floor.
##
## Art bible §2: no signal colour but the phantom's static - white light, grey dust,
## dark pocks (the hero's teal stays on him, red is the enemies'). Everything scales
## with the radius given. Engineering §7: the pieces are dash_blast_look's (one static
## material of each kind); the pellets' material is one more, static; warm() draws all
## once under the floor. No class_name: preload("res://art/burst_looks.gd").
extends RefCounted

const DASH := preload("res://art/dash_blast_look.gd")
const WALL_SLAM := preload("res://art/wall_slam_look.gd")
const DECOY_NAME := "FxDecoyBurst"
const BUCKSHOT_NAME := "FxBuckshot"
const WHISPER_NAME := "FxWhisperBurst"
## The flashes: (energy, s, reach over the radius); the floor's disc over the radius.
const DECOY_LIGHT := Vector3(4.0, 0.14, 2.0)
const BUCKSHOT_LIGHT := Vector3(5.5, 0.1, 2.2)
const WHISPER_LIGHT := Vector3(3.5, 0.12, 2.0)
const DECOY_DISC := 0.6
const BUCKSHOT_DISC := 0.5
const WHISPER_DISC := 0.55
## The rings: run (s), fade (s), the share of the radius they start from.
const DECOY_RIM := Vector3(0.22, 0.38, 0.2)
const BUCKSHOT_RIM := Vector3(0.16, 0.3, 0.15)
const WHISPER_RIM := Vector3(0.2, 0.34, 0.2)
## The pellets: how many, their flight (s) out to the radius, at what height (m).
const PELLETS := 28
const PELLET_SEC := 0.18
const PELLET_Y := 0.45
const PELLET_HOT := Color(1.0, 0.97, 0.9, 1.0)
const PELLET_COLD := Color(0.55, 0.55, 0.56, 0.0)
## Pock marks: how many, out over this share of the radius, their size (m), how long
## they lie before sinking.
const POCKS := 14
const POCK_REACH := Vector2(0.5, 0.95)
const POCK_SIZE := Vector2(0.07, 0.13)
const POCK_SEC := 1.0
## Static flecks over the phantom's circle, how long they pop.
const STATIC_SEC := 0.4
const STATIC_FLECKS := 64
const STATIC_SCALE := Vector2(1.3, 2.6)
const SHAKES := {DECOY_NAME: 0.12, BUCKSHOT_NAME: 0.14, WHISPER_NAME: 0.08}
const WARM_DEPTH := 4.0
const WARM_SEC := 0.3

static var _pellet_material: StandardMaterial3D
static var _pellet_mesh: BoxMesh
static var _warmed := false


## «Манекен»'s burst at `at` (the floor's point) out to `radius`, under `parent`.
static func decoy(parent: Node, at: Vector3, radius: float) -> Node3D:
	var holder := _holder(parent, at, 1.4, DECOY_NAME)
	if holder == null:
		return null
	var r := maxf(radius, 0.1)
	var k := r / DASH.BASE_RADIUS
	DASH._light(holder, DECOY_LIGHT, r)
	DASH._disc(holder, r * DECOY_DISC)
	DASH._rim(holder, r, DECOY_RIM.x, DECOY_RIM.y, DECOY_RIM.z)
	ChamberFx.shock(holder, holder.global_position, r)
	DASH._dust(holder, "Dust", DASH.DUST_LIGHT, 16, r * 0.85, 0.8, 1.1 * k)
	DASH._chips(holder, 14, 5.0 * sqrt(k), 0.7, 1.1)
	Events.camera_shake_requested.emit(SHAKES[DECOY_NAME])
	return holder


## «Картечь»'s blow round the hero at `at` out to `radius`.
static func buckshot(parent: Node, at: Vector3, radius: float) -> Node3D:
	var holder := _holder(parent, at, POCK_SEC + DASH.SINK_SEC + 0.2, BUCKSHOT_NAME)
	if holder == null:
		return null
	var r := maxf(radius, 0.1)
	var k := r / DASH.BASE_RADIUS
	DASH._light(holder, BUCKSHOT_LIGHT, r)
	DASH._disc(holder, r * BUCKSHOT_DISC)
	DASH._rim(holder, r, BUCKSHOT_RIM.x, BUCKSHOT_RIM.y, BUCKSHOT_RIM.z)
	_pellets(holder, r, PELLETS)
	_pocks(holder, r)
	DASH._dust(holder, "Dust", DASH.DUST_LIGHT, 18, r * 0.8, 0.7, 1.0 * k)
	DASH._dust(holder, "DustDark", DASH.DUST_DARK, 10, r * 0.6, 0.8, 0.9 * k)
	Events.camera_shake_requested.emit(SHAKES[BUCKSHOT_NAME])
	return holder


## «Шёпот»'s phantom bursting at `at` out to `radius`.
static func whisper(parent: Node, at: Vector3, radius: float) -> Node3D:
	var holder := _holder(parent, at, 0.9, WHISPER_NAME)
	if holder == null:
		return null
	var r := maxf(radius, 0.1)
	DASH._light(holder, WHISPER_LIGHT, r)
	DASH._disc(holder, r * WHISPER_DISC)
	DASH._rim(holder, r, WHISPER_RIM.x, WHISPER_RIM.y, WHISPER_RIM.z)
	ChamberFx.shock(holder, holder.global_position, r)
	_static(holder, r)
	Events.camera_shake_requested.emit(SHAKES[WHISPER_NAME])
	return holder


## Every kind of the three drawn once under the floor below `at`, clear, gone in
## WARM_SEC (engineering §7): the dash blasts' kinds, the pellets, the static. Once a game.
static func warm(parent: Node, at: Vector3) -> void:
	if not DASH._can(parent):
		return
	DASH.warm(parent, at)
	if _warmed:
		return
	_warmed = true
	var holder := ChamberFx._timed(parent, WARM_SEC, "BurstWarmup")
	holder.global_position = Vector3(at.x, -WARM_DEPTH, at.z)
	_pellets(holder, 0.1, 1).color = Color(PELLET_HOT, 0.0)
	_static(holder, 0.1)


static func _holder(parent: Node, at: Vector3, seconds: float, node_name: String) -> Node3D:
	if not DASH._can(parent):
		return null
	var holder := ChamberFx._timed(parent, seconds, node_name)
	holder.global_position = Vector3(at.x, 0.0, at.z)
	return holder


## `count` white-hot pellets flying out flat from the middle to `radius` in
## PELLET_SEC, greying as they go (streaks along their flight).
static func _pellets(holder: Node3D, radius: float, count: int) -> CPUParticles3D:
	var pellets := CPUParticles3D.new()
	pellets.name = "Pellets"
	pellets.emitting = false
	pellets.one_shot = true
	pellets.explosiveness = 1.0
	pellets.amount = maxi(count, 1)
	pellets.lifetime = PELLET_SEC
	pellets.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	pellets.emission_ring_axis = Vector3.UP
	pellets.emission_ring_radius = 0.35
	pellets.emission_ring_inner_radius = 0.25
	pellets.emission_ring_height = 0.1
	pellets.direction = Vector3(1.0, 0.0, 0.0)
	pellets.spread = 180.0
	pellets.flatness = 1.0
	# From the ring at 0.3 m out to the radius within the flight.
	var speed := maxf(radius - 0.3, 0.05) / PELLET_SEC
	pellets.initial_velocity_min = speed * 0.85
	pellets.initial_velocity_max = speed
	pellets.gravity = Vector3.ZERO
	pellets.particle_flag_align_y = true
	pellets.mesh = pellet_mesh()
	pellets.material_override = pellet_material()
	pellets.color = PELLET_HOT
	var ramp := Gradient.new()
	ramp.set_color(0, PELLET_HOT)
	ramp.set_color(1, PELLET_COLD)
	pellets.color_ramp = ramp
	pellets.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(pellets)
	pellets.position = Vector3(0.0, PELLET_Y, 0.0)
	pellets.emitting = true
	return pellets


## Dark pock marks where the pellets strike the floor: POCKS of them out over
## POCK_REACH of `radius`; they lie POCK_SEC, then sink (the wall's blow's dark).
static func _pocks(holder: Node3D, radius: float) -> Node3D:
	var mark := Node3D.new()
	mark.name = "Pocks"
	holder.add_child(mark)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([snappedf(holder.global_position.x, 0.01), snappedf(holder.global_position.z, 0.01)])
	var dark := WALL_SLAM.material()
	for index in POCKS:
		var angle := TAU * (float(index) + rng.randf_range(-0.4, 0.4)) / float(POCKS)
		var far := radius * rng.randf_range(POCK_REACH.x, POCK_REACH.y)
		var size := rng.randf_range(POCK_SIZE.x, POCK_SIZE.y)
		DASH._piece(mark, dark, DASH._way(angle) * far, Vector3(size, DASH.FLAT, size * rng.randf_range(0.6, 1.4)), angle)
	var fade := mark.create_tween()
	fade.tween_interval(POCK_SEC)
	fade.tween_property(mark, ^"position:y", -DASH.FLAT * 3.0, DASH.SINK_SEC).set_ease(Tween.EASE_IN)
	return mark


## White static popping over the circle of `radius` for STATIC_SEC.
static func _static(holder: Node3D, radius: float) -> CPUParticles3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([snappedf(holder.global_position.x, 0.01), snappedf(holder.global_position.z, 0.01)])
	var flecks := ChamberFx._static(Vector3.FORWARD, radius, PI, rng)
	# Denser and coarser than the radio's arcs' (a small blast must read at a glance).
	flecks.amount = STATIC_FLECKS
	flecks.scale_amount_min = STATIC_SCALE.x
	flecks.scale_amount_max = STATIC_SCALE.y
	holder.add_child(flecks)
	(holder as ChamberFx.Timed).emit_left = STATIC_SEC
	return flecks


## The pellets' look (once a game): unshaded, their colour the particle's.
static func pellet_material() -> StandardMaterial3D:
	if _pellet_material == null:
		_pellet_material = StandardMaterial3D.new()
		_pellet_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_pellet_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pellet_material.vertex_color_use_as_albedo = true
		_pellet_material.disable_receive_shadows = true
	return _pellet_material


static func pellet_mesh() -> BoxMesh:
	if _pellet_mesh == null:
		_pellet_mesh = BoxMesh.new()
		_pellet_mesh.size = Vector3(0.035, 0.32, 0.035)
	return _pellet_mesh
