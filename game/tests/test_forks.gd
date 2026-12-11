## Task 6, the forks of the tier (rules §8а.5): every room of the pool has three
## door places on its far wall, 3.5 m apart at least; a door opened as one of the
## ways up (Door.KIND_STAIRS / KIND_VENT / KIND_FLATS, game-developer's paths)
## opens dark with its hint over it, and its look draws the part of the building
## beyond it - a flight of stairs, a torn vent, a flat's door ajar; walking in
## tells its way.
extends TestCase

const HINTS: Dictionary[StringName, String] = {
	Door.KIND_STAIRS: "Лестница: толпа, больше лома",
	Door.KIND_VENT: "Вентиляция: тесно, засады, быстро",
	Door.KIND_FLATS: "Квартиры: опасности, чаще награды",
}


func test_every_room_of_the_pool_has_three_ways_out_on_one_wall() -> bool:
	var ids: Dictionary = {}
	for path in RoomTemplates.TIER_POOL:
		for id in RoomTemplates.tier_pool(path):
			ids[id] = true
	for id: StringName in ids:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			check_eq(layout.doors.size(), 3, "§8а.5 %s%s: three ways out" % [id, " mirrored" if mirrored else ""])
			if layout.doors.size() < 3:
				continue
			var wall := layout.inward_normal(layout.doors[0])
			for i in layout.doors.size():
				check_eq(layout.inward_normal(layout.doors[i]), wall, "%s: door %d on the far wall" % [id, i])
				for j in range(i + 1, layout.doors.size()):
					check(layout.doors[i].distance_to(layout.doors[j]) >= RoomTemplates.DOOR_STEP - 0.01, "%s: doors %d and %d apart" % [id, i, j])
	return true


func test_a_door_of_a_way_up_opens_dark_with_its_hint_and_its_part_of_the_building() -> bool:
	var before := RoomLook.enabled
	RoomLook.enabled = true
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(&"kitchen_v2")
	add_node(arena)
	RoomLook.enabled = before
	await physics_frames(2)
	var doors := arena.get_doors()
	check_eq(doors.size(), 3, "control: three doors")
	var kinds: Array[StringName] = [Door.KIND_STAIRS, Door.KIND_VENT, Door.KIND_FLATS]
	for i in mini(doors.size(), 3):
		doors[i].open(kinds[i], HINTS[kinds[i]])
	await frames(2)
	for i in mini(doors.size(), 3):
		var door := doors[i]
		check(door.is_path(), "§8а.5 %s: a way up" % kinds[i])
		check_eq(door.get_label(), HINTS[kinds[i]], "§8а.5 its hint over it")
		var panel := door.get_node(^"Panel") as MeshInstance3D
		check_eq((panel.mesh as BoxMesh).material.albedo_color, Door.COLOR_WAY, "it opens dark")
		var look := door.get_node_or_null(NodePath(DoorLook.NAME))
		if RoomLook.available() and look != null:
			var way := look.get_node_or_null(NodePath("Way_%s" % String(kinds[i]).capitalize())) as Node3D
			# §8б.19 (47.4): a doorway cut through the wall shows its way beyond it.
			check((way != null and way.visible) or (door.through and (look as DoorLook).shows_beyond()), "§8а.5 %s: its part of the building" % kinds[i])
	return true
