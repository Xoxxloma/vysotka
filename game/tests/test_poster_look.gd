## Rules §8е.6в (R-77): a room's posters. Its main thing one lit poster or the ad
## hologram's place (§8д.17, R-70: the house's rooms but the boss's arena) kept
## free; 1-2 paper ones; in the ventilation (R-58) no lit poster, a scrap at
## most. Each on its wall facing into the room, clear of the boards and of each
## other, and of the hologram's run.
extends TestCase

const PLACES: Array[StringName] = [&"kitchen_v2", &"corridor_kitchen", &"pillar_hall_v2", &"gallery_v2", &"corridor_t", &"corridor_l", &"hall", &"tech_floor", &"vent_ducts", &"vent_box", RoomTemplates.TIER_BOSS]


func test_a_rooms_posters() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone: the rooms are grey")
		return true
	var lit_rooms := 0
	var holo_rooms := 0
	for id in PLACES:
		for mirrored: bool in ([false, true] if RoomTemplates.can_mirror(id) else [false]):
			var arena := Arena.new()
			arena.layout = RoomTemplates.make(id, mirrored)
			add_node(arena)
			await physics_frames(1)
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var layout := arena.layout
			var lit: Array[LightPoster] = []
			var paper: Array[MeshInstance3D] = []
			var boards: Array[LedBoard] = []
			for node in arena.find_children("*", "", true, false):
				if node is LightPoster:
					lit.append(node as LightPoster)
				elif node is LedBoard:
					boards.append(node as LedBoard)
				elif node.name.begins_with("PaperPoster") and node is MeshInstance3D:
					paper.append(node as MeshInstance3D)
			var holo := PosterLook.hologram_spot(layout)
			check(PosterLook.hologram_spot(layout) == holo, "%s: the hologram's place the same every call" % label)
			if layout.themes.has(&"vent"):
				check_eq(lit.size(), 0, "R-58 %s: no lit poster in the ventilation" % label)
				check(paper.size() <= 1, "R-77 %s: a scrap at most: %d" % [label, paper.size()])
			else:
				check(paper.size() >= 1 and paper.size() <= 2, "R-77 %s: 1-2 paper posters: %d" % [label, paper.size()])
				if holo.is_empty() or not PosterLook.HOLOGRAM_AD:
					check_eq(lit.size(), 1, "R-77 %s: one lit poster, the room's main thing" % label)
					lit_rooms += 1
				else:
					check_eq(lit.size(), 0, "R-77 %s: the hologram's room: no lit poster" % label)
					holo_rooms += 1
			# Each on a wall of the room, facing into it; none over another, a board or the hologram's run.
			var runs: Array[Array] = []
			for board in boards:
				runs.append([board.name, Vector2(board.position.x, board.position.z), Vector2(0.0, 1.0), board.length])
			if not holo.is_empty() and PosterLook.HOLOGRAM_AD:
				var mount: Dictionary = holo["mount"]
				runs.append(["the hologram", holo["wall"], mount["inward"], Hologram.WALL_RUN])
			for node: Node3D in lit + paper:
				var at := Vector2(node.position.x, node.position.z)
				var facing := Vector2(node.basis.z.x, node.basis.z.z)
				check(Rect2(-layout.size * 0.5, layout.size).grow(0.1).has_point(at), "%s: %s in the room: %s" % [label, node.name, at])
				check(layout.mounts.any(func(mount: Dictionary) -> bool: return _on_mount(mount, at, facing)), "%s: %s on a mount, facing into the room: %s" % [label, node.name, at])
				var width := PosterLook.LIT_WIDTH if node is LightPoster else ((node as MeshInstance3D).mesh as QuadMesh).size.x
				for run: Array in runs:
					check(not _overlap(at, facing, width, run[1], run[2], float(run[3])), "%s: %s clear of %s" % [label, node.name, run[0]])
				runs.append([node.name, at, facing, width])
			arena.queue_free()
			await physics_frames(1)
	check(lit_rooms >= 3, "R-77: lit posters in the rooms: %d (the hologram's %d)" % [lit_rooms, holo_rooms])
	return true


func test_the_lit_poster_in_the_rooms_glows() -> bool:
	var poster := LightPoster.new()
	add_node(poster)
	await frames(2)
	check(poster.is_in_group(NeonGlow.SCREENS_GROUP), "R-77 it breaks up with the screens at 40+")
	poster.level_override = 1
	await frames(2)
	check(poster.is_violet(), "R-77 violet ripple at 40+")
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
