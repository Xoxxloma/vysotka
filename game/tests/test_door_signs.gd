## The signs of the doors (rules §8.4, D-038; the lead's frame of D-037): the
## rest door says it heals and how much psychosis it takes, and no sign goes
## under the room line of the interface at the top of the screen, even when the
## player stands at the doors and the camera is as far north as it goes.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
## The window of the game (project.godot, display/window/size).
const SCREEN := Vector2i(1600, 900)
## Room kept between a sign and the room line, pixels.
const GAP := 8.0


func test_the_rest_door_says_it_heals() -> bool:
	var heal := Tuning.f(&"rest/heal", RunDirector.TUNING[&"rest/heal"])
	var relief := Tuning.f(RunDirector.RELIEF_KEY, Psychosis.DEFAULTS[RunDirector.RELIEF_KEY])
	check_eq(RunDirector.LABEL_REST % [roundi(heal), roundi(relief)], "ОТДЫХ: здоровье +30, психоз −25", "§8.4 the rest door's sign")
	check_eq(RunDirector.LABEL_FIGHT, "БОЙ", "§8.4 the fight door's")
	return true


func test_no_sign_goes_under_the_room_line() -> bool:
	var before := tree.root.size
	tree.root.size = SCREEN
	(load("res://main.gd") as GDScript).set(&"pending_seed", 7)
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	await frames(5)
	check_eq(Vector2i(tree.root.get_visible_rect().size), SCREEN, "control: the screen of the game")
	var arena: Arena = scene.get(&"arena")
	var player: Player = scene.get(&"player")
	var rig: CameraRig = scene.get(&"camera_rig")
	var waves: WaveDirector = scene.get(&"waves")
	var overlay: RunOverlay = scene.get(&"overlay")
	var line := overlay.hud.find_child("RoomLine", true, false) as Control
	check(line != null and not line.text.is_empty(), "control: the room line is shown")
	var camera := tree.root.get_camera_3d()
	for id in RoomTemplates.FIGHT_IDS:
		waves.stop()
		arena.build(RoomTemplates.make(id, false))
		# As main.gd does for every room: the camera goes as far as this room lets it.
		rig.set_bounds(Stage.camera_bounds(arena.get_bounds()))
		var doors := arena.get_doors()
		if doors.size() >= 2:
			doors[0].open(Door.KIND_REST, RunDirector.LABEL_REST % [30, 25])
			doors[1].open(Door.KIND_FIGHT, RunDirector.LABEL_FIGHT)
		else:
			doors[0].open(Door.KIND_NEXT, RunDirector.LABEL_NEXT)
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
