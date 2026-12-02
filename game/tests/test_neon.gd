## Rules §8г.18-19 (task 12, the author: «главное на стенах, какого-то неона
## добавить»), R-58: 3-5 glowing things on the walls of each room of the flats
## (the Housekeeper's screens, the neon signs and tubes, the cables' LEDs, the
## old power's poster); amber, cold white only the poster, no teal; each lights
## the wall about it, never the floor; «ВЫХОДА НЕТ» not over a way out; a red
## beacon by each hazard with no light; in the ventilation only cables and
## beacons; on psychosis 40+ half the signs and posters ripple violet.
extends TestCase

const FLATS: Array[StringName] = [&"kitchen_v2", &"pillar_hall_v2", &"gallery_v2", &"corridor_l", &"corridor_kitchen", &"corridor_t"]
const GLOWING_KITS: Array[String] = ["upravdom_terminal", "wall_neon", "wall_notice", "wall_cables"]


static func _sources(layout: RoomLayout) -> int:
	var count := 0
	for item in layout.decor:
		if item.get("kind") == "sign" or item.get("kind") == "poster":
			count += 1
		elif item.get("kind") == "kit" and GLOWING_KITS.has(String(item.get("kit", ""))):
			count += 1
	return count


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


func test_three_to_five_on_the_walls_of_each_room() -> bool:
	for id in FLATS:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var count := _sources(layout)
			check(count >= 3 and count <= 5, "§8г.18 %s: 3-5 glowing things: %d" % [id, count])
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


## §8г.19, art bible §2.7: every amber light of the rooms of the flats (the
## Housekeeper's terminals and notices, the signs, the cables) lights its wall,
## never the floor: shorter than it hangs high.
func test_no_amber_on_the_floor() -> bool:
	for id in FLATS:
		var arena := Arena.new()
		arena.layout = RoomTemplates.make(id, false)
		add_node(arena)
		await physics_frames(2)
		var amber := 0
		var room := arena.layout.bounds()
		for node in arena.find_children("*", "OmniLight3D", true, false):
			var light := node as OmniLight3D
			# (The warm light of the rooms next door - in their pockets beyond the
			# walls, in the flats seen cut in a block - is theirs.)
			var at := Vector2(light.global_position.x, light.global_position.z)
			if not room.has_point(at) or arena.layout.obstacles.any(func(rect: Rect2) -> bool: return rect.has_point(at)):
				continue
			if absf(light.light_color.h - NeonLook.AMBER.h) < 0.03 and light.light_color.s > 0.5:
				amber += 1
				check(light.omni_range < light.global_position.y, "§8г.19 %s: %s reaches %.1f from %.1f m up" % [id, light.get_path(), light.omni_range, light.global_position.y])
		check(amber >= 1, "control: %s has its amber lights" % id)
		arena.queue_free()
		await physics_frames(1)
	for kit: String in ["upravdom_terminal", "wall_notice"]:
		var made := Kit.make(kit, 1)
		add_node(made)
		check(not made.find_children("Light", "OmniLight3D", true, false).is_empty(), "§8г.19 %s lights its wall" % kit)
	return true


## Art bible §2 (the lead after 4194d5f): at the hero's glitch the room's
## screens ripple violet - the Housekeeper's terminals and notices too.
func test_the_housekeepers_screens_ripple_at_the_heros_glitch() -> bool:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(&"corridor_l", false)
	add_node(arena)
	await physics_frames(2)
	var ripples := arena.find_children("ScreenRipple", "", true, false)
	check(ripples.size() >= 3, "the corridor's terminal and its two notices: %d" % ripples.size())
	for node in ripples:
		var ripple := node as ScreenRipple
		check(ripple.is_in_group(NeonGlow.SCREENS_GROUP), "a screen of the room")
		ripple.hero_glitch()
		check(ripple.is_violet(), "§2 violet at the hero's glitch")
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
