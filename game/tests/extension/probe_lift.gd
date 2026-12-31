## The stand-in lift of the extension probe «a tier's own lift» (test_extension_lift.gd): a plain rim, a sign that
## notes what it is told, a box for a cabin, a dull light of its own.
extends LiftLook

const RIM := "ProbeRim"
const SIGN := "ProbeSign"
const BODY := "ProbeCabin"
const FLOOR := 0.3
const LIGHT := Color(0.5, 0.5, 0.45)


## The landing: every `along` it was told, whether the last was up, how often it was let calm.
class Sign extends Node3D:
	var said: Array[float] = []
	var up: bool = false
	var calmed: int = 0


func rim(edge: Node3D, hole: Rect2, _top: float, open: Array[Vector2], railings: bool) -> void:
	var node := Node3D.new()
	node.name = RIM
	node.set_meta(&"hole", hole)
	node.set_meta(&"open", open.size())
	node.set_meta(&"railings", railings)
	edge.add_child(node)


func landing(_layout: RoomLayout, _hole: Rect2, _top: float, _open: Array[Vector2]) -> Node3D:
	var made := Sign.new()
	made.name = SIGN
	return made


func tell(at: Node3D, along: float, up: bool) -> void:
	(at as Sign).said.append(along)
	(at as Sign).up = up


func calm(at: Node3D) -> void:
	(at as Sign).calmed += 1


func cabin(size: Vector2) -> Node3D:
	var root := Node3D.new()
	root.name = BODY
	var box := BoxMesh.new()
	box.size = Vector3(size.x * 0.8, 1.0, size.y * 0.8)
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	root.add_child(mesh)
	return root


func cabin_floor(_made: Node3D) -> float:
	return FLOOR


func light() -> Color:
	return LIGHT
