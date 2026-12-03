## Rules §8г.18-19 (task 12), R-58, as task 13б (§8е) leaves them: the signs and
## posters where the camera sees them; amber, cold white, no teal; «ВЫХОДА НЕТ»
## not over a way out; a red beacon by each hazard with no light; in the
## ventilation only cables and beacons; on psychosis 40+ half the signs and
## posters ripple violet. §8е.5 replaced «3-5 glowing things» and «never the
## floor» (the neon's pools are on the floor now); §8е.6 the Housekeeper's
## notices and terminals by his LED boards, which ripple at the hero's glitch.
extends TestCase

const FLATS: Array[StringName] = [&"kitchen_v2", &"pillar_hall_v2", &"gallery_v2", &"corridor_l", &"corridor_kitchen", &"corridor_t"]
## Within 0.1 m of the room's wall or of a face of a block of it (the things
## of a wall stand 0.02 m off it).
static func _on_a_wall(layout: RoomLayout, at: Vector2) -> bool:
	var half := layout.size * 0.5
	if absf(absf(at.x) - half.x) < 0.1 or absf(absf(at.y) - half.y) < 0.1:
		return true
	for rect in layout.obstacles:
		if rect.grow(0.1).has_point(at) and not rect.grow(-0.1).has_point(at):
			return true
	return false


func test_the_signs_and_posters_where_the_camera_sees_them() -> bool:
	for id in FLATS:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var half := layout.size * 0.5
			for item in layout.decor:
				var at: Vector2 = item.get("at", Vector2.ZERO)
				# The lead on game-developer's frames: posters on the north walls,
				# signs on the north or side walls of the room, none on a block.
				if item.get("kind") == "poster":
					check(absf(at.y + half.y) < 0.1, "%s: a poster on the north wall, facing the camera: %s" % [id, at])
				if item.get("kind") == "sign":
					check(absf(at.y + half.y) < 0.1 or absf(absf(at.x) - half.x) < 0.1, "%s: the sign %s on the north or a side wall: %s" % [id, item["text"], at])
				if item.get("kind") != "sign":
					continue
				check(NeonLook.SIGNS.has(String(item["text"])), "%s: a sign of the rules: %s" % [id, item["text"]])
				check(_on_a_wall(layout, item["at"]), "%s: the sign %s on a wall" % [id, item["text"]])
				if String(item["text"]) == NeonLook.NO_WAY_OUT:
					for door in layout.doors:
						check((item["at"] as Vector2).distance_to(door) >= 3.0, "§8г.19 %s: «ВЫХОДА НЕТ» not over a way out" % id)
	return true


func test_the_colours_of_the_art_bible() -> bool:
	check(NeonLook.AMBER.h > 0.04 and NeonLook.AMBER.h < 0.13 and NeonLook.AMBER.s > 0.5, "amber: %s" % NeonLook.AMBER)
	check(NeonLook.COLD.s < 0.25 and NeonLook.COLD.v > 0.8, "cold white: %s" % NeonLook.COLD)
	check(NeonLook.BEACON == Palette.DANGER, "the beacons red: danger")
	for colour: Color in [NeonLook.AMBER, NeonLook.COLD]:
		check(colour.h < 0.4 or colour.h > 0.6 or colour.s < 0.25, "no teal (the hero's): %s" % colour)
	return true


func test_the_walls_lit_not_the_floor_and_the_beacons() -> bool:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(&"kitchen_v2", false)
	add_node(arena)
	await physics_frames(2)
	var signs := arena.find_children("NeonSign*", "", true, false) + arena.find_children("NeonPoster*", "", true, false)
	check(signs.size() >= 2, "control: the kitchen's sign and poster: %d" % signs.size())
	for node in signs:
		var light := node.find_child("WallLight", true, false) as OmniLight3D
		check(light != null, "%s lights its wall" % node.name)
		if light != null:
			check(not light.shadow_enabled, "no shadow")
			check(light.omni_range < light.position.y, "§2.7 never the floor: range %.1f at %.1f m" % [light.omni_range, light.position.y])
			check(light.light_color.h < 0.4 or light.light_color.h > 0.6 or light.light_color.s < 0.25, "no teal light")
	var beacons := arena.find_children("Beacon*", "", true, false)
	var layout := arena.layout
	check_eq(beacons.size(), layout.panels.size() + layout.pipes.size() + layout.gas.size() + layout.hatches.size(), "§8г.18 a beacon by each hazard")
	for node in beacons:
		check(node.find_children("*", "Light3D", true, false).is_empty(), "§8г.19 a beacon puts no red on the floor")
	return true


## Art bible §2 (the lead after 4194d5f): at the hero's glitch the room's
## screens ripple violet - the Housekeeper's LED boards (§8е.1) now.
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


func test_psychosis_ripples_half_of_them_violet() -> bool:
	var glitching := 0
	var steady := 0
	for seed in 8:
		var sign := NeonLook.sign("КУХНЯ", seed)
		add_node(sign)
		var seen := false
		for i in 120:
			sign.advance(0.1, 0)
			seen = seen or sign.is_violet()
		check(not seen, "below 40: never violet")
		for i in 200:
			sign.advance(0.1, 1)
			seen = seen or sign.is_violet()
		if sign.glitches():
			glitching += 1
			check(seen, "§8г.19 at 40+ it ripples violet")
		else:
			steady += 1
			check(not seen, "the other half stays")
	check(glitching > 0 and steady > 0, "half of them: %d / %d" % [glitching, steady])
	var poster := NeonLook.poster(2)
	add_node(poster)
	for i in 200:
		poster.advance(0.1, 2)
		if poster.is_violet():
			check(is_equal_approx(float(poster.picture.get_shader_parameter(&"violet")), 1.0), "the poster's picture goes violet")
			break
	return true
