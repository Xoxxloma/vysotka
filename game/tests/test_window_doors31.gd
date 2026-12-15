## Task 31.9c (the lead before the author's playtest: «визуальный баг - двери
## выхода рисуются поверх окон»): on tier 2 a door's bay is blind wall - no
## window drawn (its glass, frame, sill and lintel) crosses a door drawn (its
## doorway, steel frame, transom and leaves) or a way in of the enemies on the
## same wall at its height: 0.85 m of blind wall between them (the lead's, room
## for a pilaster). On a classic hall's double far wall (6 m) the city's windows
## in a second row over the doors (the lead: «вторым ярусом над дверями») - in
## every bay, over each door, their sills' foot 0.5 m over its head. Every room
## of tier 2 - the paths' pools, the crowding's rooms, the rest, the boss's
## rooms, «Капремонт»'s, the stairs - plain and mirrored, at three seeds.
## Measured on the drawn nodes, not on the layout's numbers: the windows 1.5 m
## from a door's middle stood 0.3-0.7 m into its frame and transom.
extends TestCase

const SEEDS: Array[int] = [0, 1, 7]
## The least blind wall between a window's trim and a door's frame at one
## height (the lead's 0.85 less 0.02 of the measure).
const PIER_LEAST := 0.83
## The upper row's sill (drawn) over a door's head (drawn), the lead's.
const OVER_DOOR := 0.5


## Every room tier 2 can build.
static func rooms() -> Array[StringName]:
	var out: Array[StringName] = []
	for path: StringName in RoomTemplates.TIER2_POOL:
		for id: StringName in RoomTemplates.TIER2_POOL[path] + RoomTemplates.SmallRooms.places(path, 2):
			if not out.has(id):
				out.append(id)
	out.append(StringName(RoomTemplates.T2_PREFIX + String(RoomTemplates.TIER_REST)))
	out.append(RoomTemplates.TIER2_BOSS)
	out.append(AssemblyHall.ID)
	out.append_array(CapitalRooms.TIER_2)
	out.append(Stairway.ID)
	return out


func _arena(id: StringName, mirrored: bool, seed: int) -> Arena:
	var before := RoomLook.enabled
	RoomLook.enabled = true
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(id, mirrored, null, seed)
	add_node(arena)
	RoomLook.enabled = before
	return arena


## The box (in `arena`'s space) of `node`'s drawn meshes; none: no size.
static func _drawn(arena: Node3D, node: Node3D) -> AABB:
	var out := AABB()
	var any := false
	var to_arena := arena.global_transform.affine_inverse()
	var meshes: Array[Node] = [node]
	meshes.append_array(node.find_children("*", "MeshInstance3D", true, false))
	for item in meshes:
		var mesh := item as MeshInstance3D
		if mesh == null or mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var box: AABB = (to_arena * mesh.global_transform) * mesh.get_aabb()
		out = box.merge(out) if any else box
		any = true
	return out


## The wall a drawn box stands by: 0 north, 1 south, 2 west, 3 east.
static func _wall(layout: RoomLayout, box: AABB) -> int:
	var room := layout.bounds()
	var c := box.get_center()
	var to_wall := [absf(c.z - room.position.y), absf(c.z - room.end.y), absf(c.x - room.position.x), absf(c.x - room.end.x)]
	return to_wall.find(to_wall.min())


## `box`'s span along `wall`.
static func _along(box: AABB, wall: int) -> Vector2:
	return Vector2(box.position.x, box.end.x) if wall < 2 else Vector2(box.position.z, box.end.z)


## The drawn windows of `arena` (a holder with its glass).
static func _windows(arena: Arena) -> Array[AABB]:
	var out: Array[AABB] = []
	for node in arena.find_children("Window*", "Node3D", true, false):
		if node.get_children().any(func(child: Node) -> bool: return child is MeshInstance3D and (child as MeshInstance3D).mesh is QuadMesh):
			out.append(_drawn(arena, node))
	return out


## The drawn doors and ways in of `arena`: [label, box].
static func _openings(arena: Arena) -> Array:
	var out: Array = []
	for door in arena.get_doors():
		out.append(["door %s" % door.name, _drawn(arena, door)])
	for node in arena.find_children("*", "Node3D", true, false):
		if node is EntryPoint:
			out.append(["way in %s" % (node as EntryPoint).kind, _drawn(arena, node as Node3D)])
	return out


func test_no_window_drawn_over_a_door_on_tier_2() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone")
		return true
	var windows := 0
	var beside := 0
	var over := 0
	var halls := {}
	for id in rooms():
		for mirrored: bool in [false, true]:
			for seed in SEEDS:
				var arena := _arena(id, mirrored, seed)
				await physics_frames(1)
				var layout := arena.layout
				var label := "%s%s seed %d" % [id, " mirrored" if mirrored else "", seed]
				var openings := _openings(arena)
				check(not openings.is_empty(), "control %s: its doors and ways in drawn" % label)
				var own := _windows(arena)
				windows += own.size()
				if ClassicHall.HALLS.has(id) and not own.is_empty():
					halls[id] = true
				if ClassicHall.raised(layout):
					over += _upper_row(arena, label, openings)
				for window in own:
					var wall := _wall(layout, window)
					var span := _along(window, wall)
					for opening: Array in openings:
						var box: AABB = opening[1]
						if box.size == Vector3.ZERO or _wall(layout, box) != wall:
							continue
						var high := minf(window.end.y, box.end.y) - maxf(window.position.y, box.position.y)
						if high <= 0.0:
							continue
						var other := _along(box, wall)
						var pier := maxf(other.x - span.y, span.x - other.y)
						if pier < 1.5:
							beside += 1
						check(pier >= PIER_LEAST, "31.9c %s: a window [%.2f, %.2f] %.2f m clear of %s [%.2f, %.2f] (at least %.2f)" % [label, span.x, span.y, pier, opening[0], other.x, other.y, PIER_LEAST])
				arena.queue_free()
				await frames(1)
	# Controls: the windows are there to cross, some of them by a door.
	check(windows >= 60, "control: the windows of tier 2 drawn (%d)" % windows)
	check(beside >= 10, "control: windows beside doors measured (%d)" % beside)
	check(over >= 40, "control: doors under the upper row measured (%d)" % over)
	for id: StringName in ClassicHall.HALLS:
		check(halls.has(id), "control %s: its city's windows still there" % id)
	return true


## The double far wall's upper row of `arena`: a window in every bay (each its
## own), one over each door of the far wall, its foot OVER_DOOR over the door's
## head. Returns the doors measured.
func _upper_row(arena: Arena, label: String, openings: Array) -> int:
	var layout := arena.layout
	var upper: Array[AABB] = []
	for node in arena.find_children("WindowUpper*", "Node3D", true, false):
		upper.append(_drawn(arena, node))
	var bays := ClassicHall.bays(layout.size.x)
	check(upper.size() == bays.size(), "31.9c %s: an upper window a bay: %d of %d" % [label, upper.size(), bays.size()])
	var measured := 0
	for opening: Array in openings:
		var box: AABB = opening[1]
		if not String(opening[0]).begins_with("door") or _wall(layout, box) != 0:
			continue
		measured += 1
		var above := upper.filter(func(window: AABB) -> bool: return minf(window.end.x, box.end.x) - maxf(window.position.x, box.position.x) > 0.3)
		check(not above.is_empty(), "31.9c %s: an upper window over %s" % [label, opening[0]])
		for window: AABB in above:
			check(window.position.y >= box.end.y + OVER_DOOR - 0.01, "31.9c %s: the upper window's foot %.2f m over %s's head %.2f" % [label, window.position.y, opening[0], box.end.y])
	return measured
