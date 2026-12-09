## Acceptance, task 27 section 5 and rules 8як.5 (fedfd02; the author's bugs/1_columns.png: two
## single columns of different size, small, bare dark bars; game-developer2's Columns): the
## columns of tier 1. By the task's and the rules' numbers, not the code's:
##   - the trunk square, its section 1.2 x 1.2 m at least (the hero ~1.8 m);
##   - in a room one size, one height - to the ceiling (Arena.WALL_HEIGHT);
##   - only in pairs or rows: symmetric about an axis of the room, or on a grid; a single one
##     only in the room's middle;
##   - no slot of 0.5-1.6 m between columns, nor to a wall or another body (R-55);
##   - the look in the walls' language: a base wider than the trunk, the trunk, a cornice on
##     top (game-developer2's 3f56e7c: Column with Base, Shaft, Neck, Cornice under the
##     obstacle's look); the collision by the trunk seen.
## Every room of tier 1 a run can come to - the pool of its three paths, her arena, the room of
## rest - plain and mirrored (the columns are the template's, the same on any seed).
## PENDING till `class_name Columns` (game-developer2's rule) is in the code.
extends "res://tests/qa/qa_base.gd"

const MARK := "class_name Columns"
## The look came first (game-developer2's 3f56e7c), the layout's rule after.
const LOOK := "static func _column("
## Task 27 §5's numbers.
const TRUNK_MIN := 1.2
## Two sizes are one, a column stands on its mirror's place, within this (the layout's grid).
const SAME := 0.02
const MIRROR := 0.05
## A single column in the room's middle: its centre this near the room's.
const MIDDLE := 0.25
## The look: the trunk seen and the collision this near; the top this near the ceiling.
const LOOK_SLACK := 0.05
## §8ял.9's classic column: its plinth the body's own square (game-developer2's e8cddbb: 1.2 x 1.2, was 1.08 -
## the hero stopped 6 cm short of it, 18 cm of the shaft) - within this a side.
const CLASSIC_SLACK := 0.01
## Rules 8як.5 (R-55): no slot between FLUSH and SLOT_END (a body stuck in it, the hero too narrow).
const FLUSH := 0.5
const SLOT_END := 1.6


## R-55 as plan 26 reads it (8d2cf5b; test_qa_assemblyroom13, test_qa_shelter16): a gap is a trap only
## across free floor - when the floor between the nearest points of `a` and `b` lies in a third body
## (a row of chairs between a column and the next row), nothing walks into it.
static func _shielded(a: Rect2, b: Rect2, bodies: Array[Rect2]) -> bool:
	var pa := Vector2(clampf(b.get_center().x, a.position.x, a.end.x), clampf(b.get_center().y, a.position.y, a.end.y))
	var pb := Vector2(clampf(pa.x, b.position.x, b.end.x), clampf(pa.y, b.position.y, b.end.y))
	pa = Vector2(clampf(pb.x, a.position.x, a.end.x), clampf(pb.y, a.position.y, a.end.y))
	for i in range(1, 8):
		var point := pa.lerp(pb, float(i) / 8.0)
		for body in bodies:
			if body.is_equal_approx(a) or body.is_equal_approx(b):
				continue
			if body.grow(0.01).has_point(point):
				return true
	return false


## The same for the floor between a column and a wall: `strip` (the column's side to the wall, the column's
## length) shielded when every line across it, at five places along it, passes through another body (a
## machine standing between the column and the wall - game-developer2's lathe hall).
static func _strip_shielded(column: Rect2, strip: Rect2, across_x: bool, bodies: Array[Rect2]) -> bool:
	for k in 5:
		var along := (float(k) + 0.5) / 5.0
		var blocked := false
		for i in range(1, 8):
			var t := float(i) / 8.0
			var point := strip.position + strip.size * (Vector2(t, along) if across_x else Vector2(along, t))
			for body in bodies:
				if body.is_equal_approx(column):
					continue
				if body.grow(0.01).has_point(point):
					blocked = true
					break
			if blocked:
				break
		if not blocked:
			return false
	return true


static func _gap(a: Rect2, b: Rect2) -> float:
	var dx := maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dy := maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return sqrt(dx * dx + dy * dy)


## The rooms a run comes to: tier 1's pool, her arena, the rest - and tier 2's pool (task 27 §4: its
## columns «по правилам раздела 5»; game-developer2's 322c7ff).
static func _tier1_rooms() -> Array[StringName]:
	var out: Array[StringName] = []
	for tier: int in [1, 2]:
		for path: StringName in [RoomTemplates.PATH_STAIRS, RoomTemplates.PATH_VENT, RoomTemplates.PATH_FLATS]:
			for id: StringName in RoomTemplates.tier_pool(path, tier):
				if not out.has(id):
					out.append(id)
	for id: StringName in [RoomTemplates.TIER_BOSS, RoomTemplates.TIER_REST]:
		if not out.has(id):
			out.append(id)
	return out


static func _columns(layout: RoomLayout) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for o in layout.obstacles.size():
		if layout.obstacle_kind(o) == RoomTemplates.PILLAR:
			out.append(layout.obstacles[o])
	return out


static func _has_at(centres: Array[Vector2], at: Vector2) -> bool:
	return centres.any(func(c: Vector2) -> bool: return c.distance_to(at) <= MIRROR)


## Symmetric about the room's axis along Z (x -> -x) or along X (z -> -z); the room's middle is
## its layout's origin (RoomLayout.bounds()).
static func _symmetric(centres: Array[Vector2], across_x: bool) -> bool:
	for c in centres:
		if not _has_at(centres, Vector2(-c.x, c.y) if across_x else Vector2(c.x, -c.y)):
			return false
	return true


static func _values(centres: Array[Vector2], x: bool) -> Array[float]:
	var out: Array[float] = []
	for c in centres:
		var v := c.x if x else c.y
		if not out.any(func(o: float) -> bool: return absf(o - v) <= MIRROR):
			out.append(v)
	out.sort()
	return out


static func _even(values: Array[float]) -> bool:
	for i in range(2, values.size()):
		if absf((values[i] - values[i - 1]) - (values[1] - values[0])) > MIRROR:
			return false
	return true


## A full grid: every x of a column with every z of one, the steps even.
static func _grid(centres: Array[Vector2]) -> bool:
	var xs := _values(centres, true)
	var zs := _values(centres, false)
	if xs.size() * zs.size() != centres.size() or not _even(xs) or not _even(zs):
		return false
	for x in xs:
		for z in zs:
			if not _has_at(centres, Vector2(x, z)):
				return false
	return true


## Task 27 §5, the layout: each room of tier 1, plain and mirrored - its columns square,
## 1.2 m and more, one size; in pairs or rows (an axis of the room, or a grid); one alone only
## in the middle. A control: columns there at all.
func test_the_columns_of_tier_1_by_the_rule() -> bool:
	if not awaits_text(MARK, "task 27 §5: the columns of tier 1 (game-developer2's Columns)"):
		return true
	var seen := 0
	for id in _tier1_rooms():
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var columns := _columns(layout)
			if columns.is_empty():
				continue
			seen += columns.size()
			var size := columns[0].size
			for rect in columns:
				check(rect.size.x >= TRUNK_MIN - SAME and rect.size.y >= TRUNK_MIN - SAME, "§5 %s: the column at %s %.2f x %.2f m, 1.2 x 1.2 at least" % [label, rect.get_center(), rect.size.x, rect.size.y])
				check(absf(rect.size.x - rect.size.y) <= SAME, "§5 %s: the column at %s square: %.2f x %.2f m" % [label, rect.get_center(), rect.size.x, rect.size.y])
				check(rect.size.distance_to(size) <= SAME, "§5 %s: one size in the room - %.2f x %.2f against %.2f x %.2f" % [label, rect.size.x, rect.size.y, size.x, size.y])
			var centres: Array[Vector2] = []
			for rect in columns:
				centres.append(rect.get_center() - layout.bounds().get_center())
			if centres.size() == 1:
				check(centres[0].length() <= MIDDLE, "§5, §8як.5 %s: one column alone only in the room's middle: at %s" % [label, centres[0]])
			else:
				check(_symmetric(centres, true) or _symmetric(centres, false) or _grid(centres), "§5, §8як.5 %s: %d columns in pairs or rows - symmetric about an axis of the room or on a grid: %s" % [label, centres.size(), centres])
			# §8як.5 (R-55): no slot of 0.5-1.6 m from a column to a wall or to any other body.
			var bounds := layout.bounds()
			for rect in columns:
				# Each side to its wall: a slot unless the floor between is all in other bodies.
				var strips: Array[Array] = [
					[rect.position.x - bounds.position.x, Rect2(bounds.position.x, rect.position.y, rect.position.x - bounds.position.x, rect.size.y), true],
					[bounds.end.x - rect.end.x, Rect2(rect.end.x, rect.position.y, bounds.end.x - rect.end.x, rect.size.y), true],
					[rect.position.y - bounds.position.y, Rect2(rect.position.x, bounds.position.y, rect.size.x, rect.position.y - bounds.position.y), false],
					[bounds.end.y - rect.end.y, Rect2(rect.position.x, rect.end.y, rect.size.x, bounds.end.y - rect.end.y), false],
				]
				for strip: Array in strips:
					var to_wall: float = strip[0]
					if to_wall >= FLUSH and to_wall < SLOT_END and _strip_shielded(rect, strip[1], strip[2], layout.obstacles):
						continue
					check(to_wall < FLUSH or to_wall >= SLOT_END, "§8як.5 (R-55) %s: the column at %s to the wall %.2f m - no slot of 0.5-1.6 m" % [label, rect.get_center(), to_wall])
				for o in layout.obstacles.size():
					var other := layout.obstacles[o]
					if other == rect:
						continue
					var g := _gap(rect, other)
					if g >= FLUSH and g < SLOT_END and _shielded(rect, other, layout.obstacles):
						continue
					check(g < FLUSH or g >= SLOT_END, "§8як.5 (R-55) %s: the column at %s to the %s at %s %.2f m - no slot of 0.5-1.6 m" % [label, rect.get_center(), layout.obstacle_kind(o), other.get_center(), g])
	check(seen >= 4, "control: columns in the rooms of tier 1: %d" % seen)
	return true


## Task 27 §5, the look: in the built room each column is a base wider than the trunk, the
## trunk where its body is (the collision by the trunk seen), a cornice; all up to the ceiling,
## one height in the room.
func test_a_column_looks_like_the_walls_and_reaches_the_ceiling() -> bool:
	if not awaits_text(LOOK, "task 27 §5: the columns' look (game-developer2's ObstacleLook._column)"):
		return true
	await start_main(27501)
	var seen := 0
	for id in _tier1_rooms():
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			if _columns(layout).is_empty():
				continue
			arena.build(layout)
			await physics_frames(2)
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			# §8як.5 (266b536: the south cut withdrawn by the author): every column to the ceiling, one height.
			var tops: Array[float] = []
			for o in layout.obstacles.size():
				if layout.obstacle_kind(o) != RoomTemplates.PILLAR:
					continue
				var holder := arena.get_node_or_null("Geometry/Look/Obstacle%d" % o)
				var rect := layout.obstacles[o]
				# §8ял.9 with 30.13 (game-developer2's ClassicHall.column in tier 2's classic halls): a marble column
				# - Plinth, Base, Shaft (round, ~0.84 m), Echinus, Abacus on top, no cornice. Its look its own:
				# the plinth on the floor where the body is (within CLASSIC_SLACK), wider than the shaft; to the
				# ceiling as any.
				# Its Plinth inside its Column - the classic's only (game-developer2: tier 1's Column has none; the junk's
				# stand of the same name lies in the holder, never in a Column).
				var column_node: Node = holder.find_child("Column", true, false) if holder != null else null
				var classic: Node3D = column_node.find_child("Plinth", false, false) as Node3D if column_node != null else null
				if classic != null:
					var plinth := _box(classic)
					var shaft_node := holder.find_child("Shaft", true, false) as Node3D
					var world_c := arena.to_global(Vector3(rect.position.x, 0.0, rect.position.y))
					var body_c := Rect2(world_c.x, world_c.z, rect.size.x, rect.size.y)
					var drawn := Rect2(plinth.position.x, plinth.position.z, plinth.size.x, plinth.size.z)
					# Side by side: the plinth covers the body less CLASSIC_SLACK each side, and no more than the body.
					check(drawn.encloses(body_c.grow(-CLASSIC_SLACK)) and body_c.grow(0.01).encloses(drawn), "§8ял.9 %s: a classic column's body by its plinth on the floor (within %.2f m a side) - plinth %s, body %s" % [label, CLASSIC_SLACK, drawn, body_c])
					check(shaft_node != null and holder.find_child("Abacus", true, false) != null, "§8ял.9 %s: the classic column at %s - its shaft and abacus" % [label, rect.get_center()])
					if shaft_node != null:
						var shaft_c := _box(shaft_node)
						check(plinth.size.x > shaft_c.size.x + 0.01, "§8ял.9 %s: the plinth wider than the shaft: %.2f against %.2f" % [label, plinth.size.x, shaft_c.size.x])
					seen += 1
					var top_c := 0.0
					for mesh: Node in holder.find_children("*", "MeshInstance3D", true, false):
						var instance := mesh as MeshInstance3D
						if instance.visible and instance.mesh != null:
							top_c = maxf(top_c, (instance.global_transform * instance.get_aabb()).end.y)
					tops.append(top_c)
					check(top_c >= Arena.WALL_HEIGHT - LOOK_SLACK, "§5, §8як.5 %s: the column at %s up to the ceiling (%.1f m): its top %.2f m" % [label, rect.get_center(), Arena.WALL_HEIGHT, top_c])
					continue
				var parts := {}
				for part: String in ["Base", "Shaft", "Cornice"]:
					var node: Node3D = holder.find_child(part, true, false) as Node3D if holder != null else null
					check(node != null, "§5 %s: the column at %s has its %s" % [label, rect.get_center(), part])
					if node != null:
						parts[part] = _box(node)
				if not parts.has("Shaft"):
					continue
				seen += 1
				var shaft: AABB = parts["Shaft"]
				var seen_rect := Rect2(shaft.position.x, shaft.position.z, shaft.size.x, shaft.size.z)
				var world := arena.to_global(Vector3(rect.position.x, 0.0, rect.position.y))
				var body := Rect2(world.x, world.z, rect.size.x, rect.size.y)
				check(seen_rect.position.distance_to(body.position) <= LOOK_SLACK and seen_rect.size.distance_to(body.size) <= LOOK_SLACK, "§5 %s: the collision by the trunk seen - trunk %s, body %s" % [label, seen_rect, body])
				if parts.has("Base"):
					var plinth: AABB = parts["Base"]
					check(plinth.size.x > shaft.size.x + 0.01 and plinth.size.z > shaft.size.z + 0.01, "§5 %s: the base wider than the trunk: %.2f x %.2f against %.2f x %.2f" % [label, plinth.size.x, plinth.size.z, shaft.size.x, shaft.size.z])
				var top := 0.0
				for mesh: Node in (holder.find_children("*", "MeshInstance3D", true, false) if holder != null else []):
					var instance := mesh as MeshInstance3D
					if instance.visible and instance.mesh != null:
						top = maxf(top, (instance.global_transform * instance.get_aabb()).end.y)
				tops.append(top)
				check(top >= Arena.WALL_HEIGHT - LOOK_SLACK, "§5, §8як.5 %s: the column at %s up to the ceiling (%.1f m): its top %.2f m" % [label, rect.get_center(), Arena.WALL_HEIGHT, top])
			if tops.size() >= 2:
				var low: float = tops.min()
				var high: float = tops.max()
				check(high - low <= LOOK_SLACK, "§5, §8як.5 %s: one height in the room: %.2f-%.2f m" % [label, low, high])
	check(seen >= 4, "control: columns looked at: %d" % seen)
	await finish()
	return true


## The world box of every mesh under `node`.
static func _box(node: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mesh: Node in [node] + node.find_children("*", "MeshInstance3D", true, false):
		var instance := mesh as MeshInstance3D
		if instance == null or instance.mesh == null:
			continue
		var b := instance.global_transform * instance.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box
