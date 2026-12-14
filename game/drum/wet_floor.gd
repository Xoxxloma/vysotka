## Rules §8яб.5 (task 23): «Таран-привод»'s wet floor - the sector of its swing
## wet for `life` seconds: a body flung over it slides farther (its push's
## friction × FRICTION: 0.67, half as far again; Enemy reads friction_scale()).
## The hero is no part of it. Seen as dark water with glints (no blue: the
## hero's teal stays his) - its sector of `radius` and `half_arc` round `aim`.
## Task 58 (a strong strike as often as it goes, its sweeps one over another): the
## water does not darken where wet floors lie over each other - a new one's look
## takes over from any older one lying round about the same spot (SAME_SPOT of its
## radius; the older still wets its floor, only unseen). The two materials are kept
## for the game, an instance fading by its transparency; drawn once by warm().
class_name WetFloor
extends Node3D

const GROUP := &"wet_floors"
const FRICTION := 0.67
const COLOR_WATER := Color(0.08, 0.085, 0.09, 0.55)
const COLOR_GLINT := Color(0.82, 0.83, 0.85, 0.5)
const FADE_SEC := 0.6
const FLOOR_Y := 0.03
const SEGMENTS := 24
## A newer wet floor whose centre is within this share of the radius of an older
## one's hides the older's look.
const SAME_SPOT := 0.6
## How fast a hidden one's look goes (s).
const HIDE_SEC := 0.15

var centre: Vector3 = Vector3.ZERO
var aim: Vector3 = Vector3.FORWARD
var radius: float = 4.0
var half_arc: float = deg_to_rad(70.0)
var life: float = 5.0
var friction: float = FRICTION
var _left: float = 0.0
var _hidden: bool = false
var _seen: float = 1.0
var _water_node: MeshInstance3D
var _glint_node: MeshInstance3D

static var _water_look: StandardMaterial3D
static var _glint_look: StandardMaterial3D
static var _warmed: bool = false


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
	_water_node = _part("Water", _sector(radius, 0.0), water_material())
	_glint_node = _part("Glint", _sector(radius, radius - 0.08), glint_material())
	_glint_node.position.y = 0.005
	# The older ones round about this spot: their look gives way to this one's.
	for node in get_tree().get_nodes_in_group(GROUP):
		var older := node as WetFloor
		if older != null and older != self and not older.is_queued_for_deletion() and older.is_look_shown():
			if Enemy.flat_distance(older.centre, centre) <= older.radius * SAME_SPOT:
				older.hide_look()
	_show(1.0)


## The water's look (dark, glossy), kept for the game.
static func water_material() -> StandardMaterial3D:
	if _water_look == null:
		_water_look = StandardMaterial3D.new()
		_water_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_water_look.albedo_color = COLOR_WATER
		_water_look.roughness = 0.02
		_water_look.metallic = 0.3
		_water_look.metallic_specular = 0.8
		_water_look.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _water_look


## Its rim's glint, kept for the game.
static func glint_material() -> StandardMaterial3D:
	if _glint_look == null:
		_glint_look = StandardMaterial3D.new()
		_glint_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glint_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glint_look.albedo_color = COLOR_GLINT
		_glint_look.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _glint_look


func _part(part_name: String, mesh: ArrayMesh, material: StandardMaterial3D) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	part.mesh = mesh
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part


## True while its look is seen (not given way to a newer one).
func is_look_shown() -> bool:
	return not _hidden


## Its look gives way to a newer one's lying over it (its floor stays wet).
func hide_look() -> void:
	_hidden = true


## How much of it is seen, 0..1 (its parts' transparency).
func seen() -> float:
	return _seen


func _show(share: float) -> void:
	_seen = clampf(share, 0.0, 1.0)
	for part: GeometryInstance3D in [_water_node, _glint_node]:
		if part != null:
			part.transparency = 1.0 - _seen


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	var share := clampf(_left / FADE_SEC, 0.0, 1.0)
	if _hidden:
		share = minf(share, maxf(_seen - delta / HIDE_SEC, 0.0))
	if not is_equal_approx(share, _seen):
		_show(share)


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


## Engineering §7 (task 58: the first sweep of a fight cost a 36 ms frame in a window):
## its two materials drawn once a game, half seen as when fading, under the floor at
## `at` under `parent` (a fighting room's build: RunDirector's warm-up).
static func warm(parent: Node, at: Vector3) -> void:
	if _warmed or parent == null or not parent.is_inside_tree():
		return
	_warmed = true
	var wet := WetFloor.new().setup(at + Vector3(0.0, -4.0, 0.0), Vector3.FORWARD, 0.3, 90.0, 0.2)
	parent.add_child(wet)
	# Seen only: it wets nobody's floor.
	wet.remove_from_group(GROUP)
	wet.global_position = at + Vector3(0.0, -4.0, 0.0)
	wet._show(0.5)
