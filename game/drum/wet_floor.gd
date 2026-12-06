## Rules §8яб.5 (task 23): «Таран-привод»'s wet floor - the sector of its swing
## wet for `life` seconds: a body flung over it slides farther (its push's
## friction × FRICTION: 0.67, half as far again; Enemy reads friction_scale()).
## The hero is no part of it. Seen as dark water with glints (no blue: the
## hero's teal stays his) - its sector of `radius` and `half_arc` round `aim`.
class_name WetFloor
extends Node3D

const GROUP := &"wet_floors"
const FRICTION := 0.67
const COLOR_WATER := Color(0.08, 0.085, 0.09, 0.55)
const COLOR_GLINT := Color(0.82, 0.83, 0.85, 0.5)
const FADE_SEC := 0.6
const FLOOR_Y := 0.03
const SEGMENTS := 24

var centre: Vector3 = Vector3.ZERO
var aim: Vector3 = Vector3.FORWARD
var radius: float = 4.0
var half_arc: float = deg_to_rad(70.0)
var life: float = 5.0
var friction: float = FRICTION
var _left: float = 0.0
var _material: StandardMaterial3D
var _glint: StandardMaterial3D


## Call before add_child(): the sector at `p_centre` round `p_aim`.
func setup(p_centre: Vector3, p_aim: Vector3, p_radius: float, arc_deg: float, seconds: float, p_friction: float = FRICTION) -> WetFloor:
	centre = Vector3(p_centre.x, 0.0, p_centre.z)
	var flat := Vector3(p_aim.x, 0.0, p_aim.z)
	aim = flat.normalized() if flat.length() > 0.001 else Vector3.FORWARD
	radius = p_radius
	half_arc = deg_to_rad(arc_deg) * 0.5
	life = seconds
	friction = p_friction
	_left = seconds
	return self


## The friction share of a push at `point`: `friction` on a wet floor, else 1.
static func friction_scale(tree: SceneTree, point: Vector3) -> float:
	if tree == null:
		return 1.0
	var least := 1.0
	for node in tree.get_nodes_in_group(GROUP):
		var wet := node as WetFloor
		if wet != null and not wet.is_queued_for_deletion() and wet.covers(point):
			least = minf(least, wet.friction)
	return least


## True when `point` (any height) is on its sector.
func covers(point: Vector3) -> bool:
	var offset := Vector3(point.x - centre.x, 0.0, point.z - centre.z)
	if offset.length() > radius:
		return false
	if offset.length() < 0.05:
		return true
	return aim.angle_to(offset.normalized()) <= half_arc


func time_left() -> float:
	return _left


func _ready() -> void:
	name = "WetFloor"
	add_to_group(GROUP)
	top_level = true
	global_position = Vector3(centre.x, FLOOR_Y, centre.z)
	_material = StandardMaterial3D.new()
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.albedo_color = COLOR_WATER
	_material.roughness = 0.02
	_material.metallic = 0.3
	_material.metallic_specular = 0.8
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var water := MeshInstance3D.new()
	water.name = "Water"
	water.mesh = _sector(radius, 0.0)
	water.material_override = _material
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	_glint = StandardMaterial3D.new()
	_glint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glint.albedo_color = COLOR_GLINT
	_glint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var glint := MeshInstance3D.new()
	glint.name = "Glint"
	glint.mesh = _sector(radius, radius - 0.08)
	glint.material_override = _glint
	glint.position.y = 0.005
	glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glint)


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	if _left < FADE_SEC:
		var share := _left / FADE_SEC
		_material.albedo_color.a = COLOR_WATER.a * share
		_glint.albedo_color.a = COLOR_GLINT.a * share


## The sector (or its rim from `inner`) as triangles on the floor.
func _sector(outer: float, inner: float) -> ArrayMesh:
	var start := atan2(aim.x, aim.z) - half_arc
	var points := PackedVector3Array()
	for index in SEGMENTS:
		var a := start + 2.0 * half_arc * float(index) / float(SEGMENTS)
		var b := start + 2.0 * half_arc * float(index + 1) / float(SEGMENTS)
		var oa := Vector3(sin(a), 0.0, cos(a))
		var ob := Vector3(sin(b), 0.0, cos(b))
		if inner <= 0.0:
			points.append_array([Vector3.ZERO, oa * outer, ob * outer])
		else:
			points.append_array([oa * inner, oa * outer, ob * outer, oa * inner, ob * outer, ob * inner])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var normals := PackedVector3Array()
	normals.resize(points.size())
	normals.fill(Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
