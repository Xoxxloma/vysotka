## Acceptance, rules 8d.8 and 22 (task 13, D-048; R-67 bd58139; game-developer2's
## f155560): the ducts' masses cut low. The measure (R-67): one standing close behind a
## mass, on the far side from the camera, is seen from the game's camera at his waist
## (0.9 m) and his crown (1.7 m) - the rays from the camera to those points meet
## nothing drawn - at every mass of every place, plain and mirrored.
## The hero stands there (his centre his radius off the mass's north face, every half
## metre along it where the floor is free), aiming south (the camera's lead toward
## the aim, its full 1 m, the worst case), the camera snapped to him as the game holds
## it (its bounds); a ray meets what the room draws - each visible mesh by its
## triangles, not the bodies (a mass's body, the rivets' stop, stays 2.2 m high).
## The top of the mass a slab, not see-through (§8d.8): its meshes are opaque.
## Till the code holds `const MASS_KEY := &"vent/mass_height"`, PENDING.
##
## ДЕФЕКТ Q-30 (f155560; game-developer2), closed in 8f9c544: the masses were cut at
## 1.2 m, what hung on their faces was not - the enemies' grates (1.9-2.6 m), the
## breaches (to 3 m), the Housekeeper's eye, the fans' board and its beacon in the air
## over the cut; in vent_box a grate's frame hid the waist of one behind the mass.
extends "res://tests/qa/qa_base.gd"

const MARK := "const MASS_KEY := &\"vent/mass_height\""
const MASSES: Array[StringName] = [&"duct_wall", &"duct"]
const HERO_RADIUS := 0.4
const WAIST := 0.9
const CROWN := 1.7
const STEP := 0.5

var _triangles: Dictionary = {}


## The triangles of `mesh` (cached), or null when they cannot be had.
func _tri(mesh: Mesh) -> TriangleMesh:
	var key := mesh.get_rid().get_id()
	if not _triangles.has(key):
		_triangles[key] = mesh.generate_triangle_mesh()
	return _triangles[key]


## What the room draws on the segment `from`-`to`: the names of the meshes it crosses.
func _drawn_on(from: Vector3, to: Vector3) -> Array[String]:
	var out: Array[String] = []
	for node in arena.find_children("*", "MeshInstance3D", true, false):
		var m := node as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree() or m.is_queued_for_deletion():
			continue
		if not (m.global_transform * m.get_aabb()).intersects_segment(from, to):
			continue
		var tri := _tri(m.mesh)
		var crossed := true
		if tri != null and tri.has_method(&"intersect_segment"):
			var local := m.global_transform.affine_inverse()
			var hit: Dictionary = tri.call(&"intersect_segment", local * from, local * to)
			crossed = not hit.is_empty()
		if crossed:
			out.append(String(arena.get_path_to(m)))
	return out


func test_one_close_behind_a_mass_is_seen_from_his_waist() -> bool:
	if not awaits_text(MARK, "rules 8d.8 (R-67): the masses' measure"):
		return true
	await start_main(13301, {&"creep/damage": 0.0, &"player/max_hp": 100000.0, &"env/count_max": 0.0})
	no_hit_stop()
	await stage()
	var camera := tree.root.get_camera_3d()
	var rig := camera.get_parent() if camera != null else null
	check(rig != null and rig.has_method(&"snap_to_target"), "control: the game's camera rig")
	var spots := 0
	var masses := 0
	var tops: Array[String] = []
	for id: StringName in PlaceRooms.IDS:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var mine: Array[int] = []
			for o in layout.obstacles.size():
				if MASSES.has(layout.obstacle_kind(o)):
					mine.append(o)
			if mine.is_empty():
				continue
			arena.build(layout)
			await physics_frames(2)
			camera = tree.root.get_camera_3d()
			rig = camera.get_parent()
			for o: int in mine:
				masses += 1
				var rect := layout.obstacles[o]
				var z := rect.position.y - HERO_RADIUS - 0.01
				var x := rect.position.x + HERO_RADIUS
				while x <= rect.end.x - HERO_RADIUS + 0.001:
					var at := Vector2(x, z)
					x += STEP
					if not layout.is_free(at, HERO_RADIUS - 0.02):
						continue
					var spot := arena.to_global(Vector3(at.x, 0.0, at.y))
					place_player(spot)
					aim(Vector3.BACK)
					await physics_frames(1)
					rig.call(&"snap_to_target")
					var eye := camera.global_position
					spots += 1
					for height: float in [WAIST, CROWN]:
						var target := spot + Vector3.UP * height
						var drawn := _drawn_on(eye, target)
						check(drawn.is_empty(), "§8d.8 (R-67) %s: one close behind the mass %s at x %.1f seen at %.1f m - the camera's ray meets %s" % [label, rect, at.x, height, drawn])
			# The mass's top a slab, not see-through.
			for node in arena.find_children("Cut*", "MeshInstance3D", true, false):
				var cut := node as MeshInstance3D
				for i in (cut.mesh.get_surface_count() if cut.mesh != null else 0):
					var material := cut.get_active_material(i) as BaseMaterial3D
					if material != null and material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
						tops.append("%s %s" % [label, cut.name])
	check(tops.is_empty(), "§8d.8 the masses' tops solid, not see-through: %s" % [tops])
	check(masses >= 6, "control: masses met: %d" % masses)
	check(spots >= 20, "control: spots close behind them: %d" % spots)
	print("NOTE masses %d, spots %d" % [masses, spots])
	await finish()
	return true


## How high the room draws over `rect` (the meshes whose middle stands on it; the ways
## in left out).
func _drawn_top(rect: Rect2) -> float:
	var top := -INF
	for node in arena.find_children("*", "MeshInstance3D", true, false):
		var m := node as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree() or String(arena.get_path_to(m)).contains("/Entry"):
			continue
		var box := m.global_transform * m.get_aabb()
		var middle := arena.to_local(box.get_center())
		if rect.grow(-0.05).has_point(Vector2(middle.x, middle.z)) and box.size.y < 6.0:
			top = maxf(top, box.end.y)
	return top


## §8d.8 with §8g.21 (can it be here): a way in of the enemies on a mass's face (a
## vent's grate, a breach), and whatever else hangs on it, is drawn no higher than the
## mass is cut - not in the air over it (Q-30).
func test_nothing_hangs_over_a_cut_mass() -> bool:
	if not awaits_text(MARK, "rules 8d.8: the ways in on the cut masses"):
		return true
	await start_main(13302)
	await stage()
	var on_masses := 0
	var hung := 0
	for id: StringName in PlaceRooms.IDS:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			if not range(layout.obstacles.size()).any(func(o: int) -> bool: return MASSES.has(layout.obstacle_kind(o))):
				continue
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			arena.build(layout)
			await physics_frames(2)
			for entry: EntryPoint in EntryPoints.of(arena):
				for o in layout.obstacles.size():
					if not MASSES.has(layout.obstacle_kind(o)) or not layout.obstacles[o].grow(0.05).has_point(entry.point):
						continue
					on_masses += 1
					var mass_top := _drawn_top(layout.obstacles[o])
					var way_top := -INF
					for m: Node in entry.find_children("*", "MeshInstance3D", true, false):
						var mesh := m as MeshInstance3D
						if mesh.mesh != null and mesh.is_visible_in_tree():
							way_top = maxf(way_top, (mesh.global_transform * mesh.get_aabb()).end.y)
					check(way_top <= mass_top + 0.05, "§8d.8 (Q-30) %s: the way in %s (%s) on the mass %s drawn to %.2f m, the mass cut at %.2f m" % [label, entry.name, entry.kind, layout.obstacles[o], way_top, mass_top])
			# Whatever else hangs on a mass's face (a kit of the wall, a hazard and its
			# beacon, a sign): off the floor, by the face, not by a wall of the room -
			# no higher than the cut. (game-developer2 found the eye and the fans' board
			# so, f155560.)
			var half := layout.size * 0.5
			for o in layout.obstacles.size():
				if not MASSES.has(layout.obstacle_kind(o)):
					continue
				var rect := layout.obstacles[o]
				var mass_top := _drawn_top(rect)
				for node in arena.find_children("*", "MeshInstance3D", true, false):
					var m := node as MeshInstance3D
					if m.mesh == null or not m.is_visible_in_tree():
						continue
					var box := m.global_transform * m.get_aabb()
					var middle := arena.to_local(box.get_center())
					var at := Vector2(middle.x, middle.z)
					if not rect.grow(0.35).has_point(at) or rect.grow(-0.05).has_point(at) or box.position.y < 0.2:
						continue
					if minf(half.x - absf(at.x), half.y - absf(at.y)) < 0.35:
						continue
					hung += 1
					check(box.end.y <= mass_top + 0.05, "§8d.8 (Q-30) %s: %s hangs on the mass %s drawn to %.2f m, the mass cut at %.2f m" % [label, arena.get_path_to(m), rect, box.end.y, mass_top])
	check(on_masses >= 4, "control: ways in on the masses: %d" % on_masses)
	check(hung >= 4, "control: things hung on the masses' faces: %d" % hung)
	await finish()
	return true
