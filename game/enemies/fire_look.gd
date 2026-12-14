## Task 51.6 (the author on build task-50: «огонь от бомбы дальнобойника крайне
## кривой и нереалистичный, его бы переработать»): how the enemy's fire on the floor
## looks - a FirePuddle's, nothing of its rules (the zone, the ticks, the blow are
## the puddle's). What was wrong with 35.6's look, on its frames: a flat disc of
## sliding noise with a drawn circle round it, pale where the floor is light (it
## was added to the floor), small sprites over it that read as a haze, the whole of
## it pulsing as one lamp and cut off at once when its time ended.
##
## Now, bottom to top:
## - its fuel burning on the floor over the zone's own shape (fx/fuel_fire.gdshader):
##   soot under it, fire boiling over it, a hot front along its edge; the edge
##   ragged inside the zone's last tenth (9 %), never past its outline - where it burns
##   to the eye, it burns;
## - tongues standing over it (fx/flame_tongue.gdshader): cards turned to the
##   camera, their feet inside the zone - a ring by its edge, taller ones nearer the
##   middle, each on its own clock;
## - embers rising, a thin dark smoke over it, its warm light on the floor
##   flickering by two clocks, never one lamp's pulse.
## Its life: the fuel runs out from the centre in SPREAD_SEC with a flare (the
## bottle has just broken), it burns, over its last LOWER_SEC the tongues sink to
## LOW (it is dying - and burns still), then go_out(): the tongues gone in OUT_SEC,
## embers and soot fading for EMBER_SEC, smoke thinning; gone after GONE_SEC.
## Its colours the danger's red-orange; no teal, no violet, no gold.
extends Node3D

const TONGUE := preload("res://enemies/fx/flame_tongue.gdshader")
const FUEL := preload("res://enemies/fx/fuel_fire.gdshader")
## The danger's fire: a hot yellow-orange core, orange, a deep red at its edges.
const CORE := Color(1.0, 0.74, 0.32)
const FIRE := Color(1.0, 0.44, 0.07)
const EDGE := Color(0.82, 0.17, 0.03)
const SOOT := Color(0.05, 0.04, 0.035, 0.82)
const EMBER := Color(1.0, 0.5, 0.1)
## The smoke of burning fuel: dark (a grey one is lost on a light floor), thin.
const SMOKE := Color(0.13, 0.12, 0.12, 0.34)
const LIGHT := Color(1.0, 0.55, 0.2)
const LIGHT_ENERGY := 2.6
const LIGHT_UP := 0.7
## The tongues: rings of [share of the way to the outline, how many at
## REFERENCE_RADIUS, a card's width and height (m) there].
const RINGS: Array[Array] = [[0.66, 8, 1.15, 1.25], [0.4, 5, 1.4, 1.7], [0.0, 1, 1.5, 2.0]]
const REFERENCE_RADIUS := 1.5
## Its life (s).
const SPREAD_SEC := 0.22
const FLARE := 0.45
const FLARE_SEC := 0.6
const LOWER_SEC := 1.0
const LOW := 0.6
const OUT_SEC := 0.4
const EMBER_SEC := 1.3
const GONE_SEC := 2.4
## Its order among what is drawn over the floor (the hero's ring is 10): the fuel
## with the floor's marks (0; a priority of its own hid it behind the floor's
## patches) but after the scorch under it (FUEL_SORT m nearer in the sorting), the
## tongues over it, the smoke and the embers over them.
const FUEL_PRIORITY := 0
const FUEL_SORT := 2.0
const TONGUE_PRIORITY := 1
const SMOKE_PRIORITY := 2

var centre: Vector3 = Vector3.ZERO
var outline: PackedVector3Array = PackedVector3Array()
var radius: float = 1.0
var floor_y: float = 0.03

var _fuel: ShaderMaterial
var _tongue: ShaderMaterial
var _light: OmniLight3D
var _age: float = 0.0
var _left: float = INF
var _out: float = -1.0
var _burn: float = 1.0


## Call before add_child(): the fire over `p_outline` (round `p_centre`, the zone's
## own, in order round it), `p_radius` its reach, lying at `p_floor_y`.
func setup(p_centre: Vector3, p_outline: PackedVector3Array, p_radius: float, p_floor_y: float) -> Node3D:
	centre = Vector3(p_centre.x, 0.0, p_centre.z)
	outline = p_outline
	radius = maxf(p_radius, 0.01)
	floor_y = p_floor_y
	return self


func _ready() -> void:
	name = "FireLook"
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_fuel = ShaderMaterial.new()
	_fuel.shader = FUEL
	_fuel.render_priority = FUEL_PRIORITY
	_tongue = ShaderMaterial.new()
	_tongue.shader = TONGUE
	_tongue.render_priority = TONGUE_PRIORITY
	for material: ShaderMaterial in [_fuel, _tongue]:
		material.set_shader_parameter(&"core_color", CORE)
		material.set_shader_parameter(&"fire_color", FIRE)
		material.set_shader_parameter(&"edge_color", EDGE)
	_fuel.set_shader_parameter(&"soot_color", SOOT)
	if outline.size() >= 3:
		_lay_fuel()
		_stand_tongues()
	_rise_embers()
	_rise_smoke()
	_light = OmniLight3D.new()
	_light.name = "FuelLight"
	_light.light_color = LIGHT
	_light.light_energy = LIGHT_ENERGY
	_light.omni_range = radius * 2.2
	_light.shadow_enabled = false
	_light.position = Vector3(centre.x, floor_y + LIGHT_UP, centre.z)
	add_child(_light)
	_show()


func _process(delta: float) -> void:
	delta *= WorldTime.of(self)  # §8яо.2: the world's step (Четвёртое измерение)
	_age += delta
	if _out >= 0.0:
		_out += delta
		if _out >= GONE_SEC:
			queue_free()
			return
	_show()


## The puddle tells it how long it burns yet: over the last LOWER_SEC it sinks.
func burn_left(seconds: float) -> void:
	_left = seconds


## Its time is over: the tongues go, embers and smoke a moment more, then nothing.
func go_out() -> void:
	if _out >= 0.0:
		return
	_out = 0.0
	for emitter: String in ["Embers", "Smoke"]:
		var particles := get_node_or_null(NodePath(emitter)) as CPUParticles3D
		if particles != null:
			particles.emitting = false


## True from go_out().
func is_out() -> bool:
	return _out >= 0.0


## How high its tongues stand now: 1 burning, more in the flare, LOW as it dies, 0 out.
func burning() -> float:
	return _burn


## Where its tongues stand (their feet, world).
func tongue_feet() -> PackedVector3Array:
	var out := PackedVector3Array()
	for node in get_children():
		if node is MeshInstance3D and String(node.name).begins_with("Tongue"):
			out.append((node as MeshInstance3D).global_position)
	return out


## The materials its look draws with (BottleLook's warm-up keeps their kinds).
func materials() -> Array[Material]:
	return [_fuel, _tongue]


func _show() -> void:
	var spread := smoothstep(0.0, SPREAD_SEC, _age)
	var burn := 1.0 + FLARE * (1.0 - smoothstep(0.05, FLARE_SEC, _age))
	var fade := 1.0
	if _out < 0.0:
		burn *= lerpf(LOW, 1.0, clampf(_left / LOWER_SEC, 0.0, 1.0))
	else:
		burn = LOW * (1.0 - smoothstep(0.0, OUT_SEC, _out))
		fade = 1.0 - smoothstep(EMBER_SEC * 0.35, EMBER_SEC, _out)
	_burn = burn
	_fuel.set_shader_parameter(&"spread", spread)
	_fuel.set_shader_parameter(&"burn", minf(burn / LOW, 1.0) if _out >= 0.0 else 1.0)
	_fuel.set_shader_parameter(&"fade", fade)
	_tongue.set_shader_parameter(&"burn", burn * spread)
	if _light != null:
		# Two clocks that never meet: a fire's flicker, not a lamp's pulse.
		var flicker := 0.8 + 0.13 * sin(_age * 11.3) + 0.07 * sin(_age * 27.1 + 1.7)
		_light.light_energy = LIGHT_ENERGY * flicker * clampf(burn, 0.0, 1.3) * spread
		_light.visible = _light.light_energy > 0.01


## The fuel: a fan over the outline, its UV.y 0 at the centre and 1 on the outline
## (cut by a wall, the outline nearer: the fire ends there too).
func _lay_fuel() -> void:
	var shape := ImmediateMesh.new()
	shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in outline.size():
		var next := outline[(i + 1) % outline.size()]
		for point: Vector3 in [centre, outline[i], next]:
			shape.surface_set_uv(Vector2(0.0, 0.0 if point == centre else 1.0))
			shape.surface_add_vertex(Vector3(point.x, floor_y, point.z))
	shape.surface_end()
	var fuel := MeshInstance3D.new()
	fuel.name = "Fuel"
	fuel.mesh = shape
	fuel.material_override = _fuel
	fuel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fuel.sorting_offset = FUEL_SORT
	add_child(fuel)


## The tongues: RINGS of cards, each a share of the way from the centre to the
## outline at its angle (never past it), by the place's own draw.
func _stand_tongues() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(centre.snappedf(0.01))
	var size := clampf(radius / REFERENCE_RADIUS, 0.6, 1.5)
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	card.center_offset = Vector3(0.0, 0.5, 0.0)
	var index := 0
	for ring: Array in RINGS:
		var count := maxi(roundi(float(ring[1]) * clampf(radius / REFERENCE_RADIUS, 0.7, 1.6)), 1) if float(ring[0]) > 0.0 else 1
		var turn := rng.randf()
		for i in count:
			var angle := TAU * (float(i) + turn + rng.randf_range(-0.25, 0.25)) / float(count)
			var reach := _outline_at(angle) - centre
			var at := centre + reach * float(ring[0]) * rng.randf_range(0.9, 1.06)
			var tongue := MeshInstance3D.new()
			tongue.name = "Tongue%d" % index
			tongue.mesh = card
			tongue.material_override = _tongue
			tongue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tongue.position = Vector3(at.x, floor_y, at.z)
			tongue.scale = Vector3(float(ring[2]) * size * rng.randf_range(0.85, 1.15), float(ring[3]) * size * rng.randf_range(0.85, 1.15), 1.0)
			add_child(tongue)
			index += 1


## The outline's point at `angle` round the centre (its points run by angle).
func _outline_at(angle: float) -> Vector3:
	var best := outline[0]
	var least := INF
	for point in outline:
		var off := absf(angle_difference(atan2(point.z - centre.z, point.x - centre.x), angle))
		# A point cut to the centre has no angle of its own: never the nearest.
		if Vector2(point.x - centre.x, point.z - centre.z).length_squared() > 0.0001 and off < least:
			least = off
			best = point
	return best if least < INF else centre


func _rise_embers() -> void:
	var embers := CPUParticles3D.new()
	embers.name = "Embers"
	embers.emitting = false
	embers.amount = 16
	embers.lifetime = 1.1
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	embers.emission_ring_axis = Vector3.UP
	embers.emission_ring_radius = radius * 0.75
	embers.emission_ring_inner_radius = 0.0
	embers.emission_ring_height = 0.05
	embers.direction = Vector3.UP
	embers.spread = 22.0
	embers.initial_velocity_min = 1.0
	embers.initial_velocity_max = 2.2
	embers.gravity = Vector3(0.0, 0.6, 0.0)
	embers.scale_amount_min = 0.6
	embers.scale_amount_max = 1.2
	embers.mesh = ChamberFx._soft_puff(0.09)
	var material := ChamberFx._soft_smoke()
	material.render_priority = SMOKE_PRIORITY
	embers.material_override = material
	embers.color = Color.WHITE
	var ramp := Gradient.new()
	ramp.set_color(0, Color(CORE, 1.0))
	ramp.set_color(1, Color(EDGE, 0.0))
	ramp.add_point(0.5, Color(EMBER, 0.9))
	embers.color_ramp = ramp
	add_child(embers)
	embers.position = Vector3(centre.x, floor_y + 0.3, centre.z)
	embers.emitting = true


func _rise_smoke() -> void:
	var smoke := CPUParticles3D.new()
	smoke.name = "Smoke"
	smoke.emitting = false
	smoke.amount = 12
	smoke.lifetime = 1.8
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	smoke.emission_ring_axis = Vector3.UP
	smoke.emission_ring_radius = radius * 0.6
	# Never on the ring's axis (ChamberFx.flames: a puff born there went black).
	smoke.emission_ring_inner_radius = 0.2
	smoke.emission_ring_height = 0.2
	smoke.direction = Vector3.UP
	smoke.spread = 16.0
	smoke.initial_velocity_min = 0.8
	smoke.initial_velocity_max = 1.4
	smoke.damping_min = 0.3
	smoke.damping_max = 0.6
	smoke.gravity = Vector3(0.0, 0.3, 0.0)
	smoke.angle_max = 180.0
	smoke.angular_velocity_min = -25.0
	smoke.angular_velocity_max = 25.0
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.45))
	grow.add_point(Vector2(1.0, 1.6))
	smoke.scale_amount_curve = grow
	smoke.mesh = ChamberFx._soft_puff(0.9 * clampf(radius / REFERENCE_RADIUS, 0.7, 1.4))
	var material := ChamberFx._soft_smoke()
	material.render_priority = SMOKE_PRIORITY
	smoke.material_override = material
	smoke.color = Color.WHITE
	var ramp := Gradient.new()
	ramp.set_color(0, Color(SMOKE, 0.0))
	ramp.set_color(1, Color(SMOKE, 0.0))
	ramp.add_point(0.25, SMOKE)
	smoke.color_ramp = ramp
	add_child(smoke)
	smoke.position = Vector3(centre.x, floor_y + 1.1, centre.z)
	smoke.emitting = true
