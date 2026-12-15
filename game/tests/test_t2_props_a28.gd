## Tier 2's props, batch A without stand-ins (the lead, task 28): their models in
## new places. The shop's gates in the Brigade's arena, flush with its north wall
## between the door out's frame and the north-east lathe (docs/levels/tier2.md
## #16). A parts bin by a lathe on each side of the lathe hall, flush with the
## lathe and its column (#11). Two pouring robots at the foundry pit's west and
## east edges: their bases flush with it, their arms over it (1.2, #19).
## Each is a model, not a box. The gates and the bins sit inside their blocks.
## The robots' blocks touch the pit and never reach into it, with free edge
## between them for the knocked to fall. Their ways (R-55) and ways in (§8яи)
## are test_t2_rooms24's, test_brigade_hall21's and test_workshop_rooms'.
extends TestCase

## [the room, how many of it there].
const PLACES := {
	&"factory_gates": [&"brigade_hall", 1],
	&"parts_bin": [&"t2_lathe_hall", 2],
	&"pouring_robot": [&"t2_foundry", 2],
}


func _layout(id: StringName, mirrored: bool = false) -> RoomLayout:
	return AssemblyHall.make() if id == AssemblyHall.ID else RoomTemplates.make(id, mirrored)


func _blocks(layout: RoomLayout, kit: StringName) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for index in layout.obstacles.size():
		if layout.obstacle_kind(index) == StringName(PlaceRooms.KIT_PREFIX + kit):
			out.append(layout.obstacles[index])
	return out


func test_their_places_in_the_layouts() -> bool:
	for kit: StringName in PLACES:
		var id: StringName = PLACES[kit][0]
		for mirrored: bool in ([false] if id == AssemblyHall.ID else [false, true]):
			check_eq(_blocks(_layout(id, mirrored), kit).size(), int(PLACES[kit][1]), "%s (mirrored %s): its %s" % [id, mirrored, kit])
	# The robots by the pit: their blocks touch it, never in it.
	for mirrored: bool in [false, true]:
		var foundry := _layout(&"t2_foundry", mirrored)
		var pit := foundry.shaft
		var robots := _blocks(foundry, &"pouring_robot")
		var sides: Array[float] = []
		for rect in robots:
			check(not rect.grow(-0.02).intersects(pit), "a robot's block out of the pit: %s" % rect)
			check(rect.grow(0.05).intersects(pit), "a robot's base flush with the pit: %s" % rect)
			sides.append(signf(rect.get_center().x - pit.get_center().x))
		check(sides.size() == 2 and sides[0] != sides[1], "one robot at its west edge, one at its east")
		# Free edge along each of its sides for the knocked to fall.
		for rect in robots:
			var covered := minf(rect.end.y, pit.end.y) - maxf(rect.position.y, pit.position.y)
			check(pit.size.y - covered >= 2.0, "its edge by a robot free for %.1f m" % (pit.size.y - covered))
	# The gates flush with the north wall, off the door out's frame.
	var hall := _layout(AssemblyHall.ID)
	for rect in _blocks(hall, &"factory_gates"):
		check(rect.position.y <= -hall.size.y * 0.5 + 0.01, "the gates flush with the north wall: %s" % rect)
		for door in hall.doors:
			check(rect.position.x >= door.x + PlaceRooms.DOOR_HALF - 0.01 or rect.end.x <= door.x - PlaceRooms.DOOR_HALF + 0.01, "the gates off the door's frame")
	return true


func test_each_a_model_in_its_place() -> bool:
	for kit: StringName in PLACES:
		var id: StringName = PLACES[kit][0]
		var path := ObstacleLook.PROPS_DIR.path_join(String(kit)).path_join("model.glb")
		check(ResourceLoader.exists(path), "its model's file: %s" % path)
		var arena := Arena.new()
		arena.layout = _layout(id)
		add_node(arena)
		await physics_frames(2)
		var items := arena.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return node is KitItem and (node as KitItem).prop == String(kit))
		check_eq(items.size(), int(PLACES[kit][1]), "%s: its %s built" % [id, kit])
		var blocks := _blocks(arena.layout, kit)
		for item: KitItem in items:
			var meshes := item.find_children("*", "MeshInstance3D", true, false)
			var boxes := meshes.filter(func(mesh: Node) -> bool: return (mesh as MeshInstance3D).mesh is BoxMesh)
			check(not meshes.is_empty() and boxes.is_empty(), "%s: its %s a model, not a box" % [id, kit])
			check_eq(StringName(item.get_meta(&"prop", "")), kit, "its meta prop")
			var box := _world_box(meshes)
			var foot := Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z))
			var at := Vector2(item.global_position.x, item.global_position.z)
			var block := Rect2()
			for rect in blocks:
				if rect.grow(1.5).has_point(at):
					block = rect
			if kit == &"pouring_robot":
				# Its arm over the pit, its height a big machine's.
				check(box.size.y > 2.2, "the robot %.2f m high" % box.size.y)
				check(foot.intersection(arena.layout.shaft).get_area() > 0.3, "its arm over the pit: %s" % foot)
			else:
				check(block.grow(0.08).encloses(foot), "%s: its %s inside its block %s: %s" % [id, kit, block, foot])
		arena.queue_free()
		await frames(1)
	return true


static func _world_box(meshes: Array[Node]) -> AABB:
	var out := AABB()
	var first := true
	for node in meshes:
		var mesh := node as MeshInstance3D
		var box := mesh.global_transform * mesh.mesh.get_aabb()
		out = box if first else out.merge(box)
		first = false
	return out
