## The rule of a room's columns (RoomTemplates.PILLAR): square, SIDE_MIN a side at least, one size a room; in
## symmetric pairs, rows or a grid, a lone one only at the middle; no POCKET gap to another, a wall or a thing;
## in corridors only against a wall, the way past CORRIDOR_WAY at least. check() lists what breaks it.
class_name Columns
extends RefCounted

const SIDE_MIN := 1.2
## The gaps the bot is trapped in and a body is wedged in.
const POCKET := Vector2(0.5, 1.6)
## A column against a wall or a place in a corridor: a gap under this.
const AGAINST := 0.3
## The corridors' way past a column.
const CORRIDOR_WAY := 2.5
## How far a column may be off its mirror or its row (m).
const TOLERANCE := 0.05


## The columns of `layout` (its PILLAR obstacles).
static func of(layout: RoomLayout) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for index in layout.obstacles.size():
		if layout.obstacle_kind(index) == RoomTemplates.PILLAR:
			out.append(layout.obstacles[index])
	return out


## What of the rule `layout`'s columns break, each a line; empty when they keep it.
## `corridor`: the room is a corridor; `middle`: where a lone one stands.
static func check(layout: RoomLayout, corridor: bool = false, middle: Vector2 = Vector2.ZERO) -> PackedStringArray:
	var out := PackedStringArray()
	var columns := of(layout)
	if columns.is_empty():
		return out
	var side := columns[0].size.x
	for rect in columns:
		if absf(rect.size.x - rect.size.y) > 0.01:
			out.append("not square: %s" % rect)
		if rect.size.x < SIDE_MIN - 0.001:
			out.append("under %.1f m: %s" % [SIDE_MIN, rect])
		if absf(rect.size.x - side) > 0.01:
			out.append("another size in the room: %s (%.2f)" % [rect, side])
	if columns.size() == 1:
		if columns[0].get_center().distance_to(middle) > TOLERANCE + 0.5:
			out.append("a lone one off the middle: %s" % columns[0])
	elif not (_mirrored(columns, 0) or _mirrored(columns, 1) or _grid(columns)):
		out.append("neither in pairs about an axis nor on a grid: %s" % [columns])
	var solids: Array[Rect2] = Assemblies.walls_of(layout)
	for index in layout.obstacles.size():
		if not columns.has(layout.obstacles[index]):
			solids.append(layout.obstacles[index])
	solids.append_array(layout.blocks)
	var places: Array[Rect2] = []
	for place: Dictionary in layout.places:
		places.append(place["rect"])
	for rect in columns:
		var others: Array[Rect2] = []
		others.append_array(solids)
		for other in columns:
			if other != rect:
				others.append(other)
		for other in others:
			var gap := Assemblies.facing_gap(rect, other)
			if gap >= POCKET.x and gap < POCKET.y and not Assemblies.shielded(rect, other, others):
				out.append("a pocket of %.2f m: %s by %s" % [gap, rect, other])
		if corridor:
			var against := false
			for other in solids + places:
				if Assemblies.facing_gap(rect, other) < AGAINST:
					against = true
			if not against:
				out.append("in a corridor, against no wall nor place: %s" % rect)
			for other in solids:
				var way := Assemblies.facing_gap(rect, other)
				if way >= AGAINST and way < CORRIDOR_WAY - 0.001 and not Assemblies.shielded(rect, other, solids):
					out.append("in a corridor, the way past it %.2f m: %s by %s" % [way, rect, other])
	return out


## Every column has its mirror across the room's axis `axis` (0: x = 0, 1: z = 0).
static func _mirrored(columns: Array[Rect2], axis: int) -> bool:
	for rect in columns:
		var centre := rect.get_center()
		var mirror := centre
		mirror[axis] = -centre[axis]
		var found := false
		for other in columns:
			if other.get_center().distance_to(mirror) <= TOLERANCE:
				found = true
		if not found:
			return false
	return true


## The columns fill a grid: every pair of their rows' and lines' coordinates has
## one (rows evenly spaced, lines evenly spaced).
static func _grid(columns: Array[Rect2]) -> bool:
	var xs := _levels(columns, 0)
	var zs := _levels(columns, 1)
	if xs.size() * zs.size() != columns.size():
		return false
	return _even(xs) and _even(zs)


static func _levels(columns: Array[Rect2], axis: int) -> Array[float]:
	var out: Array[float] = []
	for rect in columns:
		var at: float = rect.get_center()[axis]
		if not out.any(func(level: float) -> bool: return absf(level - at) <= TOLERANCE):
			out.append(at)
	out.sort()
	return out


static func _even(levels: Array[float]) -> bool:
	if levels.size() < 3:
		return true
	var step := levels[1] - levels[0]
	for index in range(2, levels.size()):
		if absf(levels[index] - levels[index - 1] - step) > TOLERANCE:
			return false
	return true
