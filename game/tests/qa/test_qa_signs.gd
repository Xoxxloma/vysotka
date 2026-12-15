## Acceptance, rules 10.9 (93f522c) with §8б.19 (task 47.4, 79a70d09: shown only with the
## hero at the door): the sign of an open door stands in front of
## its doorway - 1.6 m from the wall, 1 m up, in the door's colour, wrapped to a
## width of 3.2 m. No sign goes under the room line at the top of the screen, even
## with the hero at the doors and the camera against the north edge. The controls
## hint is at the bottom of the screen in the first two rooms of the run, and
## always on the pause's «Управление» (task 47.3, eb61d786: on the pause itself none).
extends "res://tests/qa/qa_base.gd"

const FAST := {&"wave/spawn_telegraph": 0.0}
## Screens the signs are looked at on: 16:9 at two sizes and 16:10.
const SCREENS: Array[Vector2i] = [Vector2i(1600, 900), Vector2i(1280, 720), Vector2i(1680, 1050)]


func _sign_of(door: Door) -> Label3D:
	return door.get_node(^"Label") as Label3D


## The rectangle a billboard sign covers on the screen: its text laid out by its
## font, wrapped to its width, with its outline, turned to the camera.
static func on_screen(label: Label3D, camera: Camera3D) -> Rect2:
	var font := label.font if label.font != null else ThemeDB.fallback_font
	var text := font.get_multiline_string_size(label.text, label.horizontal_alignment, label.width, label.font_size)
	var size := (text + Vector2.ONE * label.outline_size * 2.0) * label.pixel_size
	var centre := label.global_position
	var right := camera.global_basis.x * size.x * 0.5
	var up := camera.global_basis.y * size.y * 0.5
	var rect := Rect2(camera.unproject_position(centre), Vector2.ZERO)
	for corner: Vector3 in [centre - right - up, centre + right - up, centre + right + up, centre - right + up]:
		rect = rect.expand(camera.unproject_position(corner))
	return rect


## Checks every open door's sign where it stands, and against the room line with
## the hero at each door, on every screen of SCREENS. Rules §8б.19 (task 47.4,
## 79a70d09): the line shows only with the hero at its door (Door.is_hint_shown()) -
## far off none; its colour the door's: the interface's muted ochre Palette.UI_HEAD,
## the rest's green (§8н.3 of 25fc96f4), never white; the way's sign is the stencil on
## the floor (DoorStencil, test_qa_doors47).
func _check_signs(where: String) -> void:
	var doors: Array[Door] = []
	for door in arena.get_doors():
		if door.is_open():
			doors.append(door)
	check(not doors.is_empty(), "control: %s has open doors" % where)
	# Far off (the room's middle, 4 m and more from every door): no line.
	var middle := arena.to_global(Vector3.ZERO)
	place_player(middle)
	await game_seconds(0.5)
	for door in doors:
		if flat_distance(middle, door.get_entry_point()) >= 4.0:
			check(not door.is_hint_shown() and not _sign_of(door).is_visible_in_tree(), "§8б.19 (47.4) %s: far from %s its line hidden (no white sign over the door)" % [where, door.name])
	for door in doors:
		place_player(door.get_entry_point() + door.global_basis.z.normalized() * 0.3)
		await game_seconds(0.5)
		var sign := _sign_of(door)
		check(door.is_hint_shown() and sign.is_visible_in_tree() and not sign.text.is_empty(), "§8б.19 (47.4) %s: the hero at %s - its line shown" % [where, door.name])
		check_eq(sign.text.replace(" ", " "), door.get_label().replace(" ", " "), "§8б.19 %s: the line says what the way gives (get_label)" % where)
		# In front of the doorway: along the door's facing into the room.
		var offset := sign.global_position - door.global_position
		var into_room := door.global_basis.z.normalized()
		check_near(offset.dot(into_room), 1.6, "§10.9 %s: the line of %s stands 1.6 m in front of the wall" % [where, door.name], 0.01)
		check_near(sign.global_position.y, 1.0, "§10.9 %s: 1 m up" % where, 0.01)
		check_near(flat(offset - into_room * offset.dot(into_room)).length(), 0.0, "§10.9 %s: in front of the doorway, not beside it" % where, 0.01)
		var colour := Palette.GREEN if door.kind == Door.KIND_REST else Palette.UI_HEAD
		check(sign.modulate.is_equal_approx(colour), "§10.9, §8н.3 (25fc96f4) %s: the line of %s in its door's colour %s: %s" % [where, door.name, colour.to_html(false), sign.modulate.to_html(false)])
		check(sign.autowrap_mode != TextServer.AUTOWRAP_OFF, "§10.9 %s: the line wraps" % where)
		check_near(sign.width * sign.pixel_size, 3.2, "§10.9 %s: wrapped to 3.2 m" % where, 0.001)
	var line := overlay.hud.find_child("RoomLine", true, false) as Control
	check(line != null and line.is_visible_in_tree() and not line.text.is_empty(), "control: the room line is shown")
	var camera := tree.root.get_camera_3d()
	var before := tree.root.size
	for screen in SCREENS:
		tree.root.size = screen
		for door in doors:
			# The hero at the door: the camera goes as far north as it may; its line shown.
			place_player(door.get_entry_point() + door.global_basis.z.normalized() * 0.3)
			await game_seconds(1.5)
			var top := line.get_global_rect()
			var rects: Array[Rect2] = []
			for signed in doors:
				if not signed.is_hint_shown():
					continue
				var shown := on_screen(_sign_of(signed), camera)
				rects.append(shown)
				check(shown.position.y > top.end.y, "§10.9 %s, %s, the hero at %s: the line of %s stays below the room line (%s, the line ends at %.0f)" % [where, screen, door.name, signed.name, shown, top.end.y])
				check(Rect2(Vector2.ZERO, Vector2(screen)).encloses(shown), "§10.9 %s, %s: the line of %s is on the screen (%s)" % [where, screen, signed.name, shown])
			check(not rects.is_empty(), "control: %s, the hero at %s - a line shown" % [where, door.name])
			for i in rects.size():
				for j in range(i + 1, rects.size()):
					check(not rects[i].intersects(rects[j]), "§10.9 %s, %s: the lines do not overlap" % [where, screen])
	tree.root.size = before


func test_the_signs_stand_in_front_of_the_doors_below_the_room_line() -> bool:
	await start_main(3301, FAST)
	no_hit_stop()
	await clear_room()
	await _check_signs("room 1·1")
	check(await walk_through(Door.KIND_NEXT if door_of(Door.KIND_NEXT) != null else Door.KIND_FIGHT), "control: into 1·2")
	await clear_room()
	check(await walk_through(Door.KIND_NEXT if door_of(Door.KIND_NEXT) != null else Door.KIND_FIGHT), "control: into 1·3")
	await clear_room()
	check(door_of(Door.KIND_REST) != null and door_of(Door.KIND_FIGHT) != null, "control: 1·3 opens the rest and the fight doors")
	await _check_signs("room 1·3, two doors")
	await finish()
	return true


func test_the_controls_hint_in_the_first_two_rooms_and_in_the_pause() -> bool:
	await start_main(3302, FAST)
	no_hit_stop()
	var hint := overlay.hud.find_child("ControlsHint", true, false) as Control
	check(hint != null, "control: the HUD has a controls hint")
	if hint == null:
		await finish()
		return true
	var screen := tree.root.get_visible_rect().size
	for room in 3:
		await frames(2)
		var shown := hint.is_visible_in_tree() and not (hint as Label).text.is_empty()
		check_eq(shown, room < 2, "§10.9 in room 1·%d the controls hint is %s" % [room + 1, "shown" if room < 2 else "gone"])
		if shown:
			var rect := hint.get_global_rect()
			check(rect.end.y <= screen.y and rect.position.y > screen.y * 0.66, "§10.9 the hint is at the bottom of the screen: %s of %s" % [rect, screen])
		await clear_room()
		if room < 2:
			check(await walk_through(Door.KIND_NEXT if door_of(Door.KIND_NEXT) != null else Door.KIND_FIGHT), "control: on to the next room")
	# Room 1·3: no hint on the screen; the pause's «Управление» shows the controls (47.3).
	await press_key(KEY_ESCAPE)
	await frames(2)
	check(PauseOverlay.is_menu_open(tree), "control: the pause menu is open")
	var menu: PauseOverlay = null
	for node in tree.get_nodes_in_group(PauseOverlay.GROUP):
		if (node as PauseOverlay).is_paused():
			menu = node
	var controls := menu.get_controls_text() if menu != null else ""
	check(controls.contains(" — "), "§10.9 the controls' words: %s" % controls)
	if menu != null:
		await click(menu.find_child("Controls", true, false) as Button)
		await frames(3)
		check(menu.is_controls_open(), "§10.9 (47.3) «Управление» opens from the pause")
		# Each line of the controls «key — action»: its action on the screen, its key on a plate.
		var words := Array(visible_texts(menu.controls_screen())).map(func(w: String) -> String: return w.strip_edges())
		var keys := Array(menu.controls_screen().key_names()).map(func(k: String) -> String: return k.strip_edges())
		var missing: Array[String] = []
		for pair: String in RegEx.create_from_string("\\s{2,}").sub(controls, "\n", true).split("\n", false):
			var cut := pair.find(" — ")
			if cut < 0:
				continue
			if not words.has(pair.substr(cut + 3).strip_edges()) or not keys.has(pair.substr(0, cut).strip_edges()):
				missing.append(pair)
		check(missing.is_empty(), "§10.9 (47.3) the controls on «Управление», each key and its action: missing %s; words %s, keys %s" % [missing, words, keys])
		await press_key(KEY_ESCAPE)
		await frames(2)
	await press_key(KEY_ESCAPE)
	await frames(2)
	await finish()
	return true
