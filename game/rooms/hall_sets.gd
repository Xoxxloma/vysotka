## The groups of the halls and corridors of tiers 3-4 (tier3.md §1, tier4.md §1): what people did here, a kit a
## group (game/rooms/kits/office_*, palace_*). A group stands in two rooms of its tier at most; a room has three of its
## own at least, a corridor two. No class_name: preload it.
extends RefCounted

## By place: PlaceKit.add_kits' rows of the plain version ([kit, centre, yaw, break class (the kit's own when none)]).
const SETS: Dictionary[StringName, Array] = {
	&"t3_dept_hall": [
		# Off the courier's ring and the chief's floor (the night shift: OfficeRooms): a department moving out, the tea.
		[&"office_moving", Vector2(-8.3, 7.9), 0.0],
		[&"office_tea", Vector2(12.1, 7.15), 90.0],
		[&"bureau_tree", Vector2(7.85, 8.3), 0.0],
	],
	&"t3_reception": [
		[&"office_stampers", Vector2(0.0, -3.4), 0.0],
		[&"office_checkpoint", Vector2(4.3, 7.1), 0.0],
		[&"office_queue", Vector2(10.35, 6.775), 0.0],
	],
	&"t3_meeting_hall": [
		[&"office_tv", Vector2(-5.2, 6.775), 0.0],
		[&"office_radio", Vector2(9.0, 7.275), 0.0],
	],
	&"t3_archive": [
		[&"office_radio", Vector2(-5.9, 8.275), 0.0],
		[&"office_mail", Vector2(5.7, 7.9), 0.0],
		[&"office_shredding", Vector2(13.1, 3.75), 90.0],
	],
	&"t3_corridor_t": [
		[&"office_queue", Vector2(-6.55, -9.775), 0.0],
		[&"office_tv", Vector2(6.6, -9.775), 0.0],
	],
	&"t3_corridor_l": [
		[&"bureau_ration_counter", Vector2(3.75, -11.625), 0.0],
		[&"office_lesson", Vector2(7.5, -10.8), 0.0],
		[&"office_shredding", Vector2(-14.1, 1.3), -90.0],
		[&"office_checkpoint", Vector2(-14.1, 10.3), -90.0],
	],
	&"t4_pillar_hall_v2": [
		[&"palace_fireside", Vector2(7.0, -8.9), 0.0],
		[&"palace_exhibit", Vector2(-0.5, -1.6), 0.0],
		[&"palace_neuro_watch", Vector2(-0.6, 8.9), 0.0],
		[&"palace_projector_crew", Vector2(12.5, 8.9), 0.0],
		[&"palace_garden", Vector2(4.65, 9.6), 0.0],
	],
	&"t4_auditorium": [
		[&"palace_stage_manager", Vector2(-12.6, -7.2), 0.0],
		[&"palace_neuro_watch", Vector2(12.3, 8.9), 0.0],
	],
	&"t4_gallery_v2": [
		# The scenery's store is what the gallery is known by.
		[&"palace_scenery_store", Vector2(4.2, -6.95), 0.0],
		[&"palace_rehearsal", Vector2(-16.1, -7.1), 0.0],
		[&"palace_fireside", Vector2(-16.9, 0.3), -90.0],
		[&"palace_projector_crew", Vector2(-11.8, 1.2), 0.0],
		[&"palace_orchestra", Vector2(13.1, -0.4), 0.0],
		[&"palace_console_table", Vector2(17.84, -0.5), 90.0],
		[&"palace_exhibit", Vector2(6.6, -0.6), 0.0],
	],
	&"t4_courtyard": [
		# The banquet broken off: two laid tables, chairs pushed back.
		[&"palace_banquet_spread", Vector2(0.0, -2.4), 0.0],
		[&"palace_banquet_chair", Vector2(-1.0, -3.14), 12.0],
		[&"palace_banquet_chair", Vector2(-1.0, -1.66), 172.0],
		[&"palace_banquet_chair", Vector2(0.0, -3.14), -6.0],
		[&"palace_banquet_chair", Vector2(0.0, -1.66), 190.0],
		[&"palace_banquet_chair", Vector2(1.0, -3.14), 24.0],
		[&"palace_banquet_chair", Vector2(1.0, -1.66), 158.0],
		[&"palace_banquet_spread", Vector2(0.0, 2.4), 180.0],
		[&"palace_banquet_chair", Vector2(-1.0, 1.66), -20.0],
		[&"palace_banquet_chair", Vector2(-1.0, 3.14), 186.0],
		[&"palace_banquet_chair", Vector2(0.0, 1.66), 4.0],
		[&"palace_banquet_chair", Vector2(0.0, 3.14), 205.0],
		[&"palace_banquet_chair", Vector2(1.0, 1.66), 8.0],
		[&"palace_banquet_chair", Vector2(1.0, 3.14), 166.0],
		# The buffet by the near wall; the winter garden along the east one, off the door and the lift.
		[&"palace_buffet", Vector2(-4.75, 9.5), 180.0],
		[&"palace_garden", Vector2(9.6, 4.5), 90.0],
		[&"palace_hydro_column", Vector2(-3.625, 4.6), 90.0],
		[&"palace_hydro_column", Vector2(3.625, 4.6), -90.0],
		[&"palace_kitchen", Vector2(-9.45, 5.9), -90.0],
	],
	&"t4_corridor_t": [
		[&"palace_rigging", Vector2(-6.55, -10.45), 0.0],
		[&"palace_kitchen", Vector2(6.6, -10.45), 0.0],
	],
	&"t4_corridor_l": [
		[&"palace_dressing", Vector2(3.6, -11.1), 0.0],
		[&"palace_scenery_store", Vector2(-12.7, -4.1), 0.0],
		[&"palace_stage_manager", Vector2(-14.05, 10.6), -90.0],
	],
}
## A set over a thing or a place of the form by more than this takes its room.
const TOUCH := 0.05


## The groups of `layout`'s place among its things: the form's things and its places under them go.
static func lay(layout: RoomLayout) -> void:
	var id := String(layout.id)
	var sets: Array = SETS.get(StringName(id.trim_suffix(AssemblyPicks.MIRRORED)), [])
	if sets.is_empty():
		return
	if id.ends_with(AssemblyPicks.MIRRORED):
		sets = PlaceKit.flip_kits(sets)
	var from := layout.obstacles.size()
	PlaceKit.add_kits(layout, sets)
	var laid := layout.obstacles.slice(from)
	layout.places = layout.places.filter(func(place: Dictionary) -> bool: return not _under(place["rect"] as Rect2, laid))
	for index in range(from - 1, -1, -1):
		if _under(layout.obstacles[index], laid):
			_remove(layout, index)


static func _under(rect: Rect2, laid: Array[Rect2]) -> bool:
	return laid.any(func(own: Rect2) -> bool: return own.grow(-TOUCH).intersects(rect))


static func _remove(layout: RoomLayout, index: int) -> void:
	layout.obstacles.remove_at(index)
	layout.obstacle_kinds.remove_at(index)
	layout.obstacle_yaws.remove_at(index)
	layout.obstacle_breaks.remove_at(index)
	if index < layout.obstacle_scales.size():
		layout.obstacle_scales.remove_at(index)
