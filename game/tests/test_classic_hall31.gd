## Task 30.13 (the author: «стены точно такие же [как на ярусе 1]; больше порядка,
## меньше разрушений, окна и вид города, классические колонны, лепнина»; question
## 43, option b) and task 31.9 (rules 8yal.9, his answer: «вариант б хороший,
## только нужны ещё новые двери, более чистые, рабочие, не как на первом этаже»):
## tier 2 as the Stalin house built it -
## - ClassicHall.HALLS (the lathe hall, the foundry, the shaft's room, the sewing
##   hall, the Brigade's hall): white marble columns on a lathe's profile (fluted,
##   the see-through's mark on them), clean plaster, the far wall double height
##   (t2/classic_north) with tall windows of the night city (no red, no teal),
##   engaged columns, a frieze and a cornice; the crane and the trusses over it;
## - ClassicHall.TRIMMED (the store's corridors, its gallery, the dormitory): the
##   plaster, the frieze and cornice, the city's windows, no double wall;
## - the ducts as they were;
## - the doors of tier 2 the workshops' (a steel frame, a glazed transom, painted
##   leaves, the shop's stencil), its ducts' grates kept, tier 1's iron leaves
##   kept; open, the leaves gone, the frame and transom stay;
## t2/classic 0: all as before.
extends TestCase


func cleanup() -> void:
	Tuning.set_value(ClassicHall.KEY, 1.0)
	super()


func _arena(id: StringName, mirrored: bool) -> Arena:
	var before := RoomLook.enabled
	RoomLook.enabled = true
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(id, mirrored, null, 2)
	add_node(arena)
	RoomLook.enabled = before
	return arena


static func _label(id: StringName, mirrored: bool) -> String:
	return "%s%s" % [id, " mirrored" if mirrored else ""]


## Its plaster walls, frieze, cornice; its windows (their size): the checks every
## classic room shares. Returns the count of its windows.
func _classic_walls(arena: Arena, label: String, window: Vector2) -> int:
	var wall := arena.get_node(^"Geometry/WallWest").find_children("*", "MeshInstance3D", false, false)[0] as MeshInstance3D
	check(wall.material_override == ClassicHall.plaster(), "%s: the walls clean plaster" % label)
	check(arena.find_children("Frieze*", "MultiMeshInstance3D", true, false).size() >= 2, "%s: its frieze" % label)
	var windows := 0
	for node in arena.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh is QuadMesh and String(mesh.get_parent().name).begins_with("Window"):
			windows += 1
			check((mesh.mesh as QuadMesh).size == window, "%s: its window %s" % [label, window])
			check(((mesh.mesh as QuadMesh).material as StandardMaterial3D).albedo_texture == ClassicHall.city(), "%s: the city in its glass" % label)
	return windows


func test_the_halls_classic() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone")
		return true
	for id: StringName in ClassicHall.HALLS:
		for mirrored: bool in ([false] if id == AssemblyHall.ID else [false, true]):
			var label := _label(id, mirrored)
			var arena := _arena(id, mirrored)
			await physics_frames(1)
			var layout := arena.layout
			check(ClassicHall.on(layout) and ClassicHall.raised(layout), "control %s: classic, its far wall double" % label)
			# Its columns: a fluted shaft, marked for the see-through.
			var pillars := 0
			for index in layout.obstacles.size():
				if layout.obstacle_kind(index) == RoomTemplates.PILLAR:
					pillars += 1
			var shafts := arena.find_children("Shaft", "MeshInstance3D", true, false)
			check(shafts.size() >= pillars, "%s: a marble shaft a column (%d of %d)" % [label, shafts.size(), pillars])
			for node in shafts:
				var shaft := node as MeshInstance3D
				if shaft.get_parent().name != "Column":
					continue
				check(shaft.material_overlay == SeeThrough.column_mask(), "%s: its column marked for the see-through" % label)
				check(shaft.mesh.get_faces().size() > 3 * ClassicHall.SIDES, "%s: its shaft turned round" % label)
				# Task 31.9's fix (QA's test_qa_columns27, the lead): the plinth exactly
				# its body - the hero stops at the marble's edge, not in the air.
				var plinth := shaft.get_parent().get_node_or_null(^"Plinth") as MeshInstance3D
				check(plinth != null, "%s: its plinth" % label)
				if plinth != null:
					var at := arena.to_local((shaft.get_parent() as Node3D).global_position)
					var body := Rect2()
					for index in layout.obstacles.size():
						if layout.obstacle_kind(index) == RoomTemplates.PILLAR and layout.obstacles[index].has_point(Vector2(at.x, at.z)):
							body = layout.obstacles[index]
					var size := (plinth.mesh as BoxMesh).size
					check(body.has_area() and body.get_center().distance_to(Vector2(at.x, at.z)) <= 0.01, "%s: the column in its body's middle %s" % [label, body])
					check(absf(size.x - body.size.x) <= 0.01 and absf(size.z - body.size.y) <= 0.01, "%s: the plinth %.2f x %.2f the body %.2f x %.2f" % [label, size.x, size.z, body.size.x, body.size.y])
			var windows := _classic_walls(arena, label, ClassicHall.NORTH_WINDOW)
			check(windows >= 1, "%s: its tall windows (%d)" % [label, windows])
			# The far wall double height, its engaged columns.
			var upper := arena.find_child("WallNorthUpper", true, false) as MeshInstance3D
			check(upper != null, "%s: the far wall raised" % label)
			if upper != null:
				var top := upper.global_position.y + (upper.mesh as BoxMesh).size.y * 0.5
				check(is_equal_approx(top, ClassicHall.north_high()), "%s: the far wall %.1f m" % [label, top])
			check(arena.find_children("Engaged*", "Node3D", true, false).size() >= 1, "%s: engaged columns on the far wall" % label)
			# The crane and the trusses over its cornice.
			for kit in arena.find_children("*", "Kit", true, false):
				var name := String(kit.name)
				if name.contains("crane_bridge") or name.contains("truss_run"):
					check((kit as Node3D).global_position.y >= ClassicHall.north_high(), "%s: %s over the far wall's cornice (%.1f m)" % [label, name, (kit as Node3D).global_position.y])
			arena.queue_free()
			await frames(1)
	return true


func test_the_trimmed_rooms_in_its_order_no_double_wall() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone")
		return true
	var windows := 0
	var bays := 0
	for id: StringName in ClassicHall.TRIMMED:
		for mirrored: bool in [false, true]:
			var label := _label(id, mirrored)
			var arena := _arena(id, mirrored)
			await physics_frames(1)
			check(ClassicHall.on(arena.layout) and not ClassicHall.raised(arena.layout), "control %s: classic, no double wall" % label)
			windows += _classic_walls(arena, label, ClassicHall.WINDOW)
			check(arena.find_child("WallNorthUpper", true, false) == null, "%s: its far wall as the others" % label)
			check(arena.find_children("Engaged*", "Node3D", true, false).is_empty(), "%s: no engaged column" % label)
			# Its bays (the flats' cut, FlatsLook): kept - plaster, no abandoned
			# bay, no junk among their kits.
			for node in arena.find_children("FlatWalls", "MultiMeshInstance3D", true, false):
				bays += 1
				check(((node as MultiMeshInstance3D).multimesh.mesh as PrimitiveMesh).material == ClassicHall.plaster(), "§8ял.9 %s: its bays' walls plaster" % label)
			for node in arena.find_children("FlatFloor*", "MeshInstance3D", true, false):
				check(node.get_meta(FlatsLook.META_THEME, &"") != FlatsLook.ABANDONED, "§8ял.9 %s: no abandoned bay" % label)
			for node in arena.find_children("*", "Node3D", true, false):
				var kit := String(node.get_meta(FlatsLook.META_KIT, ""))
				if not kit.is_empty():
					check(not FlatsLook.CLASSIC_SKIP.any(func(part: String) -> bool: return kit.contains(part)), "§8ял.9 %s: no junk in its bays (%s)" % [label, kit])
			arena.queue_free()
			await frames(1)
	check(windows >= 1, "§8ял.9 the city's windows in the store's rooms (%d)" % windows)
	check(bays >= 1, "control: the store's bays seen (%d)" % bays)
	return true


func test_the_ducts_as_they_were() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone")
		return true
	for id: StringName in ClassicHall.DUCTS:
		var arena := _arena(id, false)
		await physics_frames(1)
		check(not ClassicHall.on(arena.layout), "%s: not classic" % id)
		check(arena.find_child("ClassicWalls", true, false) == null, "%s: no frieze, no pilaster" % id)
		for door in arena.get_doors():
			var look := door.get_node_or_null(^"Look") as DoorLook
			check(look != null and not look.is_workshop(), "%s: its doors no workshop's (its grates)" % id)
		arena.queue_free()
		await frames(1)
	return true


func test_tier_2_doors_the_workshops() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone")
		return true
	for id: StringName in ClassicHall.HALLS + ClassicHall.TRIMMED:
		var arena := _arena(id, false)
		await physics_frames(1)
		var doors := arena.get_doors()
		check(not doors.is_empty(), "control %s: its doors" % id)
		for door in doors:
			var look := door.get_node_or_null(^"Look") as DoorLook
			check(look != null and look.is_workshop(), "§8ял.9 %s: a workshop's door" % id)
			if look == null or not look.is_workshop():
				continue
			var stencil := look.find_child("ShopStencil", true, false) as Node3D
			check(stencil != null and not String(stencil.get_meta(&"text", "")).is_empty(), "§8ял.9 %s: its number stencilled (%s)" % [id, stencil.get_meta(&"text", "") if stencil != null else "none"])
			check(look.find_child("Transom", true, false) != null, "§8ял.9 %s: its glazed transom" % id)
			var plain := door.get_node_or_null(^"Frame") as Node3D
			check(plain == null or not plain.visible, "§8ял.9 %s: the door's plain frame gone (its steel one)" % id)
			check(look.is_shut(), "%s: shut, its leaves in the doorway" % id)
			door.open(Door.KIND_FIGHT, "БОЙ")
			await physics_frames(1)
			check(not look.is_shut() and look.is_dark(), "§8ял.9 %s: open, its leaves gone, the doorway dark" % id)
			check((look.find_child("ShopFrame", true, false) as Node3D).is_visible_in_tree(), "§8ял.9 %s: its frame and transom stay" % id)
		# Its ways in of a door's kind: a workshop's door too (task 31.9).
		for node in arena.get_tree().get_nodes_in_group(EntryPoint.GROUP):
			var entry := node as EntryPoint
			if entry == null or not arena.is_ancestor_of(entry) or not EntryPoint.SHOP_KINDS.has(entry.kind):
				continue
			check(entry.shop, "§8ял.9 %s: its way in (%s) a workshop's door" % [id, entry.kind])
			var leaves := entry.get_node_or_null(^"Leaf")
			check(leaves != null and leaves.find_child("Vision", true, false) != null, "§8ял.9 %s: its way in's painted leaves (%s)" % [id, entry.kind])
		# The factory's: «ЦЕХ № N», its wall's stencil.
		if Workshops.FACTORY_FORMS.has(RoomTemplates.form_of(id)):
			var stencil := arena.find_child("ShopStencil", true, false) as Node3D
			check(stencil != null and String(stencil.get_meta(&"text", "")).begins_with("ЦЕХ №"), "§8ял.9 %s: its shop's number on its door" % id)
		arena.queue_free()
		await frames(1)
	# Tier 1's doors as they were: the iron leaves.
	var flat := _arena(&"corridor_t", false)
	await physics_frames(1)
	for door in flat.get_doors():
		var look := door.get_node_or_null(^"Look") as DoorLook
		check(look == null or not look.is_workshop(), "tier 1's corridor: its doors as they were")
	for node in flat.get_tree().get_nodes_in_group(EntryPoint.GROUP):
		if flat.is_ancestor_of(node):
			check(not (node as EntryPoint).shop, "tier 1's corridor: its ways in as they were")
	return true


func test_the_city_has_no_signal_colour() -> bool:
	var image := ClassicHall.city().get_image()
	var red := 0
	var teal := 0
	var lit := 0
	for y in range(0, image.get_height(), 3):
		for x in range(0, image.get_width(), 3):
			var c := image.get_pixel(x, y)
			if c.s > 0.5 and c.v > 0.3 and (c.h < 0.05 or c.h > 0.93):
				red += 1
			if c.s > 0.35 and c.v > 0.25 and c.h > 0.42 and c.h < 0.55:
				teal += 1
			if c.v > 0.5 and c.h > 0.05 and c.h < 0.13:
				lit += 1
	check(lit > 100, "control: its lit windows amber (%d)" % lit)
	check_eq(red, 0, "no red in the city")
	check_eq(teal, 0, "no teal in the city")
	# Task 31.9: the door's paint, frame, transom - no signal colour either.
	for colour: Color in [DoorLook.COLOR_SHOP_LEAF, DoorLook.COLOR_SHOP_FRAME, DoorLook.COLOR_SHOP_STEEL, DoorLook.COLOR_SHOP_TRANSOM]:
		check(not (colour.s > 0.35 and colour.h > 0.42 and colour.h < 0.55) and not (colour.s > 0.5 and (colour.h < 0.05 or colour.h > 0.93)), "§8ял.9 the door's colour %s no signal" % colour)
	return true


func test_off_all_as_before() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone")
		return true
	Tuning.set_value(ClassicHall.KEY, 0.0)
	for id: StringName in [&"t2_lathe_hall", &"t2_corridor_t"]:
		var arena := _arena(id, false)
		await physics_frames(1)
		check(not ClassicHall.on(arena.layout), "control %s: t2/classic 0" % id)
		check(arena.find_child("WallNorthUpper", true, false) == null, "%s: no raised wall" % id)
		check(arena.find_child("ClassicWalls", true, false) == null, "%s: no frieze, no engaged columns" % id)
		for door in arena.get_doors():
			var look := door.get_node_or_null(^"Look") as DoorLook
			check(look == null or not look.is_workshop(), "%s: its doors as before" % id)
		arena.queue_free()
		await frames(1)
	return true
