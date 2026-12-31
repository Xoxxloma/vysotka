## Rules §8а.16-18, the tier on the screen: the room line names this room's type and the next («Ярус 1 · Ячейки ·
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
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · Ячейки · комната 4/11 · бой · дальше: элитка", "§8а.16 the room of all, its type, the next one's")
	Events.wave_started.emit(0, 2)
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · Ячейки · комната 4/11 · бой · волна 1/2 · дальше: элитка", "the wave in between")
	director.room_started.emit(Contracts.room({"level": 1, "room": 2, "rooms": 6, "fight": true, "layout": &"open", "waves": 2}))
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 2/6", "a room of the old levels after it: no type, no next")
	director.room_started.emit(_room(Tiers.REST_BOSS, Tiers.BOSS, false))
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · Ячейки · комната 4/11 · отдых · дальше: босс", "a rest, then the boss")
	director.room_started.emit(_room(Tiers.BOSS, &""))
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · Ячейки · комната 4/11 · босс", "the boss: nothing after")
	var old := Contracts.room({"level": 2, "room": 1, "rooms": 6, "fight": true, "layout": &"open", "waves": 2})
	director.room_started.emit(old)
	check_eq(overlay.hud.get_room_text(), "Ярус 2 · комната 1/6", "the old levels as they were")
	return true


## The screen the lines are laid out for (project.godot's viewport).
const SCREEN := Vector2i(1600, 900)


## Every place's name keeps the longest room line on the screen, off its corners (§8с.8).
func test_the_room_line_with_each_name_fits_the_screen() -> bool:
	var was := tree.root.size
	tree.root.size = SCREEN
	var hud := GameHud.new()
	add_node(hud)
	var line := hud.find_child("RoomLine", true, false) as Label
	for level: int in range(1, Tiers.levels() + 1):
		hud.set_room(level, 11, 11, true, Tiers.name_of(level))
		hud.set_tier_types(Tiers.title_of(Tiers.HORDE), Tiers.title_of(Tiers.REST_BOSS))
		await frames(2)
		var rect := line.get_global_rect()
		check(Rect2(Vector2.ZERO, Vector2(SCREEN)).grow(-8.0).encloses(rect), "level %d: «%s» on the screen: %s" % [level, line.text, rect])
	tree.root.size = was
	return true


## A door's line with a place's name takes no more lines than the stairs' longest one.
func test_a_door_s_line_with_a_place_s_name_is_no_taller() -> bool:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(&"kitchen_v2")
	add_node(arena)
	await physics_frames(2)
	var door := arena.get_doors()[0]
	var most := _sign_lines(door, &"ROUTE_STAIRS_8B")
	check(most >= 1, "control: the stairs' way written")
	for key: StringName in [&"ROUTE_T2_CABLE", &"ROUTE_T2_CABLE_8B", &"ROUTE_T2_CABLE_NOTHING", &"ROUTE_T4_BACKSTAGE",
			&"ROUTE_T4_BACKSTAGE_8B", &"ROUTE_T4_BACKSTAGE_NOTHING", &"ROUTE_T4_THEATRE", &"ROUTE_T4_THEATRE_8B", &"HOUSE_DOOR_T4_THEATRE"]:
		check(_sign_lines(door, key) <= most, "%s: %d lines, %d at most" % [key, _sign_lines(door, key), most])
	return true


## The lines `key`'s words take on `door`'s sign.
func _sign_lines(door: Door, key: StringName) -> int:
	door.open(&"stairs", Strings.of(key))
	var label := door.get_node(^"Label") as Label3D
	var paragraph := TextParagraph.new()
	paragraph.width = label.width
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.add_string(label.text, label.font if label.font != null else ThemeDB.fallback_font, label.font_size)
	return paragraph.get_line_count()
