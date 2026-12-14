## Rules §8г.18-19 (task 12), R-58, as task 13б (§8е) leaves them: amber, cold
## white, no teal; a red beacon by each hazard with no light; in the
## ventilation only cables and beacons; on psychosis 40+ half the signs ripple
## violet. §8е.5 replaced «3-5 glowing things» and «never the floor» (the
## neon's pools are on the floor now); §8е.6 the Housekeeper's notices and
## terminals by his LED boards, which ripple at the hero's glitch; R-76 took
## task 12's signs and posters out of the templates (the author turned them
## down).
extends TestCase


func test_the_colours_of_the_art_bible() -> bool:
	check(NeonLook.AMBER.h > 0.04 and NeonLook.AMBER.h < 0.13 and NeonLook.AMBER.s > 0.5, "amber: %s" % NeonLook.AMBER)
	check(NeonLook.COLD.s < 0.25 and NeonLook.COLD.v > 0.8, "cold white: %s" % NeonLook.COLD)
	check(NeonLook.BEACON == Palette.DANGER, "the beacons red: danger")
	for colour: Color in [NeonLook.AMBER, NeonLook.COLD]:
		check(colour.h < 0.4 or colour.h > 0.6 or colour.s < 0.25, "no teal (the hero's): %s" % colour)
	return true


## R-76: task 12's signs and posters are gone from every place, plain and
## mirrored.
func test_no_sign_or_poster_of_task_12_left() -> bool:
	var ids: Array[StringName] = []
	ids.assign(PlaceRooms.IDS)
	ids.append(PlaceRooms.BOSS)
	for id in ids:
		for mirrored: bool in [false, true]:
			if mirrored and not RoomTemplates.can_mirror(id):
				continue
			var layout := RoomTemplates.make(id, mirrored)
			var old := layout.decor.filter(func(item: Dictionary) -> bool:
				return ["sign", "poster"].has(String(item.get("kind", ""))) or ["wall_notice", "upravdom_terminal", "wall_neon"].has(String(item.get("kit", ""))))
			check(old.is_empty(), "R-76 %s%s: none of task 12's signs, posters and screens: %s" % [id, " mirrored" if mirrored else "", old])
	return true


## §8г.18-19: a red beacon by each hazard, no red light on the floor.
func test_a_beacon_by_each_hazard_and_no_light() -> bool:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(&"kitchen_v2", false)
	add_node(arena)
	await physics_frames(2)
	var beacons := arena.find_children("Beacon*", "", true, false)
	var layout := arena.layout
	check_eq(beacons.size(), layout.panels.size() + layout.pipes.size() + layout.gas.size() + layout.hatches.size(), "§8г.18 a beacon by each hazard")
	for node in beacons:
		check(node.find_children("*", "Light3D", true, false).is_empty(), "§8г.19 a beacon puts no red on the floor")
	return true


## Art bible §2 (the lead after 4194d5f): at the hero's glitch the room's
## screens ripple with static (task 57; was violet) - the Housekeeper's LED boards (§8е.1) now.
func test_the_housekeepers_boards_ripple_at_the_heros_glitch() -> bool:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(&"corridor_l", false)
	add_node(arena)
	await physics_frames(2)
	var boards: Array[LedBoard] = []
	for node in tree.get_nodes_in_group(LedBoard.GROUP):
		if arena.is_ancestor_of(node):
			boards.append(node as LedBoard)
	check(not boards.is_empty(), "control: the corridor's boards")
	for board in boards:
		check(not board.is_glitching(), "steady before")
	Events.drum_fired.emit({"outcome": Drum.OUT_GLITCH, "module": &""})
	await physics_frames(2)
	for board in boards:
		check(board.is_glitching(), "§2 %s ripples at the hero's glitch" % board.name)
	return true


func test_the_ventilation_cables_and_beacons_only() -> bool:
	for id: StringName in PlaceRooms.VENTS:
		var layout := RoomTemplates.make(id, false)
		check(not layout.decor.any(func(item: Dictionary) -> bool: return item.get("kind") == "sign" or item.get("kind") == "poster"), "R-58 %s: no sign, no poster" % id)
		check(layout.decor.any(func(item: Dictionary) -> bool: return item.get("kit", "") == "wall_cables"), "R-58 %s: amber cables" % id)
		check(layout.panels.size() + layout.hatches.size() + layout.pipes.size() > 0, "%s: a hazard for its beacon" % id)
	return true


func test_psychosis_ripples_half_of_them_with_static() -> bool:
	var glitching := 0
	var steady := 0
	for seed in 8:
		var sign := NeonLook.sign("КУХНЯ", seed)
		add_node(sign)
		var seen := false
		for i in 120:
			sign.advance(0.1, 0)
			seen = seen or sign.is_glitched()
		check(not seen, "below 40: never a glitch")
		for i in 200:
			sign.advance(0.1, 1)
			seen = seen or sign.is_glitched()
		if sign.glitches():
			glitching += 1
			check(seen, "§8г.19 at 40+ it ripples with static")
		else:
			steady += 1
			check(not seen, "the other half stays")
	check(glitching > 0 and steady > 0, "half of them: %d / %d" % [glitching, steady])
	var poster := NeonLook.poster(2)
	add_node(poster)
	for i in 200:
		poster.advance(0.1, 2)
		if poster.is_glitched():
			check(is_equal_approx(float(poster.picture.get_shader_parameter(&"glitched")), 1.0), "the poster's picture goes to static")
			break
	return true
