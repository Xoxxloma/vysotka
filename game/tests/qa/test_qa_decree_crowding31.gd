## Acceptance, rules 8yam.7 (task 31, «Уплотнение», from tier 1; game-developer's c0597cc; the lead's 65c1800):
##   - the room ~40 % smaller by area than the ordinary rooms of its own path and tier (small_* templates, 2-3 a
##     tier; tier 2's «Цех» its own t2_small_shop); enemies as many as in an ordinary room of this place;
##   - the moving in: in the fight, one by one, decree/crowding_extra 2-3 residents more (the tier's ordinary role:
##     creeps on tier 1, the Stakhanovites on tier 2), through the room's door ways only (never a vent or the
##     front) while it has any, the first after the first wave, decree/crowding_gap 6 s apart; with the waves over
##     and nobody in the room the next one comes at once; the entry announced as ever;
##   - the room held till they are all in and down; the record keeps how many moved in.
## By F1 (decree/force 2) in the tier's first fighting room, on a seed whose first room is off the vents (the vents
## have no decree, §8ям.1); three walks of the same room: plain (decree/force 0: the count of an ordinary room of
## the place), with a keeper (a creep standing in a corner till the last resident is sent: the room never empty,
## 6 s apart) and swept (each enemy down as it comes: the room empty, the next at once). Read by game-developer's
## names: the decree's `due` and `sent`, templates(), its counters' moved_in; the way of each by the entry's
## announcement (Events.entry_announced) in the frame it was sent.
extends "res://tests/qa/qa_base.gd"

const MARK := "&\"decree/crowding_gap\":"
const GAP := 6.0
const SHARE := Vector2(0.5, 0.7)
## «At once»: the next resident within this of the room left empty with the waves over.
const AT_ONCE := 1.0
## A resident comes out this near its announced way.
const NEAR_WAY := 2.5
const KNOBS := {
	&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"t2/enemy_dmg": 0.0, &"shooter/rivet_damage": 0.0,
	&"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0, &"psychosis/bonus_max": 0.0, &"run/structure": 1.0,
}
## [tier, the residents' role, the first seed tried].
const CASES: Array = [[1, &"creep", 30701], [2, &"shock", 30711]]
const SEEDS_TRIED := 8

## Entries announced: [{at, kind}] (Events.entry_announced), cleared each walk.
var _announced: Array = []


## By the rule's text: each tier's small rooms by their path, ~60 % of that path's ordinary pool on that tier.
func test_the_small_rooms_by_their_path_and_tier() -> bool:
	if not awaits_text(MARK, "rules 8ям.7: «Уплотнение»"):
		return true
	var decree := Decree.make(Decree.CROWDING)
	if decree == null:
		check(false, "control: the crowding's decree")
		return true
	for tier in [1, 2]:
		for path: StringName in [RoomTemplates.PATH_FLATS, RoomTemplates.PATH_STAIRS]:
			var small: Array[StringName] = decree.templates(path, tier)
			check(not small.is_empty(), "§8ям.7 tier %d %s: a small room of its own" % [tier, path])
			var mean := _mean_area(path, tier)
			for id: StringName in small:
				var layout := RoomTemplates.make(id)
				if layout == null:
					check(false, "§8ям.7 tier %d %s: %s made" % [tier, path, id])
					continue
				var share := layout.size.x * layout.size.y / maxf(mean, 0.01)
				check(share >= SHARE.x and share <= SHARE.y, "§8ям.7 tier %d %s: %s %.0f m² against its path's mean %.0f (x%.2f)" % [tier, path, id, layout.size.x * layout.size.y, mean, share])
	decree.free()
	return true


func test_the_crowding_room_moves_residents_in() -> bool:
	if not awaits_text(MARK, "rules 8ям.7: «Уплотнение»"):
		return true
	for case: Array in CASES:
		var tier: int = case[0]
		var role: StringName = case[1]
		var tag := "tier %d" % tier
		# A seed whose first fighting room is off the vents; its plain walk the ordinary room of the place.
		var plain := {}
		var run_seed := -1
		for n in SEEDS_TRIED:
			plain = await _walk_room(int(case[2]) + n, tier, false, false)
			if StringName(plain["path"]) != RoomTemplates.PATH_VENT and StringName(plain["path"]) != &"":
				run_seed = int(case[2]) + n
				break
		check(run_seed >= 0, "control: %s a seed with its first room off the vents (%d..%d)" % [tag, int(case[2]), int(case[2]) + SEEDS_TRIED - 1])
		if run_seed < 0:
			continue
		tag = "%s (%s, seed %d)" % [tag, plain["path"], run_seed]
		for keep: bool in [true, false]:
			var walk := await _walk_room(run_seed, tier, true, keep)
			var label := "%s %s" % [tag, "a keeper" if keep else "swept"]
			check_eq(StringName(walk["decree"]), &"crowding", "control: %s the crowding in the first fighting room" % label)
			if StringName(walk["decree"]) != &"crowding":
				continue
			# Its room: one of its small ones, ~60 % of its path's ordinary rooms of the tier by area.
			# The layout's id of a mirrored room ends «_mirrored» (§8а.8: another room for the tier).
			check((walk["small"] as Array).has(StringName(String(walk["template"]).trim_suffix("_mirrored"))), "§8ям.7 %s the room a small one of its path: %s (its %s)" % [label, walk["template"], walk["small"]])
			var mean := _mean_area(StringName(walk["path"]), tier)
			var share: float = float(walk["area"]) / maxf(mean, 0.01)
			check(share >= SHARE.x and share <= SHARE.y, "§8ям.7 %s the room ~40 %% smaller: %s %.0f m² against its path's mean %.0f (x%.2f)" % [label, walk["template"], float(walk["area"]), mean, share])
			# The residents: 2-3, all sent and all in, each through a door way, the tier's ordinary role.
			var due := int(walk["due"])
			var sends: Array = walk["sends"]
			check(due >= 2 and due <= 3, "§8ям.7 %s 2-3 residents to move in: %d" % [label, due])
			check_eq(sends.size(), due, "§8ям.7 %s each one sent" % label)
			var arrived := 0
			for one: Dictionary in sends:
				if float(one["in"]) >= 0.0:
					arrived += 1
					check_eq(StringName(one["role"]), role, "§8ям.7 %s a resident the tier's ordinary role" % label)
				if bool(walk["door_ways"]) and StringName(one["kind"]) != &"?":
					check_eq(StringName(one["kind"]), EntryPoint.KIND_DOOR, "§8ям.7 %s a resident through a door way (sent at %.2f s)" % [label, float(one["at"])])
			check_eq(arrived, sends.size(), "§8ям.7 %s each one sent comes in (seen within %.1f s at its way)" % [label, _window()])
			if not sends.is_empty():
				check(float(walk["wave2"]) >= 0.0 and float(sends[0]["at"]) >= float(walk["wave2"]) - 0.05, "§8ям.7 %s the first after the first wave: at %.2f s, the second wave at %.2f s" % [label, float(sends[0]["at"]), float(walk["wave2"])])
			if keep:
				# Somebody always in the room: 6 s apart.
				for n in range(1, sends.size()):
					check_near(float(sends[n]["at"]) - float(sends[n - 1]["at"]), GAP, "§8ям.7 %s the next 6 s after (%d)" % [label, n + 1], 0.1)
			else:
				# The waves over and nobody in: the next at once.
				for wait: float in walk["empty_waits"]:
					check(wait <= AT_ONCE, "§8ям.7 %s the room empty, the waves over: the next at once - %.2f s" % [label, wait])
			# As many enemies as an ordinary room of the place, the residents besides.
			check_eq(int(walk["total"]) - arrived, int(plain["total"]), "§8ям.7 %s enemies as in an ordinary room of the place (%d with the decree less %d residents in)" % [label, int(walk["total"]), arrived])
			# Held: cleared only after the last one came in (each down as it came).
			var last_in := -1.0
			for one: Dictionary in sends:
				last_in = maxf(last_in, float(one["in"]))
			check(float(walk["cleared_at"]) >= 0.0 and float(walk["cleared_at"]) >= last_in and arrived == due, "§8ям.7 %s the room held till the residents were in and down: cleared at %.2f s, the last in at %.2f s (%d of %d in)" % [label, float(walk["cleared_at"]), last_in, arrived, due])
			check_eq(int(walk["moved_in"]), arrived, "§8ям.7 %s the record: moved_in the residents that came in" % label)
	return true


## The mean floor of `path`'s ordinary pool on `tier`.
func _mean_area(path: StringName, tier: int) -> float:
	var sum := 0.0
	var count := 0
	for id in TierPlan.pool(path, tier):
		var layout := RoomTemplates.make(id)
		if layout != null:
			sum += layout.size.x * layout.size.y
			count += 1
	return sum / float(count) if count > 0 else 0.0


## How long after its sending a resident may come out of its way: the entry's warning, a queue at the way.
func _window() -> float:
	var warning := game_knob(&"wave/entry_warning")
	return (1.0 if is_nan(warning) else warning) + 1.0


func _on_announced(at: Vector3, kind: StringName) -> void:
	_announced.append({"at": at, "kind": kind})


## The first fighting room of `tier` of `run_seed` (crowded: decree/force 2), its waves let come, each enemy
## killed as it comes (keep: a creep standing in a corner till the last resident is sent): {path, decree,
## template, small (the decree's templates for the path), area, due, total (the keeper not counted), wave2 (s
## from the room's start), sends [{at, kind (of its way, "?" unknown), role, in (s, -1 never seen)}],
## door_ways, empty_waits (s from the room left empty with the waves over to a send), cleared_at, moved_in}.
func _walk_room(run_seed: int, tier: int, crowded: bool, keep: bool) -> Dictionary:
	var knobs := KNOBS.duplicate()
	knobs[&"decree/force"] = float(Decree.ORDER.find(Decree.CROWDING) + 1) if crowded else 0.0
	if tier >= 2:
		MetaStore.reach_tier(2)
		knobs.merge({&"run/tiers": 2.0, &"run/start_tier": 2.0}, true)
	await start_main(run_seed, knobs)
	no_hit_stop()
	await physics_frames(5)
	if int(director.run.room) == 0:
		await _up_the_stairs()
	var out := {"path": StringName(director.run.path) if director.run != null else &"", "decree": StringName(director.call(&"decree_id")),
		"template": String(arena.layout.id), "small": [], "area": arena.layout.size.x * arena.layout.size.y, "due": -1,
		"total": 0, "wave2": -1.0, "sends": [], "door_ways": false, "empty_waits": [], "cleared_at": -1.0, "moved_in": -1}
	if not crowded and StringName(out["path"]) == RoomTemplates.PATH_VENT:
		await finish()
		return out
	for entry: Dictionary in arena.entry_points():
		if StringName(entry.get("kind", &"")) == EntryPoint.KIND_DOOR:
			out["door_ways"] = true
	var decree: Object = director.call(&"decree")
	if decree != null:
		out["due"] = int(decree.get(&"due"))
		out["small"] = Array(decree.call(&"templates", StringName(out["path"]), tier))
	var keeper: Variant = null
	if keep:
		var size: Vector2 = arena.layout.size
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var at := arena.to_global(Vector3(corner.x * (size.x / 2.0 - 1.5), 0.0, corner.y * (size.y / 2.0 - 1.5)))
			if not player.body_blocked_at(at) and not arena.over_pit(at, 0.6):
				keeper = spawn(&"creep", at)
				break
		check(keeper != null, "control: a keeper standing in a corner (seed %d)" % run_seed)
	var keeper_id: int = (keeper as Node).get_instance_id() if keeper != null else 0
	_announced.clear()
	if not Events.entry_announced.is_connected(_on_announced):
		Events.entry_announced.connect(_on_announced)
	var started := clock.now
	var seen: Dictionary = {}
	var waiting: Array = []
	var last_sent := int(decree.get(&"sent")) if decree != null else 0
	var empty_since := -1.0
	var until := clock.now + 120.0
	var frames := 0
	while director.state == RunDirector.State.FIGHT and clock.now < until and frames < 120 * 60 * 2 and not tree.paused:
		var heard := _announced.size()
		var wave_was := int(waves.wave_index)
		await physics_frames(1)
		frames += 1
		var now := clock.now - started
		if float(out["wave2"]) < 0.0 and int(waves.wave_index) >= 1:
			out["wave2"] = now
		if decree != null and is_instance_valid(decree):
			var sent := int(decree.get(&"sent"))
			while last_sent < sent:
				last_sent += 1
				# Its way: the one entry announced in this frame (none other came with a wave's start).
				var kind := &"?"
				var way_at := Vector3(INF, 0.0, INF)
				if _announced.size() - heard == 1 and int(waves.wave_index) == wave_was:
					kind = StringName(_announced[heard]["kind"])
					way_at = _announced[heard]["at"]
				var one := {"at": now, "kind": kind, "role": &"", "in": -1.0, "way": way_at}
				(out["sends"] as Array).append(one)
				waiting.append(one)
				if empty_since >= 0.0:
					(out["empty_waits"] as Array).append(clock.now - empty_since)
					empty_since = -1.0
		# Nobody in the room (the keeper aside), none on the way in, the waves over.
		var alive := waves.alive_count() - (1 if keeper != null and is_instance_valid(keeper) else 0)
		if int(waves.wave_index) >= int(waves.wave_count) - 1 and alive <= 0 and waves.pending_count() == 0:
			if empty_since < 0.0:
				empty_since = clock.now
		else:
			empty_since = -1.0
		for enemy in waves.get_enemies():
			if not is_instance_valid(enemy) or not (enemy is Enemy) or Phantom.is_phantom(enemy):
				continue
			var id := enemy.get_instance_id()
			if seen.has(id) or id == keeper_id:
				continue
			seen[id] = true
			# A resident: the first new one out near its way within the window of its sending.
			for one: Dictionary in waiting:
				if float(one["in"]) < 0.0 and now - float(one["at"]) <= _window() + 0.05:
					var way: Vector3 = one["way"]
					if StringName(one["kind"]) == &"?" or flat_distance(way, enemy.global_position) <= NEAR_WAY:
						one["in"] = now
						one["role"] = StringName(enemy.get(&"role"))
						break
		# The keeper stands till the last resident is sent; the rest down as they come.
		if keeper != null and is_instance_valid(keeper) and decree != null and is_instance_valid(decree) and int(decree.get(&"sent")) >= int(out["due"]):
			kill(keeper as Node3D)
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and enemy is Enemy and (enemy as Enemy).is_active() and enemy.get_instance_id() != keeper_id:
				kill(enemy)
	if director.state != RunDirector.State.FIGHT:
		out["cleared_at"] = clock.now - started
	out["total"] = seen.size()
	if Events.entry_announced.is_connected(_on_announced):
		Events.entry_announced.disconnect(_on_announced)
	if decree != null and is_instance_valid(decree):
		var stats: Dictionary = decree.get(&"counters") if decree.get(&"counters") is Dictionary else {}
		out["moved_in"] = int(stats.get("moved_in", -1))
	elif crowded:
		var record: Array = (main.get(&"run_log") as RunLog).snapshot().get("rooms", [])
		if not record.is_empty():
			out["moved_in"] = int(((record[-1] as Dictionary).get("decree_stats", {}) as Dictionary).get("moved_in", -1))
	await finish()
	return out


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
