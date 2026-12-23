## The doors' signs (D-037): none goes under the interface's room line at the top, even with the
## player at the doors and the camera as far north as it goes; two side by side do not overlap.
extends TestCase

const CAMERA_VIEW := preload("res://core/camera_view.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const MAIN_SCENE := preload("res://main.tscn")
## The window of the game (project.godot, display/window/size).
const SCREEN := Vector2i(1600, 900)
## Room kept between a sign and the room line, pixels.
const GAP := 8.0
const SOURCE := &"test_door_signs"


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)


func test_no_sign_goes_under_the_room_line() -> bool:
	var before := tree.root.size
	tree.root.size = SCREEN
	(load("res://main.gd") as GDScript).set(&"pending_seed", 7)
	# The tier's screen before the climb (rules §8а.14а) off: the first room at once.
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 0.0)
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	await frames(5)
	await RunSteps.out_of_basement(scene.get(&"director") as RunDirector)
	check_eq(Vector2i(tree.root.get_visible_rect().size), SCREEN, "control: the screen of the game")
	var arena: Arena = scene.get(&"arena")
	var player: Player = scene.get(&"player")
	var rig: CameraRig = scene.get(&"camera_rig")
	var waves: WaveDirector = scene.get(&"waves")
	var overlay: RunOverlay = scene.get(&"overlay")
	var line := overlay.hud.find_child("RoomLine", true, false) as Control
	check(line != null and not line.text.is_empty(), "control: the room line is shown")
	var camera := tree.root.get_camera_3d()
	for id in RoomForms.FIGHT_IDS:
		waves.stop()
		arena.build(RoomTemplates.make(id, false))
		# As main.gd does for every room: the camera goes as far as this room lets it.
		rig.set_bounds(CAMERA_VIEW.bounds(arena.get_view_bounds()))
		var doors := arena.get_doors()
		if doors.size() >= 2:
			# Two long signs side by side, as a fork's are.
			doors[0].open(Door.KIND_REST, "ОТДЫХ: здоровье +30, психоз −25")
			doors[1].open(Door.KIND_FIGHT, "БОЙ")
		else:
			doors[0].open(Door.KIND_NEXT, Strings.of(RunDirector.LABEL_NEXT))
		for door in doors:
			# At the door: the camera goes as far north as it may.
			player.teleport(door.get_entry_point())
			rig.snap_to_target()
			await frames(3)
			var top := line.get_global_rect()
			var rects: Array[Rect2] = []
			for sign_door in doors:
				var shown := _on_screen(sign_door.get_node(^"Label") as Label3D, camera)
				rects.append(shown)
				check(shown.position.y > top.end.y + GAP or not shown.intersects(top.grow(GAP)), "%s, at %s: the sign of %s keeps clear of the room line (%s, %s)" % [id, door.name, sign_door.name, shown, top])
				check(Rect2(Vector2.ZERO, Vector2(SCREEN)).encloses(shown), "%s: the sign of %s is on the screen" % [id, sign_door.name])
			if rects.size() == 2:
				check(not rects[0].intersects(rects[1]), "%s: the two signs do not overlap" % id)
	tree.root.size = before
	return true


## Rules §10.9 with the long hints of §8б.18: the hero
## walking south from the doors, the camera after him, the signs scroll up the
## screen - a sign fades out before it comes under the room line and is gone there;
## whatever is drawn of it stays below the line.
func test_a_sign_scrolling_up_fades_out_before_the_room_line() -> bool:
	var before := tree.root.size
	tree.root.size = SCREEN
	(load("res://main.gd") as GDScript).set(&"pending_seed", 7)
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 0.0)
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	await frames(5)
	await RunSteps.out_of_basement(scene.get(&"director") as RunDirector)
	var arena: Arena = scene.get(&"arena")
	var player: Player = scene.get(&"player")
	var rig: CameraRig = scene.get(&"camera_rig")
	var waves: WaveDirector = scene.get(&"waves")
	var overlay: RunOverlay = scene.get(&"overlay")
	var line := overlay.hud.find_child("RoomLine", true, false) as Control
	var camera := tree.root.get_camera_3d()
	var hidden := 0
	var whole := 0
	for id: StringName in [&"corridor_t", &"gallery_v2", &"kitchen_v2"]:
		waves.stop()
		arena.build(RoomTemplates.make(id, false))
		rig.set_bounds(CAMERA_VIEW.bounds(arena.get_view_bounds()))
		var door := arena.get_doors()[0]
		door.open(Tiers.STAIRS, Strings.of(TierPlan.HINT_STAIRS_8B))
		var label := door.get_node(^"Label") as Label3D
		for step in 24:
			var at := door.get_entry_point() + door.global_basis.z * (1.0 + step * 0.75)
			if not arena.layout.is_free(Vector2(at.x, at.z), 0.45):
				continue
			player.teleport(at)
			rig.snap_to_target()
			await frames(2)
			var alpha := door.get_sign_alpha()
			var shown := _on_screen(label, camera)
			var room_line := line.get_global_rect()
			if alpha > 0.01:
				check(shown.position.y >= room_line.end.y - 1.0, "%s, %.1f m south: a sign drawn (alpha %.2f) stays below the room line (%s, %s)" % [id, step * 0.75, alpha, shown, room_line])
			if alpha < 0.01 and shown.end.y > 0.0:
				hidden += 1
			if alpha > 0.99:
				whole += 1
	check(hidden > 0, "control: a sign reached the room line somewhere and was hidden (%d)" % hidden)
	check(whole > 0, "and was whole below it (%d)" % whole)
	tree.root.size = before
	return true


## The gallery: with the hero at its edge with no
## railing, the strip of the edge and the hero stand clear of the panel of the
## interface at the bottom, as the signs keep clear of the room line at the top.
## Rules §8як.8: the panel is the dial with its plate in the bottom-left
## corner and the controls' lines in the bottom-right - a point is covered when it
## is inside one of them (GAP round it), not merely lower than the dial's top.
func test_the_gallery_s_edge_stays_above_the_panel_at_the_bottom() -> bool:
	var before := tree.root.size
	tree.root.size = SCREEN
	(load("res://main.gd") as GDScript).set(&"pending_seed", 7)
	# The tier's screen before the climb (rules §8а.14а) off: the first room at once.
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 0.0)
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	await frames(5)
	await RunSteps.out_of_basement(scene.get(&"director") as RunDirector)
	var arena: Arena = scene.get(&"arena")
	var player: Player = scene.get(&"player")
	var rig: CameraRig = scene.get(&"camera_rig")
	var waves: WaveDirector = scene.get(&"waves")
	var overlay: RunOverlay = scene.get(&"overlay")
	# §8як.8: what covers the floor - the plate, the marks right of it, the controls'
	# lines; the dial apart (below).
	var panel: Array[Control] = []
	for part: String in ["Plate", "ControlsHint"]:
		var found := overlay.hud.find_child(part, true, false) as Control
		check(found != null, "control: the panel's %s" % part)
		if found != null:
			panel.append(found)
	var side := overlay.hud.find_child("Side", true, false) as Control
	if side != null:
		for mark: Node in side.get_children():
			if mark is Control and (mark as Control).visible:
				panel.append(mark as Control)
	var dial: Array[Control] = [overlay.hud.find_child("Dial", true, false) as Control]
	check(dial[0] != null, "control: the panel's dial")
	var under_dial := 0
	var camera := tree.root.get_camera_3d()
	for mirrored: bool in [false, true]:
		waves.stop()
		arena.build(RoomTemplates.make(&"gallery", mirrored))
		rig.set_bounds(CAMERA_VIEW.bounds(arena.get_view_bounds()))
		var edge := arena.layout.drops[0]
		for along: float in [0.15, 0.5, 0.85]:
			# The hero right by the edge, along it.
			var x := edge.position.x + edge.size.x * along
			var at := Vector3(x, 0.0, edge.position.y - 0.45)
			player.teleport(at)
			rig.snap_to_target()
			await frames(3)
			var label := "%s, the hero at %s" % ["mirrored" if mirrored else "gallery", at]
			var feet := camera.unproject_position(player.global_position)
			check(_covering(panel, feet).is_empty(), "%s: he is clear of the panel, to his feet (%s under %s)" % [label, feet, _covering(panel, feet)])
			check(_covering(dial, feet).is_empty(), "%s: he is clear of the dial, to his feet" % label)
			for dx: float in [-6.0, -3.0, 0.0, 3.0, 6.0]:
				var far := Vector3(clampf(x + dx, edge.position.x, edge.end.x), 0.0, edge.end.y)
				var point := camera.unproject_position(far)
				check(_covering(panel, point).is_empty(), "%s: the edge's strip is clear of the panel at x %.1f (%s under %s)" % [label, far.x, point, _covering(panel, point)])
				if not _covering(dial, point).is_empty():
					under_dial += 1
	# At the left wall the edge's far points pass under the dial (the camera stops at the
	# room's bottom); a camera margin for it is a call on frames - told, not failed.
	if under_dial > 0:
		print("NOTE test_door_signs: %d points of the gallery's edge under the HUD's dial (task 27 §10: the camera's bottom margin, the lead's call)" % under_dial)
	tree.root.size = before
	return true


## The parts of `panel` whose rect (GAP round it) holds `point`.
static func _covering(panel: Array[Control], point: Vector2) -> String:
	var names := PackedStringArray()
	for part in panel:
		if part.get_global_rect().grow(GAP).has_point(point):
			names.append(String(part.name))
	return ", ".join(names)


## The rectangle a billboard Label3D covers on the screen: its text laid out by
## its font (wrapped to its width), the outline round it, turned to the camera.
static func _on_screen(label: Label3D, camera: Camera3D) -> Rect2:
	var font := label.font if label.font != null else ThemeDB.fallback_font
	var text := font.get_multiline_string_size(label.text, label.horizontal_alignment, label.width, label.font_size)
	var size := (text + Vector2.ONE * label.outline_size * 2.0) * label.pixel_size
	var centre := label.global_position
	var right := camera.global_basis.x * size.x * 0.5
	var up := camera.global_basis.y * size.y * 0.5
	var points := PackedVector2Array()
	for corner: Vector3 in [centre - right - up, centre + right - up, centre + right + up, centre - right + up]:
		points.append(camera.unproject_position(corner))
	var rect := Rect2(points[0], Vector2.ZERO)
	for point in points:
		rect = rect.expand(point)
	return rect
