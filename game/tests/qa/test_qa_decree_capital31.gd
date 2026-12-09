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
const KNOBS := {
	&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0,
	&"wave/spawn_telegraph": 0.0, &"psychosis/bonus_max": 0.0, &"decree/force": 1.0, &"run/structure": 1.0,
}

var _keeper: Enemy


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
func _to_the_decree(id: StringName, run_seed: int) -> Object:
	await start_main(run_seed, KNOBS)
	no_hit_stop()
	keyboard_device()
	await physics_frames(5)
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
	waves.stop()
	for enemy in waves.get_enemies():
		if enemy != _keeper:
			kill(enemy)
	await physics_frames(5)
	return decree


func finish() -> void:
	if Events.player_fell.is_connected(_on_hero_fell):
		Events.player_fell.disconnect(_on_hero_fell)
	await super.finish()
