## Acceptance, rules 8е.6в (R-77, 9a8b03c; the author: «плакаты можно так»): the posters
## in the rooms.
## - No signs at all.
## - A neon poster: an early poster in a light box - a steel frame, a light behind, a
##   neon tube round its edge that flickers as live neon (in bursts, out now and then, a
##   stretch of it dead); the frame cold white; the light leaves the poster's red muted
##   (red is a signal); on brackets tilted to the camera; a pool on the floor that
##   flickers with the frame; at psychosis 40+ a violet ripple, as the screens.
## - Some posters stay paper: faded, torn, on the wall with no light.
## - A room's main thing: one neon poster or the hologram. The lead (4 December, (б)):
##   till the hologram is in the rooms, a room of its place gets a lit poster - every
##   room of the house has its main thing.
## game-developer's readings: 1-2 paper ones a room of the house; in the ventilation (the
## net of ducts, the chamber; R-58) no lit poster and a scrap of paper at most; on the
## walls' mounts, clear of the boards and of each other.
##
## The code (game-developer): LightPoster (res://art/light_poster.gd; its Box, Picture,
## Stretch<n> of tube and halo with `lit`, its Pool; dead_stretch, is_violet(),
## level_override), PosterLook (PaperPoster<n>, hologram_spot). By path and name only.
## The red on a rendered frame: a rendered run (no --headless) - in the gate PENDING.
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const MARK := "class_name LightPoster"
const LIT_SCRIPT := "res://art/light_poster.gd"
const HOLO_SCRIPT := "res://art/hologram.gd"
const KITS := "res://art/neon_kits.gd"
const SEEDS: Array[int] = [0, 1, 2, 3]
const PAPER_MOST := 2
const LOOK := "res://art/poster_look.gd"
## The lead's (б) (4 December): a room of the hologram's place gets a lit poster till the
## hologram is in the rooms. game-developer's commit awaited: till then such a room
## with no main thing says PENDING; true -> false with his commit.
const B_AWAITED := true
## R-80 (ef589a1, d73b68a; the lead): red on a poster's picture a dull brick - value and
## saturation 0.56 at most over the poster's red pixels on a frame of the game camera (the
## stand the author approved had the same shader: its brick is this frame's). Brighter
## is the signal. QA's reading: the frame's filtering blends a few pixels over the line
## (the brightest measured 0.561) - 1 % of the poster's pixels.
const RED_V := 0.56
const RED_S := 0.56
const BRIGHT_SHARE := 0.01


func _rooms() -> Array[StringName]:
	# The tier's rooms (the game's run): the place rooms and the rest room - not the
	# old structure's templates.
	var out: Array[StringName] = PlaceRooms.IDS.duplicate()
	out.append(RoomTemplates.TIER_REST)
	return out


## Template `id` dressed as a run's room by `dress_seed` (the run sets layout.dress_seed:
## its posters' and its hologram's place come from it).
static func _made(id: StringName, mirrored: bool, dress_seed: int) -> RoomLayout:
	var layout := RoomTemplates.make(id, mirrored, null, dress_seed)
	layout.dress_seed = hash([13700, dress_seed, id])
	return layout


static func _of_script(node: Node, path: String) -> bool:
	var script := node.get_script() as Script
	return script != null and script.resource_path == path


## The room built now: {"lit": [], "holo": [], "paper": [], "boards": []}.
func _posters() -> Dictionary:
	var out := {"lit": [], "holo": [], "paper": [], "boards": []}
	for node in arena.find_children("*", "", true, false):
		if node.is_queued_for_deletion():
			continue
		if _of_script(node, LIT_SCRIPT):
			out["lit"].append(node)
		elif _of_script(node, HOLO_SCRIPT):
			out["holo"].append(node)
		elif String(node.name).begins_with("PaperPoster"):
			out["paper"].append(node)
		elif node.is_in_group(&"led_boards"):
			out["boards"].append(node)
	return out


static func _box(node: Node) -> AABB:
	var box := AABB()
	var first := true
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for m: Node in meshes:
		var mesh := m as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var world := mesh.global_transform * mesh.get_aabb()
		box = world if first else box.merge(world)
		first = false
	return box


func _house(layout: RoomLayout) -> bool:
	return StringName((load(KITS) as GDScript).call(&"rule_of", layout)) == StringName((load(KITS) as GDScript).get_script_constant_map().get("RULE_HOUSE", &"house")) and layout.id != RoomTemplates.TIER_BOSS


## 6в: room by room (the fighting rooms and the rest, plain and mirrored, four dress
## seeds): the house's - one main thing (a lit poster or the hologram), 1-2 paper; the
## ventilation's - no lit poster, no hologram, a scrap at most; the posters clear of
## the boards and of each other; the paper ones with no light.
func test_a_main_thing_in_every_room_of_the_house() -> bool:
	if not awaits_text(MARK, "rules 8e.6v (R-77): the posters in the rooms"):
		return true
	await start_main(13701)
	await stage()
	var rooms := 0
	var lit_seen := 0
	var paper_seen := 0
	for id: StringName in _rooms():
		for mirrored: bool in [false, true]:
			for dress_seed in SEEDS:
				var layout := _made(id, mirrored, dress_seed)
				arena.build(layout)
				await physics_frames(2)
				var label := "%s%s (seed %d)" % [id, " mirrored" if mirrored else "", dress_seed]
				var got := _posters()
				var lit: Array = got["lit"]
				var holo: Array = got["holo"]
				var paper: Array = got["paper"]
				rooms += 1
				lit_seen += lit.size()
				paper_seen += paper.size()
				if layout.themes.has(&"vent"):
					check_eq(lit.size() + holo.size(), 0, "§8е.6в (R-58) %s: no lit poster, no hologram in the ventilation" % label)
					check(paper.size() <= 1, "§8е.6в (R-58, game-developer) %s: a scrap of paper at most: %d" % [label, paper.size()])
				elif _house(layout) and B_AWAITED and holo.is_empty() and lit.is_empty() and not (load(LOOK) as GDScript).call(&"hologram_spot", layout).is_empty():
					pending("§8е.6в (the lead's (б)) %s: the hologram's place - a lit poster till the hologram is in the rooms (game-developer)" % label)
				elif _house(layout):
					check_eq(lit.size() + holo.size(), 1, "§8е.6в %s: one main thing - a lit poster or the hologram (lit %d, hologram %d)" % [label, lit.size(), holo.size()])
					check(paper.size() >= 1 and paper.size() <= PAPER_MOST, "§8е.6в (game-developer) %s: 1-2 paper posters: %d" % [label, paper.size()])
				else:
					check(lit.size() + holo.size() <= 1, "§8е.6в %s: one main thing at most" % label)
				# Clear of the boards and of each other.
				var things: Array = lit + paper
				for i in things.size():
					var a := _box(things[i])
					for board: Node in got["boards"]:
						check(not a.intersects(_box(board)), "§8е.6в (game-developer) %s: %s clear of the board %s" % [label, things[i].name, board.name])
					for j in range(i + 1, things.size()):
						check(not a.intersects(_box(things[j])), "§8е.6в (game-developer) %s: %s clear of %s" % [label, things[i].name, things[j].name])
				for p: Node in paper:
					check(p.find_children("*", "Light3D", true, false).is_empty(), "§8е.6в %s: %s, paper, with no light" % [label, p.name])
	check(rooms >= 60, "control: rooms built: %d" % rooms)
	check(lit_seen >= 10 and paper_seen >= 10, "control: lit posters %d, paper ones %d" % [lit_seen, paper_seen])
	await finish()
	return true


## The first lit poster of a house room built by `dress_seed`s; null when none.
func _a_lit_poster() -> Node3D:
	for id: StringName in [&"kitchen_v2", &"gallery_v2", &"corridor_l", &"pillar_hall_v2"]:
		for dress_seed in SEEDS:
			arena.build(_made(id, false, dress_seed))
			await physics_frames(2)
			var lit: Array = _posters()["lit"]
			if not lit.is_empty():
				return lit[0]
	return null


## 6в: a lit poster - a steel box, its picture lit from behind, its tube cold white with
## one stretch dead, turned to the camera (tilted up from its wall); its pool down on
## the floor, cold white, no red; over 40 s its tube goes out in bursts, the pool with it.
func test_a_lit_poster_its_box_tube_tilt_and_pool() -> bool:
	if not awaits_text(MARK, "rules 8e.6v (R-77): the lit poster"):
		return true
	await start_main(13702)
	await stage()
	var poster := await _a_lit_poster()
	check(poster != null, "control: a lit poster in a house room")
	if poster == null:
		await finish()
		return true
	var box := poster.get_node_or_null(^"Box")
	check(box != null, "control: its box")
	if box is MeshInstance3D:
		var steel := ((box as MeshInstance3D).get_active_material(0) as BaseMaterial3D)
		if steel != null:
			check(steel.albedo_color.get_luminance() < 0.35 and COLORS.signal_of(steel.albedo_color) == &"", "§8е.6в a steel box: %s" % steel.albedo_color)
	var picture := poster.get(&"picture") as ShaderMaterial
	check(picture != null and float(picture.get_shader_parameter(&"backlight")) > 0.0, "§8е.6в its picture lit from behind")
	var stretches: Array = poster.get(&"stretches")
	check(stretches.size() >= 4, "control: its tube's stretches: %d" % stretches.size())
	var dead := int(poster.get(&"dead_stretch"))
	check(dead >= 0 and dead < stretches.size(), "§8е.6в a stretch of its tube dead: %d" % dead)
	for s: Dictionary in stretches:
		var colour: Variant = (s["tube"] as ShaderMaterial).get_shader_parameter(&"colour")
		check(colour is Color and COLORS.signal_of(colour) == &"" and (colour as Color).s < 0.3 and (colour as Color).v >= 0.7, "§8е.6в its tube cold white: %s" % [colour])
	# Turned to the camera: its face up from its wall, into the room.
	var face_node := poster.find_child("Picture", true, false) as Node3D
	var face := face_node.global_basis.z.normalized() if face_node != null else Vector3.ZERO
	check(face.y > 0.1 and Vector2(face.x, face.z).length() > 0.5, "§8е.6в on brackets tilted to the camera: its face %s" % face)
	var pool := poster.get(&"pool") as SpotLight3D
	check(pool != null, "§8е.6в a pool on the floor")
	if pool == null:
		await finish()
		return true
	var down := -pool.global_basis.z
	check(down.y < -0.5 and pool.spot_range > pool.global_position.y - arena.global_position.y, "§8е.6в its pool down on the floor: %s, reach %.1f" % [down, pool.spot_range])
	check(COLORS.signal_of(pool.light_color) == &"" and pool.light_color.s < 0.3, "§8е.6в its pool cold white, no red: %s" % pool.light_color)
	# 40 s of it: the tube's live stretches out at times; the pool with them.
	var most := pool.light_energy
	var outs := 0
	var was_on := true
	var together := true
	var dead_lit := false
	for t in 2400:
		await physics_frames(1)
		var lit := 0
		for i in stretches.size():
			var value := float((stretches[i]["tube"] as ShaderMaterial).get_shader_parameter(&"lit"))
			if i == dead and value > 0.5:
				dead_lit = true
			lit += int(value > 0.5)
		var on := lit > 0
		if was_on and not on:
			outs += 1
		was_on = on
		if not on and pool.light_energy > most * 0.2:
			together = false
		if on and pool.light_energy < most * 0.5:
			together = false
	check(outs >= 2, "§8е.6в its tube flickers - out %d times in 40 s" % outs)
	check(not dead_lit, "§8е.6в its dead stretch never lights")
	check(together, "§8е.6в its pool flickers with its tube")
	await finish()
	return true


## 6в: at psychosis 40+ a violet ripple runs over a lit poster now and then; below 40 none.
func test_psychosis_40_ripples_the_lit_poster() -> bool:
	if not awaits_text(MARK, "rules 8e.6v (R-77): the poster at 40+"):
		return true
	for total: float in [30.0, 45.0]:
		await start_main(13703, {&"drum/preset": 7.0, &"psychosis/bonus_max": 0.0, &"creep/damage": 0.0, &"player/max_hp": 100000.0})
		await stage()
		var poster := await _a_lit_poster()
		check(poster != null, "control: a lit poster")
		if poster == null:
			await finish()
			continue
		drum.call(&"set_psychosis_total", total)
		var violet := 0
		for t in 900:
			await physics_frames(1)
			if is_instance_valid(poster) and bool(poster.call(&"is_violet")):
				violet += 1
		if total < 40.0:
			check_eq(violet, 0, "§8е.6в psychosis %.0f: no violet on the lit poster" % total)
		else:
			check(violet > 0, "§8е.6в psychosis %.0f: the lit poster ripples violet now and then" % total)
		await finish()
	return true


## 6в, the signal colours: the light leaves the poster's red muted - on a rendered frame,
## none of a lit poster's pixels reads as the signal red (test_qa_colors' signal_of), in
## the room's own light. A rendered run (no --headless); in the gate PENDING.
func test_its_red_muted_on_a_frame() -> bool:
	if not awaits_text(MARK, "rules 8e.6v (R-77): the poster's red"):
		return true
	if DisplayServer.get_name() == "headless":
		pending("R-77: the poster's red muted - by frames; QA runs test_qa_poster13 without --headless")
		return true
	await start_main(13704, {&"creep/damage": 0.0, &"player/max_hp": 100000.0})
	await stage()
	var checked := 0
	for id: StringName in [&"kitchen_v2", &"gallery_v2", &"corridor_l", &"pillar_hall_v2"]:
		for dress_seed in SEEDS:
			arena.build(_made(id, false, dress_seed))
			await physics_frames(2)
			var lit: Array = _posters()["lit"]
			if lit.is_empty():
				continue
			var poster: Node3D = lit[0]
			var spot := arena.to_local(poster.global_position)
			var open: Vector2 = arena.nav.nearest_open(Vector2(spot.x, spot.z + 4.0))
			place_player(arena.to_global(Vector3(open.x, 0.0, open.y)))
			await game_seconds(1.5)
			await RenderingServer.frame_post_draw
			var image := tree.root.get_texture().get_image()
			var camera := tree.root.get_camera_3d()
			var scale := Vector2(image.get_size()) / tree.root.get_visible_rect().size
			var picture := poster.find_child("Picture", true, false) as MeshInstance3D
			var box := picture.global_transform * picture.get_aabb()
			var screen := Rect2(camera.unproject_position(box.position) * scale, Vector2.ZERO)
			for i in 8:
				screen = screen.expand(camera.unproject_position(box.get_endpoint(i)) * scale)
			var red := 0
			var bright := 0
			var pixels := 0
			for y in range(maxi(int(screen.position.y), 0), mini(int(screen.end.y), image.get_height())):
				for x in range(maxi(int(screen.position.x), 0), mini(int(screen.end.x), image.get_width())):
					pixels += 1
					var c := image.get_pixel(x, y)
					if COLORS.signal_of(c) == COLORS.RED:
						red += 1
						if c.v > RED_V or c.s > RED_S:
							bright += 1
			print("NOTE R-80 %s seed %d: the poster's %d pixels, %d red by signal_of, %d of them brighter than v %.2f / s %.2f" % [id, dress_seed, pixels, red, bright, RED_V, RED_S])
			check(pixels >= 200, "control: %s seed %d - the poster on the frame: %d px" % [id, dress_seed, pixels])
			check(float(bright) <= float(pixels) * BRIGHT_SHARE, "§8е.6в (R-80) %s seed %d: the poster's red a dull brick (v, s <= 0.56): %d of %d pixels brighter" % [id, dress_seed, bright, pixels])
			checked += 1
			break
	check(checked >= 2, "control: lit posters looked at on frames: %d" % checked)
	await finish()
	return true
