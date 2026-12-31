## A lift's floor indicator over its doors: a half disc with the floors' marks and an arrow that crawls from one end
## to the other as the cabin goes by, its middle this floor. Its face lights evenly while a lift is near - no blinking
## lamp. The state of one landing (LiftLook keeps none). No class_name: preload it.
extends Node3D

## How far the arrow leans off the vertical at either end (rad), and over which share of the way it leaves the place
## it stood at.
const LEAN := 1.25
const SETTLE := 0.15
const ARROW := "Arrow"
const MARKS := 7
const SEGMENTS := 20
const COLOR_FACE := Color(0.62, 0.6, 0.55)
const COLOR_DARK := Color(0.1, 0.09, 0.08)
const FACE_LIGHT := 0.75
## With no lift near: just enough to make the marks out on a dark wall.
const FACE_IDLE := 0.1
## The parts one before another from the wall (m): the face, the marks, the arrow.
const LAYER := 0.012

var _arrow: Node3D
var _face: StandardMaterial3D
## Where the arrow stands between the passes: -1 the lowest floor, 1 the highest.
var _rest: float = -1.0
var _at: float = -1.0


## Its half disc `radius` metres, its rim and hub of `metal`, its face lit in `light`; its own 0 the arrow's hub, +Z
## out of the wall.
func setup(radius: float, metal: Material, light: Color) -> Node3D:
	_face = StandardMaterial3D.new()
	_face.albedo_color = COLOR_FACE
	_face.roughness = 0.5
	_face.emission_enabled = true
	_face.emission = light
	_face.emission_energy_multiplier = FACE_IDLE
	var disc := MeshInstance3D.new()
	disc.name = "Face"
	disc.mesh = _half_disc(radius)
	disc.material_override = _face
	add_child(disc)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = COLOR_DARK
	dark.roughness = 0.6
	var box := BoxMesh.new()
	var parts := ScaffoldLook.Parts.new()
	var step := PI / SEGMENTS
	for i in SEGMENTS:
		var turn := Basis(Vector3.BACK, (float(i) + 0.5) * step)
		parts.add(box, Transform3D(turn.scaled_local(Vector3(0.05, radius * step * 1.1, 0.05)), turn * Vector3(radius, 0.0, 0.0)), metal)
	parts.add(box, Transform3D(Basis.from_scale(Vector3(radius * 2.0 + 0.05, 0.05, 0.05)), Vector3.ZERO), metal)
	for i in MARKS:
		var turn := Basis(Vector3.BACK, lerpf(-LEAN, LEAN, float(i) / (MARKS - 1)))
		parts.add(box, Transform3D(turn.scaled_local(Vector3(0.018, radius * 0.18, 0.008)), turn * Vector3(0.0, radius * 0.84, LAYER)), dark)
	parts.commit(self)
	_arrow = Node3D.new()
	_arrow.name = ARROW
	_arrow.position.z = LAYER * 2.0
	var hand := MeshInstance3D.new()
	var blade := BoxMesh.new()
	blade.size = Vector3(0.035, radius * 0.8, 0.01)
	blade.material = dark
	hand.mesh = blade
	hand.position.y = radius * 0.4
	_arrow.add_child(hand)
	add_child(_arrow)
	_point(_rest)
	return self


## `along` 0..1 of the cabin's way, 0.5 at this floor.
func tell(along: float, up: bool) -> void:
	var to := lerpf(-1.0, 1.0, along) * (1.0 if up else -1.0)
	_point(lerpf(_rest, to, smoothstep(0.0, SETTLE, along)))
	_face.emission_energy_multiplier = lerpf(FACE_IDLE, FACE_LIGHT, smoothstep(0.0, SETTLE, along))


## The arrow stays at the end it came to, its face dims.
func calm() -> void:
	_rest = signf(_at)
	_point(_rest)
	_face.emission_energy_multiplier = FACE_IDLE


func _point(at: float) -> void:
	_at = at
	# A turn about +Z goes left: the top floors to the right.
	_arrow.rotation.z = -LEAN * at


static func _half_disc(radius: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.BACK)
	for i in SEGMENTS:
		var a := PI * float(i) / SEGMENTS
		var b := PI * float(i + 1) / SEGMENTS
		for point: Vector3 in [Vector3.ZERO, Vector3(cos(b), sin(b), 0.0) * radius, Vector3(cos(a), sin(a), 0.0) * radius]:
			tool.add_vertex(point)
	return tool.commit()
