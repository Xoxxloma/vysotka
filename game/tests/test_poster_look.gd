## §8е.6в a room's posters: its main thing one lit poster or the ad hologram (§8д.17, by holo/chance), never both;
## 1-2 paper ones; in the ventilation no lit poster, a scrap at most. Each on its wall facing into the room, clear
## of the boards, of each other and of the hologram's run; the hologram's run clear of the boards.
extends TestCase

const PAPER := preload("res://tests/stubs/slogan_paper.gd")
const PLACES: Array[StringName] = [&"kitchen_v2", &"corridor_kitchen", &"pillar_hall_v2", &"gallery_v2", &"corridor_t", &"corridor_l", &"hall", &"tech_floor", &"vent_ducts", &"vent_box", RoomTemplates.TIER_BOSS]
## The rooms' own seeds of their dressing (the run's director gives each one).
const DRESS_SEEDS: Array[int] = [1, 2]
const SOURCE := &"test_poster_look"


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func test_a_rooms_posters() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone: the rooms are grey")
		return true
	var lit_rooms := 0
	var holo_rooms := 0
	for id in PLACES:
		for mirrored: bool in ([false, true] if RoomTemplates.can_mirror(id) else [false]):
			for dress_seed in DRESS_SEEDS:
				var arena := Arena.new()
				arena.layout = RoomTemplates.make(id, mirrored)
				arena.layout.dress_seed = hash([dress_seed, id])
				add_node(arena)
				await physics_frames(1)
				var counted := _check_posters(arena,"%s%s, %d" % [id, " mirrored" if mirrored else "", dress_seed])
				lit_rooms += counted.x
				holo_rooms += counted.y
				arena.queue_free()
				await physics_frames(1)
	check(lit_rooms >= 3, "R-77: lit posters in the rooms: %d (the hologram's %d)" % [lit_rooms, holo_rooms])
	check(holo_rooms >= 2 or not PosterLook.HOLOGRAM_AD, "§8д.17: the hologram in the rooms: %d (lit posters %d)" % [holo_rooms, lit_rooms])
	return true


## §8д.17: the ad hologram in the house's rooms - the flats', the stairs',
## a rest - by holo/chance; none in the ventilation, on the technical floor, on
## the vents' path, at the boss's. At a north or a side wall on a mount (not a
## cold tube's), facing the camera, out of the room's south third; its slogan's
## floor free (no assembly's spot, doorway, hole, way in near); its wall's run
## clear of the boards. 0: none anywhere.
func test_the_hologram_where_the_rules_put_it() -> bool:
	var by_path: Dictionary[StringName, int] = {}
	var rest := 0
	var house := 0
	var with_one := 0
	for chance: float in [1.0, 0.0]:
		Tuning.remove_modifiers(SOURCE)
		Tuning.add_modifier(SOURCE, Hologram.CHANCE_KEY, Tuning.Op.SET, chance)
		for id in PLACES:
			for mirrored: bool in ([false, true] if RoomTemplates.can_mirror(id) else [false]):
				for path: StringName in Tiers.PATHS:
					for dress_seed in DRESS_SEEDS:
						var layout := RoomTemplates.make(id, mirrored)
						layout.path = path
						layout.dress_seed = hash([dress_seed, id])
						var label := "%s%s on %s, %d (holo/chance %.0f)" % [id, " mirrored" if mirrored else "", path, dress_seed, chance]
						# The room's boards where the game hangs them (not in the tree: not drawn).
						var look := Node3D.new()
						var boards := LedBoard.dress(layout, look, layout.dress_seed)
						var spot := PosterLook.hologram_spot(layout, boards)
						var its_room := NeonKits.rule_of(layout) == NeonKits.RULE_HOUSE and id != RoomTemplates.TIER_BOSS
						if chance > 0.0 and its_room:
							house += 1
						if not its_room or chance == 0.0:
							check(spot.is_empty(), "§8д.17 %s: no hologram here" % label)
						elif not spot.is_empty():
							with_one += 1
							by_path[path] = by_path.get(path, 0) + 1
							rest += int(id == PlaceKit.TIER_REST)
							_check_spot(layout, spot, boards, label)
						look.free()
	print("  the hologram's places, holo/chance 1: %d of the house's %d rooms (by path %s, the rest's %d)" % [with_one, house, by_path, rest])
	check(by_path.get(Tiers.FLATS, 0) > 0 and by_path.get(Tiers.STAIRS, 0) > 0 and rest > 0, "§8д.17 the flats, the stairs, the rest: %s, rest %d" % [by_path, rest])
	check(not by_path.has(Tiers.VENT), "§8д.17 none on the vents' path: %s" % [by_path])
	check(with_one * 2 >= house, "§8д.17 a place for it in most of the house's rooms: %d of %d" % [with_one, house])
	return true


## A room of the hologram built as the game builds it: one hologram where its
## place is, facing the camera, no lit poster; no body in it - nothing for the
## way of 2.5 m or the soak bot to run into (§8д.16, 22).
func test_the_hologram_stands_in_its_room() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone: the rooms are grey")
		return true
	Tuning.add_modifier(SOURCE, Hologram.CHANCE_KEY, Tuning.Op.SET, 1.0)
	var built := 0
	for id: StringName in [PlaceKit.TIER_REST, &"kitchen_v2", &"corridor_l"]:
		var arena := Arena.new()
		arena.layout = RoomTemplates.make(id, false)
		arena.layout.path = Tiers.FLATS
		arena.layout.dress_seed = hash([7, id])
		add_node(arena)
		await physics_frames(2)
		var boards: Array[LedBoard] = []
		var holograms: Array[Hologram] = []
		for node in arena.find_children("*", "", true, false):
			if node is LedBoard:
				boards.append(node as LedBoard)
			elif node is Hologram:
				holograms.append(node as Hologram)
		var spot := PosterLook.hologram_spot(arena.layout, boards)
		if not spot.is_empty():
			built += 1
			check_eq(holograms.size(), 1, "§8д.17 %s: one hologram" % id)
			if holograms.size() == 1:
				var holo := holograms[0]
				var at: Vector2 = spot["at"]
				check(holo.position.is_equal_approx(Vector3(at.x, 0.0, at.y)), "R-70 %s: it stands at its place: %s" % [id, holo.position])
				check(holo.global_basis.z.is_equal_approx(arena.global_basis.z), "R-70 %s: facing the camera" % id)
				check(holo.find_children("*", "CollisionObject3D", true, false).is_empty() and holo.find_children("*", "CollisionShape3D", true, false).is_empty(), "§8д.16 %s: no body" % id)
				check(holo.figure != null and holo.figure.is_visible_in_tree(), "§8д.15 %s: the presenter in it" % id)
			check(arena.find_children("*", "LightPoster", true, false).is_empty(), "§8е.6в %s: no lit poster by the hologram" % id)
		arena.queue_free()
		await physics_frames(1)
	check(built >= 2, "control: rooms of the hologram built: %d" % built)
	return true


## The posters of `arena`'s room (its layout's own dress_seed) by the rules: the
## counts of its lit poster and of its hologram.
func _check_posters(arena: Arena, label: String) -> Vector2i:
	var counted := Vector2i.ZERO
	var layout := arena.layout
	var lit: Array[LightPoster] = []
	var paper: Array[MeshInstance3D] = []
	var boards: Array[LedBoard] = []
	var holograms: Array[Hologram] = []
	for node in arena.find_children("*", "", true, false):
		if node is LightPoster:
			lit.append(node as LightPoster)
		elif node is LedBoard:
			boards.append(node as LedBoard)
		elif node is Hologram:
			holograms.append(node as Hologram)
		elif node.name.begins_with("PaperPoster") and node is MeshInstance3D:
			paper.append(node as MeshInstance3D)
	var holo := PosterLook.hologram_spot(layout, boards)
	check(PosterLook.hologram_spot(layout, boards) == holo, "%s: the hologram's place the same every call" % label)
	if layout.themes.has(&"vent"):
		check_eq(lit.size(), 0, "R-58 %s: no lit poster in the ventilation" % label)
		check_eq(holograms.size(), 0, "§8д.17 %s: no hologram in the ventilation" % label)
		check(paper.size() <= 1, "R-77 %s: a scrap at most: %d" % [label, paper.size()])
	else:
		check(paper.size() >= 1 and paper.size() <= 2, "R-77 %s: 1-2 paper posters: %d" % [label, paper.size()])
		if holo.is_empty() or not PosterLook.HOLOGRAM_AD:
			check_eq(lit.size(), 1, "R-77 %s: one lit poster, the room's main thing" % label)
			check_eq(holograms.size(), 0, "§8д.17 %s: no hologram in a lit poster's room" % label)
			counted.x += 1
		else:
			check_eq(lit.size(), 0, "R-77 %s: the hologram's room: no lit poster" % label)
			check_eq(holograms.size(), 1, "§8д.17 %s: the hologram, the room's main thing" % label)
			counted.y += 1
			_check_spot(layout, holo, boards, label)
			if holograms.size() == 1:
				var at: Vector2 = holo["at"]
				check(holograms[0].position.is_equal_approx(Vector3(at.x, 0.0, at.y)) and is_zero_approx(holograms[0].rotation.y), "R-70 %s: the hologram at its place, facing the camera" % label)
	for poster: LightPoster in lit:
		check_eq(_slogans_on(poster).size(), 1, "§8е.6в %s: a slogan on the lit poster" % label)
		check(poster.seed != 0, "§8е.6в %s: its slogan by the room's seed" % label)
	for sheet: MeshInstance3D in paper:
		check(_slogans_on(sheet).is_empty(), "§8е.6в %s: none on a paper one" % label)
	# Each on a wall of the room, facing into it; none over another, a board or the hologram's run.
	var runs: Array[Array] = []
	for board in boards:
		runs.append([board.name, Vector2(board.position.x, board.position.z), Vector2(0.0, 1.0), board.length])
	if not holo.is_empty() and PosterLook.HOLOGRAM_AD:
		var mount: Dictionary = holo["mount"]
		runs.append(["the hologram", holo["wall"], mount["inward"], RoomMounts.HOLO_WALL_RUN])
	for node: Node3D in lit + paper:
		var at := Vector2(node.position.x, node.position.z)
		var facing := Vector2(node.basis.z.x, node.basis.z.z)
		check(Rect2(-layout.size * 0.5, layout.size).grow(0.1).has_point(at), "%s: %s in the room: %s" % [label, node.name, at])
		check(layout.mounts.any(func(mount: Dictionary) -> bool: return _on_mount(mount, at, facing)), "%s: %s on a mount, facing into the room: %s" % [label, node.name, at])
		var width := PosterLook.LIT_WIDTH if node is LightPoster else ((node as MeshInstance3D).mesh as QuadMesh).size.x
		for run: Array in runs:
			check(not _overlap(at, facing, width, run[1], run[2], float(run[3])), "%s: %s clear of %s" % [label, node.name, run[0]])
		runs.append([node.name, at, facing, width])
	return counted


## The hologram's place `spot` in `layout` by §8д.17.
func _check_spot(layout: RoomLayout, spot: Dictionary, boards: Array[LedBoard], label: String) -> void:
	var at: Vector2 = spot["at"]
	var wall: Vector2 = spot["wall"]
	var inward: Vector2 = (spot["mount"] as Dictionary)["inward"]
	check([RoomMounts.NORTH, RoomMounts.EAST, RoomMounts.WEST].has(StringName((spot["mount"] as Dictionary)["side"])), "R-70 %s: at a north or a side wall" % label)
	var on_mount := layout.mounts.any(func(mount: Dictionary) -> bool:
		var along := Vector2(inward.y, -inward.x)
		var off: Vector2 = wall - (mount["at"] as Vector2)
		return int(mount.get("yields", -1)) < 0 and (mount["inward"] as Vector2).is_equal_approx(inward) and absf(off.dot(inward)) <= 0.01 and absf(off.dot(along)) + RoomMounts.HOLO_WALL_RUN * 0.5 <= float(mount["width"]) * 0.5 + 0.01)
	check(on_mount, "R-70 %s: its run of the wall wholly on a mount, not a cold tube's: %s" % [label, wall])
	check(at.y <= layout.size.y * 0.5 - layout.size.y / 3.0, "R-70 %s: out of the room's south third (%.1f)" % [label, at.y])
	check(RoomMounts.hologram_floor_free(layout, RoomMounts.hologram_floor(at), PlaceKit.floor_holes(layout), PlaceKit.doorways(layout)), "R-70, §8д.17 %s: its slogan's floor free - no assembly's spot, doorway, hole, way in near" % label)
	for board in boards:
		check(not _overlap(wall, inward, RoomMounts.HOLO_WALL_RUN, Vector2(board.position.x, board.position.z), Vector2(0.0, 1.0), board.length), "%s: the hologram's run clear of %s" % [label, board.name])


## What the slogans on `poster` say, in one line each.
static func _slogans_on(poster: Node) -> Array[String]:
	var out: Array[String] = []
	for node: Node in poster.find_children("*", "Label3D", true, false):
		out.append((node as Label3D).text.replace("\n", " "))
	return out


## §8е.6в: a lit poster carries a slogan of its own picture from its first frame, the seed's: the same on the same seed,
## every one of the set on some; the words whole and within their strip, the strip within the picture.
func test_a_lit_poster_s_slogan_is_its_picture_s() -> bool:
	for file: String in PosterLook.LIT:
		var stem := file.trim_prefix("poster_").trim_suffix("_1.png").to_upper()
		var wanted: Array[String] = []
		for n: int in range(1, 10):
			if Strings.known(StringName("POSTER_PSY_%s_%d" % [stem, n])):
				wanted.append(Strings.world(StringName("POSTER_PSY_%s_%d" % [stem, n])).replace("\\n", " ").replace("\n", " "))
		check(not wanted.is_empty(), "control: %s has its slogans" % file)
		var seen: Dictionary[String, bool] = {}
		for number: int in 24:
			var said: Array[String] = []
			for twin: int in 2:
				var poster := LightPoster.new()
				poster.poster = file
				poster.seed = hash([number, file])
				add_node(poster)
				said.append_array(_slogans_on(poster))
				await frames(1)
				_check_within(poster, "%s, seed %d" % [file, number])
				poster.free()
			check(said.size() == 2 and said[0] == said[1], "%s, seed %d: one slogan, the same again: %s" % [file, number, said])
			check(wanted.has(said[0]), "%s: a slogan of its own set: «%s»" % [file, said[0]])
			seen[said[0]] = true
		check_eq(seen.size(), wanted.size(), "%s: every slogan of its set on some seed" % file)
	return true


## §8е.6в: the box lights the slogan's paper too - below the picture's own light, down with the picture under a ripple
## of static, up again after it.
func test_the_slogan_s_paper_is_lit_with_its_picture() -> bool:
	var poster := LightPoster.new()
	poster.level_override = 0
	add_node(poster)
	await frames(2)
	var lit := PAPER.light_on(poster)
	check(lit > 0.0, "§8е.6в: the paper lit from behind: %.2f" % lit)
	var backlight: float = poster.picture.get_shader_parameter(&"backlight")
	check(lit < backlight, "§8е.6в: below the picture's light: %.2f" % lit)
	poster.level_override = 2
	for seen: bool in [true, false]:
		for i: int in 300:
			if poster.is_glitched() == seen:
				break
			await frames(1)
		poster.level_override = 0
		check_eq(poster.is_glitched(), seen, "control: a ripple of static, then none")
		if seen:
			check(PAPER.light_on(poster) < lit * 0.5, "§8е.6в: the paper goes down with the picture: %.2f of %.2f" % [PAPER.light_on(poster), lit])
		else:
			check_near(PAPER.light_on(poster), lit, "§8е.6в: lit again after it")
	return true


func _check_within(poster: LightPoster, label: String) -> void:
	for node: Node in poster.find_children("*", "Label3D", true, false):
		var words := node as Label3D
		var strip := words.get_parent() as MeshInstance3D
		var picture := strip.get_parent() as MeshInstance3D
		var drawn := (words.transform * words.get_aabb()).size
		var room := (strip.mesh as QuadMesh).size
		check(drawn.x > 0.3 and drawn.x <= room.x and drawn.y <= room.y, "%s: «%s» within its strip: %s on %s" % [label, words.text, drawn, room])
		check(picture.get_aabb().grow(0.01).encloses(strip.transform * strip.get_aabb()), "%s: the strip within the picture" % label)


func test_the_lit_poster_in_the_rooms_glows() -> bool:
	var poster := LightPoster.new()
	add_node(poster)
	await frames(2)
	check(poster.is_in_group(NeonGlow.SCREENS_GROUP), "R-77 it breaks up with the screens at 40+")
	poster.level_override = 1
	await frames(2)
	check(poster.is_glitched(), "R-77 a ripple of static at 40+")
	return true


func _on_mount(mount: Dictionary, at: Vector2, facing: Vector2) -> bool:
	var inward: Vector2 = mount["inward"]
	if facing.dot(inward) < 0.99:
		return false
	var along := Vector2(inward.y, -inward.x)
	var off: Vector2 = at - (mount["at"] as Vector2)
	return absf(off.dot(inward)) <= 0.05 and absf(off.dot(along)) <= float(mount["width"]) * 0.5 + 0.01


func _overlap(at: Vector2, facing: Vector2, width: float, other: Vector2, other_facing: Vector2, other_width: float) -> bool:
	if facing.dot(other_facing) < 0.99 or absf((other - at).dot(facing)) > RoomMounts.ON_LINE:
		return false
	var along := Vector2(facing.y, -facing.x)
	return absf((other - at).dot(along)) < (width + other_width) * 0.5 - 0.01
