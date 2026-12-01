## A puddle the Triple-Faced's cleaner spilt (rules §7а: 3-4 of 2 m for 12 s).
## It hurts nobody by itself; her blow on the switchboard sends the current
## through every puddle (Boss._shock) onto whoever stands in one. The colour of
## dull water: no signal colour (§10.8).
class_name WaterPuddle
extends Node3D

const GROUP := &"water_puddles"
const FLOOR_Y := 0.025
const COLOR_WATER := Color(0.3, 0.34, 0.38, 0.6)

var centre: Vector3 = Vector3.ZERO
var radius: float = 2.0
var source: Node

var _left: float = 0.0


## Call before add_child(): a puddle of `p_radius` at `p_centre` for `seconds`.
func setup(p_source: Node, p_centre: Vector3, p_radius: float, seconds: float) -> WaterPuddle:
	source = p_source
	centre = Vector3(p_centre.x, 0.0, p_centre.z)
	radius = p_radius
	_left = seconds
	return self


func _ready() -> void:
	name = "WaterPuddle"
	add_to_group(GROUP)
	top_level = true
	global_position = Vector3(centre.x, FLOOR_Y, centre.z)
	var water := StandardMaterial3D.new()
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.albedo_color = COLOR_WATER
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


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()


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
