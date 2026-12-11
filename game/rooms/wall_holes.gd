## Rules §8б.19 (task 47.4, the author: «двери… сейчас просто чёрные дыры»): a
## room's wall with its doorways cut through it, so a door open shows what lies
## beyond it (DoorLook's beyond). Only the look: the wall's body keeps its whole
## box, nothing walks into a doorway.
## The mesh in the wall's own frame: its length along x, its height along y and
## its thickness along z, all round its middle, the room's face +z; a doorway
## [its middle along x, its width] from the wall's foot HOLE_HEIGHT up.
extends RefCounted

const HOLE_HEIGHT := 2.6


## The box `size` (x the length, y the height, z the thickness) with `holes`
## through it; holes that overlap or reach past the ends are clamped.
static func mesh(size: Vector3, holes: Array[Vector2], hole_height: float = HOLE_HEIGHT) -> ArrayMesh:
	var half := size * 0.5
	var top := minf(-half.y + hole_height, half.y)
	var spans: Array[Vector2] = []
	for hole in holes:
		var from := clampf(hole.x - hole.y * 0.5, -half.x, half.x)
		var to := clampf(hole.x + hole.y * 0.5, -half.x, half.x)
		if to - from > 0.01:
			spans.append(Vector2(from, to))
	spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: float in [half.z, -half.z]:
		var normal := Vector3(0.0, 0.0, signf(z))
		var x := -half.x
		for span in spans:
			if span.x > x:
				_quad(tool, Vector3(x, -half.y, z), Vector3(span.x, -half.y, z), Vector3(span.x, half.y, z), Vector3(x, half.y, z), normal)
			# The lintel over the doorway.
			_quad(tool, Vector3(span.x, top, z), Vector3(span.y, top, z), Vector3(span.y, half.y, z), Vector3(span.x, half.y, z), normal)
			x = maxf(x, span.y)
		if x < half.x:
			_quad(tool, Vector3(x, -half.y, z), Vector3(half.x, -half.y, z), Vector3(half.x, half.y, z), Vector3(x, half.y, z), normal)
	# Its top and its ends.
	_quad(tool, Vector3(-half.x, half.y, half.z), Vector3(half.x, half.y, half.z), Vector3(half.x, half.y, -half.z), Vector3(-half.x, half.y, -half.z), Vector3.UP)
	for end: float in [-half.x, half.x]:
		_quad(tool, Vector3(end, -half.y, -half.z), Vector3(end, -half.y, half.z), Vector3(end, half.y, half.z), Vector3(end, half.y, -half.z), Vector3(signf(end), 0.0, 0.0))
	# Each doorway's jambs and the lintel's underside.
	for span in spans:
		_quad(tool, Vector3(span.x, -half.y, -half.z), Vector3(span.x, -half.y, half.z), Vector3(span.x, top, half.z), Vector3(span.x, top, -half.z), Vector3.RIGHT)
		_quad(tool, Vector3(span.y, -half.y, -half.z), Vector3(span.y, -half.y, half.z), Vector3(span.y, top, half.z), Vector3(span.y, top, -half.z), Vector3.LEFT)
		_quad(tool, Vector3(span.x, top, -half.z), Vector3(span.y, top, -half.z), Vector3(span.y, top, half.z), Vector3(span.x, top, half.z), Vector3.DOWN)
	return tool.commit()


## A quad facing `normal` (Godot's front faces wind clockwise seen from it).
static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
	var corners: Array[Vector3] = [a, b, c, d]
	if (b - a).cross(c - a).dot(normal) > 0.0:
		corners = [a, d, c, b]
	for index: int in [0, 1, 2, 0, 2, 3]:
		tool.set_normal(normal)
		tool.add_vertex(corners[index])
