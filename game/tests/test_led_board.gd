## Rules §8е.1-2, 5 (task 13б): the Housekeeper's LED boards in the rooms and the
## rooms' light. A board: its line of 7 dots PITCH apart, 1.5-3 m long, its signs
## all in its dot font, its amber pool on the floor; the hero's reaction first;
## its line breaking up at 40+. A room: 1-2 boards (the corridors' 2 when their
## walls give room), one over the door of its north wall; its blue light down to
## BLUE_DIM, two plain lamps over its middle on free floor.
extends TestCase

const PLACES: Array[StringName] = [&"kitchen_v2", &"corridor_kitchen", &"pillar_hall_v2", &"gallery_v2", &"corridor_t", &"corridor_l", &"hall", &"tech_floor", &"vent_ducts", &"vent_box"]


func test_its_dot_font_and_its_line() -> bool:
	var texts: Array[String] = []
	texts.append_array(LedBoard.notices_text())
	texts.append(Strings.of(LedBoard.INTRUDER) % [1, 4])
	texts.append("ЭВАКУАЦИЯ — ЧЕРЕЗ КРЫШУ")
	for text in texts:
		for index in text.length():
			check(LedBoard.DOTS.has(text.substr(index, 1)), "§8е.2 «%s»: its sign «%s» in the dot font" % [text, text.substr(index, 1)])
	for sign: String in LedBoard.DOTS:
		var rows: Array = LedBoard.DOTS[sign]
		check(rows.size() == LedBoard.ROWS and rows.all(func(row: String) -> bool: return row.length() == LedBoard.GLYPH_COLS), "«%s»: 5 x 7" % sign)
	var made := LedBoard.message_image("АБ")
	check_eq(int(made[1]), 2 * (LedBoard.GLYPH_COLS + LedBoard.GLYPH_GAP), "two signs and their gaps")
	check(is_equal_approx((made[0] as Image).get_pixel(2, 0).r, 1.0), "«А»'s top lit in its middle")
	check(LedBoard.ROWS * LedBoard.PITCH >= 0.15 and LedBoard.ROWS * LedBoard.PITCH <= 0.2, "§8е.1 its line 15-20 cm: %.3f" % (LedBoard.ROWS * LedBoard.PITCH))
	check(LedBoard.CHARS_PER_SEC >= 2.0 and LedBoard.CHARS_PER_SEC <= 3.0, "§8е.1 2-3 signs a second")
	return true


func test_the_reaction_first_and_its_glitch() -> bool:
	var board := LedBoard.new()
	board.intruder(1, 4)
	add_node(board)
	await seconds(LedBoard.START_EMPTY + 0.2)
	check_eq(board.shown, Strings.of(LedBoard.INTRUDER) % [1, 4], "§8е.2 the hero's reaction first")
	check(not board.is_glitching(), "steady under 40")
	board.level_override = 1
	await frames(2)
	check(board.is_glitching(), "§8е.1 at 40+ its line breaks up")
	check(board.pool != null and board.pool.light_color.is_equal_approx(NeonLook.AMBER), "its pool amber")
	check(board.pool.global_basis.z.y > 0.9, "§8е.5 its pool down on the floor: %s" % board.pool.global_basis.z)
	return true


func test_a_rooms_boards_and_its_light() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone: the rooms are grey")
		return true
	for id in PLACES:
		for mirrored: bool in ([false, true] if RoomTemplates.can_mirror(id) else [false]):
			var arena := Arena.new()
			arena.layout = RoomTemplates.make(id, mirrored)
			add_node(arena)
			await physics_frames(1)
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var layout := arena.layout
			var boards: Array[LedBoard] = []
			for node in tree.get_nodes_in_group(LedBoard.GROUP):
				if arena.is_ancestor_of(node):
					boards.append(node as LedBoard)
			# R-76: none in the ducts and the chamber, one on the technical floor.
			if layout.themes.has(&"vent"):
				check_eq(boards.size(), 0, "R-76 %s: no board in the ventilation" % label)
			elif layout.themes.has(&"tech"):
				check_eq(boards.size(), 1, "R-76 %s: one board on the technical floor" % label)
			else:
				check(boards.size() >= 1 and boards.size() <= 2, "§8е.1 %s: 1-2 boards: %d" % [label, boards.size()])
			for board in boards:
				check(board.length >= LedBoard.LENGTH.x and board.length <= LedBoard.LENGTH.y + 0.01, "§8е.1 %s: 1.5-3 m long: %.2f" % [label, board.length])
				var at := Vector2(board.global_position.x, board.global_position.z)
				check(Rect2(-layout.size * 0.5, layout.size).grow(0.3).has_point(at), "%s: %s in the room: %s" % [label, board.name, at])
			var north_door := false
			for door in layout.doors:
				north_door = north_door or layout.inward_normal(door).is_equal_approx(Vector2(0.0, 1.0))
			if north_door and not boards.is_empty():
				check(boards.any(func(board: LedBoard) -> bool: return is_equal_approx(board.position.y, LedBoard.OVER_DOOR_HEIGHT)), "§8е.1 %s: one over its door" % label)
			# §8е.5: the blue down, two plain lamps over the middle on free floor.
			var look := arena.get_node(^"Geometry").get_node_or_null(NodePath(RoomLook.LOOK_NAME))
			for index in RoomLook.lamp_spots(layout).size():
				var lamp := look.get_node_or_null(NodePath("CentreLamp%d" % index)) as SpotLight3D
				check(lamp != null, "§8е.5 %s: centre lamp %d" % [label, index])
				if lamp == null:
					continue
				var foot := Vector2(lamp.position.x, lamp.position.z)
				check(not layout.obstacles.any(func(rect: Rect2) -> bool: return rect.has_point(foot)), "%s: lamp %d over free floor" % [label, index])
				check(absf(lamp.light_color.h - NeonLook.AMBER.h) > 0.02 or lamp.light_color.s < 0.2, "a plain lamp, not the neon")
				# Q-34: not on the figures' layer.
				check(lamp.light_cull_mask & (1 << (CharacterVisual.CHARACTER_LAYER - 1)) == 0, "Q-34 %s: lamp %d lights no figure" % [label, index])
			arena.queue_free()
			await physics_frames(1)
	return true


func test_the_room_light_dimmed() -> bool:
	var holder := Node3D.new()
	add_node(holder)
	if not RoomLook.add_lighting(holder):
		check(true, "no art: no room light")
		return true
	var env := holder.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment
	check(is_equal_approx(env.environment.ambient_light_energy, RoomLook.AMBIENT_ENERGY * RoomLook.BLUE_DIM), "§8е.5 the blue ambient down to %.2f" % RoomLook.BLUE_DIM)
	check(RoomLook.BLUE_DIM >= 0.6 and RoomLook.BLUE_DIM <= 0.7, "§8е.5 30-40 %% down")
	return true
