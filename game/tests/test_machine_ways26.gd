## The author's plan 26, A4 (the night bot's seed 46, t2_corridor_l mirrored:
## its three doors behind a belt along a narrow bend and a press's plate), rules
## §8с.13: from where the hero comes in to the floor a metre before every door a
## way over the floor past the presses' plates; a belt only crossed - on one no
## further than its width and a metre (QA's audit's measure). Every form of
## tier 2, both ways round, on SEEDS of the machines: the first machine room (a
## belt), the third (the sure pair). Measured apart from Workshops' own check:
## RoomNav's grid at the hero's radius, A* over it.
extends TestCase

const SEEDS := 10
const HERO := 0.42
const FRONT := 1.0
## Along a belt no further than this past its width (QA's audit).
const ALONG := 1.0


func test_every_door_reached_past_the_machines() -> bool:
	var ids: Array[StringName] = []
	for path: StringName in RoomTemplates.TIER2_POOL:
		for id: StringName in RoomTemplates.TIER2_POOL[path]:
			if not ids.has(id):
				ids.append(id)
	var rooms := 0
	var doors := 0
	var cut: Array[String] = []
	for id in ids:
		for mirrored: bool in [false, true]:
			for seed in SEEDS:
				for ordinal: int in [1, 3]:
					var layout := RoomTemplates.make(id, mirrored, null, hash([id, seed]))
					Workshops.lay(layout, ordinal, hash([id, mirrored, seed, ordinal]), ordinal == 3)
					if layout.belts.is_empty() and layout.presses.is_empty():
						continue
					rooms += 1
					for index in layout.doors.size():
						var why := _door_cut(layout, index)
						if why == "-":
							continue
						doors += 1
						if why != "" and cut.size() < 30:
							cut.append("%s%s seed %d #%d door %d: %s (belts %s, presses %s)" % [id, " (mirrored)" if mirrored else "", seed, ordinal, index, why, layout.belts, layout.presses])
	check(rooms > 60, "control: rooms with machines looked at: %d" % rooms)
	check(doors > rooms, "control: doors looked at: %d" % doors)
	check(cut.is_empty(), "§8с.13 every door reached past the machines: %d\n%s" % [cut.size(), "\n".join(cut)])
	return true


## The night bot's room itself: the mirrored corridor_l of tier 2, on many seeds.
func test_the_night_bots_corridor() -> bool:
	var laid := 0
	for seed in 60:
		var layout := RoomTemplates.make(&"t2_corridor_l", true, null, seed)
		Workshops.lay(layout, 1 + 2 * (seed % 3), hash([seed, &"bend"]), seed % 3 == 1)
		if layout.belts.is_empty() and layout.presses.is_empty():
			continue
		laid += 1
		for index in layout.doors.size():
			var why := _door_cut(layout, index)
			check(why == "" or why == "-", "seed %d door %d: %s (belts %s, presses %s)" % [seed, index, why, layout.belts, layout.presses])
	check(laid > 20, "control: machines laid: %d" % laid)
	# The bots' own: [run, room, form, mirrored] - run 46 (A3), run 1125 (QA's A4:
	# t2_corridor_t, its three doors past a press's plate); their assemblies' and
	# machines' seeds as the director draws them, any machine room's place in the tier.
	for found: Array in [[46, 7, &"t2_corridor_l", true], [1125, 7, &"t2_corridor_t", false]]:
		var run: int = found[0]
		var room: int = found[1]
		for ordinal: int in [1, 3, 5]:
			for pair_due: bool in [false, true]:
				var layout := RoomTemplates.make(found[2], found[3], null, hash([run, 2, room, &"assemblies"]))
				Workshops.lay(layout, ordinal, hash([run, 2, room, &"machines"]), pair_due)
				for index in layout.doors.size():
					var why := _door_cut(layout, index)
					check(why == "" or why == "-", "run %d room %d #%d pair %s door %d: %s (belts %s, presses %s)" % [run, room, ordinal, pair_due, index, why, layout.belts, layout.presses])
	return true


## "" when door `index` is reached past the machines; "-" when the room's floor
## does not reach it without them either (no machine's doing); else why not.
func _door_cut(layout: RoomLayout, index: int) -> String:
	var door := layout.doors[index]
	var inward := layout.inward_normal(door)
	if inward == Vector2.ZERO:
		inward = (layout.bounds().get_center() - door).normalized()
	var goal := door + inward * FRONT
	var bare := RoomNav.new(layout, HERO)
	if _path(bare, layout.player_spawn, goal).is_empty():
		return "-"
	# Past the plates and the belts both: reached.
	var round_all := RoomNav.new(layout, HERO)
	_solid(round_all, layout, true)
	if not _path(round_all, layout.player_spawn, goal).is_empty():
		return ""
	# Past the plates, over the belts: crossed, never along one.
	var over := RoomNav.new(layout, HERO)
	_solid(over, layout, false)
	var path := _path(over, layout.player_spawn, goal)
	if path.is_empty():
		return "only over a press's plate"
	for belt: Dictionary in layout.belts:
		var rect: Rect2 = belt["rect"]
		var on := _length_on(path, rect)
		var width := minf(rect.size.x, rect.size.y)
		if on > width + ALONG:
			return "along a belt %.1f m (its width %.2f)" % [on, width]
	return ""


func _solid(nav: RoomNav, layout: RoomLayout, belts: bool) -> void:
	var size := nav._grid.region.size
	for y in size.y:
		for x in size.x:
			var cell := Vector2i(x, y)
			var at := nav._cell_centre(cell)
			for press in layout.presses:
				if press.grow(HERO).has_point(at):
					nav._grid.set_point_solid(cell, true)
			if belts:
				for belt: Dictionary in layout.belts:
					if (belt["rect"] as Rect2).grow(HERO).has_point(at):
						nav._grid.set_point_solid(cell, true)


## A* over `nav`'s grid, its cells' centres; [] when none.
func _path(nav: RoomNav, from: Vector2, to: Vector2) -> PackedVector2Array:
	var start := nav._nearest_open_cell(nav._to_cell(from))
	if start.x < 0:
		return PackedVector2Array()
	var goal := nav._to_cell(to)
	if nav._grid.is_point_solid(goal):
		# The floor before the door closed: the nearest open cell to it, if near.
		goal = nav._nearest_open_cell(goal)
		if goal.x < 0 or nav._cell_centre(goal).distance_to(to) > 0.75:
			return PackedVector2Array()
	return nav._grid.get_point_path(start, goal)


## How far `path` runs inside `rect`, sampled every 5 cm.
func _length_on(path: PackedVector2Array, rect: Rect2) -> float:
	var on := 0.0
	for index in range(1, path.size()):
		var a := path[index - 1]
		var b := path[index]
		var steps := maxi(1, ceili(a.distance_to(b) / 0.05))
		for step in steps:
			var at := a.lerp(b, (step + 0.5) / steps)
			if rect.has_point(at):
				on += a.distance_to(b) / steps
	return on
