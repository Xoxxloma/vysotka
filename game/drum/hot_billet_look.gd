## How «Горячий цех»'s billet (HotBillet) looks: a chamfered white-hot bar, faces brighter than chamfers, so its edges
## read from above as it tumbles; no red, no orange.
extends RefCounted

## The bar (m): its length, its square's side, its long edges' and its ends' chamfers.
const LENGTH := 0.72
const SIDE := 0.2
const CHAMFER := 0.045
const END_CHAMFER := 0.035
## The emission ramp's place (`u`) of each kind of face: the four sides (two and two,
## so its turn reads), the long chamfers, the ends' chamfers, the ends.
const U_SIDE := 1.0
const U_SIDE_TWO := 0.82
const U_CHAMFER := 0.15
const U_END_CHAMFER := 0.3
const U_END := 0.75
## The ramp: its dull end (a chamfer's glow under the white-hot faces, the glow's
## energy on it) and its middle - pale, no red; white at its top.
const DULL := Color(0.07, 0.065, 0.055)
const MIDDLE := Color(0.3, 0.28, 0.24)

static var _ramp: GradientTexture1D
static var _mesh: ArrayMesh

## The bar's mesh, made once.
static func bar_mesh() -> ArrayMesh:
	if _mesh == null:
		_mesh = _make_bar()
	return _mesh


## The glow by face (dull to white-hot): its albedo and its emission, the same texture.
static func ramp() -> GradientTexture1D:
	if _ramp == null:
		var gradient := Gradient.new()
		gradient.set_color(0, DULL)
		gradient.set_color(1, Color.WHITE)
		gradient.add_point(0.5, MIDDLE)
		_ramp = GradientTexture1D.new()
		_ramp.gradient = gradient
		_ramp.width = 64
	return _ramp


## A chamfered square bar along X: its octagon's long faces, its ends' chamfers and caps,
## flat shaded, each face's `u` its glow.
static func _make_bar() -> ArrayMesh:
	var half := SIDE * 0.5
	var body := LENGTH * 0.5 - END_CHAMFER
	var section := _octagon(half, CHAMFER)
	var inner := _octagon(half - END_CHAMFER, maxf(CHAMFER - END_CHAMFER * 0.4, 0.01))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := section.size()
	for index in count:
		var next := (index + 1) % count
		var u := U_CHAMFER if index % 2 == 1 else (U_SIDE if index % 4 == 0 else U_SIDE_TWO)
		var a := Vector3(-body, section[index].x, section[index].y)
		var b := Vector3(body, section[index].x, section[index].y)
		var c := Vector3(body, section[next].x, section[next].y)
		var d := Vector3(-body, section[next].x, section[next].y)
		_quad(tool, a, b, c, d, u)
		for side: float in [-1.0, 1.0]:
			var x0 := body * side
			var x1 := LENGTH * 0.5 * side
			_quad(tool, Vector3(x0, section[index].x, section[index].y), Vector3(x1, inner[index].x, inner[index].y),
				Vector3(x1, inner[next].x, inner[next].y), Vector3(x0, section[next].x, section[next].y), U_END_CHAMFER)
	for side: float in [-1.0, 1.0]:
		var middle := Vector3(LENGTH * 0.5 * side, 0.0, 0.0)
		for index in count:
			var next := (index + 1) % count
			_triangle(tool, middle, Vector3(middle.x, inner[index].x, inner[index].y), Vector3(middle.x, inner[next].x, inner[next].y), U_END)
	return tool.commit()


## The square of `half` with its corners cut by `cut`, round from +Y: (y, z) points,
## the sides at the even edges, the chamfers at the odd.
static func _octagon(half: float, cut: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(half, -half + cut), Vector2(half, half - cut), Vector2(half - cut, half),
		Vector2(-half + cut, half), Vector2(-half, half - cut), Vector2(-half, -half + cut),
		Vector2(-half + cut, -half), Vector2(half - cut, -half)])


static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, u: float) -> void:
	_triangle(tool, a, b, c, u)
	_triangle(tool, a, c, d, u)


## One flat face, wound clockwise seen from outside (Godot's front), its normal out of
## the bar's middle.
static func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, u: float) -> void:
	var out := (a + b + c) / 3.0
	var normal := (b - a).cross(c - a).normalized()
	if normal.dot(out) > 0.0:
		var swap := b
		b = c
		c = swap
		normal = -normal
	normal = -normal
	for point: Vector3 in [a, b, c]:
		tool.set_normal(normal)
		tool.set_uv(Vector2(u, 0.5))
		tool.add_vertex(point)
