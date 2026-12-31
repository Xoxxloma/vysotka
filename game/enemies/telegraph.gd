## Floor decal that shows where an enemy attack will land: one danger colour, fixed in the world, a child of its
## enemy. The shapes are the real damage zones: enemies build a zone once and hit with the same numbers.
class_name Telegraph
extends MeshInstance3D

## The red of danger: nothing but enemies wears it.
const DANGER := Palette.DANGER
const FLOOR_Y := 0.04
const CIRCLE_SEGMENTS := 48
const ARC_SEGMENTS := 10
const RING_WIDTH := 0.1
const ALPHA_ZONE := 0.5
const ALPHA_STRONG := 0.85
## §10.8: a zone is its outline (RING_WIDTH, ALPHA_STRONG) and a see-through fill, `telegraph/fill_alpha`:
## the floor and the bodies show under it. A caller's alpha is the zone's strength: ALPHA_ZONE and more draws the
## full outline and fill, less draws them fainter in proportion (a timer growing, a strip under another).
const TUNING: Dictionary[StringName, float] = {&"telegraph/fill_alpha": 0.3}
## A strip this narrow or narrower is a line (an aim line, an edge): drawn
## solid at its alpha, no outline.
const LINE_MAX_WIDTH := 0.4
## The timer over a path: its front a white line across, this thick. White is no signal: it is the clock, the
## red is the danger.
const TIMER_EDGE := 0.12
const TIMER_EDGE_COLOR := Color(1.0, 1.0, 1.0, 0.85)
## A hazard on a path (rules §2а.8): a ring round it, this wide.
const HAZARD_RING_WIDTH := 0.12

## The room on XZ (x = world X, y = world Z). Everything drawn is cut to it, so
## a zone never shows on top of a wall or outside the room. No area: nothing is cut.
## Nobody can stand out there, so the cut never hides a place that takes damage.
var clip_rect: Rect2 = Rect2()
## The width of its outline (the boss's is thicker, §7а.2).
var ring_width: float = RING_WIDTH

var _shape: ImmediateMesh
## One material for every telegraph, kept for the game: a per-telegraph one let its shader go with a wave's
## last enemy and recompile on the next wave's first spawn (engineering §11.1).
static var _material: StandardMaterial3D
## The same for an enemy's spawn mark (Enemy.spawn_in): its material by its colour, made once.
static var _marks: Dictionary[Color, StandardMaterial3D] = {}


func _init() -> void:
	_shape = ImmediateMesh.new()
	mesh = _shape
	top_level = true
	# Drawn in place, never moved by physics: interpolation would smear it.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Known to F1 from the first telegraph on.
	fill_alpha()
	material_override = shared_material()


## Every telegraph's material (its colour by its vertices): made once, kept.
static func shared_material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_material.vertex_color_use_as_albedo = true
		# §8як.11: behind a column it shows through it (SeeThrough: paler, its rim red).
		_material.next_pass = SeeThrough.zone_pass()
	return _material


## A spawn mark's material of `colour`: unshaded, see-through, made once, kept.
static func mark_material(colour: Color) -> StandardMaterial3D:
	if not _marks.has(colour):
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = colour
		# §8як.11: an enemy coming behind a column - its mark seen through it.
		SeeThrough.show_through(material, colour)
		_marks[colour] = material
	return _marks[colour]


func clear() -> void:
	_shape.clear_surfaces()
	visible = false


## The see-through fill of a zone (`telegraph/fill_alpha`, 0..1).
static func fill_alpha() -> float:
	return clampf(Tuning.f(&"telegraph/fill_alpha", TUNING[&"telegraph/fill_alpha"]), 0.0, 1.0)


## A zone's outline and fill at `alpha` (its strength, see TUNING).
static func zone_alphas(alpha: float) -> Vector2:
	var strength := clampf(alpha / ALPHA_ZONE, 0.0, 1.0)
	return Vector2(ALPHA_STRONG * strength, fill_alpha() * strength)


## Convex outline of flat world points: a zone, its outline and its fill.
func show_polygon(points: PackedVector3Array, alpha: float = ALPHA_ZONE) -> void:
	_shape.clear_surfaces()
	_add_zone(points, alpha)
	visible = true


## A zone that can no longer be stopped: its outline as ever, its fill lit to `fill` (0..1; the plain zone's
## `telegraph/fill_alpha`). The red stays the red.
func show_polygon_lit(points: PackedVector3Array, fill: float) -> void:
	_shape.clear_surfaces()
	_add_fan(points, clampf(fill, 0.0, 1.0))
	for piece in _cut_to_room(points):
		_add_rim(piece, ALPHA_STRONG)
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
		var strip := PackedVector3Array([starts[i] - side, starts[i] + side, ends[i] + side, ends[i] - side])
		if width > LINE_MAX_WIDTH:
			_add_zone(strip, alpha)
		else:
			_add_fan(strip, alpha)
	visible = true


## A path and its timer (the brute's piston and charge): the path from `from` to `to` a full zone; the part
## grown so far, to `grown`, filled once more over it, its front a white line across. A ring round each of
## `rings` ([centre, radius]): a hazard on the path (§2а.8).
func show_path(from: Vector3, to: Vector3, grown: Vector3, width: float, rings: Array = []) -> void:
	_shape.clear_surfaces()
	_add_zone(strip(from, to, width), ALPHA_ZONE)
	var along := Vector3(grown.x - from.x, 0.0, grown.z - from.z)
	if along.length() > 0.01:
		_add_fan(strip(from, grown, width), fill_alpha())
		var front := along.normalized()
		var back := grown - front * minf(TIMER_EDGE, along.length())
		_add_fan(strip(back, grown, width), TIMER_EDGE_COLOR.a, TIMER_EDGE_COLOR)
	for ring: Array in rings:
		_add_ring(ring[0], float(ring[1]))
	visible = true


## The four corners of a strip from `from` to `to`, `width` wide (flat).
static func strip(from: Vector3, to: Vector3, width: float) -> PackedVector3Array:
	var along := Vector3(to.x - from.x, 0.0, to.z - from.z)
	if along.length_squared() < 0.0001:
		along = Vector3.FORWARD * 0.01
	var side := along.normalized().cross(Vector3.UP) * width * 0.5
	return PackedVector3Array([from - side, from + side, to + side, to - side])


## A ring round `centre`, `radius` out, HAZARD_RING_WIDTH wide, at ALPHA_STRONG.
func _add_ring(centre: Vector3, radius: float) -> void:
	_add_band(_circle_at.bind(centre), maxf(radius - HAZARD_RING_WIDTH, 0.0), radius, ALPHA_STRONG)


## Full-size ring (the zone) and a disc that grows with `fill` 0..1 (the timer).
func show_circle(centre: Vector3, radius: float, fill: float) -> void:
	_shape.clear_surfaces()
	_add_band(_circle_at.bind(centre), maxf(radius - ring_width, 0.0), radius, ALPHA_STRONG)
	var grown := radius * clampf(fill, 0.0, 1.0)
	if grown > 0.01:
		_add_fan(circle_points(centre, grown), fill_alpha())
	visible = true


## A ring from `inner` to `outer` m out: both its edges (0 - its inner one is no edge); its part grown outwards so far
## (`fill` 0..1) filled. `edge_at` (m) -> its line so far out: round a point or round a block.
func show_ring(edge_at: Callable, inner: float, outer: float, fill: float) -> void:
	_shape.clear_surfaces()
	_add_band(edge_at, maxf(outer - ring_width, inner), outer, ALPHA_STRONG)
	if inner > 0.0:
		_add_band(edge_at, inner, minf(inner + ring_width, outer), ALPHA_STRONG)
	_add_band(edge_at, inner, lerpf(inner, outer, clampf(fill, 0.0, 1.0)), fill_alpha())
	visible = true


## One more line round `points` (convex) over what is shown: how far a zone will come.
func add_rim(points: PackedVector3Array, alpha: float) -> void:
	for piece in _cut_to_room(points):
		_add_rim(piece, alpha)


func _circle_at(radius: float, centre: Vector3) -> PackedVector3Array:
	return circle_points(centre, radius)


## A band of the danger's red between two lines of `edge_at` (show_ring), cut to the room.
func _add_band(edge_at: Callable, from_m: float, to_m: float, alpha: float) -> void:
	if to_m - from_m < 0.01:
		return
	var outer := _in_room_all(edge_at.call(to_m) as PackedVector3Array)
	var inner := _in_room_all(edge_at.call(from_m) as PackedVector3Array)
	var band := PackedVector3Array()
	for i in outer.size():
		var next := (i + 1) % outer.size()
		band.append_array([outer[i], outer[next], inner[next], outer[i], inner[next], inner[i]])
	_shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_shape.surface_set_color(Color(DANGER, alpha))
	for point in band:
		_vertex(point)
	_shape.surface_end()


## `line` of a round zone brought to the room's walls where it goes past them.
func _in_room_all(line: PackedVector3Array) -> PackedVector3Array:
	if not clip_rect.has_area():
		return line
	var out := PackedVector3Array()
	for point in line:
		out.append(Vector3(clampf(point.x, clip_rect.position.x, clip_rect.end.x), 0.0, clampf(point.z, clip_rect.position.y, clip_rect.end.y)))
	return out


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
		_shape.surface_set_color(Color(DANGER, fill_alpha()))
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


## A zone: its fill and, along the inside of its border, its outline; cut to the room.
func _add_zone(points: PackedVector3Array, alpha: float) -> void:
	var alphas := zone_alphas(alpha)
	_add_fan(points, alphas.y)
	for piece in _cut_to_room(points):
		_add_rim(piece, alphas.x)


## The outline of a convex piece: a strip RING_WIDTH wide along the inside of each side.
func _add_rim(piece: PackedVector3Array, alpha: float) -> void:
	var count := piece.size()
	if count < 3 or alpha <= 0.0:
		return
	var twice_area := 0.0
	for i in count:
		var a := piece[i]
		var b := piece[(i + 1) % count]
		twice_area += a.x * b.z - b.x * a.z
	var inward_sign := 1.0 if twice_area > 0.0 else -1.0
	_shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_shape.surface_set_color(Color(DANGER, alpha))
	for i in count:
		var a := piece[i]
		var b := piece[(i + 1) % count]
		var side := Vector3(b.x - a.x, 0.0, b.z - a.z)
		var length := side.length()
		if length < 0.0001:
			continue
		side /= length
		var inward := Vector3(-side.z, 0.0, side.x) * inward_sign * minf(ring_width, length)
		for point: Vector3 in [a, b, b + inward, a, b + inward, a + inward]:
			_vertex(point)
	_shape.surface_end()


## Fills a convex outline, cut to the room, in the danger's red (or `colour`).
func _add_fan(points: PackedVector3Array, alpha: float, colour: Color = DANGER) -> void:
	for piece in _cut_to_room(points):
		if piece.size() < 3:
			continue
		_shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		_shape.surface_set_color(Color(colour, alpha))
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
