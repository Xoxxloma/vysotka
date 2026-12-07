## Acceptance, task 27 section 7 (the author's bugs/3_scaffold.png: «этажерки» of thin sticks and two
## boards - a stand-in): every scaffold of tiers 1 and 2, every room plain and mirrored, as built. By
## the task:
##   - Soviet tubular scaffolding: diagonal braces on both sides; 2 lifts of decking of boards with
##     toe boards; a ladder leaning on it; a sagging net or tarp over the top;
##   - the size: a span of 2.5 x 1.2 m at least, 2 lifts - a mass in the room, not furniture;
##   - a repair round it of the ready props: a paint bucket, plaster sacks, a roll, paint spots on
##     the floor;
##   - an obstacle: its collision by its outline, no way under the lower lift.
## Measured on the built geometry - the scaffold's structure probed by rays on a collision layer of
## the test's own - not by ScaffoldLook's numbers. No signal colour on it (§10.8). The tubes and
## couplers, the timber's look: the author's eye (the frames).
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const MARK := "class_name ScaffoldLook"
## §7: the span at least (the long side, the short side), this slack (the plan is measured by whole
## cells of the rays' grid: half a cell at each edge).
const SPAN := Vector2(2.5, 1.2)
const SLACK := 0.04
## The rays' layer: the test's own (nothing of the game's on it).
const PROBE := 1 << 31
## The rays' grid over a deck.
const STEP := 0.04


static func _rooms() -> Array[StringName]:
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


static func _in_prop(node: Node, top: Node) -> bool:
	var at := node
	while at != null and at != top:
		if at.has_meta(&"prop"):
			return true
		at = at.get_parent()
	return false


## `mesh`'s box in `scaffold`'s frame.
static func _local_box(scaffold: Node3D, mesh: MeshInstance3D) -> AABB:
	return scaffold.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()


## The scaffold's structure: its meshes (not props) standing from near the floor up past 1.5 m.
static func _structure(scaffold: Node3D) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for node in scaffold.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or _in_prop(mesh, scaffold):
			continue
		var box := _local_box(scaffold, mesh)
		if box.position.y <= 0.5 and box.end.y >= 1.5:
			out.append(mesh)
	return out


## A point in the scaffold's frame by its long axis `a`, across it `c`, height `y`.
static func _p(long_x: bool, a: float, c: float, y: float) -> Vector3:
	return Vector3(a, y, c) if long_x else Vector3(c, y, a)


## The structure's meshes as bodies on the test's layer (children of the meshes: their transforms).
func _probe(meshes: Array[MeshInstance3D]) -> Array[Node]:
	var bodies: Array[Node] = []
	for mesh in meshes:
		var shape := mesh.mesh.create_trimesh_shape()
		if shape == null:
			continue
		shape.backface_collision = true
		var body := StaticBody3D.new()
		body.name = "QaProbe"
		body.collision_layer = PROBE
		body.collision_mask = 0
		var holder := CollisionShape3D.new()
		holder.shape = shape
		body.add_child(holder)
		mesh.add_child(body)
		bodies.append(body)
	return bodies


## The first hit of the structure on a ray in the scaffold's frame; Vector3.INF for none.
func _hit(scaffold: Node3D, from: Vector3, to: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(scaffold.to_global(from), scaffold.to_global(to), PROBE)
	query.hit_back_faces = true
	var hit := scaffold.get_world_3d().direct_space_state.intersect_ray(query)
	return Vector3.INF if hit.is_empty() else scaffold.to_local(hit["position"] as Vector3)


## A deck: the level the most rays down from `from_y` stop at (over 0.3 m) - {"y": its top, "plan":
## Rect2 of the hits there (x, z of the scaffold's frame, one grid step added), "cover": the share of
## the plan's cells hit there}; {} for none.
func _deck(scaffold: Node3D, box: AABB, from_y: float) -> Dictionary:
	var hits: Array[Vector3] = []
	var x := box.position.x + STEP * 0.5
	while x < box.end.x:
		var z := box.position.z + STEP * 0.5
		while z < box.end.z:
			var hit := _hit(scaffold, Vector3(x, from_y, z), Vector3(x, -0.1, z))
			if hit != Vector3.INF and hit.y > 0.3:
				hits.append(hit)
			z += STEP
		x += STEP
	var counts: Dictionary[int, int] = {}
	for hit in hits:
		var key := roundi(hit.y / 0.03)
		counts[key] = int(counts.get(key, 0)) + 1
	var best := -1
	for key: int in counts:
		if best < 0 or counts[key] > counts[best]:
			best = key
	if best < 0:
		return {}
	var level := best * 0.03
	# The plan seen from just over the deck (under its guard rails, which hide its edge from above).
	hits.clear()
	x = box.position.x + STEP * 0.5
	while x < box.end.x:
		var z := box.position.z + STEP * 0.5
		while z < box.end.z:
			var hit := _hit(scaffold, Vector3(x, level + 0.3, z), Vector3(x, level - 0.3, z))
			if hit != Vector3.INF:
				hits.append(hit)
			z += STEP
		x += STEP
	var on: Array[Vector3] = []
	for hit in hits:
		if absf(hit.y - level) <= 0.05:
			on.append(hit)
	# The deck's plan: the grid's lines (columns along x, rows along z) mostly hit at the level, or
	# almost all on its toe boards just over it. A ladder's rung or a brace crossing the level hits a
	# few cells of a line only - not the deck.
	var spans: Array[Vector2i] = []
	for axis in 2:
		var at_level: Dictionary[int, int] = {}
		var with_toes: Dictionary[int, int] = {}
		for hit in hits:
			if hit.y < level - 0.05 or hit.y > level + 0.25:
				continue
			var key := floori(((hit.x - box.position.x) if axis == 0 else (hit.z - box.position.z)) / STEP)
			with_toes[key] = int(with_toes.get(key, 0)) + 1
			if absf(hit.y - level) <= 0.05:
				at_level[key] = int(at_level.get(key, 0)) + 1
		var most_level := 0
		var most_toes := 0
		for key: int in with_toes:
			most_level = maxi(most_level, int(at_level.get(key, 0)))
			most_toes = maxi(most_toes, with_toes[key])
		var span := Vector2i(1 << 30, -(1 << 30))
		for key: int in with_toes:
			if int(at_level.get(key, 0)) >= most_level * 0.5 or with_toes[key] >= most_toes * 0.7:
				span = Vector2i(mini(span.x, key), maxi(span.y, key))
		spans.append(span)
	var plan := Rect2(box.position.x + spans[0].x * STEP, box.position.z + spans[1].x * STEP,
		(spans[0].y - spans[0].x + 1) * STEP, (spans[1].y - spans[1].x + 1) * STEP)
	var ys: Array[float] = []
	var inside := 0
	for hit in on:
		if plan.has_point(Vector2(hit.x, hit.z)):
			inside += 1
			ys.append(hit.y)
	ys.sort()
	var cells := (spans[0].y - spans[0].x + 1) * (spans[1].y - spans[1].x + 1)
	return {"y": ys[ys.size() / 2], "plan": plan, "cover": inside / maxf(cells, 1.0)}


## The share of a deck's long edge (`side` -1 / +1 across it) with a board standing on it: rays down
## from 0.4 m over the deck in a strip 0.1 m in from the edge stop 0.08 m over the deck.
func _toe_share(scaffold: Node3D, deck: Dictionary, side: int) -> float:
	var plan: Rect2 = deck["plan"]
	var y: float = deck["y"]
	var long_x := plan.size.x >= plan.size.y
	var a0 := plan.position.x if long_x else plan.position.y
	var a1 := plan.end.x if long_x else plan.end.y
	var edge := (plan.position.y if long_x else plan.position.x) if side < 0 else (plan.end.y if long_x else plan.end.x)
	var total := 0
	var up := 0
	var a := a0 + 0.15
	while a < a1 - 0.15:
		total += 1
		for k in range(-3, 6):
			var c := edge - side * 0.02 * k
			var hit := _hit(scaffold, _p(long_x, a, c, y + 0.4), _p(long_x, a, c, y - 0.05))
			if hit != Vector3.INF and hit.y >= y + 0.08:
				up += 1
				break
		a += STEP
	return float(up) / maxf(total, 1.0)


## How far past a side of `plan` the structure reaches at height `h` (the most of the rays in to the
## side along it); -1 for nothing past it. `along` true: a side at the long axis' end.
func _outward(scaffold: Node3D, plan: Rect2, along: bool, side: int, h: float) -> float:
	var long_x := plan.size.x >= plan.size.y
	var a0 := plan.position.x if long_x else plan.position.y
	var a1 := plan.end.x if long_x else plan.end.y
	var c0 := plan.position.y if long_x else plan.position.x
	var c1 := plan.end.y if long_x else plan.end.x
	var edge := (a0 if side < 0 else a1) if along else (c0 if side < 0 else c1)
	var l0 := c0 if along else a0
	var l1 := c1 if along else a1
	var most := -1.0
	var l := l0
	while l <= l1:
		var from := _p(long_x, edge + side * 0.7, l, h) if along else _p(long_x, l, edge + side * 0.7, h)
		var to := _p(long_x, edge, l, h) if along else _p(long_x, l, edge, h)
		var hit := _hit(scaffold, from, to)
		if hit != Vector3.INF:
			var at := (hit.x if long_x else hit.z) if along else (hit.z if long_x else hit.x)
			most = maxf(most, (at - edge) * side)
		l += 0.02
	return most


## A diagonal on a long side (`side` -1 / +1 across): seen from outside, between the standards (hit at
## every height), something that moves along the side with the height.
func _braced(scaffold: Node3D, plan: Rect2, side: int, low_deck: float) -> bool:
	var long_x := plan.size.x >= plan.size.y
	var a0 := plan.position.x if long_x else plan.position.y
	var a1 := plan.end.x if long_x else plan.end.y
	var c0 := plan.position.y if long_x else plan.position.x
	var c1 := plan.end.y if long_x else plan.end.x
	var edge := c0 if side < 0 else c1
	var heights: Array[float] = []
	for i in 4:
		heights.append(lerpf(0.3, low_deck - 0.2, float(i) / 3.0))
	var along: Array[float] = []
	var a := a0 + 0.05
	while a < a1 - 0.05:
		along.append(a)
		a += 0.02
	var hits: Array[PackedByteArray] = []
	for h in heights:
		var row := PackedByteArray()
		row.resize(along.size())
		for k in along.size():
			var hit := _hit(scaffold, _p(long_x, along[k], edge + side * 0.5, h), _p(long_x, along[k], (c0 + c1) * 0.5, h))
			row[k] = 1 if hit != Vector3.INF else 0
		hits.append(row)
	# The standards: hit at every height (and two cells round them).
	var upright := PackedByteArray()
	upright.resize(along.size())
	for k in along.size():
		var all := true
		for row in hits:
			all = all and row[k] == 1
		if all:
			for j in range(maxi(0, k - 2), mini(along.size(), k + 3)):
				upright[j] = 1
	var free: Array[Array] = []
	for row in hits:
		var at: Array[float] = []
		for k in along.size():
			if row[k] == 1 and upright[k] == 0:
				at.append(along[k])
		if at.is_empty():
			return false
		free.append(at)
	for low: float in free[0]:
		var nearest := INF
		for high: float in free[-1]:
			nearest = minf(nearest, absf(high - low))
		if nearest >= 0.1:
			return true
	return false


## A sagging net or tarp over the top: a mesh (not of the structure, not a prop) all of it 0.3 m over
## the upper deck at least, over the deck's plan, its middle lower than its edges by 0.1 m.
func _cover(scaffold: Node3D, structure: Array[MeshInstance3D], upper: Dictionary) -> String:
	var plan: Rect2 = upper["plan"]
	for node in scaffold.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or structure.has(mesh) or _in_prop(mesh, scaffold):
			continue
		var box := _local_box(scaffold, mesh)
		if box.position.y < float(upper["y"]) + 0.3:
			continue
		var over := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
		if not over.encloses(plan.grow(-0.15)):
			return "%s over %s, not the deck's plan %s" % [mesh.name, over, plan]
		var to_scaffold := scaffold.global_transform.affine_inverse() * mesh.global_transform
		var middle := INF
		var nearest := INF
		for surface in mesh.mesh.get_surface_count():
			for point: Vector3 in mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var at := to_scaffold * point
				var off := Vector2(at.x, at.z).distance_to(plan.get_center())
				if off < nearest:
					nearest = off
					middle = at.y
		var sag := box.end.y - middle
		return "" if sag >= 0.1 else "%s sags %.2f m only" % [mesh.name, sag]
	return "no net or tarp over the top"


## The signals worn by the scaffold's own meshes (not the props: they have tests of their own).
func _signals(scaffold: Node3D) -> PackedStringArray:
	var wrong := PackedStringArray()
	for node in scaffold.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or _in_prop(mesh, scaffold):
			continue
		var materials: Array[Material] = [mesh.material_override]
		for surface in mesh.mesh.get_surface_count():
			materials.append(mesh.get_surface_override_material(surface) if mesh.get_surface_override_material(surface) != null else mesh.mesh.surface_get_material(surface))
		if mesh.mesh is PrimitiveMesh:
			materials.append((mesh.mesh as PrimitiveMesh).material)
		for material in materials:
			var base := material as BaseMaterial3D
			if base != null and COLORS.signal_of(base.albedo_color) != &"":
				wrong.append("%s %s" % [mesh.name, base.albedo_color])
	return wrong


func _solid_at(at: Vector3, body: CollisionObject3D) -> bool:
	var query := PhysicsPointQueryParameters3D.new()
	query.position = at
	query.collision_mask = body.collision_layer
	for hit: Dictionary in arena.get_world_3d().direct_space_state.intersect_point(query, 16):
		if hit["collider"] == body:
			return true
	return false


## Task 27 §7: each scaffold as built - its span, two lifts of boards with toe boards, a leaning ladder,
## braces on both sides, a sagging net over it, the repair round it, solid by its outline.
func test_every_scaffold_by_section_7() -> bool:
	if not awaits_text(MARK, "task 27 §7: the scaffolds (game-developer-3's ScaffoldLook)"):
		return true
	if ObstacleLook.available_props().is_empty():
		pending("task 27 §7: the props' models absent here - the rooms are not dressed, no scaffold built")
		return true
	await start_main(27701)
	var props := ObstacleLook.available_props()
	var seen := 0
	for id in _rooms():
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var indices: Array[int] = []
			for index in layout.obstacles.size():
				if layout.obstacle_kind(index) == PlaceRooms.SCAFFOLD:
					indices.append(index)
			if indices.is_empty():
				continue
			arena.build(layout)
			await physics_frames(2)
			for index in indices:
				var label := "%s%s obstacle %d" % [id, " mirrored" if mirrored else "", index]
				var rect: Rect2 = layout.obstacles[index]
				var holder := arena.get_node_or_null("Geometry/Look/Obstacle%d" % index) as Node3D
				var scaffold: Node3D = null
				if holder != null:
					for child in holder.get_children():
						if child is Node3D and not _structure(child as Node3D).is_empty():
							scaffold = child as Node3D
				check(scaffold != null, "§7 %s: a scaffold built" % label)
				if scaffold == null:
					continue
				seen += 1
				var structure := _structure(scaffold)
				var probes := _probe(structure)
				await physics_frames(2)
				var box := AABB()
				for n in structure.size():
					box = _local_box(scaffold, structure[n]) if n == 0 else box.merge(_local_box(scaffold, structure[n]))
				var upper := _deck(scaffold, box, box.end.y + 0.3)
				var lower: Dictionary = {} if upper.is_empty() else _deck(scaffold, box, float(upper["y"]) - 0.2)
				check(not upper.is_empty() and not lower.is_empty(), "§7 %s: two lifts of decking" % label)
				if upper.is_empty() or lower.is_empty():
					for probe in probes:
						probe.queue_free()
					continue
				var plans: Array[Rect2] = [lower["plan"], upper["plan"]]
				print("SCAFFOLD %s: lifts at %.2f / %.2f m, plans %s / %s, cover %.2f / %.2f" % [label, lower["y"], upper["y"], plans[0].size, plans[1].size, lower["cover"], upper["cover"]])
				# Two lifts, a mass in the room: the lower one over a crouch, the upper a lift over it.
				check(float(lower["y"]) >= 0.6 and float(upper["y"]) - float(lower["y"]) >= 0.8,
					"§7 %s: two lifts - at %.2f and %.2f m" % [label, lower["y"], upper["y"]])
				for n in 2:
					var deck: Dictionary = [lower, upper][n]
					var plan := plans[n]
					var lift: String = ["the lower lift", "the upper lift"][n]
					check(float(deck["cover"]) >= 0.6, "§7 %s: %s decked with boards - %.0f %% of its plan" % [label, lift, float(deck["cover"]) * 100.0])
					var long := maxf(plan.size.x, plan.size.y)
					var short := minf(plan.size.x, plan.size.y)
					check(long >= SPAN.x - SLACK and short >= SPAN.y - SLACK,
						"§7 %s: the span 2.5 x 1.2 m at least - %s %.2f x %.2f m" % [label, lift, long, short])
					for side: int in [-1, 1]:
						var share := _toe_share(scaffold, deck, side)
						check(share >= 0.7, "§7 %s: %s's long edge %d with a toe board - %.0f %% of it" % [label, lift, side, share * 100.0])
				# A ladder leaning on it: at a side, past the lower lift's plan near the floor, nearer it higher up.
				var ladder := ""
				for along: bool in [true, false]:
					for side: int in [-1, 1]:
						var foot := _outward(scaffold, plans[0], along, side, 0.25)
						var high := _outward(scaffold, plans[0], along, side, float(lower["y"]) + 0.1)
						if high >= 0.01 and foot >= high + 0.05:
							ladder = "%s %d (%.2f m out at the foot, %.2f m at the lift)" % ["end" if along else "side", side, foot, high]
				print("SCAFFOLD %s: ladder %s" % [label, ladder if ladder != "" else "none"])
				check(ladder != "", "§7 %s: a ladder leaning on it (from the floor past the lower lift)" % label)
				for side: int in [-1, 1]:
					check(_braced(scaffold, plans[0], side, float(lower["y"])), "§7 %s: diagonal braces on the long side %d" % [label, side])
				var cover := _cover(scaffold, structure, upper)
				check(cover == "", "§7 %s: a sagging net or tarp over the top: %s" % [label, cover])
				# The repair round it: the props near, a roll, paint spots on the floor.
				var near := Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(1.0)
				var found: Dictionary[String, bool] = {}
				var spots := 0
				for node in holder.find_children("*", "Node3D", true, false):
					var thing := node as Node3D
					if thing.has_meta(&"prop"):
						var at := scaffold.to_local(thing.global_position)
						if near.has_point(Vector2(at.x, at.z)):
							found[str(thing.get_meta(&"prop"))] = true
						continue
					var mesh := thing as MeshInstance3D
					if mesh == null or mesh.mesh == null or _in_prop(mesh, scaffold):
						continue
					var part := _local_box(scaffold, mesh)
					if not near.intersects(Rect2(part.position.x, part.position.z, part.size.x, part.size.z)):
						continue
					if part.size.y <= 0.02 and part.position.y <= 0.03:
						spots += 1
					elif mesh.mesh is CylinderMesh and part.end.y <= 0.4 and maxf(part.size.x, part.size.z) >= 0.4:
						found["roll"] = true
				for prop: String in ["bucket", "sack"]:
					if props.has(prop):
						check(found.has(prop), "§7 %s: the repair's %s from the ready props near it (seen: %s)" % [label, prop, found.keys()])
				check(found.has("roll") or found.keys().any(func(key: String) -> bool: return key.contains("roll")), "§7 %s: a roll lying by it" % label)
				check(spots >= 3, "§7 %s: paint spots on the floor - %d" % [label, spots])
				var wrong := _signals(scaffold)
				check(wrong.is_empty(), "§10.8 %s: no signal colour on the scaffold: %s" % [label, wrong])
				# An obstacle: solid by its outline, the hero's too; no way under the lower lift.
				var body := arena.get_node_or_null("Geometry/Obstacle%d" % index) as CollisionObject3D
				check(body != null, "§7 %s: its collision body" % label)
				if body != null:
					check((player.collision_mask & body.collision_layer) != 0, "§7 %s: the hero meets its collision" % label)
					var inside := rect.grow(-0.05)
					var solid := 0
					var points := 0
					for u: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
						for v: float in [0.0, 0.5, 1.0]:
							for h: float in [0.3, float(lower["y"]) - 0.2]:
								points += 1
								var at := inside.position + inside.size * Vector2(u, v)
								if _solid_at(arena.to_global(Vector3(at.x, h, at.y)), body):
									solid += 1
					check_eq(solid, points, "§7 %s: solid all over its outline, under the lower lift too" % label)
					var outside := rect.grow(0.12)
					var stray := 0
					for u: float in [0.0, 0.5, 1.0]:
						for v: float in [0.0, 0.5, 1.0]:
							if u == 0.5 and v == 0.5:
								continue
							var at := outside.position + outside.size * Vector2(u, v)
							if _solid_at(arena.to_global(Vector3(at.x, 0.3, at.y)), body):
								stray += 1
					check_eq(stray, 0, "§7 %s: its collision no wider than its outline" % label)
					var open: Vector2 = arena.nav.nearest_open(rect.get_center())
					check(not rect.grow(-0.01).has_point(open), "§7 %s: no walking into it - the nearest open floor %s" % [label, open])
				# What is seen is within its collision (the hero not through its tubes).
				var one := arena.to_global(Vector3(rect.position.x, 0.0, rect.position.y))
				var two := arena.to_global(Vector3(rect.end.x, 0.0, rect.end.y))
				var solid_plan := Rect2(Vector2(one.x, one.z), Vector2.ZERO).expand(Vector2(two.x, two.z))
				for mesh in structure:
					var seen_box := mesh.global_transform * mesh.get_aabb()
					var plan_box := Rect2(seen_box.position.x, seen_box.position.z, seen_box.size.x, seen_box.size.z)
					check(solid_plan.grow(0.05).encloses(plan_box), "§7 %s: %s within its collision %s: %s" % [label, mesh.name, solid_plan, plan_box])
				for probe in probes:
					probe.queue_free()
				await physics_frames(1)
	check(seen >= 2, "control: scaffolds looked at: %d" % seen)
	await finish()
	return true
