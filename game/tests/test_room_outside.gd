## Task 5 §4: no black round the room (RoomLook._outside). Beyond the north,
## west and east walls the dark cut of the flats next door at the walls' height,
## beyond the near curb at the curb's height - none beyond a near edge with a
## drop (the gallery's city); behind a side wall's door or breach a pocket of
## the room next door in the half-dark with its lamp; nothing of it has a body.
extends TestCase


func _arena(id: StringName) -> Arena:
	var before := RoomLook.enabled
	RoomLook.enabled = true
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(id, false)
	add_node(arena)
	RoomLook.enabled = before
	return arena


func _look(arena: Arena) -> Node3D:
	return arena.get_node(^"Geometry").get_node_or_null(NodePath(RoomLook.LOOK_NAME)) as Node3D


func test_the_house_goes_on_round_the_kitchen() -> bool:
	if not RoomLook.available():
		check(true, "no art in this clone")
		return true
	var arena := _arena(PlaceRooms.KITCHEN)
	await physics_frames(1)
	var look := _look(arena)
	var half := arena.layout.size * 0.5
	var high := 0
	var low := 0
	for node in look.get_children():
		var slab := node as MeshInstance3D
		if slab == null or not String(slab.name).begins_with("Outside"):
			continue
		var plane := slab.mesh as PlaneMesh
		var rect := Rect2(slab.position.x - plane.size.x * 0.5, slab.position.z - plane.size.y * 0.5, plane.size.x, plane.size.y)
		check(not rect.intersects(arena.layout.bounds()), "§4 %s lies outside the room: %s" % [slab.name, rect])
		if slab.name == &"OutsideSouth":
			low += 1
			check_near(slab.position.y, Arena.NEAR_WALL_VISUAL_HEIGHT, "§4 beyond the near curb, at its height", 0.01)
		else:
			high += 1
			check(slab.position.y >= Arena.WALL_HEIGHT, "§4 %s at the walls' height" % slab.name)
	check(high >= 3, "§4 the flats next door beyond the north, west and east walls: %d pieces" % high)
	check_eq(low, 1, "§4 and beyond the near curb")
	# The breach of the east wall (13, 5.5): the room next door behind it.
	var pockets := look.get_children().filter(func(n: Node) -> bool: return String(n.name).begins_with("Pocket"))
	check(pockets.size() >= 2, "§4 pockets of the rooms next door behind the side walls' ways in: %d" % pockets.size())
	var behind_breach := false
	for pocket: Node in pockets:
		var lamp := pocket.get_node_or_null(^"PocketLamp") as OmniLight3D
		check(lamp != null, "§4 %s has its dim lamp" % pocket.name)
		if lamp != null and lamp.global_position.x > half.x and absf(lamp.global_position.z - 5.5) < 1.0:
			behind_breach = true
		check(pocket.find_children("*", "CollisionObject3D", true, false).is_empty(), "%s has no body" % pocket.name)
	check(behind_breach, "§4 the room next door behind the kitchen's breach")
	return true


func test_no_cut_beyond_the_gallery_s_edge() -> bool:
	if not RoomLook.available():
		check(true, "no art in this clone")
		return true
	var arena := _arena(PlaceRooms.GALLERY)
	await physics_frames(1)
	var look := _look(arena)
	check(look.get_node_or_null(^"OutsideSouth") == null, "§4 beyond the edge is the city, not a cut")
	check(look.find_children("Outside*", "MeshInstance3D", false, false).size() >= 3, "§4 the flats next door on the other three sides")
	return true
