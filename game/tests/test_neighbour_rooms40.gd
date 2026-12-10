## Task 40 (docs/tasks/40_playtest_tour2.md, the author on the second tour of the
## neighbours, word for word there; rules §8яр.1):
## 40.1 «все без исключения комнаты пересвечены» - in a neighbour's room RoomLook's
## centre lamps and the LED board's pool at room/event_light of theirs, its own lamp
## of room/event_lamp; a fighting room's at full.
## 40.13 «внизу серая полоса, которая прячет половину двери» - an event room's near
## curb low and dark (RoomLook.LOW_CURB, the house's cut); a fighting room's as ever.
## 40.7 the snitch's flight down in a well: the floor's look cut round it (FloorWell),
## its body whole, the well his kit's obstacle (nobody walks in).
## 40.2-40.6 each boxed kit on the lead's Meshy prop (7a10351e); 40.14 no white
## left in the honour board's frames.
extends TestCase

const SOURCE := &"test_neighbour_rooms40"
const FLOOR_WELL := preload("res://art/floor_well.gd")
const KITS: Dictionary[String, String] = {
	"nb_issue_window": "issue_window", "nb_cot": "bed", "nb_radiator": "radiator",
	"nb_radio_desk": "radio_desk", "nb_store_counter": "store_counter", "nb_stair_rail": "stairs_down",
}


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _arena(id: StringName) -> Arena:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(id)
	add_node(arena)
	return arena


func _look(arena: Arena) -> Node3D:
	return arena.get_node_or_null(NodePath("Geometry/" + RoomLook.LOOK_NAME)) as Node3D


func test_a_neighbour_s_room_lit_at_its_share() -> bool:
	if not RoomLook.available():
		check(false, "the room's art is there (its wall texture)")
		return true
	Tuning.add_modifier(SOURCE, &"room/event_light", Tuning.Op.SET, 0.25)
	Tuning.add_modifier(SOURCE, &"room/event_lamp", Tuning.Op.SET, 1.7)
	for id: StringName in [&"event_snitch", &"t2_event_foreman", &"corridor_t"]:
		var arena := _arena(id)
		await physics_frames(2)
		var own := EventRoom.IDS.has(id)
		var share := 0.25 if own else 1.0
		var look := _look(arena)
		var lamps := look.find_children("CentreLamp*", "SpotLight3D", false, false)
		check(not lamps.is_empty(), "control: %s has centre lamps" % id)
		for lamp: SpotLight3D in lamps:
			check_near(lamp.light_energy, Tuning.f(RoomLook.CENTRE_LAMP_KEY, RoomLook.CENTRE_LAMP_ENERGY) * share, "40.1 %s: %s at %.2f of its light" % [id, lamp.name, share], 0.001)
		var boards := look.find_children("LedBoard*", "Node3D", false, false)
		for board: LedBoard in boards:
			check_near(board.pool_share, share, "40.1 %s: its board's pool at %.2f" % [id, share])
			if board.pool != null:
				check(board.pool.light_energy <= LedBoard.POOL_ENERGY * share * 3.0 + 0.001, "40.1 %s: the pool's light %.2f" % [id, board.pool.light_energy])
		if own:
			check(not boards.is_empty(), "control: %s has its board" % id)
			var lamp := look.get_node_or_null(^"Lamp_Event/LampLight") as SpotLight3D
			check(lamp != null, "control: %s has its own lamp" % id)
			if lamp != null:
				check_near(lamp.light_energy, 1.7, "40.1 %s: its own lamp at room/event_lamp" % id)
		arena.queue_free()
		await physics_frames(1)
	return true


func test_an_event_room_s_near_curb_low_and_dark() -> bool:
	if not RoomLook.available():
		check(false, "the room's art is there (its wall texture)")
		return true
	for id: StringName in [&"event_snitch", EventRoom.VESTIBULE, &"t2_event_storekeeper", &"corridor_t"]:
		var arena := _arena(id)
		await physics_frames(2)
		var wall := arena.get_node(^"Geometry/WallSouth")
		var shown := wall.find_children("*", "MeshInstance3D", false, false)
		check_eq(shown.size(), 1, "control: %s's curb drawn once" % id)
		if shown.is_empty():
			continue
		var mesh := shown[0] as MeshInstance3D
		var high := (mesh.mesh as BoxMesh).size.y
		var top := mesh.position.y + high * 0.5 + Arena.WALL_HEIGHT * 0.5
		var material := mesh.material_override as StandardMaterial3D
		if EventRoom.IDS.has(id):
			check_near(top, RoomLook.LOW_CURB, "40.13 %s: its near curb %.2f m high (the door whole over it)" % [id, RoomLook.LOW_CURB])
			check(material.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and material.albedo_color.get_luminance() < 0.1, "40.13 %s: and dark as the house's cut: %s" % [id, material.albedo_color])
		else:
			check_near(top, Arena.NEAR_WALL_VISUAL_HEIGHT, "40.13 control: %s's curb as ever" % id)
			check(material.albedo_color.is_equal_approx(RoomLook.COLOR_CURB), "40.13 control: %s's curb its colour" % id)
		arena.queue_free()
		await physics_frames(1)
	return true


func test_the_snitch_s_flight_down_in_its_well() -> bool:
	if not RoomLook.available():
		check(false, "the room's art is there (its wall texture)")
		return true
	var arena := _arena(&"event_snitch")
	await physics_frames(2)
	var layout := arena.layout
	check(layout.has_meta(FLOOR_WELL.WELL_META), "control: the snitch's room has its well")
	var well: Rect2 = layout.get_meta(FLOOR_WELL.WELL_META, Rect2())
	var floor := arena.get_node(^"Geometry/Floor")
	var whole := floor.find_children("*", "MeshInstance3D", false, false)
	check(not whole.is_empty() and not (whole[0] as MeshInstance3D).visible, "40.7 the whole floor's mesh hidden")
	var shape := (floor.find_children("*", "CollisionShape3D", false, false)[0] as CollisionShape3D).shape as BoxShape3D
	check(shape.size.x >= layout.size.x and shape.size.z >= layout.size.y, "40.7 its body whole: %s" % shape.size)
	var holder := _look(arena).get_node_or_null(NodePath(FLOOR_WELL.NAME))
	check(holder != null, "40.7 the floor's pieces round the well")
	if holder != null:
		var pieces := holder.find_children("Floor*", "MeshInstance3D", false, false)
		check(pieces.size() >= 2, "40.7 the floor in pieces: %d" % pieces.size())
		var area := 0.0
		for piece: MeshInstance3D in pieces:
			var size := (piece.mesh as BoxMesh).size
			var rect := Rect2(Vector2(piece.position.x, piece.position.z) - Vector2(size.x, size.z) * 0.5, Vector2(size.x, size.z))
			check(not rect.grow(-0.001).intersects(well), "40.7 no floor over the well: %s" % rect)
			check(is_equal_approx(piece.position.y + size.y * 0.5, 0.0), "40.7 the pieces' top the floor's")
			area += rect.get_area()
		var box := (whole[0] as MeshInstance3D).mesh as BoxMesh
		check_near(area + well.get_area(), box.size.x * box.size.z, "40.7 the pieces and the well are the whole floor", 0.01)
	# The well his kit's obstacle: nobody walks in; the stairs' landing flush with the floor.
	for at: Vector2 in [well.get_center(), well.position + Vector2(0.3, 0.3), well.end - Vector2(0.3, 0.3)]:
		check(not layout.is_free(at, 0.05), "40.7 the well no floor to walk: %s" % at)
	arena.queue_free()
	await physics_frames(1)
	return true


func test_each_boxed_kit_on_its_model() -> bool:
	for kit: String in KITS:
		var scene := load("res://rooms/kits/%s.tscn" % kit) as PackedScene
		check(scene != null, "control: %s" % kit)
		if scene == null:
			continue
		var node := scene.instantiate()
		var props: Array[String] = []
		for item in node.find_children("*", "Node3D", true, false):
			if item is KitItem:
				props.append((item as KitItem).prop)
		node.free()
		check(props.has(KITS[kit]), "40.2-40.7 %s on the lead's %s: %s" % [kit, KITS[kit], props])
		check(ObstacleLook.scene_of(KITS[kit]) != null, "40.2-40.7 its model loads: %s" % ObstacleLook.model_path(KITS[kit]))
		check(PropScale.KITS.has(kit), "%s in PropScale.KITS" % kit)
	return true


func test_the_honour_board_s_frames_hold_no_white() -> bool:
	var texture := load("res://art/props/honor_empty/model_0.jpg") as Texture2D
	check(texture != null, "control: the honour board's picture")
	if texture == null:
		return true
	var image := texture.get_image()
	if image.is_compressed():
		image.decompress()
	var white := 0
	var seen := 0
	for y in range(0, image.get_height(), 8):
		for x in range(0, image.get_width(), 8):
			var colour := image.get_pixel(x, y)
			seen += 1
			if colour.get_luminance() > 0.75 and colour.s < 0.1:
				white += 1
	# Before: 12 % of it white cards (0.84), x1.8 by PropLight - they burnt like windows.
	check(float(white) / float(seen) < 0.01, "40.14 no white cards left in the honour board: %.2f %%" % (100.0 * white / seen))
	return true
