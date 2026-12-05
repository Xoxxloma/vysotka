## Task 13 (rules §8д.3-4, R-67, R-68): the generator of assemblies on a room
## of its own making - one into each place, of the room's themes and the
## place's size; none twice in a room; over a run first the unseen, then the
## once set, then the least set in a variant not seen yet; the mirrored twin
## never takes into a place what stood there; a cover in the room; a smaller
## assembly flush to the sides of its place that touch something.
extends TestCase

const ID := &"kitchen_v2"


## A kitchen of 26 x 18 m: a large place in the middle, a medium one by the
## north wall, a medium one in the open, a small one by the west wall.
static func _room() -> RoomLayout:
	var layout := RoomLayout.new()
	layout.id = ID
	layout.size = Vector2(26.0, 18.0)
	layout.themes.assign([Assemblies.KITCHEN, Assemblies.FLATS, Assemblies.COMMON])
	layout.places.assign([
		{"rect": Rect2(-2.9, -2.1, 5.8, 4.2), "size": Kit.SIZE_LARGE, "wall": Vector2.ZERO},
		{"rect": Rect2(3.0, -9.0, 4.0, 2.7), "size": Kit.SIZE_MEDIUM, "wall": Vector2(0.0, 1.0)},
		{"rect": Rect2(-10.0, 3.0, 3.5, 3.0), "size": Kit.SIZE_MEDIUM, "wall": Vector2.ZERO},
		{"rect": Rect2(-13.0, -6.0, 1.4, 2.0), "size": Kit.SIZE_SMALL, "wall": Vector2(1.0, 0.0)},
	])
	return layout


func test_one_into_each_place_by_its_size_and_the_rooms_themes() -> bool:
	for seed in 12:
		var layout := _room()
		Assemblies.dress(layout, ID, null, seed)
		check_eq(layout.assemblies.size(), layout.places.size(), "every place set")
		var names: Array[StringName] = []
		for row: Dictionary in layout.assemblies:
			var info := Assemblies.info(String(row["name"]))
			var place: Dictionary = layout.places[int(row["place"])]
			check_eq(info["size"], place["size"], "%s: the place's size" % row["name"])
			check(layout.themes.has(info["theme"]), "§8д.5 %s: of the room's themes" % row["name"])
			check(not names.has(row["name"]), "§8д.4 %s: once in the room" % row["name"])
			names.append(row["name"])
			var rect: Rect2 = row["rect"]
			check((place["rect"] as Rect2).grow(0.001).encloses(rect), "%s: inside its place %s" % [rect, place["rect"]])
			if bool(info["at_wall"]):
				check(place["wall"] != Vector2.ZERO, "R-55 %s: at a wall" % row["name"])
			if bool(info["wall_in_frame"]):
				check(place["wall"] == Vector2(0.0, 1.0), "R-68 %s: its wall in frame - the north one" % row["name"])
			var obstacle: int = row["obstacle"]
			check_eq(layout.obstacles[obstacle], rect, "its obstacle its spot")
			check_eq(layout.obstacle_kind(obstacle), StringName(Assemblies.PREFIX + String(row["name"])), "its obstacle's kind")
			check(int(row["variant"]) >= 0 and int(row["variant"]) < int(info["variants"]), "a variant of its")
		check(layout.assemblies.any(func(row: Dictionary) -> bool: return bool(Assemblies.info(String(row["name"]))["cover"])), "§8д.4 a cover in the room")
		var islands := layout.assemblies.filter(func(row: Dictionary) -> bool: return Assemblies.info(String(row["name"]))["size"] != Kit.SIZE_SMALL).size()
		check_eq(layout.islands.size(), islands, "an island for each medium and large one")
	return true


## R-68: the run's order - unseen first, then those set once; the third time
## only when no fitting one is left, and then in a variant the run has not seen.
func test_the_runs_order() -> bool:
	var picks := AssemblyPicks.new()
	var rooms := 0
	for seed in 9:
		var layout := _room()
		var before := picks.used.duplicate()
		Assemblies.dress(layout, ID if seed % 2 == 0 else StringName(String(ID) + AssemblyPicks.MIRRORED), picks, seed)
		rooms += 1
		for row: Dictionary in layout.assemblies:
			var name: StringName = row["name"]
			var times: int = before.get(name, 0)
			var index: int = row["place"]
			# What else could have stood there: the place's candidates not in this
			# room and not stood in this place before.
			var better: Array[String] = []
			for other in Assemblies.candidates(layout, ID, index):
				var other_times: int = before.get(StringName(other), 0)
				if other_times < times and not layout.assemblies.any(func(r: Dictionary) -> bool: return String(r["name"]) == other) and not picks.stood_in(ID, index).has(StringName(other)):
					better.append(other)
			# Only what the room must hold may pass a less set one by: its cover,
			# one of its own theme, of the future, a cover that breaks (§8д.4, R-75).
			var info := Assemblies.info(String(name))
			var must: bool = bool(info["cover"]) or info["theme"] == layout.themes[0] or Assemblies.FUTURE.has(String(name)) or Kit.break_class_of(String(name)) == RoomLayout.BREAK_COVER
			check(better.is_empty() or must, "R-68 room %d: %s (set %d times) before %s" % [rooms, name, times, better])
	for name: StringName in picks.used:
		if picks.count(name) > 2:
			check((picks.variants[name] as Array).size() >= mini(picks.count(name), int(Assemblies.info(String(name))["variants"])), "R-68 %s set %d times in fresh variants while it had them: %s" % [name, picks.count(name), picks.variants[name]])
	return true


## R-68: the mirrored twin never takes into a place what stood in it.
func test_the_twin_takes_another_into_each_place() -> bool:
	for seed in 10:
		var picks := AssemblyPicks.new()
		var plain := _room()
		Assemblies.dress(plain, ID, picks, seed)
		var twin := _room()
		Assemblies.dress(twin, StringName(String(ID) + AssemblyPicks.MIRRORED), picks, seed)
		for row: Dictionary in twin.assemblies:
			var first := plain.assemblies.filter(func(r: Dictionary) -> bool: return r["place"] == row["place"])
			if first.is_empty() or first[0]["name"] != row["name"]:
				check(true, "another")
				continue
			# R-74, R-75: again only what the room must hold, none other of its
			# kind fitting there - and in a variant the run had not seen.
			var name := String(row["name"])
			var others := Assemblies.candidates(_room(), ID, int(row["place"])).filter(func(other: String) -> bool:
				return other != name and not twin.assemblies.any(func(r: Dictionary) -> bool: return String(r["name"]) == other))
			var kinds: Array[Callable] = [
				func(n: String) -> bool: return bool(Assemblies.info(n)["cover"]),
				func(n: String) -> bool: return Assemblies.info(n)["theme"] == Assemblies.KITCHEN,
				func(n: String) -> bool: return Assemblies.FUTURE.has(n),
				func(n: String) -> bool: return Kit.break_class_of(n) == RoomLayout.BREAK_COVER,
			]
			var needed := false
			for kind: Callable in kinds:
				if kind.call(name) and not others.any(func(other: String) -> bool: return kind.call(other)):
					needed = true
			check(needed, "R-68 seed %d: place %d not %s again while %s fit" % [seed, row["place"], name, others])
			check(row["variant"] != first[0]["variant"] or int(Assemblies.info(name)["variants"]) < 2, "R-74 seed %d: %s again in another variant" % [seed, name])
	return true


## R-68 п. 27: a smaller one lies flush to a side of its place on each axis,
## its back on the place's wall; and the place's slack never opens a gap of a
## trap: by a column at the place's east it stands flush to the column, a gap
## of 1.88 m there would be one.
func test_a_smaller_one_flush_and_no_trap() -> bool:
	var layout := RoomLayout.new()
	layout.id = ID
	layout.size = Vector2(26.0, 18.0)
	var column := Rect2(4.0, -1.0, 1.0, 1.0)
	layout.obstacles.assign([column])
	var place := {"rect": Rect2(-1.0, -2.0, 5.0, 4.5), "size": Kit.SIZE_MEDIUM, "wall": Vector2.ZERO}
	var solids: Array[Rect2] = [column]
	var all := Assemblies.spots("kitchen_dinner", place, layout, solids)
	check(not all.is_empty(), "control: it fits")
	for spot: Array in all:
		var rect: Rect2 = spot[0]
		check(Assemblies.apart(rect, column) < Assemblies.TOUCH, "flush to the column: %s" % rect)
		check(is_equal_approx(rect.position.y, -2.0) or is_equal_approx(rect.end.y, 2.5), "flush to a side along the other axis: %s" % rect)
	var wall := {"rect": Rect2(-13.0, -6.0, 1.4, 2.0), "size": Kit.SIZE_SMALL, "wall": Vector2(1.0, 0.0)}
	var by_wall := Assemblies.spots("kitchen_pots", wall, layout, solids)
	check(not by_wall.is_empty(), "control: the pots fit by the wall")
	for spot: Array in by_wall:
		var rect: Rect2 = spot[0]
		check(is_equal_approx(rect.position.x, -13.0), "its back on the west wall: %s" % rect)
		check_eq(float(spot[1]), -90.0, "facing east, into the room")
	# Between two columns 0.6 m wider than it: either way a trap of 0.6 m.
	var tight := RoomLayout.new()
	tight.id = ID
	tight.size = Vector2(26.0, 18.0)
	var left := Rect2(-3.0, -1.0, 1.0, 1.0)
	var right := Rect2(2.0, -1.0, 1.0, 1.0)
	tight.obstacles.assign([left, right])
	var between := {"rect": Rect2(-2.0, -1.5, 4.0, 3.0), "size": Kit.SIZE_MEDIUM, "wall": Vector2.ZERO}
	check(Assemblies.spots("kitchen_dinner", between, tight, [left, right] as Array[Rect2]).is_empty(), "R-55: no spot leaving a gap of a trap")
	return true
