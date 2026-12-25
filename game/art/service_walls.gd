## Where the far wall and the floor of a way behind the walls are free for its things with no body (postal_look.gd,
## backstage_look.gd). No class_name: preload it.
extends RefCounted

## A thing's edge keeps this far off a way out, a way in, a hazard, the shaft; off what already hangs there.
const OFF_DOOR := Door.WIDTH * 0.5 + 0.25
const OFF_WAY := 0.35
const OFF_HAZARD := 0.75
const OFF_HUNG := 1.25
const STEP := 0.25


## The middles (x) on `layout`'s far wall free for a thing `wide`, `every` or more apart: no door, way in, hazard,
## shaft, thing by the wall nor one of `look` (a board, a poster, a kit) there.
static func far_spots(look: Node3D, layout: RoomLayout, wide: float, every: float) -> Array[float]:
	var taken := _far_taken(look, layout)
	var out: Array[float] = []
	var half := layout.size.x * 0.5 - wide * 0.5 - 0.2
	var x := -half
	while x <= half:
		var span := Vector2(x - wide * 0.5, x + wide * 0.5)
		var free := taken.all(func(cut: Vector2) -> bool: return cut.y <= span.x or cut.x >= span.y)
		if free and (out.is_empty() or x - out[-1] >= every):
			out.append(x)
		x += STEP
	return out


static func _far_taken(look: Node3D, layout: RoomLayout) -> Array[Vector2]:
	var wall := -layout.size.y * 0.5
	var out: Array[Vector2] = []
	for door in layout.doors:
		if absf(door.y - wall) < 0.5:
			out.append(Vector2(door.x - OFF_DOOR, door.x + OFF_DOOR))
	for index in layout.entry_points.size():
		var at := layout.entry_points[index]
		var half: float = RoomLayout.ENTRY_SIZES[layout.entry_kinds[index]].x * 0.5 + OFF_WAY
		if absf(at.y - wall) < 0.5:
			out.append(Vector2(at.x - half, at.x + half))
	for points: PackedVector2Array in [layout.panels, layout.pipes]:
		for at in points:
			if absf(at.y - wall) < 0.5:
				out.append(Vector2(at.x - OFF_HAZARD, at.x + OFF_HAZARD))
	var blocks: Array[Rect2] = layout.obstacles.duplicate()
	if layout.has_shaft():
		blocks.append(layout.shaft)
	for rect in blocks:
		if rect.position.y < wall + 0.6:
			out.append(Vector2(rect.position.x, rect.end.x))
	for node in look.get_children():
		var hung := node as Node3D
		if hung != null and hung.position != Vector3.ZERO and absf(hung.position.z - wall) < 0.6:
			out.append(Vector2(hung.position.x - OFF_HUNG, hung.position.x + OFF_HUNG))
	return out


## The parts of the floor's line from `from` to `to` clear of the things and the holes of `layout`, `half` of its
## width either side: pairs of ends, a metre long or more.
static func floor_spans(layout: RoomLayout, from: Vector2, to: Vector2, half: float) -> Array[PackedVector2Array]:
	var blocks: Array[Rect2] = layout.obstacles.duplicate()
	blocks.append_array(PlaceKit.floor_holes(layout))
	var out: Array[PackedVector2Array] = []
	var steps := maxi(roundi(from.distance_to(to) / STEP), 1)
	var start := Vector2.INF
	for i in steps + 1:
		var at := from.lerp(to, float(i) / steps)
		var free := i <= steps and blocks.all(func(rect: Rect2) -> bool: return not rect.grow(half + 0.05).has_point(at))
		if free and start == Vector2.INF:
			start = at
		if start != Vector2.INF and (not free or i == steps):
			var end := at if free else from.lerp(to, float(i - 1) / steps)
			if start.distance_to(end) >= 1.0:
				out.append(PackedVector2Array([start, end]))
			start = Vector2.INF
	return out
