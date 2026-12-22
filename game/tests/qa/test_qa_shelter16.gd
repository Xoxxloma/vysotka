## Acceptance, rules §8к: the shelter - the basement made the crew's den (what it changes of §8з and §8и; the rest in
## test_qa_basement15, test_qa_trio15): the room (3), the door by E (5), the three in warm light, no outline (6),
## the calm hero with no fight (7), no game HUD (8), the hero without outline and the teacher's bookcase (10).
extends "res://tests/qa/qa_shelter.gd"

## The markers of the parts.
const ROOM := "E — выйти"
## §8к.9: the ways to the door and to the three's talk points, and a gap that is no trap.
const PASSAGE := 1.6
const FLUSH := 0.5
## The doctor's zone is kept as it is (§8к.9): its own pairs not measured.
const DOCTORS: Array[String] = ["kit:basement_clinic", "kit:basement_seat", "kit:basement_trolley"]
## §8к.10: the cabinet as it was drawn: 1.28 m wide, 2.1 m high, 0.54 m deep. «Крупнее ... в рост человека с
## запасом и шире прежнего» read as no lower than it was and 2 m at least, a tenth wider at least.
const CABINET_WAS := Vector3(1.28, 2.1, 0.54)
const WIDER := 1.1
const TALLER_THAN_A_MAN := 2.0
## Touching the teacher's desk or within 0.3 m of it.
const BY_THE_DESK := 0.3
## Its front to the game's camera: within 75 degrees.
const FACING_CAMERA := 0.26
## §8к.9-10: the doctor's zone is not touched - the car's seat with the drip, the cart with the monitor and the
## rack; she by her seat, her talk point. Kept within 0.1 m.
const DOCTORS_KITS := {"kit:basement_seat": Vector2(-0.6, -0.95), "kit:basement_trolley": Vector2(1.6, -1.05)}
const DOCTOR_AT := Vector2(-2.2, -0.85)
const DOCTOR_TALK := Vector2(-1.9, 0.15)
const KEPT := 0.1
## The first drawn thing of a kit (KitItem) showing `prop` in the room; null when none.
func _drawn(prop: String) -> Node3D:
	for node in main.find_children("*", "", true, false):
		if node is KitItem and String(node.get(&"prop")) == prop and (node as Node3D).is_visible_in_tree():
			return node
	return null


## The box of a drawn thing's meshes in its own frame (its front +Z, as KitItem has it).
static func _drawn_box(item: Node3D) -> AABB:
	var into := item.global_transform.affine_inverse()
	var box := AABB()
	var first := true
	for node in item.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var part := (into * mesh.global_transform) * mesh.get_aabb()
		box = part if first else box.merge(part)
		first = false
	return box


## Where a drawn thing stands on the floor (room space): its box's four corners.
func _footprint(item: Node3D) -> PackedVector2Array:
	var out := PackedVector2Array()
	if item == null:
		return out
	var box := _drawn_box(item)
	for corner: Vector3 in [Vector3(0.0, 0.0, 0.0), Vector3(1.0, 0.0, 0.0), Vector3(1.0, 0.0, 1.0), Vector3(0.0, 0.0, 1.0)]:
		out.append(_flat_local(item.global_transform * (box.position + box.size * corner)))
	return out


## The rect round a drawn thing's footprint; null without it.
func _print_rect(item: Node3D) -> Variant:
	var corners := _footprint(item)
	if corners.is_empty():
		return null
	var rect := Rect2(corners[0], Vector2.ZERO)
	for corner in corners:
		rect = rect.expand(corner)
	return rect


static func _middle(corners: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for corner in corners:
		sum += corner
	return sum / maxf(corners.size(), 1.0)


## How far apart two footprints are (0 when they touch or overlap).
static func _apart(a: PackedVector2Array, b: PackedVector2Array) -> float:
	if a.is_empty() or b.is_empty():
		return INF
	if not Geometry2D.intersect_polygons(a, b).is_empty():
		return 0.0
	var best := INF
	for pair: Array in [[a, b], [b, a]]:
		var points: PackedVector2Array = pair[0]
		var edges: PackedVector2Array = pair[1]
		for point in points:
			for i in edges.size():
				var near := Geometry2D.get_closest_point_to_segment(point, edges[i], edges[(i + 1) % edges.size()])
				best = minf(best, point.distance_to(near))
	return best


## The points of the room's floor cables (room space).
static func _cable_points(layout: RoomLayout) -> PackedVector2Array:
	var out := PackedVector2Array()
	for item: Dictionary in layout.decor:
		if String(item.get("kind", "")) == "floor_cable":
			var points: PackedVector2Array = item.get("points", PackedVector2Array())
			# The spans between the points too, at 0.25 m.
			for i in points.size():
				out.append(points[i])
				if i + 1 < points.size():
					var steps := ceili(points[i].distance_to(points[i + 1]) / 0.25)
					for k in range(1, steps):
						out.append(points[i].lerp(points[i + 1], float(k) / steps))
	return out


static func _nearest_to_rect(points: PackedVector2Array, rect: Variant) -> float:
	if not rect is Rect2:
		return INF
	var best := INF
	for point in points:
		best = minf(best, _off_rect(point, rect))
	return best


## The visible Label3D texts beginning with `head` (all when empty).
func _labels(head: String) -> Array[Label3D]:
	var out: Array[Label3D] = []
	for node in main.find_children("*", "Label3D", true, false):
		var label := node as Label3D
		if label.is_visible_in_tree() and not label.text.strip_edges().is_empty() and label.text.begins_with(head):
			out.append(label)
	return out


## A spot of open floor (world) 3 m or more from the three and 4 m or more from the
## door's way out, the nearest the middle; Vector3.INF when none.
func _far_spot() -> Vector3:
	return _open_spot(3.0, 4.0)


## 3: about 14 x 10 m (13-15 x 9-11); one door, in the north wall; the half car at the north
## wall (its rect within 1 m of it), the seats before it (south); the teacher's cabinet at
## the right wall; every corner someone's - a thing within 2 m of each corner, the
## engineer's bench within 3 m of one, the teacher's desk or cabinet within 3 m of
## another; the middle not empty - a thing or a cable within 2 m of it; the cables from
## the car to the bench and the cabinet (read as «тянутся ... к верстаку, шкафу учителя»: a cable within 1 m of
## each; the heater waits for its model).
func test_the_shelter_wider_every_corner_someones() -> bool:
	await start_main(16101, IN)
	await physics_frames(5)
	check(_in_basement(), "control: the run opens in the shelter")
	var layout: RoomLayout = arena.layout
	var half := layout.size * 0.5
	check(layout.size.x >= 13.0 and layout.size.x <= 15.0 and layout.size.y >= 9.0 and layout.size.y <= 11.0, "§8к.3 about 14 x 10 m: %s" % layout.size)
	check_eq(layout.doors.size(), 1, "§8к.3 one way out")
	for door: Vector2 in layout.doors:
		check(layout.inward_normal(door).is_equal_approx(Vector2(0.0, 1.0)), "§8к.3 the door in the north wall: %s" % door)
	var car: Variant = _rect_of(layout, "car")
	var seat: Variant = _rect_of(layout, "seat")
	var bench: Variant = _rect_of(layout, "bench")
	var desk: Variant = _rect_of(layout, "desk")
	var cabinet: Variant = _rect_of(layout, "cabinet")
	if not cabinet is Rect2:
		# §8к.10: the bookcase may stand in the desk's kit - its drawn print then.
		cabinet = _print_rect(_drawn("teacher_cabinet"))
	check(car is Rect2 and (car as Rect2).position.y <= -half.y + 1.0, "§8к.3 the half car at the north wall: %s" % [car])
	check(seat is Rect2 and car is Rect2 and (seat as Rect2).get_center().y > (car as Rect2).get_center().y, "§8к.3 the seats before the car: %s, the car %s" % [seat, car])
	check(cabinet is Rect2 and (cabinet as Rect2).end.x >= half.x - 1.0, "§8к.3 the teacher's cabinet at the right wall: %s" % [cabinet])
	# The corners.
	var corners: Array[Vector2] = [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(-half.x, half.y), Vector2(half.x, half.y)]
	for corner in corners:
		var nearest := INF
		for rect: Rect2 in layout.obstacles:
			nearest = minf(nearest, _off_rect(corner, rect))
		check(nearest <= 2.0, "§8к.3 the corner %s someone's place: the nearest thing %.1f m off" % [corner, nearest])
	var bench_corner := -1
	var teacher_corner := -1
	for i in corners.size():
		if bench is Rect2 and _off_rect(corners[i], bench) <= 3.0 and bench_corner < 0:
			bench_corner = i
	for i in corners.size():
		if i == bench_corner:
			continue
		for rect: Variant in [desk, cabinet]:
			if rect is Rect2 and _off_rect(corners[i], rect) <= 3.0 and teacher_corner < 0:
				teacher_corner = i
	check(bench_corner >= 0, "§8к.3 the engineer's corner: his bench %s" % [bench])
	check(teacher_corner >= 0, "§8к.3 the teacher's corner (another): his desk %s, his cabinet %s" % [desk, cabinet])
	# The middle and the cables.
	var cables := _cable_points(layout)
	var middle := INF
	for rect: Rect2 in layout.obstacles:
		middle = minf(middle, _off_rect(Vector2.ZERO, rect))
	for point in cables:
		middle = minf(middle, point.length())
	check(middle <= 2.0, "§8к.3 the middle not empty: the nearest thing or cable %.1f m off" % middle)
	check(not cables.is_empty(), "§8к.3 power cables on the floor")
	check(_nearest_to_rect(cables, car) <= 1.0, "§8к.3 the cables from the car's batteries: %.1f m off it" % _nearest_to_rect(cables, car))
	check(_nearest_to_rect(cables, bench) <= 1.0, "§8к.3 a cable to the bench: %.1f m off it" % _nearest_to_rect(cables, bench))
	check(_nearest_to_rect(cables, cabinet) <= 1.0, "§8к.3 a cable to the teacher's cabinet: %.1f m off it" % _nearest_to_rect(cables, cabinet))
	await finish()
	return true


# --- 9: the zones dense, the ways kept ---------------------------------------------------------

static func _gap(a: Rect2, b: Rect2) -> float:
	var dx := maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dy := maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return sqrt(dx * dx + dy * dy)


## Whether the floor between `a` and `b` (their nearest points) lies in a third body:
## nothing walks into that gap (as test_qa_assemblyroom13).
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


## The floor the hero reaches from `start` (room space), on a 0.1 m grid: a body of
## BODY m round free of the room's things and walls, cell to cell. The room's nav grid
## (0.5 m) lets him through a 0.1 m slit at a wall.
const BODY := 0.4
const STEP := 0.1
var _reach := PackedByteArray()
var _reach_size := Vector2i.ZERO


func _reach_from(layout: RoomLayout, start: Vector2) -> void:
	var half := layout.size * 0.5
	_reach_size = Vector2i(ceili(layout.size.x / STEP) + 1, ceili(layout.size.y / STEP) + 1)
	var free := PackedByteArray()
	free.resize(_reach_size.x * _reach_size.y)
	for y in _reach_size.y:
		for x in _reach_size.x:
			var point := Vector2(-half.x + x * STEP, -half.y + y * STEP)
			var ok := point.x >= -half.x + BODY and point.x <= half.x - BODY and point.y >= -half.y + BODY and point.y <= half.y - BODY
			if ok:
				for rect: Rect2 in layout.obstacles:
					if _off_rect(point, rect) < BODY:
						ok = false
						break
			free[y * _reach_size.x + x] = 1 if ok else 0
	_reach = PackedByteArray()
	_reach.resize(free.size())
	var first := Vector2i(roundi((start.x + half.x) / STEP), roundi((start.y + half.y) / STEP))
	var queue: Array[Vector2i] = [first]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		if cell.x < 0 or cell.y < 0 or cell.x >= _reach_size.x or cell.y >= _reach_size.y:
			continue
		var i := cell.y * _reach_size.x + cell.x
		if _reach[i] == 1 or free[i] == 0:
			continue
		_reach[i] = 1
		queue.append_array([cell + Vector2i.RIGHT, cell + Vector2i.LEFT, cell + Vector2i.DOWN, cell + Vector2i.UP])


## Whether the hero gets into the floor between `a` and `b` (their nearest points): a
## reached cell within half the gap and 0.5 m of its middle. A pocket shut all round is
## no trap.
func _walks_into(layout: RoomLayout, a: Rect2, b: Rect2) -> bool:
	var pa := Vector2(clampf(b.get_center().x, a.position.x, a.end.x), clampf(b.get_center().y, a.position.y, a.end.y))
	var pb := Vector2(clampf(pa.x, b.position.x, b.end.x), clampf(pa.y, b.position.y, b.end.y))
	pa = Vector2(clampf(pb.x, a.position.x, a.end.x), clampf(pb.y, a.position.y, a.end.y))
	var middle := (pa + pb) * 0.5
	var near := pa.distance_to(pb) * 0.5 + 0.5
	var half := layout.size * 0.5
	for y in range(floori((middle.y - near + half.y) / STEP), ceili((middle.y + near + half.y) / STEP) + 1):
		for x in range(floori((middle.x - near + half.x) / STEP), ceili((middle.x + near + half.x) / STEP) + 1):
			if x < 0 or y < 0 or x >= _reach_size.x or y >= _reach_size.y:
				continue
			if _reach[y * _reach_size.x + x] == 1 and Vector2(-half.x + x * STEP, -half.y + y * STEP).distance_to(middle) <= near:
				return true
	return false


## 9: the ways - 1.6 m wide from where the hero comes in to the door's way out and to
## each of the three's talk points (ending within 1 m of it: the last step may be
## narrower); no trap - between a thing and the wall it stands by, and between two
## things, flush (under 0.5 m) or a way (1.6 m or more), unless the floor between lies in
## a third thing - a seated one's place (his figure and chair: the teacher sits between his board and desk) is
## one - or the hero cannot walk into it (a pocket shut all round); the doctor's zone's own pairs not measured.
func test_the_zones_dense_the_ways_kept() -> bool:
	await start_main(16108, IN)
	await physics_frames(10)
	var layout: RoomLayout = arena.layout
	var half := layout.size * 0.5
	var start := player.global_position
	var wide: RoomNav = arena.nav.with_radius(PASSAGE * 0.5)
	var goals := {}
	var door := _door()
	if door != null:
		# Before it: its way out lies in the wall itself.
		var inward := Vector3(door.global_basis.z.x, 0.0, door.global_basis.z.z).normalized()
		goals["the door"] = door.get_entry_point() + inward * 1.0
	for who: StringName in _places():
		goals["the %s's talk point" % who] = TRIO.ask_place(_places()[who], &"talk_from")
	check(goals.size() == 4, "control: the door and three talk points: %s" % [goals.keys()])
	for name: String in goals:
		var goal: Vector3 = goals[name]
		var path: PackedVector3Array = wide.find_path(start, goal)
		var end := path[path.size() - 1] if not path.is_empty() else Vector3.INF
		check(not path.is_empty() and flat_distance(end, goal) <= 1.0, "§8к.9 a way 1.6 m wide to %s: %s" % [name, "none" if path.is_empty() else "ends %.2f m off" % flat_distance(end, goal)])
	# The gaps; the seated ones' places fill theirs; a pocket he never gets into is none.
	_reach_from(layout, _flat_local(start))
	var bodies: Array[Rect2] = []
	bodies.append_array(layout.obstacles)
	for place: Node in _places().values():
		var seat: Variant = TRIO.ask_place(place, &"seat")
		if not seat is Node3D:
			continue
		var at := _flat_local(TRIO.figure_of(place).global_position)
		var spot := Rect2(at - Vector2(0.35, 0.35), Vector2(0.7, 0.7))
		for node in [seat] + (seat as Node).find_children("*", "MeshInstance3D", true, false):
			if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
				var box := (node as MeshInstance3D).global_transform * (node as MeshInstance3D).get_aabb()
				var a := _flat_local(box.position)
				var b := _flat_local(box.end)
				spot = spot.merge(Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs()))
		bodies.append(spot)
	var measured := 0
	for i in layout.obstacles.size():
		var r := layout.obstacles[i]
		var kind := String(layout.obstacle_kind(i))
		# To the walls it stands by (the side its nearest).
		var sides := {"west": r.position.x + half.x, "east": half.x - r.end.x, "north": r.position.y + half.y, "south": half.y - r.end.y}
		for side: String in sides:
			var d: float = sides[side]
			if d >= PASSAGE or d < FLUSH:
				continue
			var wall := r
			match side:
				"west": wall = Rect2(-half.x - 0.1, r.position.y, 0.1, r.size.y)
				"east": wall = Rect2(half.x, r.position.y, 0.1, r.size.y)
				"north": wall = Rect2(r.position.x, -half.y - 0.1, r.size.x, 0.1)
				"south": wall = Rect2(r.position.x, half.y, r.size.x, 0.1)
			if _shielded(r, wall, bodies) or not _walks_into(layout, r, wall):
				continue
			measured += 1
			check(false, "§8к.9 no trap by the %s wall: %s at %s, %.2f m from it" % [side, kind, r, d])
		for j in range(i + 1, layout.obstacles.size()):
			var other := layout.obstacles[j]
			if DOCTORS.has(kind) and DOCTORS.has(String(layout.obstacle_kind(j))):
				continue
			var g := _gap(r, other)
			measured += 1
			if g < FLUSH or g >= PASSAGE or _shielded(r, other, bodies) or not _walks_into(layout, r, other):
				continue
			check(false, "§8к.9 no trap between %s at %s and %s at %s: %.2f m" % [kind, r, layout.obstacle_kind(j), other, g])
	check(measured >= 20, "control: the gaps measured: %d" % measured)
	await finish()
	return true


# --- 5: the door ---------------------------------------------------------------------------

## 5: from afar no «E — выйти»; within its reach (1.4 m of the way out) the hint, alone,
## by the door; past ~1.6 m (at 2 m) none; walking into the door for 2 s lets nobody out
## (still the shelter, no door taken, not past the doorway); E away from it does
## nothing; E by it - the tier's room 1.
func test_the_heavy_door_lets_out_by_E_only() -> bool:
	await start_main(16102, IN)
	await physics_frames(5)
	var door := _door()
	check(door != null, "§8к.5 the door up (kind next)")
	if door == null:
		await finish()
		return true
	var out := door.get_entry_point()
	var inward := door.global_basis.z
	inward = Vector3(inward.x, 0.0, inward.z).normalized()
	# From afar.
	var far := _far_spot()
	check(far != Vector3.INF, "control: open floor far from the door and the three")
	place_player(far)
	await physics_frames(5)
	check(_labels(ROOM).is_empty(), "§8к.5 no «E — выйти» from afar (%.1f m)" % flat_distance(player.global_position, out))
	# Within reach and past it.
	place_player(out + inward * 1.4)
	await physics_frames(5)
	var hints := _labels(ROOM)
	check(hints.size() == 1, "§8к.5 «E — выйти» by the door (%.1f m): %d shown" % [flat_distance(player.global_position, out), hints.size()])
	for hint in hints:
		check(flat_distance(hint.global_position, door.global_position) <= 2.0, "§8к.5 the hint at the door: %.1f m off" % flat_distance(hint.global_position, door.global_position))
	check(_labels("E — ").size() == 1, "§8к.5 one hint at a time: %s" % [_labels("E — ").map(func(l: Label3D) -> String: return l.text)])
	place_player(out + inward * 2.0)
	await physics_frames(5)
	check(_labels(ROOM).is_empty(), "§8к.5 no hint past its reach (%.1f m)" % flat_distance(player.global_position, out))
	# Walking into it: nobody out.
	place_player(out + inward * 1.5)
	await physics_frames(2)
	var taken := doors_taken.size()
	var action := move_action(-inward)
	hold(action)
	await game_seconds(2.0)
	release(action)
	await physics_frames(5)
	check(_in_basement() and doors_taken.size() == taken and int(director.run.room) == 0, "§8к.5 walking into the door lets nobody out: in the shelter %s, doors taken %d" % [_in_basement(), doors_taken.size() - taken])
	check((player.global_position - out).dot(inward) > -0.3, "§8к.5 not past the doorway: %.2f m beyond the way out" % -(player.global_position - out).dot(inward))
	# E away from it.
	place_player(far)
	await physics_frames(5)
	await tap(&"interact")
	await game_seconds(1.0)
	check(_in_basement() and director.call(&"talking_ally") == null, "§8к.5 E away from the door does nothing")
	# E by it.
	check(await _out_by_door(), "§8к.5 E by the door: the tier's room 1")
	await finish()
	return true


# --- 6: the three without an outline, in their own warm light ----------------------------

## 10: the teacher's cabinet a big bookcase by his desk, not behind him: drawn touching the desk or within 0.3 m of
## it, its middle not north of his board's, at the right wall (§8к.3); bigger than it was - no lower, 2 m at least,
## a tenth wider; its front to the room and to the game's camera (within 75 degrees), in the game's frame with the
## hero at the teacher's talk point. The cable to its new place: test_the_shelter_wider_every_corner_someones.
func test_the_teachers_bookcase_by_his_desk() -> bool:
	await start_main(16110, IN)
	await physics_frames(10)
	var cabinet := _drawn("teacher_cabinet")
	var desk := _drawn("teacher_desk")
	var board := _drawn("chalkboard")
	check(cabinet != null and desk != null and board != null, "control: drawn - the cabinet %s, the desk %s, the board %s" % [cabinet != null, desk != null, board != null])
	if cabinet == null or desk == null or board == null:
		await finish()
		return true
	var shelves := _footprint(cabinet)
	var table := _footprint(desk)
	var apart := _apart(shelves, table)
	check(apart <= BY_THE_DESK, "§8к.10 the cabinet by the teacher's desk: %.2f m from it (the cabinet %s, the desk %s)" % [apart, shelves, table])
	var middle := _middle(shelves)
	var behind := _middle(_footprint(board))
	check(middle.y >= behind.y, "§8к.10 the cabinet not north of the board: its middle %s, the board's %s" % [middle, behind])
	var half: Vector2 = arena.layout.size * 0.5
	var rect: Variant = _print_rect(cabinet)
	check(rect is Rect2 and (rect as Rect2).end.x >= half.x - 1.0, "§8к.3 the cabinet at the right wall: %s" % [rect])
	var size := _drawn_box(cabinet).size
	check(size.y >= maxf(TALLER_THAN_A_MAN, CABINET_WAS.y - 0.02), "§8к.10 the cabinet a man's height and more, no lower than it was: %.2f m (was %.2f)" % [size.y, CABINET_WAS.y])
	check(size.x >= CABINET_WAS.x * WIDER, "§8к.10 the cabinet wider than it was: %.2f m (was %.2f)" % [size.x, CABINET_WAS.x])
	var front_3d: Vector3 = arena.global_basis.inverse() * cabinet.global_basis.z
	var front := Vector2(front_3d.x, front_3d.z).normalized()
	check(front.dot(-middle.normalized()) > 0.0, "§8к.10 the cabinet facing into the room: its front %s at %s" % [front, middle])
	var place: Node = _places().get(&"teacher")
	check(place != null, "control: the teacher")
	if place != null:
		place_player(TRIO.ask_place(place, &"talk_from"))
		await _snap()
		var camera := tree.root.get_camera_3d()
		check(camera != null, "control: the game's camera")
		if camera != null:
			var to_camera := _flat_local(camera.global_position) - middle
			check(front.dot(to_camera.normalized()) >= FACING_CAMERA, "§8к.10 its shelves to the game's camera: %.0f degrees off it" % rad_to_deg(absf(front.angle_to(to_camera))))
			var framed: Variant = _in_game_frame(camera, _world(middle) + Vector3.UP * size.y * 0.5)
			check(framed is Vector2 and absf((framed as Vector2).x) <= 0.99 and absf((framed as Vector2).y) <= 0.99, "§8к.10 the cabinet in the game's frame with the hero by the teacher: at %s of its half-width and half-height" % [framed])
	await finish()
	return true


## 9-10: the doctor's zone is not touched - her place as accepted: the seat's and the cart's kits, she by her seat,
## her talk point - within 0.1 m. The ways to her and the door 1.6 m wide past the car:
## test_the_zones_dense_the_ways_kept.
func test_the_doctors_place_kept() -> bool:
	await start_main(16111, IN)
	await physics_frames(10)
	var layout: RoomLayout = arena.layout
	for kind: String in DOCTORS_KITS:
		var at := Vector2.INF
		for i in layout.obstacles.size():
			if String(layout.obstacle_kind(i)) == kind:
				at = layout.obstacles[i].get_center()
		var was: Vector2 = DOCTORS_KITS[kind]
		check(at != Vector2.INF and at.distance_to(was) <= KEPT, "§8к.10 the doctor's place kept: %s at %s (was %s)" % [kind, at, was])
	var place: Node = _places().get(&"doctor")
	check(place != null, "control: the doctor")
	if place != null:
		var at := _flat_local(TRIO.figure_of(place).global_position)
		check(at.distance_to(DOCTOR_AT) <= KEPT, "§8к.10 the doctor where she was: %s (was %s)" % [at, DOCTOR_AT])
		var talk: Variant = TRIO.ask_place(place, &"talk_from")
		var point: Vector2 = _flat_local(talk) if talk is Vector3 else Vector2.INF
		check(point.distance_to(DOCTOR_TALK) <= KEPT, "§8к.10 her talk point where it was: %s (was %s)" % [point, DOCTOR_TALK])
	await finish()
	return true
