## Task 29, §1 (the author): the freight lift's shafts on tiers 1-2. Each is
## square, with a frame: angle iron and a muted yellow-black band (the
## workshops' markings, never the elite's gold). A low tube railing stands on
## the sides that face the room, none against a wall. Guide rails and cables go
## down the well, and the lift's lamp in it stays dark. The lead kept the
## ventilation's torn holes (§8г.20) and the foundry's furnace pit as they were.
## No shaft past tier 2: tiers clamp at 2 and the roof has none. Their body and
## fall are unchanged (the author: «пусть пока умирают»); that is test_shaft's.
extends TestCase

const SOURCE := &"test_lift_shaft29"


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


## Every fight place of tiers 1-2.
func _places() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(RoomTemplates.IDS)
	for path: StringName in RoomTemplates.TIER2_POOL:
		for id: StringName in RoomTemplates.TIER2_POOL[path]:
			if not out.has(id):
				out.append(id)
	return out


func _is_lift(layout: RoomLayout) -> bool:
	return layout.has_shaft() and layout.railings and layout.pit_look == RoomLayout.PIT_LIFT


func test_every_lift_shaft_is_square() -> bool:
	var lifts := 0
	for id in _places():
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			if _is_lift(layout):
				lifts += 1
				check(is_equal_approx(layout.shaft.size.x, layout.shaft.size.y), "%s: its shaft square: %s" % [id, layout.shaft.size])
	check(lifts > 10, "control: lift shafts on both tiers: %d" % lifts)
	return true


func test_the_frame_band_railing_guides_cables_and_lamp() -> bool:
	var seen := 0
	for id in _places():
		var layout := RoomTemplates.make(id)
		if not _is_lift(layout):
			continue
		var arena := Arena.new()
		arena.layout = layout
		add_node(arena)
		await physics_frames(1)
		var edge := arena.find_child(ShaftLook.EDGE_NAME, true, false) as Node3D
		check(edge != null, "%s: the shaft's frame" % id)
		if edge == null:
			arena.queue_free()
			continue
		seen += 1
		var marks := edge.find_children("Mark*", "MeshInstance3D", true, false)
		check(not marks.is_empty(), "%s: the yellow-black band" % id)
		for mark: Node in marks:
			check(mark.is_in_group(ShaftLook.MARKINGS_GROUP), "%s: its stripes the workshops' markings" % id)
			var paint := ((mark as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D).albedo_color
			check(paint.v < 0.6, "%s: the band muted, no gold: %s" % [id, paint])
		var railing := edge.get_node_or_null(NodePath(ShaftLook.RAILING_NAME)) as Node3D
		check(railing != null and not railing.find_children("Post*", "MeshInstance3D", false, false).is_empty(), "%s: the railing's posts" % id)
		if railing != null:
			var room := layout.bounds()
			for node: Node in railing.get_children():
				var at := arena.to_local((node as Node3D).global_position)
				check(room.has_point(Vector2(at.x, at.z)), "%s: the railing in the room, none in a wall: %s at %s" % [id, node.name, at])
				check(at.y <= 1.0, "%s: the railing low: %.2f m" % [id, at.y])
		check_eq(edge.find_children("Guide*", "MeshInstance3D", false, false).size(), 2, "%s: two guide rails down the well" % id)
		for name: String in ["Cable", "Cable2", "Cable3", "Glow"]:
			check(edge.get_node_or_null(NodePath(name)) != null, "%s: its %s" % [id, name])
		var lamp := edge.get_node_or_null(NodePath(ShaftLook.LAMP_NAME)) as Node3D
		check(lamp != null and lamp.get_node_or_null(^"Lens") != null, "%s: the lift's lamp in the well" % id)
		if lamp != null:
			var at := arena.to_local(lamp.global_position)
			check(layout.shaft.has_point(Vector2(at.x, at.z)) and at.y < 0.0, "%s: the lamp in the well, under the floor: %s" % [id, at])
			check(lamp.find_children("*", "Light3D", true, false).is_empty(), "%s: the lamp dark till a lift comes" % id)
		arena.queue_free()
		await physics_frames(1)
	check(seen > 8, "control: lift shafts drawn: %d" % seen)
	return true


func test_a_far_wall_shaft_has_its_railing_on_three_sides() -> bool:
	var layout := RoomTemplates.make(&"t2_lathe_hall")
	check(_is_lift(layout), "control: the lathe hall's lift shaft")
	var open := ShaftLook.open_sides(layout, layout.shaft)
	check_eq(open.size(), 3, "by the far wall: three sides face the room")
	check(not open.has(Vector2(0.0, -1.0)), "none against the far wall")
	var middle := RoomTemplates.make(&"t2_shaft_room")
	check_eq(ShaftLook.open_sides(middle, middle.shaft).size(), 4, "the shaft room's in its middle: four")
	return true


func test_the_vents_and_the_furnace_kept_and_none_past_tier_two() -> bool:
	for id: StringName in [&"vent_box", &"t2_tech_floor"]:
		var vent := RoomTemplates.make(id)
		var arena := Arena.new()
		arena.layout = vent
		add_node(arena)
		await physics_frames(1)
		var edge := arena.find_child(ShaftLook.EDGE_NAME, true, false)
		check(edge != null and not edge.find_children("Tongue", "", true, false).is_empty(), "%s: the hole torn in the sheet steel, kept" % id)
		check(edge != null and edge.get_node_or_null(NodePath(ShaftLook.RAILING_NAME)) == null, "%s: no railing (§8г.20)" % id)
		arena.queue_free()
		await physics_frames(1)
	var foundry := RoomTemplates.make(&"t2_foundry")
	check_eq(foundry.pit_look, RoomLayout.PIT_FURNACE, "the foundry's pit kept a furnace")
	check(not RoofRoom.make().has_shaft(), "the roof: no shaft")
	Tuning.add_modifier(SOURCE, &"run/tiers", Tuning.Op.SET, 5.0)
	check_eq(Tiers.count(), Tiers.MOST, "no tier past the top one (task 105.4: tier 4): none with shafts")
	return true
