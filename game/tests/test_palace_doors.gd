## Tier 4's ways on (docs/levels/tier4.md §1.0, §3 № 10): a double door of dark wood in its casing over the whole
## doorway, shut and open - open, its leaves turned into the wall and one more hall of the palace beyond; a resident's
## room come into and let out of by that door (§8яр.1); every door's lit edge round the door as drawn (§8г.20).
extends TestCase

const LOOK := preload("res://art/palace_look.gd")
const STENCIL := preload("res://rooms/door_stencil.gd")
const HALL := &"t4_corridor_t"
const RESIDENTS: Array[StringName] = [&"t4_event_prompter", &"t4_event_foyer"]
## A leaf turned this far stands in the wall's thickness, off the way.
const OPEN_DEG := 80.0


func _arena(id: StringName) -> Arena:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(id, false, AssemblyPicks.new(), 1)
	return add_node(arena) as Arena


## The box of what is drawn under `node` in `door`'s space.
func _box(door: Door, node: Node3D) -> AABB:
	var out := AABB()
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var own := door.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		out = own if out.size == Vector3.ZERO else out.merge(own)
	return out


func _hinges(look: Node) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node in look.find_children("*Hinge", "Node3D", true, false):
		out.append(node as Node3D)
	return out


## The lit edge's box over `door` open.
func _edge(door: Door) -> AABB:
	var glow := door.find_child(STENCIL.GLOW_NAME, true, false) as Node3D
	return _box(door, glow) if glow != null else AABB()


func test_the_palace_s_door_shut_and_open() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone")
		return true
	for id: StringName in ([HALL] + RESIDENTS):
		var arena := _arena(id)
		await physics_frames(1)
		check(not arena.get_doors().is_empty(), "control: %s has doors" % id)
		for door in arena.get_doors():
			var at := "%s %s" % [id, door.name]
			check(door.through, "%s: its doorway cut through the wall" % at)
			var look := door.get_node_or_null(^"Look") as DoorLook
			check_eq(look.get_meta(DoorLook.LOOK_META, "") if look != null else null, LOOK.PALACE_DOOR, "%s: the palace's door" % at)
			if look == null:
				continue
			door.close()
			await frames(2)
			var hinges := _hinges(look)
			check_eq(hinges.size(), 2, "%s: two leaves" % at)
			check(look.is_shut(), "%s: shut" % at)
			var casing := _box(door, look.get_node(^"Casing") as Node3D)
			check(casing.position.x <= -Door.WIDTH * 0.5 and casing.end.x >= Door.WIDTH * 0.5 and casing.end.y >= Door.HEIGHT and casing.position.y <= 0.01, "%s: its casing over the whole doorway: %s" % [at, casing])
			var leaves := _box(door, look.get_node(^"Leaves") as Node3D)
			check(leaves.size.x > casing.size.x * 0.6 and leaves.size.y > casing.size.y * 0.8, "%s: the leaves fill the casing: %s" % [at, leaves.size])
			for leaf in hinges:
				check(is_zero_approx(leaf.rotation.y), "%s: %s straight in it" % [at, leaf.name])
			for part: NodePath in [^"Frame", ^"Panel"]:
				var own := door.get_node_or_null(part) as Node3D
				check(own == null or not own.visible, "%s: no plain %s round it" % [at, part])
			door.open(Door.KIND_NEXT, "Дальше")
			await frames(2)
			check(not look.is_shut() and look.shows_beyond() and not look.is_dark(), "%s: open on the way beyond it" % at)
			for leaf in hinges:
				check(absf(rad_to_deg(leaf.rotation.y)) >= OPEN_DEG, "%s: %s turned off the way" % [at, leaf.name])
			var open_leaves := _box(door, look.get_node(^"Leaves") as Node3D)
			check(open_leaves.end.z <= casing.end.z + 0.01 and open_leaves.position.z < -0.5, "%s: they turn into the wall, not into the room: %s" % [at, open_leaves])
			for part: NodePath in [^"Frame", ^"Panel"]:
				var own := door.get_node_or_null(part) as Node3D
				check(own == null or not own.visible, "%s: open, no plain %s round it" % [at, part])
		arena.queue_free()
		await physics_frames(1)
	return true


## §8яр.1 (39.5): every resident's room of the tier - its way in and its way on one door, one size.
func test_a_resident_s_way_in_is_his_way_on() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone")
		return true
	var rooms := 0
	for id in EventRoom.ids():
		if not String(id).begins_with(RoomTemplates.tier_prefix(4)):
			continue
		rooms += 1
		var arena := _arena(id)
		await physics_frames(1)
		var ways := EntryPoint.all_of(arena)
		check_eq(ways.size(), 1, "%s: one way in" % id)
		for way in ways:
			check_eq(way.get_meta(DoorLook.LOOK_META, ""), LOOK.PALACE_DOOR, "%s: come into by the palace's door" % id)
			for door in arena.get_doors():
				var look := door.get_node_or_null(^"Look")
				check(look != null, "control: %s %s: its look" % [id, door.name])
				if look != null:
					check_eq(look.get_meta(DoorLook.LOOK_META, ""), way.get_meta(DoorLook.LOOK_META, "-"), "%s: %s the way in's door" % [id, door.name])
					check_eq(look.get_meta(DoorLook.SIZE_META, Vector2.ZERO), way.get_meta(DoorLook.SIZE_META, Vector2.ONE), "%s: %s of the way in's size" % [id, door.name])
		arena.queue_free()
		await physics_frames(1)
	check(rooms > 0, "control: the tier's residents' rooms")
	return true


## Wherever a door of the palace leads, its walls beyond are the palace's silk - no stairs of the house, no flat's leaf.
func test_the_palace_beyond_its_doors() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone")
		return true
	for kind: StringName in [Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_VENT, Door.KIND_REST]:
		var arena := _arena(HALL)
		await physics_frames(1)
		var door := arena.get_doors()[0]
		door.open(kind, "Дальше")
		await frames(2)
		var silk := 0
		for mesh: MeshInstance3D in door.find_children("*", "MeshInstance3D", true, false):
			silk += int(mesh.is_visible_in_tree() and mesh.get_active_material(0) == LOOK.silk())
		check(silk > 0, "%s: silk walls beyond the door" % kind)
		arena.queue_free()
		await physics_frames(1)
	return true


## §8г.20: the lit edge stands round the door as drawn, no wide frame about a narrow leaf.
func test_the_lit_edge_round_the_door_as_drawn() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone")
		return true
	for id: StringName in [&"event_radio", &"t2_event_foreman", &"t4_event_prompter", HALL]:
		var arena := _arena(id)
		await physics_frames(1)
		var door := arena.get_doors()[0]
		door.open(Door.KIND_NEXT, "Дальше")
		await frames(2)
		var look := door.get_node_or_null(^"Look") as DoorLook
		var edge := _edge(door)
		check(look != null and edge.size != Vector3.ZERO, "control: %s: its look and its lit edge" % id)
		if look != null:
			var size: Vector2 = look.get_meta(DoorLook.SIZE_META, Vector2(Door.WIDTH, Door.HEIGHT))
			check(edge.size.x >= size.x and edge.size.x <= size.x + 0.5 and edge.size.y >= size.y and edge.size.y <= size.y + 0.3, "%s: the edge %s round the door %s" % [id, edge.size, size])
		arena.queue_free()
		await physics_frames(1)
	return true
