## The dust the beam throws off its line to both sides (rail_push.gd): two rows of soft pale puffs over the floor.
## No class_name: preload("res://drum/passives/rail/rail_push_look.gd").
extends RefCounted

const PUFF := Color(0.86, 0.86, 0.88, 0.5)
const PER_METRE := 3.0
const SIZE := 0.8
const SPEED := 7.0
const LIFE := 0.55
const HIGH := 0.25
const WARM_DEPTH := 30.0

static var _mesh: QuadMesh
static var _material: StandardMaterial3D
static var _ramp: Gradient
static var _warmed: bool = false


static func along(parent: Node, from: Vector3, to: Vector3) -> void:
	var holder := Node3D.new()
	holder.name = "RailDust"
	parent.add_child(holder)
	var way := (to - from).normalized()
	for turn: float in [-1.0, 1.0]:
		var row := _row(from.distance_to(to))
		holder.add_child(row)
		row.global_transform = Transform3D(Basis.looking_at(way, Vector3.UP), (from + to) * 0.5 + Vector3.UP * HIGH)
		row.direction = Vector3(turn, 0.12, 0.0)
		row.emitting = true
	holder.create_tween().tween_callback(holder.queue_free).set_delay(LIFE + 0.1)


## One side's, `length` m long along its Z.
static func _row(length: float) -> CPUParticles3D:
	if _mesh == null:
		_mesh = QuadMesh.new()
		_mesh.size = Vector2(SIZE, SIZE)
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_material.vertex_color_use_as_albedo = true
		_material.albedo_texture = preload("res://drum/reach_fx.gd").dot()
		_ramp = Gradient.new()
		_ramp.set_color(0, PUFF)
		_ramp.set_color(1, Color(PUFF, 0.0))
	var row := CPUParticles3D.new()
	# Not a puff till it is in its place (a new CPUParticles3D emits from the start).
	row.emitting = false
	row.one_shot = true
	row.explosiveness = 0.95
	row.amount = maxi(roundi(length * PER_METRE), 1)
	row.lifetime = LIFE
	row.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	row.emission_box_extents = Vector3(0.15, 0.05, length * 0.5)
	row.spread = 12.0
	row.initial_velocity_min = SPEED * 0.5
	row.initial_velocity_max = SPEED
	row.damping_min = 8.0
	row.damping_max = 10.0
	row.gravity = Vector3(0.0, 0.6, 0.0)
	row.scale_amount_min = 0.6
	row.scale_amount_max = 1.4
	row.mesh = _mesh
	row.material_override = _material
	row.color_ramp = _ramp
	row.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return row


## Drawn once a game under the floor.
static func warm(parent: Node) -> void:
	if _warmed or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	_warmed = true
	along(parent, Vector3(0.0, -WARM_DEPTH, 0.0), Vector3(0.0, -WARM_DEPTH, 1.0))
