## A puddle the Triple-Faced left (rules §7а): her cleaner's water, her cook's
## boiling water (task 7). One that burns (burns()) hurts the hero standing in
## it every so often and steams (§7а.2: steam and bubbling, not red; red is for
## what is about to strike). The colour of dull water: no signal colour (§10.8).
class_name WaterPuddle
extends Node3D

const GROUP := &"water_puddles"
const FLOOR_Y := 0.025
const COLOR_WATER := Color(0.3, 0.34, 0.38, 0.6)
## Boiling: paler water, and the steam off it.
const COLOR_BOIL := Color(0.62, 0.62, 0.6, 0.6)
const COLOR_STEAM := Color(0.88, 0.89, 0.9, 0.6)

var centre: Vector3 = Vector3.ZERO
var radius: float = 2.0
var source: Node

var _left: float = 0.0
## A burning one: its damage, how often, its tag (0: it hurts nobody).
var _damage: float = 0.0
var _every: float = 0.5
var _tag: StringName = &""
var _next: float = 0.0


## Call before add_child(): a puddle of `p_radius` at `p_centre` for `seconds`.
func setup(p_source: Node, p_centre: Vector3, p_radius: float, seconds: float) -> WaterPuddle:
	source = p_source
	centre = Vector3(p_centre.x, 0.0, p_centre.z)
	radius = p_radius
	_left = seconds
	return self


## Call before add_child(): it burns the hero standing in it, `damage` every
## `every` seconds, tagged `tag`.
func burns(damage: float, every: float, tag: StringName) -> WaterPuddle:
	_damage = damage
	_every = maxf(every, 0.05)
	_tag = tag
	return self


func _ready() -> void:
	name = "WaterPuddle"
	add_to_group(GROUP)
	top_level = true
	global_position = Vector3(centre.x, FLOOR_Y, centre.z)
	var water := StandardMaterial3D.new()
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.albedo_color = COLOR_BOIL if _damage > 0.0 else COLOR_WATER
	water.roughness = 0.05
	water.metallic_specular = 0.8
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.01
	disc.radial_segments = 32
	disc.material = water
	var mesh := MeshInstance3D.new()
	mesh.name = "Water"
	mesh.mesh = disc
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	if _damage > 0.0:
		add_child(_steam())


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	if _damage <= 0.0:
		return
	_next -= delta
	if _next > 0.0:
		return
	var burnt := false
	for hurtbox in _hurtboxes_in():
		var to := Vector3(hurtbox.global_position.x - centre.x, 0.0, hurtbox.global_position.z - centre.z)
		hurtbox.take_hit(HitInfo.make(_damage, HitInfo.KIND_AREA, source if is_instance_valid(source) else self, to.normalized() if to.length() > 0.01 else Vector3.FORWARD, 0.0, _tag))
		burnt = true
	if burnt:
		_next = _every


## The hero's hurtboxes standing in it.
func _hurtboxes_in() -> Array[Hurtbox]:
	var out: Array[Hurtbox] = []
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 2.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, Vector3(centre.x, 1.0, centre.z))
	query.collision_mask = Layers.PLAYER_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 4):
		var collider: Variant = result.get("collider")
		if collider is Hurtbox:
			out.append(collider as Hurtbox)
	return out


## The steam and the bubbles off boiling water: pale puffs rising from all of it.
func _steam() -> CPUParticles3D:
	var puff := SphereMesh.new()
	puff.radius = 0.14
	puff.height = 0.2
	puff.radial_segments = 8
	puff.rings = 4
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	white.vertex_color_use_as_albedo = true
	puff.material = white
	var steam := CPUParticles3D.new()
	steam.name = "Steam"
	steam.mesh = puff
	steam.amount = 14
	steam.lifetime = 0.9
	# Born just over the water, in a flat layer: none under its surface.
	steam.position = Vector3(0.0, 0.15, 0.0)
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	steam.emission_box_extents = Vector3(radius * 0.6, 0.02, radius * 0.6)
	steam.direction = Vector3.UP
	steam.spread = 15.0
	steam.gravity = Vector3(0.0, 0.6, 0.0)
	steam.initial_velocity_min = 0.4
	steam.initial_velocity_max = 0.9
	steam.scale_amount_min = 0.7
	steam.scale_amount_max = 1.5
	var fade := Gradient.new()
	fade.set_color(0, COLOR_STEAM)
	fade.set_color(1, Color(COLOR_STEAM, 0.0))
	steam.color_ramp = fade
	steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return steam


## Seconds it stays.
func left() -> float:
	return maxf(_left, 0.0)


## True when `point` (any height) stands in it.
func holds(point: Vector3) -> bool:
	return Vector2(point.x - centre.x, point.z - centre.z).length() <= radius


## The puddles of the scene `node` is in, not going.
static func all(node: Node) -> Array[WaterPuddle]:
	var out: Array[WaterPuddle] = []
	if node == null or not node.is_inside_tree():
		return out
	for found in node.get_tree().get_nodes_in_group(GROUP):
		if found is WaterPuddle and not found.is_queued_for_deletion():
			out.append(found as WaterPuddle)
	return out
