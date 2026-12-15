## Task 13 (rules §8д.3-5, R-67, R-68, R-73): the places of the templates set
## with assemblies, plain and mirrored, on many seeds and over a run. Every
## place takes one of its size and the room's themes (the passport's "also"
## too, only_in kept; at a wall only by a wall, its story on the wall in frame
## only at the north one), flush to a side of the place (at a wall: the wall's);
## between it and a wall or any other thing or hole a touch or a full way of
## 2.5 m; the ways in, the doors out, the hazards and the shaft clear; every
## spawn free and reaching the hero; the kitchen, the red corner and the
## gallery 2-4 islands of medium and large ones, a corridor 1-2 by its walls;
## the net of ducts one medium place and small ones, all at walls, the chamber
## one large and one medium; a cover in every fighting room but the net of
## ducts.
extends TestCase

const SEEDS := 12
const OPEN: Array[StringName] = [&"kitchen_v2", &"pillar_hall_v2", &"gallery_v2"]
const CORRIDORS: Array[StringName] = [&"corridor_l", &"corridor_kitchen", &"corridor_t"]
## A spawn is free this far round.
const SPAWN_FREE := 0.7


static func _ids() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(PlaceRooms.IDS)
	out.append(RoomTemplates.TIER_REST)
	return out


static func _label(id: StringName, mirrored: bool, seed: int) -> String:
	return "%s%s seed %d" % [id, " mirrored" if mirrored else "", seed]


func test_the_templates_have_places() -> bool:
	for id in _ids():
		var layout := RoomTemplates.make(id, false)
		check(not layout.places.is_empty(), "§8д.3 %s keeps places for assemblies" % id)
	return true


func test_every_place_set_by_the_rules() -> bool:
	for id in _ids():
		var also: Array = PlaceRooms.passport(id).get("also", [])
		for mirrored: bool in [false, true]:
			for seed in SEEDS:
				var layout := RoomTemplates.make(id, mirrored, null, seed)
				var label := _label(id, mirrored, seed)
				check_eq(layout.assemblies.size(), layout.places.size(), "§8д.3 %s: every place set" % label)
				for row: Dictionary in layout.assemblies:
					var name := String(row["name"])
					var info := Assemblies.info(name)
					var place: Dictionary = layout.places[int(row["place"])]
					var rect: Rect2 = row["rect"]
					var place_rect: Rect2 = place["rect"]
					var wall: Vector2 = place["wall"]
					check_eq(info["size"], place["size"], "%s: %s of its place's size" % [label, name])
					check(layout.themes.has(info["theme"]) or also.has(name), "§8д.5 %s: %s of the room's themes %s" % [label, name, layout.themes])
					check((info["only_in"] as Array).is_empty() or (info["only_in"] as Array).has(id), "%s: %s only in %s" % [label, name, info["only_in"]])
					check(not bool(info["at_wall"]) or wall != Vector2.ZERO, "R-55 %s: %s at a wall" % [label, name])
					check(not bool(info["wall_in_frame"]) or wall.is_equal_approx(Assemblies.NORTH), "R-68 %s: %s by the north wall" % [label, name])
					check(place_rect.grow(0.001).encloses(rect), "§8д.3 %s: %s %s in its place %s" % [label, name, rect, place_rect])
					var flush_x := is_equal_approx(rect.position.x, place_rect.position.x) or is_equal_approx(rect.end.x, place_rect.end.x)
					var flush_y := is_equal_approx(rect.position.y, place_rect.position.y) or is_equal_approx(rect.end.y, place_rect.end.y)
					check(flush_x and flush_y, "R-68 %s: %s flush to its place's sides" % [label, name])
					if wall.x > 0.5:
						check(is_equal_approx(rect.position.x, place_rect.position.x), "%s: %s on its wall" % [label, name])
					elif wall.x < -0.5:
						check(is_equal_approx(rect.end.x, place_rect.end.x), "%s: %s on its wall" % [label, name])
					elif wall.y > 0.5:
						check(is_equal_approx(rect.position.y, place_rect.position.y), "%s: %s on its wall" % [label, name])
					elif wall.y < -0.5:
						check(is_equal_approx(rect.end.y, place_rect.end.y), "%s: %s on its wall" % [label, name])
	return true


func test_the_ways_kept() -> bool:
	for id in _ids():
		for mirrored: bool in [false, true]:
			for seed in SEEDS:
				var layout := RoomTemplates.make(id, mirrored, null, seed)
				var label := _label(id, mirrored, seed)
				var half := layout.size * 0.5
				var holes: Array[Rect2] = []
				holes.append_array(layout.drops)
				holes.append_array(layout.hatches)
				if layout.has_shaft():
					holes.append(layout.shaft)
				# Everything else as solids: the walls, the things, the holes - a gap
				# across free floor (none of them in it) a touch or a way.
				var walls := Assemblies.walls_of(layout)
				# What the generator set: the assemblies, the junk making up (R-75).
				var added: Array[Dictionary] = []
				added.append_array(layout.assemblies)
				for index in layout.obstacles.size():
					if layout.obstacle_kind(index) == StringName(Assemblies.PREFIX + Assemblies.JUNK):
						added.append({"name": Assemblies.JUNK, "rect": layout.obstacles[index], "obstacle": index})
				for row: Dictionary in added:
					var name := String(row["name"])
					var rect: Rect2 = row["rect"]
					var own: int = row["obstacle"]
					var others: Array[Rect2] = []
					others.append_array(walls)
					for index in layout.obstacles.size():
						if index != own:
							others.append(layout.obstacles[index])
					others.append_array(holes)
					for solid in others:
						var apart := Assemblies.apart(rect, solid)
						check(apart < Assemblies.TOUCH or apart >= Assemblies.WAY - 0.001 or Assemblies.shielded(rect, solid, others), "§8г.2 R-55 %s: %s to %s %.2f m" % [label, name, solid, apart])
					for hole in holes:
						check(not rect.grow(-0.01).intersects(hole), "%s: %s over a hole %s" % [label, name, hole])
					for at in layout.entry_points:
						check(not rect.grow(0.3).has_point(at + layout.inward_normal(at) * EntryPoint.DEPTH), "§8г.5 %s: %s off the way in %s" % [label, name, at])
						check(not rect.grow(0.1).has_point(at + layout.inward_normal(at) * 1.0), "QA §8д.4 %s: %s 1 m off the way in %s" % [label, name, at])
					for door in layout.doors:
						var inward := layout.inward_normal(door)
						var across := Vector2(absf(inward.y), absf(inward.x)) * PlaceRooms.DOOR_HALF
						var deep := door + inward * PlaceRooms.DOOR_FRONT
						var front := Rect2(door - across, Vector2.ZERO).expand(door + across).expand(deep - across).expand(deep + across)
						check(not rect.intersects(front), "§8г.5 %s: %s off the door %s" % [label, name, door])
					for at in Array(layout.panels) + Array(layout.pipes) + Array(layout.barrels) + Array(layout.gas):
						check(not rect.grow(0.4).has_point(at), "§8г.5 %s: %s off the hazard %s" % [label, name, at])
				var nav := RoomNav.new(layout)
				var hero := Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y)
				check(layout.is_free(layout.player_spawn, SPAWN_FREE), "%s: the hero's spawn free" % label)
				for spawn in layout.enemy_spawns:
					check(layout.is_free(spawn, SPAWN_FREE), "%s: the spawn %s free" % [label, spawn])
					check(not nav.find_path(Vector3(spawn.x, 0.0, spawn.y), hero).is_empty(), "%s: the spawn %s reaches the hero" % [label, spawn])
	return true


func test_islands_and_cover() -> bool:
	for id in _ids():
		for mirrored: bool in [false, true]:
			for seed in SEEDS:
				var layout := RoomTemplates.make(id, mirrored, null, seed)
				var label := _label(id, mirrored, seed)
				var big := layout.assemblies.filter(func(row: Dictionary) -> bool: return Assemblies.info(String(row["name"]))["size"] != Kit.SIZE_SMALL)
				check_eq(layout.islands.size(), big.size(), "%s: an island for each medium and large" % label)
				if OPEN.has(id):
					check(big.size() >= 2 and big.size() <= 4, "§8д.4 %s: 2-4 islands: %d" % [label, big.size()])
				if CORRIDORS.has(id):
					check(big.size() >= 1 and big.size() <= 2, "R-56 %s: 1-2 islands: %d" % [label, big.size()])
				if id == PlaceRooms.VENT_DUCTS:
					var medium := layout.places.filter(func(place: Dictionary) -> bool: return place["size"] == Kit.SIZE_MEDIUM).size()
					var large := layout.places.filter(func(place: Dictionary) -> bool: return place["size"] == Kit.SIZE_LARGE).size()
					check(medium == 1 and large == 0, "R-68 %s: one medium place, the rest small: %d / %d" % [label, medium, large])
					check(layout.places.all(func(place: Dictionary) -> bool: return place["wall"] != Vector2.ZERO), "§8д.8 %s: all at walls" % label)
				if id == PlaceRooms.VENT_BOX:
					var sizes: Array = layout.places.map(func(place: Dictionary) -> StringName: return place["size"])
					check(sizes.count(Kit.SIZE_LARGE) == 1 and sizes.count(Kit.SIZE_MEDIUM) == 1, "R-68 %s: one large and one medium: %s" % [label, sizes])
				if RoomTemplates.FIGHT_IDS.has(id) and id != PlaceRooms.VENT_DUCTS:
					# One that hides the hero from a shooter whole (R-67): not shut in a corner.
					var solids: Array[Rect2] = []
					solids.append_array(layout.obstacles)
					solids.append_array(layout.drops)
					solids.append_array(layout.hatches)
					if layout.has_shaft():
						solids.append(layout.shaft)
					var hiding := false
					for row: Dictionary in layout.assemblies:
						var others: Array[Rect2] = []
						for solid in solids:
							if solid != row["rect"]:
								others.append(solid)
						if bool(Assemblies.info(String(row["name"]))["cover"]) and Assemblies.hides(layout, row["rect"], others):
							hiding = true
					check(hiding, "§8д.4 R-67 %s: a cover that hides the hero" % label)
				# R-75: one of the room's own (first) theme; two covers that break
				# in a fighting room - assemblies, the template's junk making up.
				if not layout.themes.is_empty():
					check(layout.assemblies.any(func(row: Dictionary) -> bool: return row["theme"] == layout.themes[0]), "R-75 %s: an assembly of its own theme %s" % [label, layout.themes[0]])
				# The art bible's three layers of time: a group of the future.
				check(layout.assemblies.any(func(row: Dictionary) -> bool: return Assemblies.FUTURE.has(String(row["name"]))), "art bible §1 %s: a group of the future" % label)
				if RoomTemplates.FIGHT_IDS.has(id):
					var breaking := 0
					for index in layout.obstacles.size():
						if layout.obstacle_break(index) == RoomLayout.BREAK_COVER:
							breaking += 1
					check(breaking >= Assemblies.MIN_BREAKING, "R-75 %s: covers that break: %d" % [label, breaking])
	return true


## A run through every place, plain and mirrored, with one AssemblyPicks: every
## place set; the twin takes into a place what stood there only when nothing
## else fits it (a place of one candidate), then in a variant the run had not
## seen when it had one.
func test_a_run() -> bool:
	for run in 4:
		var picks := AssemblyPicks.new()
		var order: Array = []
		for id in _ids():
			order.append([id, false])
			order.append([id, true])
		var rng := RandomNumberGenerator.new()
		rng.seed = run
		for i in range(order.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var swap: Array = order[i]
			order[i] = order[j]
			order[j] = swap
		for row: Array in order:
			var id: StringName = row[0]
			var stood_before: Dictionary = picks.stood.duplicate(true)
			var variants_before: Dictionary = picks.variants.duplicate(true)
			var layout := RoomTemplates.make(id, row[1], picks, hash([run, id, row[1]]))
			var label := _label(id, row[1], run)
			check_eq(layout.assemblies.size(), layout.places.size(), "run: %s every place set" % label)
			var bare := RoomTemplates._made(id, row[1])
			bare.themes.assign(layout.themes)
			var in_room: Array = layout.assemblies.map(func(r: Dictionary) -> String: return String(r["name"]))
			for set: Dictionary in layout.assemblies:
				var index: int = set["place"]
				var stood: Array = stood_before.get(AssemblyPicks.key(id, index), [])
				if not stood.has(set["name"]):
					continue
				# What the room must hold may come again, if none fresh of its kind
				# fits (§8д.4, R-75 over R-68): the cover, one of its own theme, of
				# the future, a cover that breaks - the others of that kind fresh.
				var kinds: Array[Callable] = [
					func(name: String) -> bool: return bool(Assemblies.info(name)["cover"]),
					func(name: String) -> bool: return Assemblies.info(name)["theme"] == layout.themes[0],
					func(name: String) -> bool: return Assemblies.FUTURE.has(name),
					func(name: String) -> bool: return Kit.break_class_of(name) == RoomLayout.BREAK_COVER,
				]
				var others := Assemblies.candidates(bare, id, index).filter(func(name: String) -> bool: return not in_room.has(name) and not stood.has(StringName(name)))
				# Its kinds together (plan 26, the lead): a must is met by one of
				# several kinds at once - a cover of the future when the mail's place
				# held another - so it may come again when no fresh one is of every
				# kind it is of; one fresh of all of them that fits - R-68 broken.
				var its_kinds := kinds.filter(func(kind: Callable) -> bool: return kind.call(String(set["name"])))
				var of_all := func(name: String) -> bool: return its_kinds.all(func(kind: Callable) -> bool: return kind.call(name))
				if not its_kinds.is_empty() and not others.any(of_all):
					continue
				check(others.is_empty(), "R-68 run: %s %s again in place %d while %s fit" % [label, set["name"], index, others])
				var seen: Array = variants_before.get(set["name"], [])
				if seen.size() < int(Assemblies.info(String(set["name"]))["variants"]):
					check(not seen.has(set["variant"]), "R-68 run: %s %s again in a variant not seen: %d of %s" % [label, set["name"], set["variant"], seen])
	return true


## Plan 26 (R-55; the lead): corridor_l's shaft against the mail's place and the
## mail against the wall - that place between them takes the mail alone (the
## hall's chute, 1.95 m, would leave a pocket by one of them; with it there the
## room's future went to its main place, a cover again, R-68).
func test_corridor_l_mail_place_takes_the_mail_alone() -> bool:
	for mirrored: bool in [false, true]:
		var bare := RoomTemplates._made(PlaceRooms.CORRIDOR_L, mirrored)
		bare.themes.assign(PlaceRooms.passport(PlaceRooms.CORRIDOR_L).get("themes", []))
		var index := -1
		for at in bare.places.size():
			var rect: Rect2 = bare.places[at]["rect"]
			if Assemblies.facing_gap(rect, bare.shaft) < 0.01:
				index = at
		check(index >= 0, "control: a place against the shaft (mirrored %s)" % mirrored)
		if index < 0:
			continue
		check_eq(Assemblies.candidates(bare, PlaceRooms.CORRIDOR_L, index), ["hall_mail"] as Array[String], "the mail alone by the shaft (mirrored %s)" % mirrored)
		var spots := Assemblies.spots("hall_mail", bare.places[index], bare, Assemblies.solids_of(bare))
		# One spot: the mirrored room sets it as its twin (its wall's mounts too).
		check_eq(spots.size(), 1, "one spot for the mail (mirrored %s)" % mirrored)
		for spot: Array in spots:
			var rect: Rect2 = spot[0]
			check(Assemblies.facing_gap(rect, bare.shaft) < Assemblies.HOLE_TOUCH, "against the shaft: %s" % rect)
	return true
