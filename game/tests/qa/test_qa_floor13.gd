## Acceptance, R-76 (5722f1c; §8г.19, §8е.5-6): the floor lighter than the characters in
## every room - the arena's middle lit by the centre lamps; in the T- and L-corridors and
## the rest room they are tilted or moved till the floor in a ring round the hero is
## lighter than his torso. By frames from the game camera: the hero stood on open floor
## at the room's middle and a quarter of its width to each side; the floor in a ring
## 1.3-1.9 m round him (on open floor, seen by the camera, not under his figure) lighter
## than his torso (the median of his body's middle, 0.9-1.4 m up).
##
## A rendered run (no --headless): in the gate it says PENDING. QA runs it by hand:
##   Godot --path game --resolution 1920x1080 --fixed-fps 60 --script res://tests/test_runner.gd -- test_qa_floor13
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const MARK := "class_name LedBoard"
const ROOMS: Array[StringName] = [&"kitchen_v2", &"pillar_hall_v2", &"gallery_v2", &"corridor_l", &"corridor_kitchen", &"corridor_t", &"vent_ducts", &"vent_box", &"tech_floor"]
const RING: Array[float] = [1.3, 1.6, 1.9]
const TORSO: Array[float] = [0.9, 1.0, 1.1, 1.2, 1.3, 1.4]


static func _rendered() -> bool:
	return DisplayServer.get_name() != "headless"


## The luminance of `image` round `at` (a 5 x 5 patch); -1 off the image.
static func _patch(image: Image, at: Vector2) -> float:
	var x := roundi(at.x)
	var y := roundi(at.y)
	if x < 2 or y < 2 or x >= image.get_width() - 2 or y >= image.get_height() - 2:
		return -1.0
	var sum := 0.0
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			sum += image.get_pixel(x + dx, y + dy).get_luminance()
	return sum / 25.0


static func _median(values: Array[float]) -> float:
	if values.is_empty():
		return -1.0
	var sorted := values.duplicate()
	sorted.sort()
	return sorted[sorted.size() / 2]


## The hero's figure on the frame: the box of his body's points projected.
func _figure_box(camera: Camera3D, scale: Vector2) -> Rect2:
	var at := player.global_position
	var box := Rect2(camera.unproject_position(at) * scale, Vector2.ZERO)
	for y: float in [0.0, 0.9, 1.9]:
		for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			box = box.expand(camera.unproject_position(at + Vector3.UP * y + side * 0.45) * scale)
	return box.grow(6.0)


## {floor, torso, samples, pixels}: the floor ring's mean on a frame without the hero,
## and the median of his torso's pixels - those of his figure's box between 0.9 and
## 1.4 m up that change when he is hidden, but his signal's (the teal of his aura and
## marks: a signal, not his tone).
## The camera projects into the window's base size (the stretch), the frame is the
## window's: its points scaled by the frame over the base (game-developer: 1.2 at
## 1920 x 1080).
func _measure(layout: RoomLayout) -> Dictionary:
	await RenderingServer.frame_post_draw
	var shown := tree.root.get_texture().get_image()
	player.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := tree.root.get_texture().get_image()
	player.visible = true
	var camera := tree.root.get_camera_3d()
	var scale := Vector2(image.get_size()) / tree.root.get_visible_rect().size
	var figure := _figure_box(camera, scale)
	var top := camera.unproject_position(player.global_position + Vector3.UP * TORSO[TORSO.size() - 1]) * scale
	var bottom := camera.unproject_position(player.global_position + Vector3.UP * TORSO[0]) * scale
	var torso: Array[float] = []
	for y in range(maxi(int(top.y), 0), mini(int(bottom.y) + 1, image.get_height())):
		for x in range(maxi(int(figure.position.x), 0), mini(int(figure.end.x) + 1, image.get_width())):
			var a := shown.get_pixel(x, y)
			var b := image.get_pixel(x, y)
			if Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length() < 0.06:
				continue
			if COLORS.signal_of(a) != &"":
				continue
			torso.append(a.get_luminance())
	var space := player.get_world_3d().direct_space_state
	var room := Rect2(-layout.size * 0.5, layout.size)
	var floor_sum := 0.0
	var samples := 0
	var hero := arena.to_local(player.global_position)
	for radius in RING:
		for i in 24:
			var angle := TAU * float(i) / 24.0
			var local := Vector2(hero.x, hero.z) + Vector2(cos(angle), sin(angle)) * radius
			if not room.grow(-0.3).has_point(local) or layout.obstacles.any(func(rect: Rect2) -> bool: return rect.grow(0.2).has_point(local)):
				continue
			if arena.over_pit(Vector3(local.x, 0.0, local.y), 0.3):
				continue
			var point := arena.to_global(Vector3(local.x, 0.02, local.y))
			var screen := camera.unproject_position(point) * scale
			if figure.has_point(screen):
				continue
			var query := PhysicsRayQueryParameters3D.create(camera.global_position, point, Layers.WORLD)
			var hit := space.intersect_ray(query)
			if not hit.is_empty() and (hit["position"] as Vector3).distance_to(point) > 0.1:
				continue
			var value := _patch(image, screen)
			if value < 0.0:
				continue
			floor_sum += value
			samples += 1
	return {"floor": floor_sum / float(samples) if samples > 0 else -1.0, "torso": _median(torso) if torso.size() >= 30 else -1.0, "samples": samples, "pixels": torso.size()}


func test_the_floor_lighter_than_the_hero_in_every_room() -> bool:
	if not awaits_text(MARK, "R-76: the floor lighter than the characters"):
		return true
	if not _rendered():
		pending("R-76: the floor lighter than the hero - by frames; QA runs test_qa_floor13 without --headless")
		return true
	var rooms: Array[StringName] = ROOMS.duplicate()
	rooms.insert(6, RoomTemplates.TIER_REST)
	# R-76 is a rule of reading for every tier (the lead, task 27 §4: the workshops' floor darker, tone
	# 0.40): the factory forms of tier 2 too (Workshops.FACTORY_FORMS in tier 2's pool).
	var tier2: Array[StringName] = []
	for path: StringName in [RoomTemplates.PATH_STAIRS, RoomTemplates.PATH_VENT, RoomTemplates.PATH_FLATS]:
		tier2.append_array(RoomTemplates.tier_pool(path, 2))
	for form: StringName in Workshops.FACTORY_FORMS:
		var id := StringName("t2_" + String(form))
		if tier2.has(id) and not rooms.has(id):
			rooms.append(id)
	var measured := 0
	for id: StringName in rooms:
		await start_main(13408, {&"creep/damage": 0.0, &"player/max_hp": 100000.0})
		no_hit_stop()
		await stage()
		var layout := RoomTemplates.make(id, false)
		arena.build(layout)
		await physics_frames(3)
		# The arena's middle where the fight is: the room's middle and under each centre
		# lamp (RoomLook.lamp_spots); a quarter of the room to each side.
		var spots: Array[Vector2] = [Vector2.ZERO]
		var look := load("res://art/room_look.gd") as GDScript
		if look.has_method(&"lamp_spots"):
			for at: Vector2 in look.call(&"lamp_spots", layout):
				spots.append(at)
		var quarter := layout.size.x * 0.25
		spots.append_array([Vector2(-quarter, 0.0), Vector2(quarter, 0.0)])
		var in_room := 0
		for spot in spots:
			var open: Vector2 = arena.nav.nearest_open(spot)
			place_player(arena.to_global(Vector3(open.x, 0.0, open.y)))
			aim(Vector3.BACK)
			await game_seconds(1.5)
			var got: Dictionary = await _measure(layout)
			var label := "%s at (%.1f, %.1f)" % [id, open.x, open.y]
			print("FLOOR %s: floor %.3f, torso %.3f (%d px), %d samples" % [label, got["floor"], got["torso"], got["pixels"], got["samples"]])
			# A spot by the walls has too little floor round it seen: not measured.
			if int(got["samples"]) < 12 or float(got["torso"]) < 0.0:
				continue
			in_room += 1
			measured += 1
			check(float(got["floor"]) > float(got["torso"]), "R-76 (§8г.19) %s: the floor round the hero lighter than his torso: %.3f vs %.3f" % [label, got["floor"], got["torso"]])
		check(in_room >= 2, "control: %s - spots measured: %d" % [id, in_room])
		await finish()
	check(measured >= 25, "control: spots measured: %d" % measured)
	return true
