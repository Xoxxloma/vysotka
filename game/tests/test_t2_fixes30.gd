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
	# (Task 31.9: tier 2's classic halls stand their windows on the dado's rail,
	# over the band - this is the look without it, t2/classic 0.)
	Tuning.set_value(ClassicHall.KEY, 0.0)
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
	Tuning.set_value(ClassicHall.KEY, 1.0)
	return true


## 30.8: «ведро посередине время от времени опускалось» - the ladle goes down
## into the pit and up, on its chains paid out of the hoist; a look only.
func test_the_foundry_s_ladle_goes_down_and_up() -> bool:
	if ObstacleLook.scene_of(PlaceLook.LADLE_MODEL) == null:
		check(true, "no ladle's model in this clone")
		return true
	var kit := Kit.make("ladle_hoist", 5)
	add_node(kit)
	await frames(1)
	PlaceLook._ladle(kit)
	var motion := kit.get_node_or_null(FoundryMotion.NODE_NAME) as FoundryMotion
	check(motion != null, "30.8 the ladle moves (FoundryMotion)")
	if motion == null:
		return true
	var ladle := kit.get_node(^"Ladle") as Node3D
	var rest := ladle.position.y
	var anchors := PlaceLook._ladle_anchors(kit, ladle as KitItem)
	check_eq(anchors.size(), 2, "control: its two chain points")
	check(kit.find_children("CollisionShape3D", "", true, false).is_empty(), "a look only: no body")
	var hoist := 4.9
	for at: float in [0.0, FoundryMotion.LADLE_REST + FoundryMotion.LADLE_DOWN * 0.5, FoundryMotion.LADLE_REST + FoundryMotion.LADLE_DOWN + 0.5]:
		motion.clock = at
		motion._process(0.0)
		var drop := FoundryMotion.ladle_drop(at)
		check(is_equal_approx(ladle.position.y, rest - drop), "30.8 the ladle %.2f m down at %.1f s: %.2f" % [drop, at, rest - ladle.position.y])
		for chain in anchors.size():
			var lowest := INF
			var highest := -INF
			var shown := 0
			for node in kit.find_children("Link%d_*" % chain, "MeshInstance3D", false, false):
				var link := node as Node3D
				if not link.visible:
					check(link.position.y > hoist, "a hidden link inside the hoist: %.2f" % link.position.y)
					continue
				shown += 1
				lowest = minf(lowest, link.position.y)
				highest = maxf(highest, link.position.y)
			check(absf(lowest - (anchors[chain].y - drop)) < 0.01, "30.8 chain %d from its trunnion as it goes: %.2f, the trunnion %.2f" % [chain, lowest, anchors[chain].y - drop])
			check(highest <= hoist + 0.01 and highest > hoist - PlaceLook.LINK - 0.01, "30.8 chain %d up into the hoist: %.2f" % [chain, highest])
			check(shown >= int((hoist - anchors[chain].y + drop) / PlaceLook.LINK), "chain %d whole: %d links" % [chain, shown])
	check(FoundryMotion.ladle_drop(FoundryMotion.LADLE_REST + FoundryMotion.LADLE_DOWN + 0.5) > 1.5, "30.8 down into the pit: %.2f m" % FoundryMotion.ladle_drop(FoundryMotion.LADLE_REST + FoundryMotion.LADLE_DOWN + 0.5))
	check(is_zero_approx(FoundryMotion.ladle_drop(FoundryMotion.ladle_period())), "and up again: a cycle")
	return true


## 30.8: «роборуки в центре тоже что-то делали» - each pouring robot turns,
## reaches over the pit and tips its cup there; its base still, the overlays and
## the workers' ports on its base only.
func test_the_pouring_robots_pour_over_the_pit() -> bool:
	if not RoomLook.available() or ObstacleLook.scene_of(FoundryMotion.ROBOT) == null:
		check(true, "no art in this clone")
		return true
	# The foundry and its mirror (t2_foundry_mirrored): either way it turns.
	for mirrored: bool in [false, true]:
		await _robots_pour(mirrored)
	return true


func _robots_pour(mirrored: bool) -> void:
	var before := RoomLook.enabled
	RoomLook.enabled = true
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(&"t2_foundry", mirrored, null, 1)
	add_node(arena)
	RoomLook.enabled = before
	await physics_frames(1)
	var robots := 0
	for node in arena.find_children("*", "Node3D", true, false):
		var item := node as KitItem
		if item == null or item.prop != FoundryMotion.ROBOT:
			continue
		robots += 1
		var motion := item.get_node_or_null(FoundryMotion.NODE_NAME) as FoundryMotion
		check(motion != null, "30.8 the robot moves (FoundryMotion)")
		if motion == null:
			continue
		var model := Overlays._model_of(item)
		var base := model.find_child("Base", true, false) as Node3D if model.name != &"Base" else model
		var cup := model.find_child("Cup", true, false) as Node3D
		check(cup != null and cup.is_in_group(FoundryMotion.MOVING), "control: its cup a moving part")
		if cup == null:
			continue
		motion.clock = 0.0
		motion._process(0.0)
		var cup_home := cup.global_transform
		var base_home := model.global_transform
		var pour := FoundryMotion.ROBOT_REST + FoundryMotion.ROBOT_OUT + FoundryMotion.ROBOT_TIP + FoundryMotion.ROBOT_HOLD * 0.5
		var ladle := Vector2(arena.layout.shaft.get_center())
		# One way, then the other the next time.
		for cycle in 2:
			motion.clock = pour + FoundryMotion.robot_period() * cycle
			motion._process(0.0)
			var cup_out := cup.global_transform
			check(cup_out.origin.distance_to(cup_home.origin) > 0.3, "30.8 its cup reaches out: %.2f m" % cup_out.origin.distance_to(cup_home.origin))
			var tipped := rad_to_deg(cup_home.basis.y.normalized().angle_to(cup_out.basis.y.normalized()))
			check(tipped > 45.0, "30.8 its cup tipped: %.0f°" % tipped)
			var mouth: Vector3 = cup_out * (cup.get_aabb().get_center() if cup is MeshInstance3D else Vector3.ZERO)
			var over := Vector2(mouth.x, mouth.z)
			check(arena.layout.shaft.grow(-0.15).has_point(over), "30.8 it pours over the pit (cycle %d): %s in %s" % [cycle, over, arena.layout.shaft])
			check(over.distance_to(ladle) > 1.1, "30.8 clear of the ladle's bowl (cycle %d): %.2f m from its axis" % [cycle, over.distance_to(ladle)])
			check(model.global_transform.is_equal_approx(base_home), "its base still")
		motion.clock = FoundryMotion.robot_period()
		motion._process(0.0)
		check(cup.global_transform.is_equal_approx(cup_home), "and home again: a cycle")
		for holder in model.find_children(Overlays.NODE_PREFIX + "*", "Node3D", true, false):
			var parent := holder.get_parent()
			check(parent == model or parent == base, "30.8 %s on its still base, not on a moving part: under %s" % [holder.name, parent.name])
	check_eq(robots, 2, "control: the foundry's two pouring robots%s" % (" (mirrored)" if mirrored else ""))
	check(arena.find_children("CollisionShape3D", "", true, false).filter(func(shape: Node) -> bool: return shape.get_parent() is FoundryMotion).is_empty(), "a look only: no body")
	arena.queue_free()
	await frames(1)


func cleanup() -> void:
	Tuning.set_value(ClassicHall.KEY, 1.0)
	super()
