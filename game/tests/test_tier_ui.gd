## Task 6 (rules §8а.16-18), the tier on the screen: the room line names the
## room's type and the next room's («Ярус 1 · комната 4/11 · бой · волна 1/2 ·
## дальше: элитка»); the modules carried stand in the top right corner till they
## are put in; the hints over the ways out of a fork are the rules' words.
extends TestCase


func _overlay() -> RunOverlay:
	var overlay := RunOverlay.new()
	add_node(overlay)
	return overlay


func _director() -> RunDirector:
	var director := RunDirector.new()
	add_node(director)
	director.run = RunState.start(1)
	return director


func _room(type: StringName, next_type: StringName, fight: bool = true) -> Dictionary:
	return {
		"level": 1, "room": 4, "rooms": 11, "fight": fight, "layout": &"corridor_t", "waves": 2,
		"type": type, "next_type": next_type, "path": TierPlan.STAIRS, "tier_room": 4, "tier_rooms": 11,
	}


func test_the_room_line_names_this_room_s_type_and_the_next() -> bool:
	var overlay := _overlay()
	overlay.bind(_director())
	var director: RunDirector = overlay.get(&"_director")
	director.room_started.emit(_room(TierPlan.FIGHT, TierPlan.ELITE))
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 4/11 · бой · дальше: элитка", "§8а.16 the room of all, its type, the next one's")
	Events.wave_started.emit(0, 2)
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 4/11 · бой · волна 1/2 · дальше: элитка", "the wave in between")
	director.room_started.emit({"level": 1, "room": 2, "rooms": 6, "fight": true, "layout": &"open", "waves": 2})
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 2/6", "a room of the old levels after it: no type, no next")
	director.room_started.emit(_room(TierPlan.REST_BOSS, TierPlan.BOSS, false))
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 4/11 · отдых · дальше: босс", "a rest, then the boss")
	director.room_started.emit(_room(TierPlan.BOSS, &""))
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 4/11 · босс", "the boss: nothing after")
	var old := {"level": 2, "room": 1, "rooms": 6, "fight": true, "layout": &"open", "waves": 2}
	director.room_started.emit(old)
	check_eq(overlay.hud.get_room_text(), "Ярус 2 · комната 1/6", "the old levels as they were")
	return true


func test_the_modules_carried_stand_in_the_corner_till_they_are_put_in() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	check(overlay.hud.get_carried().is_empty(), "nothing carried: the corner empty")
	director.run.carried = [&"arson"] as Array[StringName]
	Events.module_picked.emit(&"arson")
	check_eq(overlay.hud.get_carried(), PackedStringArray(["Поджог"]), "§8а.18 picked up: in the corner")
	director.run.carried = [&"arson", &"casing"] as Array[StringName]
	Events.module_picked.emit(&"casing")
	check_eq(overlay.hud.get_carried(), PackedStringArray(["Поджог", "Кожух"]), "two, in the order picked")
	var corner := overlay.hud.find_child("Carried", true, false) as Control
	check(corner != null and corner.visible, "shown")
	if corner != null:
		var box := corner.get_global_rect()
		var view := overlay.hud.get_viewport_rect()
		check(box.end.x > view.size.x * 0.8 and box.position.y < view.size.y * 0.25, "in the top right corner: %s" % box)
	director.run.carried.clear()
	Events.module_resolved.emit(&"arson", &"install", 0)
	await frames(1)
	check(overlay.hud.get_carried().is_empty(), "put in: gone from the corner")
	return true


func test_the_hints_over_a_fork_are_the_rules_words() -> bool:
	check_eq(TierPlan.HINTS[TierPlan.STAIRS], "Лестница: толпа, больше лома", "§8а.5 the stairs")
	check_eq(TierPlan.HINTS[TierPlan.VENT], "Вентиляция: тесно, засады, быстро", "the vents")
	check_eq(TierPlan.HINTS[TierPlan.FLATS], "Квартиры: опасности, чаще награды", "the flats")
	return true
