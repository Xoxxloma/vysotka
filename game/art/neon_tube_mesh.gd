## Rules §8е.3 (task 13б): tubes bent along lines - a neon letter's glass (its
## strokes in a plane, z 0, round ends) and a wire's run in space.
class_name NeonTubeMesh
extends RefCounted

## Rings of a round end, as shares of the radius: how far out, how wide.
const CAP_RINGS: Array[Vector2] = [Vector2(0.5, 0.866), Vector2(0.866, 0.5), Vector2(1.0, 0.05)]


## One mesh of tubes `radius` round along each of `strokes` (in the XY plane),
## `sides` faces round, their ends rounded.
static func tubes(strokes: Array[PackedVector2Array], radius: float, sides: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for line in strokes:
		var points := PackedVector3Array()
		for point in line:
			points.append(Vector3(point.x, point.y, 0.0))
		_tube(tool, points, radius, sides, true)
	tool.generate_normals()
	return tool.commit()


## A tube `radius` round along `points` (a wire), its ends open.
static func path(points: PackedVector3Array, radius: float, sides: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tube(tool, points, radius, sides, false)
	tool.generate_normals()
	return tool.commit()


static func _tube(tool: SurfaceTool, raw: PackedVector3Array, radius: float, sides: int, rounded: bool) -> void:
	# Drop points on top of each other (a closed loop's last is its first).
	var points := PackedVector3Array()
	for point in raw:
		if points.is_empty() or points[points.size() - 1].distance_to(point) > radius * 0.05:
			points.append(point)
	if points.size() < 2:
		return
	var closed := points[0].distance_to(raw[raw.size() - 1]) < radius * 0.05 and raw.size() > 3
	var rings: Array[PackedVector3Array] = []
	var count := points.size()
	var normal := Vector3.ZERO
	for i in count:
		var ahead := points[mini(i + 1, count - 1)] - points[maxi(i - 1, 0)]
		if closed and (i == 0 or i == count - 1):
			ahead = points[1] - points[count - 2]
		var along := ahead.normalized() if ahead.length() > 0.0 else Vector3.RIGHT
		# A frame carried along the line (no twist): the last normal bent to it.
		if normal == Vector3.ZERO:
			normal = along.cross(Vector3.BACK)
			if normal.length() < 0.01:
				normal = along.cross(Vector3.UP)
		normal = (normal - along * normal.dot(along)).normalized()
		var binormal := along.cross(normal).normalized()
		rings.append(_ring(points[i], normal, binormal, radius, sides))
	if rounded and not closed:
		var first := (points[1] - points[0]).normalized()
		var last := (points[count - 1] - points[count - 2]).normalized()
		var head: Array[PackedVector3Array] = []
		var tail: Array[PackedVector3Array] = []
		for cap in CAP_RINGS:
			head.push_front(_offset(rings[0], points[0], -first * radius * cap.x, cap.y))
			tail.append(_offset(rings[count - 1], points[count - 1], last * radius * cap.x, cap.y))
		rings = head + rings + tail
	for r in rings.size() - 1:
		var a := rings[r]
		var b := rings[r + 1]
		for s in sides:
			var t := (s + 1) % sides
			tool.add_vertex(a[s])
			tool.add_vertex(b[s])
			tool.add_vertex(b[t])
			tool.add_vertex(a[s])
			tool.add_vertex(b[t])
			tool.add_vertex(a[t])


static func _ring(at: Vector3, normal: Vector3, binormal: Vector3, radius: float, sides: int) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for s in sides:
		var angle := TAU * float(s) / float(sides)
		ring.append(at + (normal * cos(angle) + binormal * sin(angle)) * radius)
	return ring


## `ring` about `at` moved by `move` and narrowed to `share` of itself.
static func _offset(ring: PackedVector3Array, at: Vector3, move: Vector3, share: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for point in ring:
		out.append(at + move + (point - at) * share)
	return out
