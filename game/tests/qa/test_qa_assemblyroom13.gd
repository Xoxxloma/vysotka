## Acceptance, rules 8d.3-5, 8 and 22-27 in the rooms (task 13, D-048; R-55, R-60, R-67,
## R-68; game-developer2's generator of the assemblies): the assemblies as the game
## puts them in the places of the rooms - in real walks of the tier (the run's own picks),
## every room met, plain or mirrored.
## 3-4 (R-68 23, 27): an assembly of the room's themes (or its "also"), no bigger than its
##     place, set flush to its place's walls when smaller; «к стене» only in a place by a
##     wall, «стена в кадре» only by the north wall; only_in kept; none twice in a room.
## 4 (R-68 23): over the run - the unseen first, then those set once; with none fitting,
##     the least used, by a variant unseen in the run; the mirrored twin of a room no
##     assembly in a place where its original had the same.
## 4 (R-56, R-68 23): the kitchen, the red corner, the gallery 2-4 islands of the medium
##     and the large; the corridors 1-2 by the walls; the net of ducts one medium place
##     and small ones; the vents' chamber one large and one medium.
## 4 (R-55): between an assembly and any other body or the room's edge 2.5 m or flush.
## 4 (R-67): in every fighting room but the net of ducts an assembly covers the hero from
##     a shooter whole; the doors and the ways in free.
## The code (game-developer2): Assemblies.info(); layout.places [{rect, size, wall}],
## layout.assemblies [{name, variant, place, rect, theme}], PlaceRooms.PASSPORTS
## ("themes", "also"). Reached by load() and get(). Till his line, PENDING.
extends "res://tests/qa/qa_base.gd"

const MARK := "QA13: game-developer2's line of the assemblies' generator"
const CATALOG := "res://rooms/kits/assemblies.gd"
const TIER := {
	&"run/structure": 1.0, &"creep/damage": 0.0, &"player/max_hp": 100000.0, &"shooter/rivet_damage": 0.0,
	&"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0,
}
const RUN_SEEDS: Array[int] = [13701, 13702, 13703, 13704, 13705, 13706]
const OPEN_FLOOR: Array[StringName] = [&"kitchen_v2", &"pillar_hall_v2", &"gallery_v2"]
const CORRIDORS: Array[StringName] = [&"corridor_l", &"corridor_kitchen", &"corridor_t"]
const SIZES: Array[StringName] = [&"small", &"medium", &"large"]
const FLUSH := 0.5
const PASSAGE := 2.5
const NORTH := Vector2(0.0, 1.0)

## What the walks met: [{run, template, mirrored, layout, assemblies, places}] in order.
var _met: Array[Dictionary] = []


func _info(name: String) -> Dictionary:
	return (load(CATALOG) as GDScript).call(&"info", name)


static func _size_rank(size: Variant) -> int:
	return SIZES.find(StringName(size))


static func _gap(a: Rect2, b: Rect2) -> float:
	var dx := maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dy := maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return sqrt(dx * dx + dy * dy)


func _a_door(prefer: StringName) -> StringName:
	if door_of(prefer) != null:
		return prefer
	var names := (Door as Script).get_script_constant_map()
	for key: String in ["KIND_FIGHT", "KIND_NEXT", "KIND_STAIRS", "KIND_FLATS", "KIND_VENT", "KIND_REST"]:
		if names.has(key) and door_of(names[key]) != null:
			return names[key]
	return &""


## Walks the tier of each run seed, the paths taken in turn, and keeps what each room holds.
func _walk() -> void:
	if not _met.is_empty():
		return
	var ways: Array[StringName] = [Door.KIND_FLATS, Door.KIND_STAIRS, Door.KIND_VENT]
	for i in RUN_SEEDS.size():
		var run_seed := RUN_SEEDS[i]
		await start_main(run_seed, TIER)
		no_hit_stop()
		for room in 16:
			await physics_frames(3)
			var info: Dictionary = director.call(&"room_info")
			var layout := arena.layout
			var assemblies: Variant = layout.get(&"assemblies")
			_met.append({
				"run": run_seed, "template": StringName(info.get("template", &"")), "mirrored": bool(info.get("mirrored", false)),
				"type": info.get("type", &""), "layout": layout,
				"assemblies": (assemblies as Array).duplicate(true) if assemblies is Array else [],
				"places": (layout.get(&"places") as Array).duplicate(true) if layout.get(&"places") is Array else [],
			})
			if director.state == RunDirector.State.FIGHT:
				await clear_room(150.0)
			await physics_frames(5)
			if info.get("type") == &"rest_boss":
				break
			var kind := _a_door(ways[(room + i) % ways.size()])
			if kind == &"" or not await walk_through(kind):
				break
		await finish()


static func _room_label(row: Dictionary) -> String:
	return "%s%s (run %d)" % [row["template"], " mirrored" if row["mirrored"] else "", row["run"]]


## 3-5, 25, 27: each assembly of its room's themes, in a place it may stand in.
func test_each_assembly_of_its_rooms_themes_in_its_place() -> bool:
	if not awaits_text(MARK, "rules 8d.3-5: the assemblies in the rooms"):
		return true
	await _walk()
	var set_count := 0
	for row: Dictionary in _met:
		var label := _room_label(row)
		var template: StringName = row["template"]
		var passport: Dictionary = PlaceRooms.PASSPORTS.get(template, {})
		var themes: Array = (passport.get("themes", []) as Array).map(func(s: Variant) -> StringName: return StringName(s))
		var also: Array = (passport.get("also", []) as Array).map(func(s: Variant) -> String: return String(s))
		var places: Array = row["places"]
		var names := {}
		for a: Dictionary in row["assemblies"]:
			set_count += 1
			var name := String(a.get("name", ""))
			var info := _info(name)
			check(themes.has(StringName(info.get("theme", &""))) or also.has(name), "§8d.5 %s: %s of the room's themes %s or its also %s" % [label, name, themes, also])
			var only: Array = (info.get("only_in", []) as Array).map(func(s: Variant) -> StringName: return StringName(s))
			check(only.is_empty() or only.has(template), "§8d.6 %s: %s only in %s" % [label, name, only])
			check(not names.has(name), "§8d.4 %s: %s twice in a room" % [label, name])
			names[name] = true
			var index := int(a.get("place", -1))
			check(index >= 0 and index < places.size(), "control: %s: %s's place %d" % [label, name, index])
			if index < 0 or index >= places.size():
				continue
			var place: Dictionary = places[index]
			var rect: Rect2 = a.get("rect", Rect2())
			var room_rect: Rect2 = place.get("rect", Rect2())
			check(room_rect.grow(0.02).encloses(rect), "§8d.3 %s: %s %s in its place %s" % [label, name, rect, room_rect])
			check(_size_rank(info.get("size")) <= _size_rank(place.get("size")), "§8d.3 %s: %s (%s) no bigger than its place (%s)" % [label, name, info.get("size"), place.get("size")])
			var wall: Vector2 = place.get("wall", Vector2.ZERO)
			if bool(info.get("at_wall", false)):
				check(wall != Vector2.ZERO, "§8d.2 (R-55) %s: %s «к стене» in a place by a wall" % [label, name])
			if bool(info.get("wall_in_frame", false)):
				check(wall.distance_to(NORTH) < 0.01, "§8d.25 (R-68) %s: %s «стена в кадре» by the north wall only: %s" % [label, name, wall])
			# R-68 27: smaller than its place - flush to its walls (the place's side on its wall).
			if rect.size.x < room_rect.size.x - 0.05 or rect.size.y < room_rect.size.y - 0.05:
				var touches := absf(rect.position.x - room_rect.position.x) < 0.05 or absf(rect.end.x - room_rect.end.x) < 0.05 or absf(rect.position.y - room_rect.position.y) < 0.05 or absf(rect.end.y - room_rect.end.y) < 0.05
				check(touches, "§8d.27 (R-68) %s: %s smaller than its place set flush to its walls: %s in %s" % [label, name, rect, room_rect])
				if wall != Vector2.ZERO:
					var on_wall := (wall.y > 0.5 and absf(rect.position.y - room_rect.position.y) < 0.05) or (wall.y < -0.5 and absf(rect.end.y - room_rect.end.y) < 0.05) or (wall.x > 0.5 and absf(rect.position.x - room_rect.position.x) < 0.05) or (wall.x < -0.5 and absf(rect.end.x - room_rect.end.x) < 0.05)
					check(on_wall, "§8d.27 (R-68) %s: %s with its back on its place's wall: %s in %s, the wall %s" % [label, name, rect, room_rect, wall])
	check(set_count >= 40, "control: assemblies met: %d" % set_count)
	await finish_if_open()
	return true


## The finish of a test that walked: the walks finished their scenes.
func finish_if_open() -> void:
	if is_instance_valid(main):
		await finish()


## 4 (R-68 23): over each run - the unseen first, then those set once; none fitting, the
## least used by an unseen variant; the mirrored twin unlike its original place by place.
func test_the_order_of_choice_over_a_run() -> bool:
	if not awaits_text(MARK, "rules 8d.4 (R-68): the order of choice"):
		return true
	await _walk()
	var runs := {}
	for row: Dictionary in _met:
		runs[row["run"]] = true
	for run_seed: int in runs:
		var used := {}
		var variants := {}
		var originals := {}
		for row: Dictionary in _met.filter(func(r: Dictionary) -> bool: return r["run"] == run_seed):
			var label := _room_label(row)
			var template: StringName = row["template"]
			var passport: Dictionary = PlaceRooms.PASSPORTS.get(template, {})
			var themes: Array = (passport.get("themes", []) as Array).map(func(s: Variant) -> StringName: return StringName(s))
			var also: Array = (passport.get("also", []) as Array).map(func(s: Variant) -> String: return String(s))
			var places: Array = row["places"]
			var in_room := {}
			for a: Dictionary in row["assemblies"]:
				var name := String(a.get("name", ""))
				var variant := int(a.get("variant", 0))
				var index := int(a.get("place", -1))
				var place: Dictionary = places[index] if index >= 0 and index < places.size() else {}
				var wall: Vector2 = place.get("wall", Vector2.ZERO)
				# Who else could have stood there: the room's themes and also, no bigger than
				# the place, its walls' marks kept, its only_in, not in the room already.
				var could: Array[String] = []
				for other: String in (load(CATALOG) as GDScript).get_script_constant_map().get("NAMES", []):
					var info := _info(other)
					if not (themes.has(StringName(info.get("theme", &""))) or also.has(other)):
						continue
					if _size_rank(info.get("size")) > _size_rank(place.get("size")) or _size_rank(info.get("size")) != _size_rank(_info(name).get("size")):
						continue
					if bool(info.get("at_wall", false)) and wall == Vector2.ZERO:
						continue
					if bool(info.get("wall_in_frame", false)) and wall.distance_to(NORTH) >= 0.01:
						continue
					var only: Array = (info.get("only_in", []) as Array).map(func(s: Variant) -> StringName: return StringName(s))
					if not only.is_empty() and not only.has(template):
						continue
					if in_room.has(other):
						continue
					could.append(other)
				var least := INF
				for other in could:
					least = minf(least, float(used.get(other, 0)))
				var mine := int(used.get(name, 0))
				check(float(mine) <= least, "§8d.4 (R-68) %s: %s set the %d-th time while %s were set %d times" % [label, name, mine + 1, could.filter(func(o: String) -> bool: return float(used.get(o, 0)) == least).slice(0, 4), int(least)])
				if mine >= 2:
					check(not (variants.get(name, []) as Array).has(variant), "§8d.4 (R-68) %s: %s the %d-th time by a variant unseen in the run: %d, seen %s" % [label, name, mine + 1, variant, variants.get(name, [])])
				# The mirrored twin: not the same in the same place as its original.
				var key := "%s/%d" % [template, index]
				if bool(row["mirrored"]) and originals.has(key):
					check(originals[key] != name, "§8d.23 (R-68) %s: the mirrored twin's place %d not %s again" % [label, index, name])
				if not bool(row["mirrored"]):
					originals[key] = name
				used[name] = mine + 1
				var seen: Array = variants.get(name, [])
				seen.append(variant)
				variants[name] = seen
				in_room[name] = true
	await finish_if_open()
	return true


## 4 (R-56, R-68 23): the islands of the open floors and the corridors; the vents' places.
func test_the_rooms_islands_and_the_vents_places() -> bool:
	if not awaits_text(MARK, "rules 8d.4: the islands of the rooms"):
		return true
	await _walk()
	for row: Dictionary in _met:
		var label := _room_label(row)
		var template: StringName = row["template"]
		var big := (row["assemblies"] as Array).filter(func(a: Dictionary) -> bool: return _size_rank(_info(String(a.get("name", ""))).get("size")) >= 1)
		if OPEN_FLOOR.has(template):
			check(big.size() >= 2 and big.size() <= 4, "§8d.4 %s: 2-4 islands of the medium and the large: %d" % [label, big.size()])
		elif CORRIDORS.has(template):
			check(big.size() >= 1 and big.size() <= 2, "§8d.4 (R-56) %s: 1-2 islands: %d" % [label, big.size()])
			var places: Array = row["places"]
			for a: Dictionary in big:
				var index := int(a.get("place", -1))
				var wall: Vector2 = (places[index] as Dictionary).get("wall", Vector2.ZERO) if index >= 0 and index < places.size() else Vector2.ZERO
				check(wall != Vector2.ZERO, "§8d.4 (R-56) %s: the corridor's island %s by a wall" % [label, a.get("name")])
		var sizes: Array = (row["places"] as Array).map(func(p: Dictionary) -> int: return _size_rank(p.get("size")))
		if template == &"vent_ducts":
			check(sizes.count(1) == 1 and sizes.count(2) == 0, "§8d.23 (R-68) %s: the net of ducts one medium place and small ones: %s" % [label, sizes])
		if template == &"vent_box":
			check(sizes.count(2) == 1 and sizes.count(1) == 1, "§8d.23 (R-68) %s: the vents' chamber one large place and one medium: %s" % [label, sizes])
	await finish_if_open()
	return true


## 4 (R-55): between each assembly and any other body or the room's edge 2.5 m or flush.
func test_the_ways_round_the_assemblies_are_2_5_m_or_flush() -> bool:
	if not awaits_text(MARK, "rules 8d.4 (R-55): the ways round the assemblies"):
		return true
	await _walk()
	var gaps := 0
	for row: Dictionary in _met:
		var label := _room_label(row)
		var layout: RoomLayout = row["layout"]
		var half := layout.size * 0.5
		var mine: Array[Rect2] = []
		for a: Dictionary in row["assemblies"]:
			mine.append(a.get("rect", Rect2()))
		for i in mine.size():
			var r := mine[i]
			var edge := minf(minf(r.position.x + half.x, half.x - r.end.x), minf(r.position.y + half.y, half.y - r.end.y))
			gaps += 1
			check(edge < FLUSH or edge >= PASSAGE - 0.01, "§8d.4 (R-55) %s: %s to the room's edge %.2f m" % [label, row["assemblies"][i].get("name"), edge])
			for o in layout.obstacles.size():
				var other := layout.obstacles[o]
				if other.intersects(r.grow(-0.01)) or mine.any(func(m: Rect2) -> bool: return m.is_equal_approx(other)):
					continue
				var g := _gap(r, other)
				if g >= 5.0:
					continue
				gaps += 1
				check(g < FLUSH or g >= PASSAGE - 0.01, "§8d.4 (R-55) %s: %s to the body at %s: %.2f m" % [label, row["assemblies"][i].get("name"), other, g])
			for j in range(i + 1, mine.size()):
				var g := _gap(r, mine[j])
				gaps += 1
				check(g < FLUSH or g >= PASSAGE - 0.01, "§8d.4 (R-55) %s: between %s and %s: %.2f m" % [label, row["assemblies"][i].get("name"), row["assemblies"][j].get("name"), g])
	check(gaps >= 60, "control: gaps measured: %d" % gaps)
	await finish_if_open()
	return true
