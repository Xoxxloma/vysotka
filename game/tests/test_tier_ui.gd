## Rules §8а.16-18, the tier on the screen: the room line names this room's type and the next («Ярус 1 ·
## комната 4/11 · бой · волна 1/2 · дальше: элитка»).
extends TestCase

const Contracts := preload("res://tests/stubs/contracts.gd")


func _overlay() -> RunOverlay:
	var overlay := RunOverlay.new()
	add_node(overlay)
	return overlay


func _director() -> RunDirector:
	var director := RunDirector.new()
	add_node(director)
	director.run = RunState.start(1)
	return director


func _room(type: StringName, next_type: StringName, fight: bool = true) -> RoomInfo:
	return Contracts.room({
		"level": 1, "room": 4, "rooms": 11, "fight": fight, "layout": &"corridor_t", "waves": 2,
		"type": type, "next_type": next_type, "path": Tiers.STAIRS, "tier_room": 4, "tier_rooms": 11,
	})


func test_the_room_line_names_this_room_s_type_and_the_next() -> bool:
	var overlay := _overlay()
	overlay.bind_director(_director())
	var director: RunDirector = overlay.get(&"_director")
	director.room_started.emit(_room(Tiers.FIGHT, Tiers.ELITE))
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 4/11 · бой · дальше: элитка", "§8а.16 the room of all, its type, the next one's")
	Events.wave_started.emit(0, 2)
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 4/11 · бой · волна 1/2 · дальше: элитка", "the wave in between")
	director.room_started.emit(Contracts.room({"level": 1, "room": 2, "rooms": 6, "fight": true, "layout": &"open", "waves": 2}))
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 2/6", "a room of the old levels after it: no type, no next")
	director.room_started.emit(_room(Tiers.REST_BOSS, Tiers.BOSS, false))
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 4/11 · отдых · дальше: босс", "a rest, then the boss")
	director.room_started.emit(_room(Tiers.BOSS, &""))
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 4/11 · босс", "the boss: nothing after")
	var old := Contracts.room({"level": 2, "room": 1, "rooms": 6, "fight": true, "layout": &"open", "waves": 2})
	director.room_started.emit(old)
	check_eq(overlay.hud.get_room_text(), "Ярус 2 · комната 1/6", "the old levels as they were")
	return true
