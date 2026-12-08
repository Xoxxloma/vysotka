## Task 30 (the author's notes after playing task-28 from tier 2, 8 Dec), dev3's:
## 30.6 the checkpoint's turnstiles let you through along the way in (each
## cabinet along it, its arms across its lane, its reader's head toward the way
## in); 30.7 a window's glass in front of the walls' lower band, not in its face
## (the lower third of the workshops' tall windows flickered).
extends TestCase


## 30.6: «на проходной турникеты повёрнуты почему-то боком».
func test_the_turnstiles_let_you_through_along_the_way_in() -> bool:
	var way := Vector3(Stairway.DOOR.x - Stairway.SPAWN.x, 0.0, Stairway.DOOR.y - Stairway.SPAWN.y).normalized()
	var rows := 0
	for entry: Array in Stairway.KITS:
		if String(entry[0]) == "turnstiles":
			rows += 1
			check(is_zero_approx(float(entry[2])), "control: a row of turnstiles across the way, unturned: %s" % [entry])
	check_eq(rows, 3, "control: the checkpoint's three rows")
	var kit := Kit.make("turnstiles", 3)
	check(kit != null, "control: the kit")
	if kit == null:
		return true
	add_node(kit)
	await frames(1)
	var block := Kit.block_of("turnstiles")
	var turnstiles := 0
	var drawn := AABB()
	var first := true
	for node in kit.find_children("*", "Node3D", true, false):
		var item := node as KitItem
		if item == null or item.prop != "turnstiles":
			continue
		turnstiles += 1
		var basis := item.global_transform.basis.orthonormalized()
		# The model's +X its reader's end, its +Z its arms' side.
		check(basis.x.dot(-way) > 0.95, "30.6 %s: its reader's head toward the way in: %s" % [item.name, basis.x])
		check(absf(basis.z.dot(way)) < 0.2, "30.6 %s: its arms across its lane, not across the way: %s" % [item.name, basis.z])
		for mesh_node in item.find_children("*", "MeshInstance3D", true, false):
			var mesh := mesh_node as MeshInstance3D
			if mesh.mesh == null or not mesh.is_visible_in_tree():
				continue
			var box := mesh.global_transform * mesh.get_aabb()
			drawn = box if first else drawn.merge(box)
			first = false
	check_eq(turnstiles, 3, "control: three turnstiles in a row")
	check(not first, "control: their models drawn")
	if not first:
		check(drawn.end.z <= block.y * 0.5 + 0.01, "30.6 their south ends flush with the row's block (%.2f): %.3f" % [block.y * 0.5, drawn.end.z])
	return true


## 30.7: «окна в цехах - нижняя треть моргает».
func test_the_windows_glass_in_front_of_the_walls_band() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone")
		return true
	var overlaps := 0
	for form: StringName in [&"lathe_hall", &"foundry"]:
		var before := RoomLook.enabled
		RoomLook.enabled = true
		var arena := Arena.new()
		arena.layout = RoomTemplates.make(StringName(RoomTemplates.T2_PREFIX + String(form)), false, null, 1)
		add_node(arena)
		RoomLook.enabled = before
		await physics_frames(1)
		var bands: Array[AABB] = []
		var band := arena.find_child("Wainscot", true, false)
		check(band != null, "control %s: the walls' lower band" % form)
		if band != null:
			for piece in band.find_children("*", "MeshInstance3D", true, false):
				bands.append((piece as MeshInstance3D).global_transform * (piece as MeshInstance3D).get_aabb())
		var glasses := 0
		for node in arena.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if not (mesh.mesh is QuadMesh) or not String(mesh.get_parent().name).begins_with("Window"):
				continue
			glasses += 1
			var quad := mesh.mesh as QuadMesh
			var glass := mesh.global_transform * AABB(Vector3(-quad.size.x * 0.5, -quad.size.y * 0.5, 0.0), Vector3(quad.size.x, quad.size.y, 0.0))
			var into := mesh.global_transform.basis.z.normalized()
			for box in bands:
				# Overlapping it in height and along the wall: the band's face toward the room.
				if glass.end.y <= box.position.y or glass.position.y >= box.end.y:
					continue
				var along := Vector3(absf(into.z), 0.0, absf(into.x))
				var glass_from := glass.position.dot(along)
				var glass_to := glass.end.dot(along)
				if glass_to <= box.position.dot(along) or glass_from >= box.end.dot(along):
					continue
				overlaps += 1
				var face := maxf(box.position.dot(into), box.end.dot(into))
				var out := mesh.global_position.dot(into) - face
				check(out >= 0.008, "30.7 %s: %s's glass in front of the band's face: %.4f m" % [form, mesh.get_parent().name, out])
		check(glasses >= 2, "control %s: its tall windows: %d" % [form, glasses])
		arena.queue_free()
		await frames(1)
	check(overlaps >= 2, "control: windows over the band: %d" % overlaps)
	return true
