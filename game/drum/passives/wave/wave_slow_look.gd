## The grey dust that drags at the feet of a body «Импульс» slowed (wave_slow.gd): soft puffs low round it while the
## slow lasts, one cloud a body. No class_name: preload("res://drum/passives/wave/wave_slow_look.gd").
extends RefCounted

const PUFF := Color(0.62, 0.62, 0.62, 0.55)
const NAME := ^"SlowDust"
const AMOUNT := 14
const SIZE := 0.5
const LIFE := 0.7
const HIGH := 0.18
const ROUND := 0.45
## A big body's cloud has at most so many times the puffs.
const WIDEST := 3.0
const WARM_DEPTH := 30.0
const WARM_SEC := 0.3

static var _mesh: QuadMesh
static var _ramp: Gradient
static var _warmed: bool = false


## `wide` - how far from the middle of `body` its feet are (m).
static func at_feet(body: Node3D, seconds: float, wide: float = ROUND) -> void:
	var worn := body.get_node_or_null(NAME)
	if worn != null:
		worn.name = &"SlowDustOver"
		worn.queue_free()
	var puffs := _puffs(maxf(wide, ROUND))
	puffs.name = NAME.get_concatenated_names()
	body.add_child(puffs)
	puffs.position = Vector3.UP * HIGH
	puffs.emitting = true
	var tween := puffs.create_tween()
	tween.tween_callback(puffs.set_emitting.bind(false)).set_delay(maxf(seconds - LIFE, 0.0))
	tween.tween_callback(puffs.queue_free).set_delay(LIFE)


static func _puffs(wide: float) -> CPUParticles3D:
	if _mesh == null:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		material.vertex_color_use_as_albedo = true
		material.albedo_texture = preload("res://drum/reach_fx.gd").dot()
		_mesh = QuadMesh.new()
		_mesh.size = Vector2(SIZE, SIZE)
		_mesh.material = material
		_ramp = Gradient.new()
		_ramp.set_color(0, PUFF)
		_ramp.set_color(1, Color(PUFF, 0.0))
	var puffs := CPUParticles3D.new()
	# Not a puff till it is in its place (a new CPUParticles3D emits from the start).
	puffs.emitting = false
	puffs.amount = roundi(AMOUNT * minf(wide / ROUND, WIDEST))
	puffs.lifetime = LIFE
	puffs.local_coords = false
	puffs.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	puffs.emission_ring_axis = Vector3.UP
	puffs.emission_ring_radius = wide
	puffs.emission_ring_inner_radius = wide - ROUND * 0.6
	puffs.emission_ring_height = 0.05
	puffs.direction = Vector3.UP
	puffs.spread = 60.0
	puffs.initial_velocity_min = 0.1
	puffs.initial_velocity_max = 0.5
	puffs.gravity = Vector3.ZERO
	puffs.scale_amount_min = 0.7
	puffs.scale_amount_max = 1.4
	puffs.mesh = _mesh
	puffs.color_ramp = _ramp
	puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return puffs


## Drawn once a game under the floor.
static func warm(parent: Node) -> void:
	if _warmed or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	_warmed = true
	var holder := Node3D.new()
	holder.position = Vector3.DOWN * WARM_DEPTH
	parent.add_child(holder)
	at_feet(holder, WARM_SEC)
	holder.create_tween().tween_callback(holder.queue_free).set_delay(WARM_SEC + LIFE)
