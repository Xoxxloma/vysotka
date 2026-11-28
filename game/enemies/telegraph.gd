## Floor decal that shows where an enemy attack will land. Every telegraph uses
## the one danger colour, is fixed in the world (top_level) and is a child of
## its enemy, so it disappears with it.
##
## The shapes drawn here are the real damage zones: enemies build the zone once
## (sweep_outline, the slam circle, the aim line) and use the same numbers to hit.
class_name Telegraph
extends MeshInstance3D

## Red-orange used by nothing else in a room.
const DANGER := Color(1.0, 0.27, 0.05)
const FLOOR_Y := 0.04
const CIRCLE_SEGMENTS := 48
const ARC_SEGMENTS := 10
const RING_WIDTH := 0.1
const ALPHA_ZONE := 0.5
const ALPHA_STRONG := 0.85

## The room on XZ (x = world X, y = world Z). Everything drawn is cut to it, so
## a zone never shows on top of a wall or outside the room. No area: nothing is cut.
## Nobody can stand out there, so the cut never hides a place that takes damage.
var clip_rect: Rect2 = Rect2()

var _shape: ImmediateMesh


func _init() -> void:
	_shape = ImmediateMesh.new()
	mesh = _shape
	top_level = true
	# Drawn in place, never moved by physics: interpolation would smear it.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	material_override = material


func clear() -> void:
	_shape.clear_surfaces()
	visible = false


## Convex outline of flat world points.
func show_polygon(points: PackedVector3Array, alpha: float = ALPHA_ZONE) -> void:
	_shape.clear_surfaces()
	_add_fan(points, alpha)
	visible = true


## Straight strip from `from` to `to`.
func show_line(from: Vector3, to: Vector3, width: float, alpha: float) -> void:
	show_lines(PackedVector3Array([from]), PackedVector3Array([to]), width, alpha)


## Several strips at once: strip i runs from starts[i] to ends[i].
func show_lines(starts: PackedVector3Array, ends: PackedVector3Array, width: float, alpha: float) -> void:
	_shape.clear_surfaces()
	for i in mini(starts.size(), ends.size()):
		var along := Vector3(ends[i].x - starts[i].x, 0.0, ends[i].z - starts[i].z)
		if along.length_squared() < 0.0001:
			continue
		var side := along.normalized().cross(Vector3.UP) * width * 0.5
		_add_fan(
			PackedVector3Array([starts[i] - side, starts[i] + side, ends[i] + side, ends[i] - side]), alpha
		)
	visible = true


## Full-size ring (the zone) and a disc that grows with `fill` 0..1 (the timer).
func show_circle(centre: Vector3, radius: float, fill: float) -> void:
	_shape.clear_surfaces()
	var outer := circle_points(centre, radius)
	var inner := circle_points(centre, maxf(radius - RING_WIDTH, 0.0))
	# The ring is many short pieces: a piece that leaves the room is simply skipped.
	var ring := PackedVector3Array()
	for i in outer.size():
		var next := (i + 1) % outer.size()
		if not (_in_room(outer[i]) and _in_room(outer[next])):
			continue
		ring.append_array([outer[i], outer[next], inner[next], outer[i], inner[next], inner[i]])
	if not ring.is_empty():
		_shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		_shape.surface_set_color(Color(DANGER, ALPHA_STRONG))
		for point in ring:
			_vertex(point)
		_shape.surface_end()
	var grown := radius * clampf(fill, 0.0, 1.0)
	if grown > 0.01:
		_add_fan(circle_points(centre, grown), ALPHA_ZONE)
	visible = true


## A zone seen from `centre`, such as a blast cut by walls: `outline` holds where
## it ends in each direction, in order around the centre (it need not be convex).
## The whole outline is drawn as a ring; the part within `fill` (0..1) of
## `radius` is filled (the timer).
func show_blast(centre: Vector3, outline: PackedVector3Array, radius: float, fill: float) -> void:
	_shape.clear_surfaces()
	var count := outline.size()
	if count < 3:
		visible = true
		return
	var edge := PackedVector3Array()
	var inner := PackedVector3Array()
	var filled := PackedVector3Array()
	var grown := radius * clampf(fill, 0.0, 1.0)
	for point in outline:
		var kept := _pull_into_room(centre, point)
		var offset := Vector3(kept.x - centre.x, 0.0, kept.z - centre.z)
		var distance := offset.length()
		var direction := offset / distance if distance > 0.0001 else Vector3.ZERO
		edge.append(kept)
		inner.append(centre + direction * maxf(distance - RING_WIDTH, 0.0))
		filled.append(centre + direction * minf(distance, grown))
	_shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_shape.surface_set_color(Color(DANGER, ALPHA_STRONG))
	for i in count:
		var next := (i + 1) % count
		for point: Vector3 in [edge[i], edge[next], inner[next], edge[i], inner[next], inner[i]]:
			_vertex(point)
	_shape.surface_end()
	if grown > 0.01:
		_shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		_shape.surface_set_color(Color(DANGER, ALPHA_ZONE))
		for i in count:
			var next := (i + 1) % count
			_vertex(centre)
			_vertex(filled[i])
			_vertex(filled[next])
		_shape.surface_end()
	visible = true


## Everything a sector (`radius`, `half_arc` up to 90 degrees) covers while its
## apex moves `travel` metres along `direction`: a convex outline of flat world points.
static func sweep_outline(
	origin: Vector3, direction: Vector3, radius: float, half_arc: float, travel: float
) -> PackedVector3Array:
	var start := Vector3(origin.x, 0.0, origin.z)
	var end := start + direction * travel
	var out := PackedVector3Array([start, start + direction.rotated(Vector3.UP, half_arc) * radius])
	for i in ARC_SEGMENTS + 1:
		var angle := lerpf(half_arc, -half_arc, float(i) / ARC_SEGMENTS)
		out.append(end + direction.rotated(Vector3.UP, angle) * radius)
	out.append(start + direction.rotated(Vector3.UP, -half_arc) * radius)
	return out


static func circle_points(centre: Vector3, radius: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in CIRCLE_SEGMENTS:
		var angle := TAU * float(i) / CIRCLE_SEGMENTS
		out.append(Vector3(centre.x + cos(angle) * radius, 0.0, centre.z + sin(angle) * radius))
	return out


## Fills a convex outline, cut to the room.
func _add_fan(points: PackedVector3Array, alpha: float) -> void:
	for piece in _cut_to_room(points):
		if piece.size() < 3:
			continue
		_shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		_shape.surface_set_color(Color(DANGER, alpha))
		for i in range(1, piece.size() - 1):
			_vertex(piece[0])
			_vertex(piece[i])
			_vertex(piece[i + 1])
		_shape.surface_end()


## A convex outline cut by a rectangle stays convex, so each piece can be fanned.
func _cut_to_room(points: PackedVector3Array) -> Array[PackedVector3Array]:
	var pieces: Array[PackedVector3Array] = []
	if not clip_rect.has_area():
		pieces.append(points)
		return pieces
	var outline := PackedVector2Array()
	for point in points:
		outline.append(Vector2(point.x, point.z))
	var room := PackedVector2Array([
		clip_rect.position,
		Vector2(clip_rect.end.x, clip_rect.position.y),
		clip_rect.end,
		Vector2(clip_rect.position.x, clip_rect.end.y),
	])
	for cut: PackedVector2Array in Geometry2D.intersect_polygons(outline, room):
		var piece := PackedVector3Array()
		for corner in cut:
			piece.append(Vector3(corner.x, 0.0, corner.y))
		pieces.append(piece)
	return pieces


## `point` moved towards `centre` until it is inside the room. Unchanged without
## a room or when the centre itself is outside.
func _pull_into_room(centre: Vector3, point: Vector3) -> Vector3:
	if not clip_rect.has_area() or _in_room(point) or not _in_room(centre):
		return point
	var keep := 1.0
	var from := Vector2(centre.x, centre.z)
	var step := Vector2(point.x - centre.x, point.z - centre.z)
	if step.x > 0.0:
		keep = minf(keep, (clip_rect.end.x - from.x) / step.x)
	elif step.x < 0.0:
		keep = minf(keep, (clip_rect.position.x - from.x) / step.x)
	if step.y > 0.0:
		keep = minf(keep, (clip_rect.end.y - from.y) / step.y)
	elif step.y < 0.0:
		keep = minf(keep, (clip_rect.position.y - from.y) / step.y)
	keep = clampf(keep, 0.0, 1.0)
	return Vector3(centre.x + step.x * keep, 0.0, centre.z + step.y * keep)


func _in_room(point: Vector3) -> bool:
	return not clip_rect.has_area() or clip_rect.grow(0.001).has_point(Vector2(point.x, point.z))


func _vertex(point: Vector3) -> void:
	_shape.surface_add_vertex(Vector3(point.x, FLOOR_Y, point.z))
