## Acceptance, rules 8yam.6 with 093642f (task 31, «Капремонт», from tier 1; game-developer2's fc4157c):
##   - the floor a grid of sections decree/capital_cell 4 m - a size not a multiple of it gives its rest to the
##     edge sections, no strip under 1.6 m; a section by a door (2 m of its opening) or under a column never falls;
##   - the next falls 10-12 s after the last, or sooner as another 1/N of the room's enemies is down (N: the falls
##     that leave ~40 % of the floor by the last wave), never within 4 s of the last; 3 s of warning before;
##     from the edges in, by the room's seed; a fall that would cut a piece of the floor off the doors never;
##   - a cracked section a telegraph for the enemies: they walk off it; one that cannot (stunned) falls;
##   - the hero never falls: the edge is a wall to him;
##   - the record: the sections fallen, the enemies down, the hero's damage at the edge.
## By F1 (decree/force 1) in tier 1's first fighting room (the tier's plan), kept in its fight by a creep standing
## in a corner, the waves stopped (the falls on their timer alone). Read by game-developer2's names: the decree's
## sections (room rects), can_fall, fallen, warned, falls_due; its counters sections, fell, edge_damage.
extends "res://tests/qa/qa_base.gd"

const MARK := "&\"decree/capital_cell\":"
const CELL := 4.0
const STRIP := 1.6
const DOOR_KEEP := 2.0
const PERIOD := Vector2(10.0, 12.0)
const WARN := 3.0
const KEEP := 0.4
## decree/capital_group 1 and decree/capital_start 0: one section a fall, none down on entry - the timing,
## the warning and the walking off checked fall by fall (31.11d's pairs and its pits on entry: their own test).
const KNOBS := {
	&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0,
	&"wave/spawn_telegraph": 0.0, &"psychosis/bonus_max": 0.0, &"decree/force": 1.0, &"run/structure": 1.0,
	&"decree/capital_group": 1.0, &"decree/capital_start": 0.0, &"decree/capital_first": -1.0,
}
## Rules 8yam.6 with 31.11d (197daa4, a3e06f3): a fall a line of decree/capital_group 2 sections, 3 if the floor
## left at the last wave stays over its aim; decree/capital_start 2 down on entry, 3 if tier 1 stays over 60 %
## (game-developer2's measure sets which). The shapes below by the knob the game has.
const GROUP_RULE: Array[int] = [2, 3]
const START_RULE: Array[int] = [2, 3]

## The falls hastened for the ways' walk (the order and the choice as ever).
const FAST := {
	&"decree/capital_period": 1.0, &"decree/capital_period_spread": 0.0, &"decree/capital_gap": 0.5,
	&"decree/capital_warn": 0.5,
}
const WAYS_SEEDS := 12
## Walks of each place (each its own order of falls, by the room's seed).
const WAYS_EACH := 2
## The hero's body (0.45, the nav's own): always asked; with it the widest of the room's waves (the lead after
## the step-1 red: the brute's or the loader's 0.65 when its waves have one, an elite brute's x1.2 when they may).
const HERO_BODY := 0.45
## The critic's runs of 31f (.logs/critic/t31f/out/1_capital.log) whose room 2·1 got stuck.
const CRITIC_SEEDS: Array[int] = [920475, 1, 3]

var _keeper: Enemy
## The widest body of the room's wave table (as the waves let it in: its radius by its growth, an elite's too).
var _room_widest := 0.0


## The lead after the critic's play of t2_capital_shop (a fall shut a corner behind a lathe off, the last wave
## stuck there, 4 runs of 4 at 300 s): no fall shuts any standing floor off the doors by the room's own ways -
## its nav, the machines, the props and the pits in it - not only by the sections' sides. Each place of the
## decree on tiers 1 and 2 (CapitalRooms), its falls hastened (a period of 1 s, 0.5 s of warning: the order
## and the choice as ever) till all are down; after each fall, every standing section with floor free for a
## body reached by the nav from the room's doors.
func test_no_fall_shuts_floor_off_by_the_room_s_ways() -> bool:
	if not awaits_text(MARK, "rules 8ям.6: «Капремонт»"):
		return true
	var walked: Dictionary = {}
	for tier in [1, 2]:
		var places: Array[StringName] = CapitalRooms.TIER_1 if tier == 1 else CapitalRooms.TIER_2
		var knobs := KNOBS.duplicate()
		knobs.merge(FAST, true)
		# The game's own groups and pits on entry (31.11d): the floor kept joined by them too.
		knobs.erase(&"decree/capital_group")
		knobs.erase(&"decree/capital_start")
		knobs.erase(&"decree/capital_first")
		if tier >= 2:
			MetaStore.reach_tier(2)
			knobs.merge({&"run/tiers": 2.0, &"run/start_tier": 2.0}, true)
		# Tier 2: the critic's runs first (their room 2·1 t2_capital_shop shut a corner off, 4 of 4 at 300 s).
		var seeds: Array[int] = []
		if tier >= 2:
			seeds.assign(CRITIC_SEEDS)
		for n in WAYS_SEEDS:
			seeds.append(31110 + tier * 100 + n)
		for run_seed in seeds:
			var left := places.filter(func(id: StringName) -> bool: return int(walked.get(id, 0)) < WAYS_EACH)
			if left.is_empty():
				break
			var capital: Object = await _to_the_decree(&"capital", run_seed, knobs)
			var place := StringName(String(arena.layout.id).trim_suffix("_mirrored")) if arena != null else &""
			if capital == null or int(walked.get(place, 0)) >= WAYS_EACH or not places.has(place):
				await finish()
				continue
			walked[place] = int(walked.get(place, 0)) + 1
			await _fall_all_checking_ways(capital, "tier %d %s (seed %d)" % [tier, arena.layout.id, run_seed])
			await finish()
		for id in places:
			check(walked.has(id), "control: tier %d's %s walked (seeds %d..%d)" % [tier, id, 31110 + tier * 100, 31110 + tier * 100 + WAYS_SEEDS - 1])
	return true


## Its falls till all are down (or none for 5 s); after each (no section cracking), every cell of the floor
## a door reached before the first fall, still standing, still reached - for the hero's body and the widest of
## the room's waves; at the end every way in reached by both.
func _fall_all_checking_ways(capital: Object, label: String) -> void:
	var due := int(capital.get(&"falls_due"))
	var was: Array = (capital.get(&"fallen") as Array).duplicate()
	var bodies: Array[float] = [HERO_BODY]
	if _room_widest > HERO_BODY + 0.01:
		bodies.append(_room_widest)
	print("NOTE §8ям.6 %s: the bodies asked %s (the widest of its waves %.3f m)" % [label, bodies, _room_widest])
	var before: Dictionary = {}
	for radius: float in bodies:
		before[radius] = _reach(radius)["reached"]
	var to_check := false
	var falls := 0
	var shut: Array[String] = []
	var until := clock.now + 60.0
	var last_fall := clock.now
	while clock.now < until and is_instance_valid(capital) and not tree.paused:
		await physics_frames(1)
		var now: Array = capital.get(&"fallen")
		for k in now.size():
			if bool(now[k]) and not bool(was[k]):
				falls += 1
				to_check = true
				last_fall = clock.now
		was = now.duplicate()
		if to_check and int(capital.get(&"warned")) < 0:
			to_check = false
			for radius: float in bodies:
				var off := _shut(before[radius], radius)
				if not off.is_empty():
					shut.append("after fall %d: %s" % [falls, off])
		# All its falls down, or none for 5 s (a period of 1 s: no section left that keeps the floor joined).
		if not to_check and (falls >= due or clock.now - last_fall > 5.0):
			break
	print("NOTE §8ям.6 %s: %d falls of %d due" % [label, falls, due])
	check(falls >= 2, "control: %s its falls came: %d of %d" % [label, falls, due])
	check(shut.is_empty(), "§8ям.6 %s no fall shuts floor off the doors by the room's ways (its nav's cells): %s" % [label, "; ".join(shut)])
	# The ways in (the waves come by them): each one's floor reached at the end.
	var ways_off: Array[String] = []
	for radius: float in bodies:
		var now_reach: Dictionary = _reach(radius)
		for entry: Dictionary in arena.entry_points():
			var at := arena.to_local(entry["at"] as Vector3)
			var cell := _nearest_open(now_reach["open"], _cell_of(Vector2(at.x, at.z)))
			if cell.x < 0 or not (now_reach["reached"] as Dictionary).has(cell):
				ways_off.append("a body of %.2f m: the %s way at (%.1f, %.1f)" % [radius, entry.get("kind", "?"), at.x, at.z])
	check(ways_off.is_empty(), "§8ям.6 %s every way in still reaches the doors' floor: %s" % [label, ways_off])


## The floor's cells (RoomNav's: CELL from the layout's bounds) free for a body of `radius` now - {open, reached
## (joined to a door's spot by sides: the nav steps a diagonal only past two open sides, the same joins)}.
func _reach(radius: float, extra: Array = []) -> Dictionary:
	var layout: RoomLayout = arena.layout
	var b := layout.bounds()
	var size := Vector2i((b.size / RoomNav.CELL).ceil())
	var open: Dictionary = {}
	for y in size.y:
		for x in size.x:
			var cell := Vector2i(x, y)
			var at := _centre_of(cell)
			if layout.is_free(at, radius) and not extra.any(func(r: Rect2) -> bool: return r.grow(radius).has_point(at)):
				open[cell] = true
	var reached: Dictionary = {}
	var queue: Array[Vector2i] = []
	for door in arena.get_doors():
		var at := arena.to_local(door.get_entry_point() + door.global_basis.z * 1.0)
		var cell := _nearest_open(open, _cell_of(Vector2(at.x, at.z)))
		if cell.x >= 0 and not reached.has(cell):
			reached[cell] = true
			queue.append(cell)
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = at + step
			if open.has(next) and not reached.has(next):
				reached[next] = true
				queue.append(next)
	return {"open": open, "reached": reached}


## The cells reached in `before` (before the first fall), open now and no longer reached, in groups (by sides):
## "" with none; a group of one cell (a sliver by a pit's corner) is not floor.
func _shut(before: Dictionary, radius: float) -> String:
	var now := _reach(radius)
	var open: Dictionary = now["open"]
	var reached: Dictionary = now["reached"]
	var lost: Dictionary = {}
	for cell: Vector2i in before:
		if open.has(cell) and not reached.has(cell):
			lost[cell] = true
	var groups: Array[String] = []
	var seen: Dictionary = {}
	for cell: Vector2i in lost:
		if seen.has(cell):
			continue
		var group: Array[Vector2i] = [cell]
		seen[cell] = true
		var index := 0
		while index < group.size():
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next: Vector2i = group[index] + step
				if lost.has(next) and not seen.has(next):
					seen[next] = true
					group.append(next)
			index += 1
		if group.size() < 2:
			continue
		var box := Rect2(_centre_of(group[0]), Vector2.ZERO)
		for one in group:
			box = box.expand(_centre_of(one))
		groups.append("a body of %.2f m: %d cells round (%.1f..%.1f, %.1f..%.1f)" % [radius, group.size(), box.position.x, box.end.x, box.position.y, box.end.y])
	return ", ".join(groups)


func _cell_of(point: Vector2) -> Vector2i:
	return Vector2i(((point - arena.layout.bounds().position) / RoomNav.CELL).floor())


func _centre_of(cell: Vector2i) -> Vector2:
	return arena.layout.bounds().position + (Vector2(cell) + Vector2(0.5, 0.5)) * RoomNav.CELL


## The open cell nearest `cell` within 4 cells, (-1, -1) when none.
func _nearest_open(open: Dictionary, cell: Vector2i) -> Vector2i:
	if open.has(cell):
		return cell
	for ring in range(1, 5):
		var best := Vector2i(-1, -1)
		var best_d := INF
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				var c := cell + Vector2i(dx, dy)
				if open.has(c):
					var d := Vector2(dx, dy).length()
					if d < best_d:
						best_d = d
						best = c
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)


## From the basement's stairs to the tier's room 1 (as test_qa_enemies21).
func _up_the_stairs() -> bool:
	var exit: Node3D = director.call(&"basement_exit")
	if exit == null:
		return false
	var nearest: Door = null
	for door in arena.get_doors():
		if nearest == null or door.global_position.distance_to(exit.global_position) < nearest.global_position.distance_to(exit.global_position):
			nearest = door
	var stand := exit.global_position
	if nearest != null:
		stand = nearest.get_entry_point() + nearest.global_basis.z * 0.8
	place_player(Vector3(stand.x, 0.0, stand.z))
	await physics_frames(3)
	await tap(&"interact")
	var until := clock.now + 3.0
	while int(director.run.room) == 0 and clock.now < until and not tree.paused:
		await physics_frames(1)
	await physics_frames(3)
	return int(director.run.room) == 1


## Rules 8yam.6 with 31.11d (197daa4; the lead: two on entry): the room meets the hero with decree/capital_start
## 2 sections down from its first frame - by the same rules as a fall (never by a door, under a column; the
## ways in still reached), never on an enemy's spawn mark, not in the record (sections, fell); each fall a line
## of decree/capital_group 2 sections joined by whole sides, in a row or a column, under one crack - warned
## together, down in one frame; fewer only for the last ones due. Tiers 1 and 2. PENDING till the game has
## the knob (no reading of its code: docs/engineering.md §4.1).
func test_the_room_meets_its_pits_and_falls_by_pairs() -> bool:
	for tier in [1, 2]:
		var knobs := KNOBS.duplicate()
		knobs.merge(FAST, true)
		knobs.erase(&"decree/capital_group")
		knobs.erase(&"decree/capital_start")
		knobs.erase(&"decree/capital_first")
		if tier >= 2:
			MetaStore.reach_tier(2)
			knobs.merge({&"run/tiers": 2.0, &"run/start_tier": 2.0}, true)
		var capital: Object = await _to_the_decree(&"capital", 31420 + tier, knobs)
		if capital == null:
			await finish()
			continue
		if is_nan(game_knob(&"decree/capital_group")):
			pending("rules 8ям.6 (31.11d): the pairs and the pits on entry - awaits decree/capital_group in the game")
			await finish()
			return true
		await _pairs_and_pits(capital, "tier %d %s" % [tier, arena.layout.id])
		await finish()
	return true


func _pairs_and_pits(capital: Object, tag: String) -> void:
	var group := roundi(game_knob(&"decree/capital_group"))
	var start := roundi(game_knob(&"decree/capital_start"))
	check(GROUP_RULE.has(group), "§8ям.6 decree/capital_group %d - the rule's 2 or 3" % group)
	check(START_RULE.has(start), "§8ям.6 decree/capital_start %d - the rule's 2 or 3" % start)
	var sections: Array = capital.get(&"sections")
	var can_fall: Array = capital.get(&"can_fall")
	var fallen: Array = capital.get(&"fallen")
	var at_start: Array = capital.get(&"fallen_at_start") if capital.get(&"fallen_at_start") is Array else []
	# On entry: `start` down, each one a section that may fall, off the enemies' spawn marks.
	check_eq(at_start.size(), start, "§8ям.6 %s %d sections down on entry: %s" % [tag, start, at_start])
	for n: int in at_start:
		check(bool(fallen[n]), "§8ям.6 %s a section down on entry is down: %d" % [tag, n])
		check(bool(can_fall[n]), "§8ям.6 %s down on entry by the falls' rules (never by a door, under a column): %d" % [tag, n])
		for spawn: Vector2 in arena.layout.enemy_spawns:
			check(not (sections[n] as Rect2).grow(0.5).has_point(spawn), "§8ям.6 %s down on entry never on a spawn mark: section %d, the mark %s" % [tag, n, spawn])
	var stats: Dictionary = capital.get(&"counters") if capital.get(&"counters") is Dictionary else {}
	check(float(stats.get("sections", 0.0)) == 0.0 and float(stats.get("fell", 0.0)) == 0.0, "§8ям.6 %s the ones on entry not in the record: %s" % [tag, stats])
	# The ways in reached from the doors with the pits on entry (the hero's body, the room's widest).
	for radius: float in [HERO_BODY, maxf(_room_widest, HERO_BODY)]:
		var reach := _reach(radius)
		for entry: Dictionary in arena.entry_points():
			var at := arena.to_local(entry["at"] as Vector3)
			var cell := _nearest_open(reach["open"], _cell_of(Vector2(at.x, at.z)))
			check(cell.x >= 0 and (reach["reached"] as Dictionary).has(cell), "§8ям.6 %s with the pits on entry every way in reached (a body of %.2f m): the %s way at (%.1f, %.1f)" % [tag, radius, entry.get("kind", "?"), at.x, at.z])
	# The falls: each crack a line of `group`, down together.
	var was: Array = fallen.duplicate()
	var cracks := 0
	var short := 0
	var crack_now: Array = []
	var until := clock.now + 60.0
	var last_change := clock.now
	while clock.now < until and is_instance_valid(capital) and not tree.paused and clock.now - last_change < 6.0:
		await physics_frames(1)
		# What fell this frame - the crack before it, all of it.
		var now: Array = capital.get(&"fallen")
		var dropped: Array = []
		for k in now.size():
			if bool(now[k]) and not bool(was[k]):
				dropped.append(k)
		was = now.duplicate()
		if not dropped.is_empty():
			last_change = clock.now
			var expected: Array = []
			for k in crack_now:
				expected.append(int(k))
			dropped.sort()
			expected.sort()
			check(dropped == expected, "§8ям.6 %s a crack's sections down in one frame: down %s, cracked %s" % [tag, dropped, expected])
		# A new crack: a line of `group` (fewer only by the rule's two cases - the last ones due, the floor
		# kept joined - counted, most must be full).
		var cracked: Array = []
		if capital.get(&"cracked") is Array:
			for k in capital.get(&"cracked"):
				cracked.append(int(k))
		if not cracked.is_empty() and cracked != crack_now:
			crack_now = cracked
			cracks += 1
			last_change = clock.now
			if cracked.size() < group:
				short += 1
				var down_so_far := 0
				for f: bool in capital.get(&"fallen"):
					down_so_far += 1 if f else 0
				var left := int(capital.get(&"falls_due")) - down_so_far
				if left >= group:
					var whole := _a_full_line_keeping(sections, can_fall, capital.get(&"fallen"), cracked, group)
					check(whole.is_empty(), "§8ям.6 %s a short crack %s (%d left due) while a full line keeps the floor joined: %s" % [tag, cracked, left, whole])
			check(cracked.size() <= group, "§8ям.6 %s a crack of at most %d sections: %s" % [tag, group, cracked])
			check(_a_line(sections, cracked), "§8ям.6 %s a crack's sections in a row or a column, joined by whole sides: %s" % [tag, cracked.map(func(k: int) -> String: return str(sections[k]))])
	print("NOTE §8ям.6 %s: %d cracks, %d short of %d" % [tag, cracks, short, group])
	check(cracks >= 2, "control: %s cracks came: %d" % [tag, cracks])


## True when the sections `ids` are one line: in a row (one y-band) or a column (one x-band), each joined to the
## next by a whole side.
func _a_line(sections: Array, ids: Array) -> bool:
	if ids.size() <= 1:
		return true
	var rects: Array[Rect2] = []
	for k: int in ids:
		rects.append(sections[k])
	var row := rects.all(func(r: Rect2) -> bool: return is_equal_approx(r.position.y, rects[0].position.y) and is_equal_approx(r.size.y, rects[0].size.y))
	var column := rects.all(func(r: Rect2) -> bool: return is_equal_approx(r.position.x, rects[0].position.x) and is_equal_approx(r.size.x, rects[0].size.x))
	if row:
		rects.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
		for n in range(1, rects.size()):
			if not is_equal_approx(rects[n - 1].end.x, rects[n].position.x):
				return false
		return true
	if column:
		rects.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.y < b.position.y)
		for n in range(1, rects.size()):
			if not is_equal_approx(rects[n - 1].end.y, rects[n].position.y):
				return false
		return true
	return false


## The first full line of `group` standing sections that may fall (none cracking) whose fall keeps the floor
## joined - every cell the doors reach now (but under it) still reached, every way in too - for the hero's body
## and the room's widest with its margin (Enemy.NAV_MARGIN, as the decree asks); [] when none.
func _a_full_line_keeping(sections: Array, can_fall: Array, fallen: Array, cracking: Array, group: int) -> Array:
	var bodies: Array[float] = [HERO_BODY]
	if _room_widest + Enemy.NAV_MARGIN > HERO_BODY + 0.01:
		bodies.append(_room_widest + Enemy.NAV_MARGIN)
	var now: Dictionary = {}
	for radius in bodies:
		now[radius] = _reach(radius)
	for line in _full_lines(sections, can_fall, fallen, cracking, group):
		var rects: Array = line.map(func(k: int) -> Rect2: return sections[k])
		var keeps := true
		for radius in bodies:
			var after := _reach(radius, rects)
			for cell: Vector2i in (now[radius]["reached"] as Dictionary):
				if (after["open"] as Dictionary).has(cell) and not (after["reached"] as Dictionary).has(cell):
					keeps = false
					break
			if not keeps:
				break
		if keeps:
			return line
	return []


## Every line of `group` sections standing (not down, not cracking) that may fall, in a row or a column, each
## joined to the next by a whole side.
func _full_lines(sections: Array, can_fall: Array, fallen: Array, cracking: Array, group: int) -> Array:
	var free := func(k: int) -> bool: return bool(can_fall[k]) and not bool(fallen[k]) and not cracking.has(k)
	var out: Array = []
	for k in sections.size():
		if not free.call(k):
			continue
		for along in [Vector2.RIGHT, Vector2.DOWN]:
			var line: Array = [k]
			while line.size() < group:
				var last: Rect2 = sections[line[-1]]
				var next := -1
				for m in sections.size():
					var r: Rect2 = sections[m]
					if along == Vector2.RIGHT and is_equal_approx(r.position.x, last.end.x) and is_equal_approx(r.position.y, last.position.y) and is_equal_approx(r.size.y, last.size.y):
						next = m
					elif along == Vector2.DOWN and is_equal_approx(r.position.y, last.end.y) and is_equal_approx(r.position.x, last.position.x) and is_equal_approx(r.size.x, last.size.x):
						next = m
				if next < 0 or not free.call(next):
					break
				line.append(next)
			if line.size() == group:
				out.append(line)
	return out


## Rules 8yam.6 with 31.11d (183d633): the first crack decree/capital_first 1 s after the room's first wave is
## in (its enemies there), not on the clock; tier 1, the game's defaults.
func test_the_first_crack_comes_1_s_after_the_first_wave() -> bool:
	var knobs := KNOBS.duplicate()
	for key: StringName in [&"decree/capital_group", &"decree/capital_start", &"decree/capital_first"]:
		knobs.erase(key)
	await start_main(31430, knobs)
	no_hit_stop()
	await physics_frames(3)
	for step in 5:
		if StringName(director.call(&"decree_id")) == &"capital" or tree.paused:
			break
		await clear_room()
		await physics_frames(8)
		var kind := &""
		for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS]:
			if kind == &"" and door_of(k) != null:
				kind = k
		if kind == &"" or not await walk_through(kind):
			break
	var capital: Object = director.call(&"decree")
	check(capital != null and StringName(director.call(&"decree_id")) == &"capital", "control: the capital in a fighting room (room %d)" % int(director.run.room))
	if capital == null:
		await finish()
		return true
	if is_nan(game_knob(&"decree/capital_first")):
		pending("rules 8ям.6 (31.11d): the first crack after the first wave - awaits decree/capital_first in the game")
		await finish()
		return true
	check_near(game_knob(&"decree/capital_first"), 1.0, "§8ям.6 decree/capital_first 1 s", 0.001)
	var wave_in := -1.0
	var crack := -1.0
	var until := clock.now + 15.0
	while clock.now < until and crack < 0.0 and is_instance_valid(capital) and not tree.paused:
		if wave_in < 0.0 and not waves.get_enemies().is_empty():
			wave_in = clock.now
		if int(capital.get(&"warned")) >= 0:
			crack = clock.now
		await physics_frames(1)
	check(wave_in >= 0.0 and crack >= 0.0, "control: the first wave in (%.2f) and a crack (%.2f)" % [wave_in, crack])
	if wave_in >= 0.0 and crack >= 0.0:
		check_near(crack - wave_in, 1.0, "§8ям.6 the first crack 1 s after the first wave is in: %.2f s" % (crack - wave_in), 0.12)
	await finish()
	return true


func test_the_floor_falls_by_its_rules() -> bool:
	if not awaits_text(MARK, "rules 8ям.6: «Капремонт»"):
		return true
	var capital: Object = await _to_the_decree(&"capital", 30601)
	if capital == null:
		await finish()
		return true
	for pair: Array in [[&"decree/capital_cell", CELL], [&"decree/capital_gap", 4.0], [&"decree/capital_warn", WARN], [&"decree/capital_keep", KEEP], [&"decree/capital_door_keep", DOOR_KEEP]]:
		check_near(game_knob(pair[0]), float(pair[1]), "§8ям.6 %s %s" % [pair[0], pair[1]], 0.001)
	var sections: Array = capital.get(&"sections")
	var can_fall: Array = capital.get(&"can_fall")
	check(sections.size() >= 4 and can_fall.size() == sections.size(), "control: the floor's sections: %d" % sections.size())
	# The grid: no strip under 1.6 m, none over a cell and its rest; the inner ones whole cells.
	var thin: Array[String] = []
	for rect: Rect2 in sections:
		if rect.size.x < STRIP - 0.01 or rect.size.y < STRIP - 0.01 or rect.size.x > CELL + STRIP + 0.01 or rect.size.y > CELL + STRIP + 0.01:
			thin.append(str(rect))
	check(thin.is_empty(), "§8ям.6 the sections 4 m, the rest to the edge ones, no strip under 1.6 m: %s" % [thin])
	# By a door or under a column: never falls.
	var wrong: Array[String] = []
	for n in sections.size():
		var rect: Rect2 = sections[n]
		if not bool(can_fall[n]):
			continue
		for door in arena.get_doors():
			var entry := arena.to_local(door.get_entry_point())
			if rect.grow(DOOR_KEEP).has_point(Vector2(entry.x, entry.z)):
				wrong.append("%s by the %s door" % [rect, door.kind])
		for index in arena.layout.obstacles.size():
			if String(arena.layout.obstacle_kind(index)).contains("pillar") and rect.intersects(arena.layout.obstacles[index]):
				wrong.append("%s under a column" % rect)
	check(wrong.is_empty(), "§8ям.6 a section by a door (2 m) or under a column never falls: %s" % [wrong])
	# Its plan: the falls leave ~40 % of the floor.
	var floor_area := 0.0
	var fallable: Array[float] = []
	for n in sections.size():
		var rect: Rect2 = sections[n]
		floor_area += rect.get_area()
		if bool(can_fall[n]):
			fallable.append(rect.get_area())
	var mean := 0.0
	for a in fallable:
		mean += a
	mean = mean / float(maxi(fallable.size(), 1))
	var left := 1.0 - float(int(capital.get(&"falls_due"))) * mean / maxf(floor_area, 0.01)
	check(left >= KEEP - 0.12 and left <= KEEP + 0.15, "§8ям.6 its falls leave ~40 %% of the floor: %.2f (%d falls of %d sections)" % [left, int(capital.get(&"falls_due")), sections.size()])
	# On its timer alone (no kills): a fall every 10-12 s, each warned 3 s before; from the edges in; the floor
	# never cut off the doors.
	var middle := Vector2.ZERO
	var falls: Array[float] = []
	var warned_at: Dictionary = {}
	var order: Array[float] = []
	var cut: Array[String] = []
	var was_fallen: Array = (capital.get(&"fallen") as Array).duplicate()
	var stunned_fell := -1
	var walked_off := -1
	var until := clock.now + 40.0
	while clock.now < until and falls.size() < 3 and is_instance_valid(capital) and not tree.paused:
		await physics_frames(1)
		# The walker's last place in the room (its way off the cracked section, measured).
		if not _watch.is_empty() and is_instance_valid(_watch[1]) and (_watch[1] as Node).is_inside_tree():
			var p := arena.to_local((_watch[1] as Node3D).global_position)
			_walker_last = Vector2(p.x, p.z)
		var warned := int(capital.get(&"warned"))
		if warned >= 0 and not warned_at.has(warned):
			warned_at[warned] = clock.now
			# On the second warned section (the first gap kill-free): one creep stunned stays and falls, one
			# standing (no target) is walked off by the decree.
			if stunned_fell < 0 and falls.size() == 1 and warned < sections.size():
				var rect: Rect2 = sections[warned]
				var still := spawn(&"creep", arena.to_global(Vector3(rect.get_center().x - 0.6, 0.0, rect.get_center().y)))
				still.stun(WARN + 2.0)
				var walker := spawn(&"creep", arena.to_global(Vector3(rect.get_center().x + 0.6, 0.0, rect.get_center().y)))
				stunned_fell = 0
				walked_off = 0
				_watch = [still, walker, rect]
				_walker_start = Vector2(rect.get_center().x + 0.6, rect.get_center().y)
				_walker_last = _walker_start
		var now_fallen: Array = capital.get(&"fallen")
		for n in now_fallen.size():
			if bool(now_fallen[n]) and not bool(was_fallen[n]):
				falls.append(clock.now)
				var rect: Rect2 = sections[n]
				order.append(rect.get_center().distance_to(middle))
				if warned_at.has(n):
					check_near(clock.now - float(warned_at[n]), WARN, "§8ям.6 a fall warned 3 s before (section %d)" % n, 0.1)
				else:
					check(false, "§8ям.6 a fall warned before it (section %d): never warned" % n)
				var off := _cut_off(sections, now_fallen)
				if not off.is_empty():
					cut.append("after section %d: %s" % [n, off])
				if not _watch.is_empty() and rect == _watch[2]:
					await physics_frames(30)
					# By presence (a freed node compares equal to any other freed one): the stunned one gone down
					# its pit, the walker still in the room and off the pit.
					var still: Variant = _watch[0]
					var walker: Variant = _watch[1]
					stunned_fell = 1 if not is_instance_valid(still) or not (still as Node).is_inside_tree() else 0
					walked_off = 1 if is_instance_valid(walker) and (walker as Node).is_inside_tree() and not arena.over_pit((walker as Node3D).global_position, 0.0) else 0
					if walked_off == 0:
						var on := Vector2.INF
						if is_instance_valid(walker) and (walker as Node).is_inside_tree():
							var local := arena.to_local((walker as Node3D).global_position)
							on = Vector2(local.x, local.z)
						_walker_fate = "%s; from %s, %.2f m inside the section's nearest edge, to %s, %.2f m inside, in %.1f s; the section %s (%.1f x %.1f m)" % [
							"fell with it" if on == Vector2.INF else "stood on it", _walker_start, _inside(rect, _walker_start),
							_walker_last, _inside(rect, _walker_last), WARN, rect, rect.size.x, rect.size.y]
		was_fallen = now_fallen.duplicate()
	check(falls.size() >= 2, "control: falls on its timer: %d in 40 s" % falls.size())
	if falls.size() >= 2:
		var gap := falls[1] - falls[0]
		check(gap >= PERIOD.x - 0.1 and gap <= PERIOD.y + 0.1, "§8ям.6 no kills: the next fall 10-12 s after: %.2f s" % gap)
	# After the stunned one's fall (a kill) the next may come sooner - never within 4 s.
	for n in range(2, falls.size()):
		check(falls[n] - falls[n - 1] >= 4.0 - 0.1, "§8ям.6 never within 4 s of the last: %.2f s" % (falls[n] - falls[n - 1]))
	if order.size() >= 2:
		check(order[0] >= order[-1] - 1.0, "§8ям.6 the falls from the edges in: %s m off the middle" % [order.map(func(d: float) -> String: return "%.1f" % d)])
	check(cut.is_empty(), "§8ям.6 no fall cuts the floor off the doors: %s" % [cut])
	check(stunned_fell == 1, "§8ям.6 an enemy that cannot walk off (stunned) falls with its section")
	check(walked_off == 1, "§8ям.6 the cracked section a telegraph: a walking enemy walks off it (%s)" % _walker_fate)
	# The hero: walking into a pit's edge he stops at it, never falls.
	var fallen_now: Array = capital.get(&"fallen")
	for n in fallen_now.size():
		if bool(fallen_now[n]):
			var rect: Rect2 = sections[n]
			var from := Vector2(rect.get_center().x, rect.position.y - 1.2)
			var at := arena.to_global(Vector3(from.x, 0.0, from.y))
			if player.body_blocked_at(at) or arena.over_pit(at, 0.5):
				continue
			var falls_before := _hero_falls
			place_player(at)
			hold(&"move_down")
			await game_seconds(1.2)
			release(&"move_down")
			await physics_frames(3)
			check(_hero_falls == falls_before and not arena.over_pit(player.global_position, 0.0), "§8ям.6 the hero walking into a pit: its edge a wall, no fall")
			break
	var stats: Dictionary = capital.get(&"counters") if capital.get(&"counters") is Dictionary else {}
	check(int(stats.get("sections", -1)) >= falls.size(), "§8ям.6 the record: the sections fallen %d (seen %d)" % [int(stats.get("sections", -1)), falls.size()])
	check(stats.has("fell") and stats.has("edge_damage"), "§8ям.6 the record: the enemies down, the damage at the edge: %s" % [stats.keys()])
	await finish()
	return true


var _watch: Array = []
var _walker_fate := "off"
var _walker_start := Vector2.ZERO
var _walker_last := Vector2.ZERO


## How far `at` is inside `rect` from its nearest edge (negative: outside).
static func _inside(rect: Rect2, at: Vector2) -> float:
	return minf(minf(at.x - rect.position.x, rect.end.x - at.x), minf(at.y - rect.position.y, rect.end.y - at.y))
var _hero_falls := 0


func _on_hero_fell(_from: Vector3) -> void:
	_hero_falls += 1


## The sections left standing not joined to a door's section (edge to edge), "" with none cut off.
func _cut_off(sections: Array, fallen_now: Array) -> String:
	var doors: Array[int] = []
	for n in sections.size():
		if bool(fallen_now[n]):
			continue
		for door in arena.get_doors():
			var entry := arena.to_local(door.get_entry_point())
			if (sections[n] as Rect2).grow(DOOR_KEEP).has_point(Vector2(entry.x, entry.z)):
				doors.append(n)
				break
	var reached: Dictionary = {}
	var queue: Array[int] = doors.duplicate()
	for n in doors:
		reached[n] = true
	while not queue.is_empty():
		var at: int = queue.pop_back()
		for m in sections.size():
			if reached.has(m) or bool(fallen_now[m]):
				continue
			if (sections[at] as Rect2).grow(0.05).intersects(sections[m] as Rect2):
				reached[m] = true
				queue.append(m)
	var off: Array[int] = []
	for n in sections.size():
		if not bool(fallen_now[n]) and not reached.has(n):
			off.append(n)
	return "" if off.is_empty() else str(off)


## The game, a tier's plan, decree/force: the first room `id` takes, the room quiet but its fight on (a creep
## standing in a far corner, the rest killed, no more waves); the decree, or null.
func _to_the_decree(id: StringName, run_seed: int, knobs: Dictionary = KNOBS) -> Object:
	await start_main(run_seed, knobs)
	no_hit_stop()
	keyboard_device()
	await physics_frames(5)
	if int(knobs.get(&"run/start_tier", 1.0)) >= 2 and int(director.run.room) == 0:
		await _up_the_stairs()
	if not Events.player_fell.is_connected(_on_hero_fell):
		Events.player_fell.connect(_on_hero_fell)
	for step in 5:
		if StringName(director.call(&"decree_id")) == id:
			break
		await clear_room()
		await physics_frames(8)
		var kind := &""
		for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS]:
			if kind == &"" and door_of(k) != null:
				kind = k
		if kind == &"" or not await walk_through(kind):
			break
		await physics_frames(3)
	check_eq(StringName(director.call(&"decree_id")), id, "control: %s in a fighting room (room %d)" % [id, int(director.run.room)])
	var decree: Object = director.call(&"decree")
	if decree == null:
		return null
	# The keeper on a section that never falls (by a door): a corner's falls first, and its death would clear
	# the room and end the decree.
	var until := clock.now + 3.0
	while (decree.get(&"sections") as Array).is_empty() and clock.now < until and not tree.paused:
		await physics_frames(1)
	var sections: Array = decree.get(&"sections")
	var can_fall: Array = decree.get(&"can_fall")
	for n in sections.size():
		if bool(can_fall[n]):
			continue
		var rect: Rect2 = sections[n]
		var at := arena.to_global(Vector3(rect.get_center().x, 0.0, rect.get_center().y))
		if not player.body_blocked_at(at) and not arena.over_pit(at, 0.6) and flat_distance(at, player.global_position) > 2.0:
			_keeper = spawn(&"creep", at)
			break
	check(_keeper != null, "control: a creep keeping the fight on, on a section that never falls")
	_room_widest = _widest_of_waves()
	waves.stop()
	for enemy in waves.get_enemies():
		if enemy != _keeper:
			kill(enemy)
	await physics_frames(5)
	return decree


## The widest body among the room's waves (WaveDef.expand / expand_elites), measured as the waves measure a way's
## width (WaveDirector._body_width: body_radius by the growth, an elite's x1.2).
func _widest_of_waves() -> float:
	var widest := 0.0
	for index in int(waves.wave_count):
		var wave: WaveDef = waves.wave_def(index)
		if wave == null:
			continue
		var scenes := wave.expand()
		var elites := wave.expand_elites()
		for n in scenes.size():
			var elite := n < elites.size() and elites[n]
			widest = maxf(widest, float(waves.call(&"_body_width", scenes[n], elite)))
	return widest


func finish() -> void:
	if Events.player_fell.is_connected(_on_hero_fell):
		Events.player_fell.disconnect(_on_hero_fell)
	await super.finish()
