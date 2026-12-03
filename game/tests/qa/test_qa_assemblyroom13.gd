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

## game-developer2's run-wide picks (his word; his exact line comes with the commit).
const MARK := "class_name AssemblyPicks"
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


## The nearest points of two rects (on a's edge, on b's).
static func _nearest(a: Rect2, b: Rect2) -> Array[Vector2]:
	var pa := Vector2(clampf(b.get_center().x, a.position.x, a.end.x), clampf(b.get_center().y, a.position.y, a.end.y))
	var pb := Vector2(clampf(pa.x, b.position.x, b.end.x), clampf(pa.y, b.position.y, b.end.y))
	pa = Vector2(clampf(pb.x, a.position.x, a.end.x), clampf(pb.y, a.position.y, a.end.y))
	return [pa, pb]


## A gap is a trap only across free floor (R-55): when the floor between the nearest
## points of `a` and `b` lies in another body (a mass cut in rects, its next piece),
## nothing walks into it.
static func _shielded(a: Rect2, b: Rect2, bodies: Array[Rect2]) -> bool:
	var ends := _nearest(a, b)
	for i in range(1, 8):
		var p := ends[0].lerp(ends[1], float(i) / 8.0)
		for body in bodies:
			if body.is_equal_approx(a) or body.is_equal_approx(b):
				continue
			if body.grow(0.01).has_point(p):
				return true
	return false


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
				"plinths": arena.find_children("Plinth*", "", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size(),
				"cover": _covers(layout, (assemblies as Array) if assemblies is Array else []),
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


## Whether a cover assembly of the built room hides the hero from a shooter whole: from
## 6 m off one of its sides, the rays to the hero just behind it - his feet, middle and
## head - all stop on a body (§8г.4, as test_qa_islands12 measures an island).
func _covers(layout: RoomLayout, assemblies: Array) -> bool:
	var space := player.get_world_3d().direct_space_state
	for a: Dictionary in assemblies:
		if not bool(_info(String(a.get("name", ""))).get("cover", false)):
			continue
		var box: Rect2 = a.get("rect", Rect2())
		for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
			var centre := box.get_center()
			var reach := absf(way.x) * box.size.x * 0.5 + absf(way.y) * box.size.y * 0.5
			var hero := centre - way * (reach + 0.6)
			var shooter := centre + way * (reach + 6.0)
			if not layout.is_free(hero, 0.4) or not layout.is_free(shooter, 0.4):
				continue
			var all_blocked := true
			for height: float in [0.4, 0.9, 1.5]:
				var from := arena.to_global(Vector3(shooter.x, 1.2, shooter.y))
				var to := arena.to_global(Vector3(hero.x, height, hero.y))
				if space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD)).is_empty():
					all_blocked = false
					break
			if all_blocked:
				return true
	return false


## 4 (R-67): in every fighting room but the net of ducts (its mass is its cover) a cover
## assembly hides the hero from a shooter whole.
func test_every_fighting_room_has_its_cover() -> bool:
	if not awaits_text(MARK, "rules 8d.4 (R-67): the cover"):
		return true
	await _walk()
	var fights := 0
	for row: Dictionary in _met:
		var template: StringName = row["template"]
		if template == RoomTemplates.TIER_REST or template == RoomTemplates.TIER_BOSS or template == &"vent_ducts" or String(row["type"]).begins_with("rest"):
			continue
		fights += 1
		check(bool(row["cover"]), "§8d.4 (R-67) %s: a cover assembly hides the hero from a shooter whole" % _room_label(row))
	check(fights >= 20, "control: fighting rooms met: %d" % fights)
	await finish_if_open()
	return true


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


## ВОПРОС ведущему (ffd153d): the twin takes the same assembly in the same place when
## only it meets a must of the room - its first theme, two breakables (R-75), a group of
## the future (the art bible's three layers) - though others fit: R-74 names as
## exceptions only a place of one fit and the room's only cover. While asked, such a
## twin prints PENDING; the lead's word turns it into a fail (R-74) or a rule.
const R74_MUSTS_ASKED := true


## The assemblies whose spot fits place `a.place` of the room as it stands: the
## catalogue's candidates() against the room's things but this one (and the junk piles
## set after the assemblies, R-75), its holes and shaft.
func _fitting(row: Dictionary, a: Dictionary) -> Array:
	var catalog := load(CATALOG) as GDScript
	var layout: RoomLayout = row["layout"]
	var all: Array = catalog.call(&"solids_of", layout)
	var solids: Array[Rect2] = []
	for i in all.size():
		if i < layout.obstacles.size() and (i == int(a.get("obstacle", -1)) or String(layout.obstacle_kind(i)) == "kit:junk"):
			continue
		solids.append(all[i])
	return catalog.call(&"candidates", layout, row["template"], int(a.get("place", -1)), solids)


## What of the room's musts `name` meets: "cover" (R-67), "first theme" (R-75), "future"
## (Assemblies.FUTURE: its things of 2146, the art bible's third layer), "breaking" (R-75).
func _needs_met(name: String, themes: Array) -> Array[String]:
	var out: Array[String] = []
	var info := _info(name)
	if bool(info.get("cover", false)):
		out.append("cover")
	if not themes.is_empty() and StringName(info.get("theme", &"")) == StringName(themes[0]):
		out.append("first theme")
	var future: Array = (load(CATALOG) as GDScript).get_script_constant_map().get("FUTURE", [])
	if future.has(name):
		out.append("future")
	if BREAKABLE.has(name):
		out.append("breaking")
	return out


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
		# "<template>/<place>": [[name, mirrored], ...] set there earlier in the run.
		var stood := {}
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
				# "Fitting" (подходящих) is a spot of it in the place, the ways kept off the
				# room's other things: the catalogue's geometry (its own checks: the place
				# fit and the passages here). A medium of 4.9 m does not fit a place of 3.5.
				var fitting := _fitting(row, a)
				could = could.filter(func(o: String) -> bool: return fitting.has(o))
				var key := "%s/%d" % [template, index]
				var before: Array = stood.get(key, [])
				var twin_had := before.filter(func(e: Array) -> bool: return bool(e[1]) != bool(row["mirrored"])).map(func(e: Array) -> String: return e[0])
				# The rivals: those fitting but what stood in this place in the twin (R-74
				# keeps them out), unless nothing else fits.
				var open := could.filter(func(o: String) -> bool: return not before.any(func(e: Array) -> bool: return e[0] == o))
				var rivals: Array = open if not open.is_empty() else could
				var least := INF
				for other in rivals:
					least = minf(least, float(used.get(other, 0)))
				var mine := int(used.get(name, 0))
				# Early only to meet what the room must have (R-67 cover, R-75 its first
				# theme and two breakables, the art bible's layer of the future - three
				# layers of time) that no less used one could meet (QA's reading with
				# game-developer2).
				var needs := _needs_met(name, themes)
				var early_ok := needs.any(func(need: String) -> bool:
					return not rivals.any(func(o: String) -> bool: return float(used.get(o, 0)) < float(mine) and _needs_met(o, themes).has(need)))
				check(float(mine) <= least or early_ok, "§8d.4 (R-68) %s: %s set the %d-th time while %s were set %d times (it meets %s; none of them does)" % [label, name, mine + 1, rivals.filter(func(o: String) -> bool: return float(used.get(o, 0)) == least).slice(0, 4), int(least), needs])
				# A variant unseen in the run, while one is left.
				var seen_variants: Array = variants.get(name, [])
				var left := int(_info(name).get("variants", 0)) - seen_variants.size()
				if mine >= 2 and left > 0:
					check(not seen_variants.has(variant), "§8d.4 (R-68) %s: %s the %d-th time by a variant unseen in the run: %d, seen %s" % [label, name, mine + 1, variant, seen_variants])
				# The mirrored twin (whichever of the two comes second): not the same in the
				# same place - but (R-74, cf00a98) where only that one fits the place, or it
				# is the room's only cover, the same by a variant the run has not seen.
				if twin_had.has(name):
					var covers := could.filter(func(o: String) -> bool: return bool(_info(o).get("cover", false)))
					var alone := could.size() <= 1 or (bool(_info(name).get("cover", false)) and covers.size() <= 1)
					# A must of the room (R-75 the first theme, two breakables; the future)
					# that only this one meets here: R-74 names no such exception.
					var others := could.filter(func(o: String) -> bool: return o != name and not twin_had.has(o))
					var must_only: Array = needs.filter(func(need: String) -> bool: return need != "cover" and not others.any(func(o: String) -> bool: return _needs_met(o, themes).has(need)))
					if not alone and not must_only.is_empty() and R74_MUSTS_ASKED:
						print("PENDING (the lead: R-74 or the room's musts) §8d.23 %s: the twin's place %d %s again for %s, though %s fit it" % [label, index, name, must_only, could])
						alone = true
					check(alone, "§8d.23 (R-68, R-74) %s: the mirrored twin's place %d %s again though %s fit it" % [label, index, name, could])
					if alone:
						var seen_now: Array = variants.get(name, [])
						if seen_now.size() < int(_info(name).get("variants", 0)):
							check(not seen_now.has(variant), "§8d.23 (R-74) %s: the twin's %s by a variant unseen in the run: %d, seen %s" % [label, name, variant, seen_now])
				before.append([name, bool(row["mirrored"])])
				stood[key] = before
				used[name] = mine + 1
				var seen: Array = variants.get(name, [])
				seen.append(variant)
				variants[name] = seen
				in_room[name] = true
	await finish_if_open()
	return true


## 5 (R-73): the rest rooms dressed by assemblies of the flats and the common, no dark
## underlay under anything in any room met (§8г.3).
func test_the_rest_rooms_by_assemblies_and_no_underlay() -> bool:
	if not awaits_text(MARK, "rules 8d.5 (R-73): the rest rooms"):
		return true
	await _walk()
	var rests := 0
	for row: Dictionary in _met:
		check_eq(int(row["plinths"]), 0, "§8g.3 %s: no dark underlay" % _room_label(row))
		if row["template"] != RoomTemplates.TIER_REST:
			continue
		rests += 1
		var themes: Array = (row["assemblies"] as Array).map(func(a: Dictionary) -> StringName: return StringName(_info(String(a.get("name", ""))).get("theme", &"")))
		check(not themes.is_empty(), "§8d.5 (R-73) %s: the rest room has its assemblies" % _room_label(row))
		check(themes.all(func(t: StringName) -> bool: return t == &"flats" or t == &"common"), "§8d.5 (R-73) %s: the flats' and the common's only: %s" % [_room_label(row), themes])
	check(rests >= 4, "control: rest rooms met: %d" % rests)
	await finish_if_open()
	return true


## R-75 (4f8edb0): what the islands held.
const BREAKABLE: Array[String] = ["kitchen_dinner", "hall_repair", "junk_crates", "junk_tyres", "flat_bundles"]
## The kitchen's free middle: a circle of 3 m about (0, 1.5).
const KITCHEN_MIDDLE := Vector2(0.0, 1.5)
const KITCHEN_FREE := 3.0


## R-75: two breakables at least in every fighting room (§2а) - the assemblies of the
## list and, to make up the rest, the template's piles of junk (kit:junk; 28d6699: in
## the vents the climbers' and the guides' junk) - each breaking as a cover or as small
## things, each pile by the rule of the ways (2.5 m or flush); the kitchen's middle free
## 3 m about (0, 1.5); an assembly of the room's first theme in each; the T corridor's
## pillars one before each medium place, flush.
func test_what_the_islands_held() -> bool:
	if not awaits_text(MARK, "rules 8d.23 (R-75): what the islands held"):
		return true
	await _walk()
	for row: Dictionary in _met:
		var label := _room_label(row)
		var template: StringName = row["template"]
		var layout: RoomLayout = row["layout"]
		var names: Array = (row["assemblies"] as Array).map(func(a: Dictionary) -> String: return String(a.get("name", "")))
		var fight := template != RoomTemplates.TIER_REST and template != RoomTemplates.TIER_BOSS and not String(row["type"]).begins_with("rest")
		var piles: Array[int] = []
		for o in layout.obstacles.size():
			var kind := String(layout.obstacle_kind(o))
			if kind == "kit:junk":
				piles.append(o)
			if kind == "kit:junk" or (kind.begins_with("kit:") and BREAKABLE.has(kind.trim_prefix("kit:"))):
				check([RoomLayout.BREAK_COVER, RoomLayout.BREAK_SMALL].has(layout.obstacle_break(o)), "§8d.23 (R-75) %s: %s breaks (as a cover or small things): %s" % [label, kind, layout.obstacle_break(o)])
		if fight:
			var breakable := names.filter(func(n: String) -> bool: return BREAKABLE.has(n))
			check(breakable.size() + piles.size() >= 2, "§8d.23 (R-75, §2а) %s: two breakables at least - assemblies %s and %d piles of junk" % [label, breakable, piles.size()])
		# The piles by the rule of the ways (R-55): 2.5 m or flush to any body and the edge.
		var half := layout.size * 0.5
		for p: int in piles:
			var r := layout.obstacles[p]
			var edge := minf(minf(r.position.x + half.x, half.x - r.end.x), minf(r.position.y + half.y, half.y - r.end.y))
			check(edge < FLUSH or edge >= PASSAGE - 0.01, "§8d.23 (R-75, R-55) %s: the pile of junk at %s to the room's edge %.2f m" % [label, r.position, edge])
			for o in layout.obstacles.size():
				if o == p:
					continue
				var g := _gap(r, layout.obstacles[o])
				if g >= 5.0 or (g >= FLUSH and g < PASSAGE and _shielded(r, layout.obstacles[o], layout.obstacles)):
					continue
				check(g < FLUSH or g >= PASSAGE - 0.01, "§8d.23 (R-75, R-55) %s: the pile of junk at %s to the body at %s: %.2f m" % [label, r.position, layout.obstacles[o], g])
		if template == &"kitchen_v2":
			for rect: Rect2 in layout.obstacles:
				var near := Vector2(clampf(KITCHEN_MIDDLE.x, rect.position.x, rect.end.x), clampf(KITCHEN_MIDDLE.y, rect.position.y, rect.end.y))
				check(near.distance_to(KITCHEN_MIDDLE) >= KITCHEN_FREE - 0.01, "§8d.23 (R-75) %s: the kitchen's middle free 3 m about (0, 1.5): a body at %s, %.2f m" % [label, rect, near.distance_to(KITCHEN_MIDDLE)])
		var passport: Dictionary = PlaceRooms.PASSPORTS.get(template, {})
		var themes: Array = passport.get("themes", [])
		if not themes.is_empty() and not names.is_empty():
			var first := StringName(themes[0])
			check(names.any(func(n: String) -> bool: return StringName(_info(n).get("theme", &"")) == first), "§8d.23 (R-75) %s: an assembly of its first theme %s: %s" % [label, first, names])
		if template == &"corridor_t":
			var pillars: Array[Rect2] = []
			for o in layout.obstacles.size():
				if layout.obstacle_kind(o) == RoomTemplates.PILLAR:
					pillars.append(layout.obstacles[o])
			for place: Dictionary in row["places"]:
				if _size_rank(place.get("size")) != 1:
					continue
				var rect: Rect2 = place.get("rect", Rect2())
				var inward: Vector2 = place.get("wall", Vector2.ZERO)
				var before := pillars.any(func(p: Rect2) -> bool:
					return _gap(p, rect) < FLUSH and (p.get_center() - rect.get_center()).dot(inward) > 0.0)
				check(before, "§8d.23 (R-75, §2а.7) %s: a pillar before the medium place %s, flush" % [label, rect])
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
			var bodies: Array[Rect2] = []
			bodies.append_array(layout.obstacles)
			for o in layout.obstacles.size():
				var other := layout.obstacles[o]
				if other.intersects(r.grow(-0.01)) or mine.any(func(m: Rect2) -> bool: return m.is_equal_approx(other)):
					continue
				var g := _gap(r, other)
				if g >= 5.0 or (g >= FLUSH and g < PASSAGE and _shielded(r, other, bodies)):
					continue
				gaps += 1
				check(g < FLUSH or g >= PASSAGE - 0.01, "§8d.4 (R-55) %s: %s to the body at %s: %.2f m" % [label, row["assemblies"][i].get("name"), other, g])
			for j in range(i + 1, mine.size()):
				var g := _gap(r, mine[j])
				if g >= FLUSH and g < PASSAGE and _shielded(r, mine[j], bodies):
					continue
				gaps += 1
				check(g < FLUSH or g >= PASSAGE - 0.01, "§8d.4 (R-55) %s: between %s and %s: %.2f m" % [label, row["assemblies"][i].get("name"), row["assemblies"][j].get("name"), g])
	check(gaps >= 60, "control: gaps measured: %d" % gaps)
	await finish_if_open()
	return true
