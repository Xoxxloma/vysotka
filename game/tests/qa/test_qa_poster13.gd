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
## - The author's «да» (5 December): the ad hologram in the rooms - by holo/chance 0.6 in
##   the house's rooms (the flats, the stairs, the rests) it stands instead of the lit
##   poster. Rules 8д.17 (R-70): at most one a room; none in the ventilation, on the tech
##   floor, at the boss's arena (the basement: test_qa_basement15). Its place (8д.17, 22,
##   R-70): by a north or side wall, facing the camera, out of the room's south third; its
##   piece of wall 1.2 m before no door, over no shaft, 1 m off a way in; the floor of its
##   slogan 3.0 x 1.2 m (up to 1 m aside) on no assembly's spot, doorway, hole or shaft,
##   no way in within 1 m.
## game-developer's readings: 1-2 paper ones a room of the house; in the ventilation (the
## net of ducts, the chamber; R-58) no lit poster and a scrap of paper at most; on the
## walls' mounts, clear of the boards and of each other.
##
## The code (game-developer): LightPoster (res://art/light_poster.gd; its Box, Picture,
## Stretch<n> of tube and halo with `lit`, its Pool; dead_stretch, is_violet(),
## level_override), PosterLook (PaperPoster<n>, hologram_spot, HOLOGRAM_AD), Hologram
## (res://art/hologram.gd). By path and name only. Till HOLOGRAM_AD is on, the
## hologram's own tests PENDING.
## The red on a rendered frame: a rendered run (no --headless) - in the gate PENDING.
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const MARK := "class_name LightPoster"
const LIT_SCRIPT := "res://art/light_poster.gd"
const HOLO_SCRIPT := "res://art/hologram.gd"
const KITS := "res://art/neon_kits.gd"
const SEEDS: Array[int] = [0, 1, 2, 3]
const PAPER_MOST := 2
## R-80 (ef589a1, d73b68a; the lead): red on a poster's picture a dull brick - value and
## saturation 0.56 at most over the poster's red pixels on a frame of the game camera (the
## stand the author approved had the same shader: its brick is this frame's). Brighter
## is the signal. QA's reading: the frame's filtering blends a few pixels over the line
## (the brightest measured 0.561) - 1 % of the poster's pixels.
const RED_V := 0.56
const RED_S := 0.56
const BRIGHT_SHARE := 0.01
const POSTER_LOOK := "res://art/poster_look.gd"
## Rules 8д.17, 22 (R-70): the hologram's piece of wall, the floor of its slogan, how far
## it may shift aside, a way in no nearer.
const HOLO_WALL := 1.2
const SLOGAN_FLOOR := Vector2(3.0, 1.2)
const SLOGAN_ASIDE := 1.0
const ENTRY_CLEAR := 1.0
## QA's reading of «у стены»: its projector no farther off its wall than its slogan's
## half and a hand (the slogan faces the camera, so by a side wall it stands out by it).
const WALL_NEAR := 2.0
## QA's reading of «перед проёмом двери»: the door's width, this deep into the room.
const DOOR_FRONT := 1.0


func _rooms() -> Array[StringName]:
	# The tier's rooms (the game's run): the place rooms, the rest room and the boss's
	# arena (§8д.17: no hologram there) - not the old structure's templates.
	var out: Array[StringName] = PlaceRooms.IDS.duplicate()
	out.append(RoomTemplates.TIER_REST)
	out.append(RoomTemplates.TIER_BOSS)
	return out


static func _mirrors(id: StringName) -> Array:
	return [false, true] if RoomTemplates.can_mirror(id) else [false]


## The author's «да» (5 December): the ad hologram in the rooms - game-developer's switch
## PosterLook.HOLOGRAM_AD on (or gone).
static func _ad_in_rooms() -> bool:
	var map := (load(POSTER_LOOK) as GDScript).get_script_constant_map()
	return bool(map.get("HOLOGRAM_AD", true))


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


## 6в: room by room (the fighting rooms, the rest and the boss's arena, plain and
## mirrored, four dress seeds): the house's - one main thing (a lit poster or the
## hologram, never both), 1-2 paper; the ventilation's - no lit poster, no hologram, a
## scrap at most; the tech floor and the boss's arena no hologram (§8д.17); the posters
## clear of the boards and of each other; the paper ones with no light.
func test_a_main_thing_in_every_room_of_the_house() -> bool:
	if not awaits_text(MARK, "rules 8e.6v (R-77): the posters in the rooms"):
		return true
	await start_main(13701)
	await stage()
	var rooms := 0
	var lit_seen := 0
	var paper_seen := 0
	var holo_seen := 0
	for id: StringName in _rooms():
		for mirrored: bool in _mirrors(id):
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
				holo_seen += holo.size()
				if layout.themes.has(&"vent"):
					check_eq(lit.size() + holo.size(), 0, "§8е.6в (R-58) %s: no lit poster, no hologram in the ventilation" % label)
					check(paper.size() <= 1, "§8е.6в (R-58, game-developer) %s: a scrap of paper at most: %d" % [label, paper.size()])
				elif _house(layout):
					check_eq(lit.size() + holo.size(), 1, "§8е.6в %s: one main thing - a lit poster or the hologram, never both (lit %d, hologram %d)" % [label, lit.size(), holo.size()])
					check(paper.size() >= 1 and paper.size() <= PAPER_MOST, "§8е.6в (game-developer) %s: 1-2 paper posters: %d" % [label, paper.size()])
				else:
					check_eq(holo.size(), 0, "§8д.17 %s: no hologram on the tech floor or at the boss's arena" % label)
					check(lit.size() <= 1, "§8е.6в %s: one main thing at most" % label)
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
	if _ad_in_rooms():
		check(holo_seen >= 5, "control: the ad hologram in the house's rooms at holo/chance 0.6: %d" % holo_seen)
	await finish()
	return true


## The holograms of the room built now (Hologram's script).
func _holograms() -> Array:
	return _posters()["holo"]


## §8д.17 (the author's «да», 5 December; R-70): the ad hologram by holo/chance - at 0
## none anywhere, a lit poster in every room of the house; at 1 never in the ventilation,
## on the tech floor or at the boss's arena, one a room, never with a lit poster, in the
## rests too; at 0.6 only in rooms that have it at 1 and not in all of them (the chance
## decides if, its place where).
func test_the_hologram_by_holo_chance() -> bool:
	if not awaits_text(MARK, "rules 8d.17: the hologram in the rooms"):
		return true
	if not _ad_in_rooms():
		pending("§8д.17 the ad hologram in the rooms - awaits PosterLook.HOLOGRAM_AD on (game-developer)")
		return true
	await start_main(13705)
	await stage()
	var with_one := {}
	for chance: float in [0.0, 1.0, 0.6]:
		knob(&"holo/chance", chance)
		var rooms_with: Array[String] = []
		var house := 0
		for id: StringName in _rooms():
			for mirrored: bool in _mirrors(id):
				for dress_seed in SEEDS:
					var layout := _made(id, mirrored, dress_seed)
					arena.build(layout)
					await physics_frames(2)
					var label := "holo/chance %.1f, %s%s (seed %d)" % [chance, id, " mirrored" if mirrored else "", dress_seed]
					var got := _posters()
					var lit: Array = got["lit"]
					var holo: Array = got["holo"]
					check(holo.size() <= 1, "§8д.17 %s: one hologram a room at most: %d" % [label, holo.size()])
					if not _house(layout):
						check_eq(holo.size(), 0, "§8д.17 %s: no hologram in the ventilation, on the tech floor, at the boss's arena" % label)
						continue
					house += 1
					check_eq(lit.size() + holo.size(), 1, "§8е.6в %s: one main thing, never both (lit %d, hologram %d)" % [label, lit.size(), holo.size()])
					if not holo.is_empty():
						rooms_with.append("%s%s %d" % [id, "~" if mirrored else "", dress_seed])
		with_one[chance] = rooms_with
		if chance == 0.0:
			check(rooms_with.is_empty(), "§8д.17 holo/chance 0: no hologram anywhere: %s" % [rooms_with.slice(0, 4)])
		elif chance == 1.0:
			check(rooms_with.size() * 2 >= house, "§8д.17 holo/chance 1: a hologram in most rooms of the house: %d of %d" % [rooms_with.size(), house])
			check(rooms_with.any(func(row: String) -> bool: return row.begins_with(String(RoomTemplates.TIER_REST))), "§8д.17 holo/chance 1: a hologram in the rest room too: %s" % [rooms_with])
	var all_of: Array = with_one[1.0]
	var some: Array = with_one[0.6]
	var stray := some.filter(func(row: String) -> bool: return not all_of.has(row))
	check(stray.is_empty(), "§8д.17 holo/chance 0.6: only in rooms that have it at 1 (the chance decides if, not where): %s" % [stray])
	var share := float(some.size()) / maxf(float(all_of.size()), 1.0)
	print("NOTE §8д.17 holo/chance 0.6: a hologram in %d of the %d rooms that have one at 1 (%.2f)" % [some.size(), all_of.size(), share])
	check(share >= 0.35 and share <= 0.85, "§8д.17 holo/chance 0.6 by the room: %d of %d rooms with a place (%.2f)" % [some.size(), all_of.size(), share])
	await finish()
	return true


## Whether `rect` of the floor is free for the hologram (R-70): in the room, on no
## obstacle or assembly's spot, no hole or the shaft, before no door, no way in within 1 m.
func _floor_free(layout: RoomLayout, rect: Rect2, fronts: Array[Rect2], holes: Array[Rect2]) -> String:
	if not layout.bounds().grow(0.01).encloses(rect):
		return "out of the room"
	for i in layout.obstacles.size():
		if layout.obstacles[i].intersects(rect):
			return "on the obstacle %s (%s)" % [layout.obstacles[i], layout.obstacle_kind(i)]
	for row: Dictionary in layout.assemblies:
		if row.get("rect") is Rect2 and (row["rect"] as Rect2).intersects(rect):
			return "on the spot of %s" % row.get("name", "?")
	for hole in holes:
		if hole.intersects(rect):
			return "over the hole %s" % hole
	for front in fronts:
		if front.intersects(rect):
			return "before the door %s" % front
	for entry: Vector2 in layout.entry_points:
		if rect.grow(ENTRY_CLEAR).has_point(entry):
			return "within 1 m of the way in %s" % entry
	return ""


## The floor before each door of `layout` (the run's and the flats' doors): its width,
## DOOR_FRONT into the room from its wall.
static func _door_fronts(layout: RoomLayout) -> Array[Rect2]:
	var places: Array[Vector2] = []
	for door: Vector2 in layout.doors:
		places.append(door)
	for i in layout.entry_points.size():
		if i < layout.entry_kinds.size() and layout.entry_kinds[i] == EntryPoint.KIND_DOOR:
			places.append(layout.entry_points[i])
	var room := layout.bounds()
	var half := Door.WIDTH * 0.5
	var out: Array[Rect2] = []
	for at in places:
		var to_wall: Array[float] = [absf(at.y - room.position.y), absf(at.y - room.end.y), absf(at.x - room.position.x), absf(at.x - room.end.x)]
		match to_wall.find(to_wall.min()):
			0:
				out.append(Rect2(at.x - half, room.position.y, half * 2.0, DOOR_FRONT))
			1:
				out.append(Rect2(at.x - half, room.end.y - DOOR_FRONT, half * 2.0, DOOR_FRONT))
			2:
				out.append(Rect2(room.position.x, at.y - half, DOOR_FRONT, half * 2.0))
			_:
				out.append(Rect2(room.end.x - DOOR_FRONT, at.y - half, DOOR_FRONT, half * 2.0))
	return out


## The holes of `layout`'s floor: the hatches, the drops, the shaft.
static func _holes(layout: RoomLayout) -> Array[Rect2]:
	var out: Array[Rect2] = []
	out.append_array(layout.hatches)
	out.append_array(layout.drops)
	if layout.has_shaft():
		out.append(layout.shaft)
	return out


## The wall `at` stands by (R-70: a north or side one, a mount of it): {mount, out} with
## the nearest such mount within WALL_NEAR whose run holds HOLO_WALL there; {} for none.
static func _wall_by(layout: RoomLayout, at: Vector2) -> Dictionary:
	var best := {}
	for mount: Dictionary in layout.mounts:
		if not [RoomMounts.NORTH, RoomMounts.EAST, RoomMounts.WEST].has(StringName(mount.get("side", &""))):
			continue
		var inward: Vector2 = mount["inward"]
		var along := Vector2(inward.y, -inward.x)
		var off: Vector2 = at - (mount["at"] as Vector2)
		var out := off.dot(inward)
		if out < 0.0 or out > WALL_NEAR or absf(off.dot(along)) > float(mount["width"]) * 0.5 - HOLO_WALL * 0.5 + 0.01:
			continue
		if best.is_empty() or out < float(best["out"]):
			best = {"mount": mount, "out": out}
	return best


## What of `node`'s drawn box lies along `wall`'s line (inward `inward`, within 0.5 m of
## it): its span along the wall from `wall`; Vector2.INF when off that line.
func _span_on(node: Node, wall: Vector2, inward: Vector2) -> Vector2:
	var box := _box(node)
	if box.size == Vector3.ZERO:
		return Vector2.INF
	var along := Vector2(inward.y, -inward.x)
	var centre := arena.to_local(box.get_center())
	if absf((Vector2(centre.x, centre.z) - wall).dot(inward)) > 0.5:
		return Vector2.INF
	var low := INF
	var high := -INF
	for i in 8:
		var corner := arena.to_local(box.get_endpoint(i))
		var t := (Vector2(corner.x, corner.z) - wall).dot(along)
		low = minf(low, t)
		high = maxf(high, t)
	return Vector2(low, high)


## §8д.17, 22 (R-70): where the hologram stands (holo/chance 1: every room of the house
## that has a place for it, plain and mirrored, four seeds) - facing the camera; by a
## north or side wall, out of the room's south third; its piece of wall 1.2 m before no
## door, over no shaft, 1 m off every way in, no board's or paper poster's; the floor of
## its slogan 3.0 x 1.2 m (up to 1 m aside) free; its projector on free floor.
func test_where_the_hologram_stands() -> bool:
	if not awaits_text(MARK, "rules 8d.17 (R-70): the hologram's place"):
		return true
	if not _ad_in_rooms():
		pending("§8д.17 (R-70) the hologram's place in a room - awaits PosterLook.HOLOGRAM_AD on (game-developer)")
		return true
	await start_main(13706, {&"holo/chance": 1.0})
	await stage()
	var seen := 0
	var sides := 0
	for id: StringName in _rooms():
		for mirrored: bool in _mirrors(id):
			for dress_seed in SEEDS:
				var layout := _made(id, mirrored, dress_seed)
				if not _house(layout):
					continue
				arena.build(layout)
				await physics_frames(2)
				var label := "%s%s (seed %d)" % [id, " mirrored" if mirrored else "", dress_seed]
				var got := _posters()
				for holo: Node3D in got["holo"]:
					seen += 1
					var local := arena.to_local(holo.global_position)
					var at := Vector2(local.x, local.z)
					var z := arena.global_transform.basis.inverse() * holo.global_basis.z
					var face := Vector2(z.x, z.z).normalized()
					check(face.y >= 0.95, "§8д.22 (R-70) %s: the hologram faces the camera: %s" % [label, face])
					check(at.y <= layout.size.y * 0.5 - layout.size.y / 3.0 + 0.01, "§8д.22 (R-70) %s: the hologram out of the room's south third: z %.2f, the third from %.2f" % [label, at.y, layout.size.y * 0.5 - layout.size.y / 3.0])
					var by := _wall_by(layout, at)
					check(not by.is_empty(), "§8д.17 (R-70) %s: the hologram at %s by a north or side wall (a mount of it, %.1f m at most)" % [label, at, WALL_NEAR])
					var fronts := _door_fronts(layout)
					var holes := _holes(layout)
					if not by.is_empty():
						var mount: Dictionary = by["mount"]
						var inward: Vector2 = mount["inward"]
						var along := Vector2(inward.y, -inward.x)
						var wall := at - inward * float(by["out"])
						if StringName(mount["side"]) != RoomMounts.NORTH:
							sides += 1
						var a := wall - along * HOLO_WALL * 0.5
						var b := wall + along * HOLO_WALL * 0.5
						# Its piece of wall: before no door, over no shaft, 1 m off every way in.
						var piece := Rect2(a, Vector2.ZERO).expand(b).expand(a + inward * 0.3).expand(b + inward * 0.3)
						for front in fronts:
							check(not front.grow(-0.01).intersects(piece), "§8д.22 (R-70) %s: the hologram's piece of wall %s-%s before the door %s" % [label, a, b, front])
						if layout.has_shaft():
							check(not layout.shaft.intersects(piece), "§8д.22 (R-70) %s: the hologram's piece of wall %s-%s over the shaft %s" % [label, a, b, layout.shaft])
						for entry: Vector2 in layout.entry_points:
							var near := Geometry2D.get_closest_point_to_segment(entry, a, b).distance_to(entry)
							check(near >= ENTRY_CLEAR - 0.01, "§8д.22 (R-70) %s: the hologram's piece of wall %.2f m off the way in %s (1 m at least)" % [label, near, entry])
						# Its piece of wall its own: no board, no paper poster on it (the lead, 5
						# December: R-70's 1.2 m of wall free - a board takes it; the code mends).
						for thing: Node in got["boards"] + got["paper"]:
							var span := _span_on(thing, wall, inward)
							if span != Vector2.INF:
								check(span.y <= -HOLO_WALL * 0.5 + 0.01 or span.x >= HOLO_WALL * 0.5 - 0.01, "§8д.22 (R-70) %s: the hologram's piece of wall its own - %s on it (%.2f..%.2f m of its ±0.6)" % [label, thing.name, span.x, span.y])
					# Its projector on free floor; the floor of its slogan free, up to 1 m aside.
					var foot := _floor_free(layout, Rect2(at - Vector2(0.05, 0.05), Vector2(0.1, 0.1)), fronts, holes)
					check(foot.is_empty(), "§8д.22 (R-70) %s: the hologram's projector at %s %s" % [label, at, foot])
					var why := ""
					var free := false
					var shift := -SLOGAN_ASIDE
					while shift <= SLOGAN_ASIDE + 0.001 and not free:
						var floor_rect := Rect2(at + Vector2(shift, 0.0) - SLOGAN_FLOOR * 0.5, SLOGAN_FLOOR)
						var found := _floor_free(layout, floor_rect, fronts, holes)
						free = found.is_empty()
						if why.is_empty():
							why = found
						shift += 0.25
					check(free, "§8д.22 (R-70) %s: the floor of the hologram's slogan 3.0 x 1.2 m at %s (up to 1 m aside) free - %s" % [label, at, why])
	check(seen >= 10, "control: holograms looked at: %d" % seen)
	print("NOTE §8д.17 holograms %d, by a side wall %d" % [seen, sides])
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
