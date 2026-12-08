## Tier 2's overlays (docs/levels/tier2.md §5; the lead's plan, slice B): the
## state's AI on the old iron, only on tier 2 for now. About 60 % of a room's
## things from the table take 1-3 each and the rest stay old iron, all by the
## room's seed. Each sits in its place: on the prop's own mesh (a ray), the
## sensor and the relay on top, a moving thing's on its fixed base, the
## ladle's servo on its traverse. Each lives under the prop's model node.
## Slice C: the pass reader H2 on every turnstile and on the lockers' doors,
## always. Slice D: the worker's port H1 on the machine each meat proxy stands
## against, its cable's end moved onto it, a riser of the cable up into it.
extends TestCase

const SOURCE := &"test_overlays_t2"
const ROOMS: Array[StringName] = [&"t2_lathe_hall", &"t2_foundry", &"t2_sewing_hall", &"t2_shaft_room"]


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _arena(id: StringName) -> Arena:
	var arena := Arena.new()
	arena.layout = AssemblyHall.make() if id == AssemblyHall.ID else (Stairway.make() if id == Stairway.ID else RoomTemplates.make(id))
	add_node(arena)
	return arena


func _items(arena: Arena) -> Array:
	return arena.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return node is KitItem and Overlays.TABLE.has((node as KitItem).prop) and node.get_child_count() > 0)


func _overlays_of(item: Node) -> Array:
	return item.find_children(Overlays.NODE_PREFIX + "*", "Node3D", true, false)


func test_where_they_go() -> bool:
	check(Overlays.room_takes(RoomTemplates.make(&"t2_lathe_hall")), "tier 2's workshops")
	check(Overlays.room_takes(AssemblyHall.make()), "the Brigade's hall")
	check(Overlays.room_takes(Stairway.make()), "the checkpoint")
	check(not Overlays.room_takes(RoomTemplates.make(&"kitchen_v2")), "not tier 1's flats (yet)")
	var flat := _arena(&"kitchen_v2")
	await physics_frames(1)
	check(flat.find_children(Overlays.NODE_PREFIX + "*", "Node3D", true, false).is_empty(), "none in a flat")
	return true


func test_about_sixty_percent_each_in_its_place() -> bool:
	var eligible := 0
	var dressed := 0
	for id in ROOMS:
		var arena := _arena(id)
		await physics_frames(1)
		for item: KitItem in _items(arena):
			eligible += 1
			var on := _overlays_of(item)
			if on.is_empty():
				continue
			dressed += 1
			var own := on.filter(func(holder: Node) -> bool: return Overlays.kind_of(holder) != Overlays.PORT)
			check(own.size() <= int(Overlays.tuned(&"overlays/most")), "%s: 1-3 on its %s: %d" % [id, item.prop, own.size()])
			var kinds: Array = (Overlays.TABLE[item.prop] as Array).map(func(row: Array) -> String: return String(row[0]))
			var model := Overlays._model_of(item)
			var meshes := Overlays._meshes(model, item)
			var box := Overlays._box(meshes)
			for holder: Node3D in on:
				var kind := Overlays.kind_of(holder)
				# (A port is a proxy's, slice D: on any machine one stands against.)
				if kind == Overlays.PORT:
					continue
				check(kinds.has(kind), "%s: %s a %s's own kind" % [id, kind, item.prop])
				check(holder.get_parent() == model, "under its prop's model node: it breaks with it")
				var at := Overlays._relative(holder, item).origin
				check(box.grow(0.12).has_point(at), "%s: its %s on its %s's surface: %s in %s" % [id, kind, item.prop, at, box])
				var row: Array = (Overlays.TABLE[item.prop] as Array).filter(func(r: Array) -> bool: return String(r[0]) == kind)[0]
				if StringName(row[1]) == Overlays.TOP:
					var up := (Overlays._relative(holder, item).basis * Vector3.UP).normalized()
					check(up.y > 0.7, "%s: the %s on top, upright: %s" % [id, kind, up])
				elif item.prop == FoundryMotion.ROBOT:
					# Task 30.8: its arm moves - its box its still base's (Overlays._meshes).
					check(at.y <= box.end.y + 0.02, "%s: on the %s's still base: %.2f of %.2f" % [id, item.prop, at.y - box.position.y, box.size.y])
				elif item.prop in ["robot_arm", "manipulator_arm"]:
					check(at.y <= box.position.y + box.size.y * 0.35, "%s: on the %s's fixed base: %.2f of %.2f" % [id, item.prop, at.y - box.position.y, box.size.y])
				elif item.prop == "ladle_hoist":
					check(at.y >= box.position.y + box.size.y * 0.8, "the ladle's servo on its traverse, not its bowl")
		arena.queue_free()
		await physics_frames(1)
	var share := float(dressed) / maxf(eligible, 1.0)
	check(eligible >= 10, "control: things to dress: %d" % eligible)
	check(share > 0.35 and share < 0.85, "about 60 %% dressed, the rest old iron: %d of %d" % [dressed, eligible])
	return true


func test_by_the_room_s_seed() -> bool:
	var spots: Array = []
	for pass_number in 2:
		var arena := _arena(&"t2_lathe_hall")
		await physics_frames(1)
		var found: Array[String] = []
		for holder: Node in arena.find_children(Overlays.NODE_PREFIX + "*", "Node3D", true, false):
			found.append("%s@%s" % [holder.name, (holder as Node3D).position.snapped(Vector3.ONE * 0.01)])
		found.sort()
		spots.append(found)
		arena.queue_free()
		await physics_frames(1)
	check(not (spots[0] as Array).is_empty(), "control: overlays in the lathe hall")
	check_eq(spots[0], spots[1], "the same room, the same overlays")
	return true


func test_off() -> bool:
	Tuning.add_modifier(SOURCE, &"overlays/on", Tuning.Op.SET, 0.0)
	var arena := _arena(&"t2_lathe_hall")
	await physics_frames(1)
	check(arena.find_children(Overlays.NODE_PREFIX + "*", "Node3D", true, false).is_empty(), "overlays/on 0: none")
	return true


func test_the_press_on_its_frame_never_its_head() -> bool:
	var press := MachinePress.new().setup(Rect2(-1.0, -1.0, 2.0, 2.0), 0.0)
	add_node(press)
	await physics_frames(2)
	var model := press.get_node_or_null(^"Model") as Node3D
	if model == null:
		check(not ResourceLoader.exists(ObstacleLook.PROPS_DIR.path_join(MachinePress.MODEL).path_join("model.glb")), "the press's model is there: it loads")
		return true
	var on := model.find_children(Overlays.NODE_PREFIX + "*", "Node3D", false, false)
	check(on.size() >= 1 and on.size() <= 2, "the lead: its servo and module on its frame: %d" % on.size())
	for holder: Node in on:
		var kind := Overlays.kind_of(holder)
		check(kind == "servo" or kind == "ai_module_big", "H4 or H7: %s" % kind)
	check(press.find_children(Overlays.NODE_PREFIX + "*", "Node3D", true, false).size() == on.size(), "none on its head or its ram")
	return true


func test_readers_on_every_turnstile_and_the_lockers() -> bool:
	var arena := _arena(Stairway.ID)
	await physics_frames(1)
	var turnstiles := 0
	var lockers := 0
	for node: Node in arena.find_children("*", "Node3D", true, false):
		var item := node as KitItem
		if item == null or item.get_child_count() == 0:
			continue
		var readers := item.find_children(Overlays.NODE_PREFIX + "pass_reader-*", "Node3D", true, false)
		if item.prop == "turnstiles":
			turnstiles += 1
			check_eq(readers.size(), 1, "§C a reader on each turnstile")
		elif item.prop == "lockers":
			lockers += 1
			check_eq(readers.size(), 2, "§C readers on the lockers' doors")
	check(turnstiles >= 3 and lockers >= 1, "control: the checkpoint's turnstiles %d, lockers %d" % [turnstiles, lockers])
	return true


func test_ports_at_the_machines_and_the_cables_onto_them() -> bool:
	var ports := 0
	for id: StringName in [&"t2_lathe_hall", &"t2_sewing_hall", &"t2_foundry", &"t2_shaft_room"]:
		var arena := _arena(id)
		await physics_frames(1)
		var layout := arena.layout
		var machines := Workshops.fused_machines(layout)
		var feet: Array[Vector2] = []
		for holder: Node in arena.find_children(Overlays.NODE_PREFIX + Overlays.PORT + "-*", "Node3D", true, false):
			var at := arena.to_local((holder as Node3D).global_position)
			feet.append(Vector2(at.x, at.z))
		for index in MeatProxies.of(layout):
			var cable := MeatProxies.cable_of(layout, index)
			var to: Vector2 = cable.get("to", Vector2.INF)
			var at_machine := false
			for j in layout.obstacles.size():
				if machines.has(layout.obstacles[j]) and layout.obstacles[j].grow(0.45).has_point(to) and String(layout.obstacle_kind(j)).trim_prefix(PlaceRooms.KIT_PREFIX) in ["cnc_lathe", "machine_stub", "sewing_row", "assembly_line", "pouring_robot"]:
					at_machine = true
			if not at_machine:
				continue
			var near := feet.filter(func(foot: Vector2) -> bool: return foot.distance_to(to) < Overlays.PORT_OFF + 0.2)
			check(not near.is_empty(), "§D %s: the proxy %d's cable ends at a port: %s" % [id, index, to])
			check(arena.find_child("%s%d" % [Overlays.RISER_NAME, index], true, false) != null, "§D %s: its cable rises into the port" % id)
			var socket := arena.find_child("%s%d" % [Overlays.SOCKET_NAME, index], true, false)
			check(socket != null and socket.find_child(MeatProxies.SOCKET_LIGHT, true, false) != null, "§D %s: the socket's amber ring at the port (dev1's, one light for the pair)" % id)
			var riser := arena.find_child("%s%d" % [Overlays.RISER_NAME, index], true, false) as MeshInstance3D
			check(riser != null and riser.material_override is StandardMaterial3D and is_equal_approx((riser.material_override as StandardMaterial3D).roughness, MeatProxies.cable_material().roughness), "§D %s: the riser of the cable's own material" % id)
			if not near.is_empty():
				ports += 1
		arena.queue_free()
		await physics_frames(1)
	check(ports >= 1, "control: ports at machines in the workshops: %d" % ports)
	return true


func test_no_port_on_a_bin_of_blanks() -> bool:
	var arena := _arena(&"t2_lathe_hall")
	await physics_frames(1)
	for node: Node in arena.find_children("*", "Node3D", true, false):
		if node is KitItem and (node as KitItem).prop == "parts_bin":
			check(node.find_children(Overlays.NODE_PREFIX + Overlays.PORT + "-*", "Node3D", true, false).is_empty(), "§D the lead: ports at machines, not on a bin")
	return true


func test_the_broken_lathe_s_module_and_ports_on_machines_not_their_parts() -> bool:
	var arena := _arena(&"t2_lathe_hall")
	await physics_frames(1)
	var broken := 0
	for node: Node in arena.find_children("*", "Node3D", true, false):
		var item := node as KitItem
		if item == null or item.get_child_count() == 0:
			continue
		if item.prop == "lathe_broken":
			broken += 1
			check_eq(item.find_children(Overlays.NODE_PREFIX + "ai_module_broken-*", "Node3D", true, false).size(), 1, "§C the broken module H5 on the broken lathe")
		# (dev3: a kit's small grey part never takes a port where its machine is.)
		if item.prop == "" and Overlays._model_of(item) != null:
			var holder := item.get_parent()
			while holder != null and not String(holder.name).begins_with("Obstacle"):
				holder = holder.get_parent()
			var named := holder != null and holder.find_children("*", "Node3D", true, false).any(func(other: Node) -> bool: return other is KitItem and (other as KitItem).prop != "" and Overlays.PORT_HOSTS.has((other as KitItem).prop))
			if named:
				check(item.find_children(Overlays.NODE_PREFIX + Overlays.PORT + "-*", "Node3D", true, false).is_empty(), "§D no port on %s's grey part %s" % [holder.name, item.name])
	if ResourceLoader.exists(ObstacleLook.PROPS_DIR.path_join("lathe_broken").path_join("model.glb")):
		check(broken >= 1, "control: the broken lathes in the lathe hall: %d" % broken)
	return true
