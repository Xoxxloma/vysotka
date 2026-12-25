## The implants' parts that turn about a point of their own on the bone that holds them (the tuner's steel ears): each
## mesh's skin its own copy, its binds turned - no bone and no node more. No class_name:
## preload("res://art/turning_parts.gd").
extends Node

## Who, a row a part: [the start of its meshes' names, the point it turns about and its axis (the model's rest, +z ahead,
## metres), its turn to each side (degrees), the time there and back (seconds), where in it it starts (0..1)].
const PARTS: Dictionary[String, Array] = {
	"tuner": [
		["FanLeft", Vector3(0.112, 1.668, -0.03), Vector3.UP, 16.0, 5.2, 0.0],
		["FanRight", Vector3(-0.112, 1.668, -0.03), Vector3.UP, 16.0, 3.7, 0.4],
	],
}
## It waits at each side: the wave cut off this many times over its top.
const DWELL := 3.0

## [its row, its skin, its binds as they were made].
var _parts: Array[Array] = []
var _time: float = 0.0


## `model`'s turning parts among `root`'s meshes, a child of `figure`, where PARTS has any.
static func wear(figure: Node3D, root: Node3D, model: String) -> void:
	if not PARTS.has(model):
		return
	var parts := new()
	parts.name = "TurningParts"
	for row: Array in PARTS[model]:
		var prefix: String = row[0]
		for node in root.find_children(prefix + "*", "MeshInstance3D", true, false):
			parts.take(row, node as MeshInstance3D)
	figure.add_child(parts)


## `mesh` turns by `row` from now on.
func take(row: Array, mesh: MeshInstance3D) -> void:
	if mesh.skin == null:
		return
	mesh.skin = mesh.skin.duplicate() as Skin
	var binds: Array[Transform3D] = []
	for i in mesh.skin.get_bind_count():
		binds.append(mesh.skin.get_bind_pose(i))
	_parts.append([row, mesh.skin, binds])


func _process(delta: float) -> void:
	_time += delta
	for part in _parts:
		var row: Array = part[0]
		var skin: Skin = part[1]
		var binds: Array[Transform3D] = part[2]
		var pivot: Vector3 = row[1]
		var axis: Vector3 = row[2]
		var degrees: float = row[3]
		var period: float = row[4]
		var from: float = row[5]
		var share := smoothstep(-1.0, 1.0, sin(TAU * (_time / period + from)) * DWELL) * 2.0 - 1.0
		var turn := Transform3D(Basis(axis, deg_to_rad(degrees * share)), Vector3.ZERO)
		turn.origin = pivot - turn.basis * pivot
		for i in binds.size():
			skin.set_bind_pose(i, binds[i] * turn)
