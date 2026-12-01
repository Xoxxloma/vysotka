## A puff of dust where a body was struck or ran into a wall (the brute's charge,
## D-040): a few soft grey quads that swell, rise a little and fade. No signal
## colour: dust is the room's, not the enemy's.
class_name DustCloud
extends Node3D

const SEC := 0.6
const PUFFS := 5
const START_SIZE := 0.5
const END_SIZE := 1.7
const RISE := 0.5
const SPREAD := 0.35
const ALPHA := 0.7
const COLOR := Color(0.7, 0.68, 0.64)

var _left: float = SEC
var _puffs: Array[MeshInstance3D] = []
var _material: StandardMaterial3D


## A cloud on the floor at `at` (flat), under `parent`; null without a parent.
static func puff(at: Vector3, parent: Node) -> DustCloud:
	if parent == null or not parent.is_inside_tree():
		return null
	var cloud := DustCloud.new()
	cloud.top_level = true
	parent.add_child(cloud)
	cloud.global_position = Vector3(at.x, 0.0, at.z)
	return cloud


func _ready() -> void:
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_material.albedo_color = Color(COLOR, ALPHA)
	for index in PUFFS:
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		var mesh := MeshInstance3D.new()
		mesh.mesh = quad
		mesh.material_override = _material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mesh)
		_puffs.append(mesh)
	_show(0.0)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	_show(1.0 - _left / SEC)


## How far the cloud has gone, 0..1.
func progress() -> float:
	return clampf(1.0 - _left / SEC, 0.0, 1.0)


func _show(done: float) -> void:
	var grown := ease(done, 0.4)
	for index in _puffs.size():
		var angle := TAU * float(index) / float(_puffs.size())
		var size := lerpf(START_SIZE, END_SIZE, grown) * (0.8 + 0.1 * float(index % 3))
		_puffs[index].scale = Vector3.ONE * size
		_puffs[index].position = Vector3(cos(angle) * SPREAD * (1.0 + grown), 0.4 + RISE * grown + 0.12 * float(index % 2), sin(angle) * SPREAD * (1.0 + grown))
	_material.albedo_color.a = ALPHA * (1.0 - done)
