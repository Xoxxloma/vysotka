## The author's finds of 2 December (task 10, the polish backlog, the lead's
## §8в.16в), every place straight and mirrored and the boss's arena:
## - a covering of the floor (linoleum, parquet, concrete) never lies over a
##   hole of it - a chute hatch, a drop, the shaft; a patch laid right over a
##   hole on purpose is cut round it;
## - the things of a wall (pipes, wires, notices) never lie over a doorway;
##   the low things of the floor at a flat's door stay;
## - an open door of the run stands dark, not the white of its lit panel.
extends TestCase

## Points of a hole tried, this far apart.
const PROBE_STEP := 0.2


## How many points inside `layout`'s holes (shrunk back from PlaceLook's
## margin) a piece of a patch under `look` covers.
func _covered(arena: Arena, look: Node) -> int:
	var covered := 0
	var holes: Array[Rect2] = []
	for hole in PlaceLook.floor_holes(arena.layout):
		holes.append(hole.grow(-PlaceLook.HOLE_MARGIN))
	var triangles: Array[PackedVector2Array] = []
	for patch in look.find_children("FloorPatch*", "", false, false):
		for node in patch.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			var faces := mesh.mesh.get_faces()
			for i in range(0, faces.size(), 3):
				var tri := PackedVector2Array()
				for k in 3:
					var at := arena.to_local(mesh.global_transform * faces[i + k])
					tri.append(Vector2(at.x, at.z))
				triangles.append(tri)
	for hole in holes:
		var x := hole.position.x + PROBE_STEP * 0.5
		while x < hole.end.x:
			var z := hole.position.y + PROBE_STEP * 0.5
			while z < hole.end.y:
				for tri in triangles:
					if Geometry2D.point_is_inside_triangle(Vector2(x, z), tri[0], tri[1], tri[2]):
						covered += 1
						break
				z += PROBE_STEP
			x += PROBE_STEP
	return covered


func _dressed(layout: RoomLayout) -> Array:
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	await physics_frames(1)
	return [arena, arena.get_node(^"Geometry").get_node_or_null(NodePath(RoomLook.LOOK_NAME))]


func test_no_covering_over_a_hole_in_any_place() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone: no coverings")
		return true
	var ids: Array[StringName] = PlaceRooms.IDS.duplicate()
	ids.append(PlaceRooms.BOSS)
	var rooms_with_holes := 0
	for id in ids:
		for mirrored: bool in [false, true]:
			var built: Array = await _dressed(RoomTemplates.make(id, mirrored))
			var arena: Arena = built[0]
			var look: Node = built[1]
			check(look != null, "%s dressed" % id)
			if look == null:
				continue
			if not PlaceLook.floor_holes(arena.layout).is_empty():
				rooms_with_holes += 1
			var covered := _covered(arena, look)
			check_eq(covered, 0, "the author: no covering over a hole of %s%s" % [id, " (mirrored)" if mirrored else ""])
			arena.queue_free()
			await physics_frames(1)
	check(rooms_with_holes > 4, "control: rooms with holes tried: %d" % rooms_with_holes)
	return true


## A patch laid on purpose over the kitchen's shaft and a hatch: its pieces are
## cut round them, the rest of it lies.
func test_a_patch_over_a_hole_is_cut_round_it() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone: no coverings")
		return true
	var layout := RoomTemplates.make(PlaceRooms.KITCHEN, false)
	check(layout.has_shaft(), "control: the kitchen has its shaft")
	layout.hatches = [Rect2(-2.0, 2.0, 1.4, 1.4)] as Array[Rect2]
	layout.floor_patches = [
		{"rect": layout.shaft.grow(1.5), "surface": "linoleum"},
		{"rect": Rect2(-3.0, 1.0, 3.4, 3.4), "surface": "concrete"},
	] as Array[Dictionary]
	var built: Array = await _dressed(layout)
	var arena: Arena = built[0]
	var look: Node = built[1]
	check_eq(_covered(arena, look), 0, "the author: cut round the shaft and the hatch")
	var pieces := 0
	for patch in look.find_children("FloorPatch*", "", false, false):
		pieces += patch.find_children("*", "MeshInstance3D", true, false).size()
	check(pieces > 0, "the rest of the patches lies: %d pieces" % pieces)
	return true


## How many visible things of the wall kits under `look` reach into a doorway.
func _in_doorways(layout: RoomLayout, look: Node3D) -> int:
	var openings := PlaceLook.doorways(layout)
	var found := 0
	for child in look.get_children():
		var kit := child as Kit
		if kit == null or kit.block != Vector2.ZERO:
			continue
		for node in kit.find_children("*", "Node3D", true, false):
			var item := node as KitItem
			if item == null or not item.is_visible_in_tree():
				continue
			var box := ArtModel.to_root(item, look) * AABB(Vector3(-item.size.x * 0.5, 0.0, -item.size.z * 0.5), item.size)
			if PlaceLook.over_doorway(box, openings):
				found += 1
	return found


func test_no_thing_of_a_wall_over_a_doorway() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone: no kits")
		return true
	var ids: Array[StringName] = PlaceRooms.IDS.duplicate()
	ids.append(PlaceRooms.BOSS)
	var doors := 0
	for id in ids:
		for mirrored: bool in [false, true]:
			var built: Array = await _dressed(RoomTemplates.make(id, mirrored))
			var arena: Arena = built[0]
			var look: Node3D = built[1]
			if look == null:
				continue
			doors += PlaceLook.doorways(arena.layout).size()
			check_eq(_in_doorways(arena.layout, look), 0, "the author: no pipes over a doorway of %s%s" % [id, " (mirrored)" if mirrored else ""])
			arena.queue_free()
			await physics_frames(1)
	check(doors > 20, "control: doorways tried: %d" % doors)
	return true


func test_an_open_door_stands_dark() -> bool:
	if not RoomLook.available() or ObstacleLook.scene_of(DoorLook.MODELS[0]) == null:
		check(true, "no art in this clone: the lit panel as before")
		return true
	var built: Array = await _dressed(RoomTemplates.make(PlaceRooms.KITCHEN, false))
	var arena: Arena = built[0]
	var doors := arena.get_doors()
	check(not doors.is_empty(), "control: the kitchen's doors")
	var door: Door = doors[0]
	var look := door.get_node_or_null(NodePath(DoorLook.NAME)) as DoorLook
	check(look != null, "the door dressed")
	if look == null:
		return true
	check(look.is_shut() and not look.is_dark(), "closed: the leaves")
	for kind: StringName in [Door.KIND_NEXT, Door.KIND_FIGHT, Door.KIND_REST]:
		door.open(kind, "ДАЛЬШЕ")
		await frames(2)
		# §8б.19 (47.4): a doorway cut through the wall shows its way beyond - lit, not white.
		check(not look.is_shut() and (look.is_dark() or look.shows_beyond()), "the author: open (%s) - dark, not white" % kind)
		var dark := look.get_node(^"Dark") as MeshInstance3D
		var colour := ((dark.mesh as QuadMesh).material as StandardMaterial3D).albedo_color
		check(colour.get_luminance() < 0.1, "dark: %s" % colour)
	door.open(Door.KIND_STAIRS, "ЛЕСТНИЦА")
	await frames(2)
	check(not look.is_dark(), "a way up: its own beyond the doorway")
	door.close()
	await frames(2)
	check(look.is_shut() and not look.is_dark(), "closed again: the leaves")
	return true
