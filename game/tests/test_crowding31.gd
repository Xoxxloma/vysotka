## Rules §8ям.7: «Уплотнение». Its room a small one - small_kitchen on the flats' path,
## small_landing on the stairs'; on tier 2 as the workshops, «Склад» the kitchen
## and «Цех» small_shop - about 40 % less floor than the ordinary rooms of its
## path on its tier, a fight room as any (the shaft, 4-6 ways in, spawns free
## and reaching the hero, the same every run); the enemies as the place's; 2-3
## tenants moved in through the room's doors, the first as the second wave
## comes, then every 6 s - at once when the waves are over and the room empty;
## each comes in (also when sent after the waves' clear)
## and the room clears once they are in and down.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const CROWDING := preload("res://run/decrees/crowding.gd")
const SOURCE := &"test_crowding31"

var _scene: Node
var _director: RunDirector


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	_director = null
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func test_the_numbers_and_the_places() -> bool:
	check_near(CROWDING.TUNING_OWN[&"decree/crowding_extra"], 3.0, "§8ям.7 2-3 moved in (the most 3)")
	check_near(CROWDING.TUNING_OWN[&"decree/crowding_gap"], 6.0, "§8ям.7 every 6 s")
	check_near(CROWDING.TUNING_OWN[&"decree/crowding_burst"], 1.0, "§8ям.7 (31.12d, question 48) the crush by default")
	check(Decree.exists(&"crowding"), "its script there")
	var decree := Decree.make(&"crowding")
	check_eq(decree.templates(RoomTemplates.PATH_FLATS, 1), [&"small_kitchen"] as Array[StringName], "the flats: the small kitchen")
	check_eq(decree.templates(RoomTemplates.PATH_STAIRS, 1), [&"small_landing"] as Array[StringName], "the stairs: the small landing")
	check_eq(decree.templates(RoomTemplates.PATH_FLATS, 2), [&"t2_small_kitchen"] as Array[StringName], "tier 2's «Склад»: the kitchen as the workshops")
	check_eq(decree.templates(RoomTemplates.PATH_STAIRS, 2), [&"t2_small_shop"] as Array[StringName], "65c1800 tier 2's «Цех»: the small shop (the landing no smaller than its halls)")
	check(decree.templates(RoomTemplates.PATH_VENT, 1).is_empty() and decree.templates(RoomTemplates.PATH_VENT, 2).is_empty(), "no decree's place in the vents")
	decree.free()
	for path: StringName in [RoomTemplates.PATH_FLATS, RoomTemplates.PATH_STAIRS, RoomTemplates.PATH_VENT]:
		for tier in [1, 2]:
			for id: StringName in RoomTemplates.tier_pool(path, tier):
				check(not String(id).contains("small_"), "no path's pool has a small room: %s" % id)
	return true


## About 40 % less floor than the ordinary rooms of its path on its tier (their
## mean; 65c1800: tier 2's «Цех» 395 m² - the landing's 390 was none smaller).
func test_the_small_rooms_are_small() -> bool:
	for tier in [1, 2]:
		for path: StringName in [RoomTemplates.PATH_FLATS, RoomTemplates.PATH_STAIRS, RoomTemplates.PATH_VENT]:
			var places := RoomTemplates.SmallRooms.places(path, tier)
			if path == RoomTemplates.PATH_VENT:
				check(places.is_empty(), "tier %d: no small room in the vents" % tier)
				continue
			check(not places.is_empty(), "tier %d %s: its small room" % [tier, path])
			var ordinary := 0.0
			var pool := RoomTemplates.tier_pool(path, tier)
			for id: StringName in pool:
				var size := RoomTemplates.make(id).size
				ordinary += size.x * size.y
			ordinary /= float(pool.size())
			for id: StringName in places:
				var size := RoomTemplates.make(id).size
				var share := size.x * size.y / ordinary
				check(share >= 0.5 and share <= 0.7, "§8ям.7 tier %d %s: %.0f m² of the path's %.0f (%.2f)" % [tier, id, size.x * size.y, ordinary, share])
	return true


## A fight room as any, plain and mirrored, tier 1 and as the workshops.
func test_each_small_room_a_fight_room() -> bool:
	for id: StringName in RoomTemplates.SmallRooms.IDS:
		check(RoomTemplates.IDS.has(id) and RoomForms.FIGHT_IDS.has(id), "%s among the templates and the fight rooms" % id)
		for made: StringName in [id, StringName(PlaceKit.T2_PREFIX + String(id))]:
			for mirrored: bool in [false, true]:
				var label := "%s%s" % [made, " mirrored" if mirrored else ""]
				var layout := RoomTemplates.make(made, mirrored, AssemblyPicks.new(), 31012)
				check(layout.has_shaft(), "%s: the lift shaft" % label)
				check(layout.entry_points.size() >= 4 and layout.entry_points.size() <= 6, "%s: 4-6 ways in: %d" % [label, layout.entry_points.size()])
				check(layout.doors.size() >= 2, "%s: its doors out: %d" % [label, layout.doors.size()])
				check(layout.entry_kinds.has(RoomLayout.ENTRY_DOOR), "65c1800 %s: door ways for the tenants" % label)
				var nav := RoomNav.new(layout)
				for spawn in layout.enemy_spawns:
					check(layout.is_free(spawn, 0.7), "%s: the spawn %s free" % [label, spawn])
					check(not nav.find_path(Vector3(spawn.x, 0.0, spawn.y), Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y)).is_empty(), "%s: the spawn %s reaches the hero" % [label, spawn])
				var again := RoomTemplates.make(made, mirrored, AssemblyPicks.new(), 31012)
				check(again.obstacles == layout.obstacles and again.entry_points == layout.entry_points, "%s: the same every run" % label)
	return true


## In a run: the decree's room the small one; the tenants come 2-3, the first
## as the second wave comes, then 6 s apart; the room clears after them.
func test_in_a_run_the_tenants_come() -> bool:
	# 31.12d: the trickle (one at a time, 6 s apart) is decree/crowding_burst 0.
	_knob(&"decree/crowding_burst", 0.0)
	var decree := await _crowded_room()
	if decree == null:
		return true
	var layout: RoomLayout = (_scene.get(&"arena") as Arena).layout
	# §8а.8: a mirrored room is another room for the tier - its id ends «_mirrored».
	check_eq(String(layout.id).trim_suffix("_mirrored"), "small_kitchen", "§8ям.7 the small room of the flats")
	var due := int(decree.get(&"due"))
	check(due >= 2 and due <= 3, "§8ям.7 2-3 to move in: %d" % due)
	var waves := _director.ctx.waves as WaveDirector
	# The first wave down: the second comes, the first tenant with it.
	await _kill_wave(waves, 0)
	var waited := 0
	while int(decree.get(&"sent")) < 1 and waited < 120:
		await physics_frames(1)
		waited += 1
	check(int(decree.get(&"sent")) == 1 and waves.wave_index >= 1, "§8ям.7 the first as the second wave comes (%d frames)" % waited)
	var clock := 0.0
	while int(decree.get(&"sent")) < 2 and clock < 8.0:
		await physics_frames(1)
		clock += 1.0 / 60.0
	check_near(clock, 6.0, "§8ям.7 the next 6 s after", 0.15)
	# Everyone down, again and again: the room clears once the tenants are in and down.
	var cleared_with := -1
	for i in 900:
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and (enemy as Enemy).health != null and not (enemy as Enemy).health.is_dead():
				(enemy as Enemy).health.apply_hit(HitInfo.make(99999.0, HitInfo.KIND_AREA))
		await physics_frames(2)
		if _director.state != RunDirector.State.FIGHT:
			cleared_with = int(decree.get(&"sent")) if is_instance_valid(decree) else int(decree.counters.get("moved_in", -1.0))
			break
	check_eq(cleared_with, due, "§8ям.7 the room cleared once all %d were in (and down)" % due)
	return true


## 31.12b (QA on 4fa7801: the tenants sent after the waves' clear never came
## in - 12 enemies of the table's 11 and 3 sent): everyone killed as he comes,
## the room empty again and again - each tenant comes in, by a door way of the
## room (65c1800), and the room clears only after the last one is down.
func test_killed_as_they_come_each_tenant_comes_in_by_a_door() -> bool:
	_knob(&"decree/crowding_burst", 0.0)
	var decree := await _crowded_room()
	if decree == null:
		return true
	var due := int(decree.get(&"due"))
	var waves := _director.ctx.waves as WaveDirector
	var table := 0
	for index in waves.wave_count:
		table += waves.wave_def(index).enemy_count()
	var spawned: Array[int] = [0]
	var on_spawn := func(_enemy: Node3D) -> void: spawned[0] += 1
	waves.enemy_spawned.connect(on_spawn)
	# The ways lit, each with the tenants sent before it: crowding's send_in lights
	# its way before it counts the one sent - the last lit with k sent is the k+1-th's.
	var lit: Array = []
	var on_lit := func(_at: Vector3, kind: StringName) -> void: lit.append([int(decree.get(&"sent")), kind])
	Events.entry_announced.connect(on_lit)
	var cleared := false
	var cleared_after := -1
	for i in 2400:
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and (enemy as Enemy).health != null and not (enemy as Enemy).health.is_dead() and (enemy as Enemy).is_active():
				(enemy as Enemy).health.apply_hit(HitInfo.make(99999.0, HitInfo.KIND_AREA))
		await physics_frames(2)
		if _director.state != RunDirector.State.FIGHT:
			cleared = true
			cleared_after = int(decree.get(&"sent")) if is_instance_valid(decree) else -1
			break
	waves.enemy_spawned.disconnect(on_spawn)
	Events.entry_announced.disconnect(on_lit)
	check(cleared, "control: the room cleared")
	check_eq(cleared_after, due, "§8ям.7 cleared with all %d sent" % due)
	check_eq(spawned[0], table + due, "31.12b each tenant came in: %d of the table's %d and %d tenants" % [spawned[0], table, due])
	for k in due:
		var kind: StringName = &""
		for row: Array in lit:
			if int(row[0]) == k:
				kind = row[1]
		check_eq(kind, RoomLayout.ENTRY_DOOR, "65c1800 tenant %d by a door way" % (k + 1))
	return true


## 31.12d (question 48): the crush - by default every tenant at once as the
## second wave comes, all by one door of the room, one after another; the room
## clears only once they are in and down.
func test_the_crush_all_at_once_by_one_door() -> bool:
	var decree := await _crowded_room()
	if decree == null:
		return true
	var due := int(decree.get(&"due"))
	var waves := _director.ctx.waves as WaveDirector
	await _kill_wave(waves, 0)
	var waited := 0
	while int(decree.get(&"sent")) < due and waited < 120:
		await physics_frames(1)
		waited += 1
	check_eq(int(decree.get(&"sent")), due, "§8ям.7 all %d at once as the second wave comes" % due)
	check(waves.wave_index >= 1, "control: the second wave")
	var ways: Array[int] = decree.get(&"last_ways")
	check_eq(ways.size(), 1, "§8ям.7 all by one way: %s" % [ways])
	var all_ways: Array[Dictionary] = (_scene.get(&"arena") as Arena).entry_points()
	if ways.size() == 1:
		check_eq(StringName(all_ways[ways[0]].get("kind", &"")), RoomLayout.ENTRY_DOOR, "a door way")
	check(waves.pending_count() >= due, "control: they are on their way: %d" % waves.pending_count())
	check_eq(int(decree.counters.get("moved_in", -1.0)), due, "its record: moved_in %d" % due)
	var cleared := false
	for i in 900:
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and (enemy as Enemy).health != null and not (enemy as Enemy).health.is_dead():
				(enemy as Enemy).health.apply_hit(HitInfo.make(99999.0, HitInfo.KIND_AREA))
		await physics_frames(2)
		if _director.state != RunDirector.State.FIGHT:
			cleared = true
			break
	check(cleared, "control: the room cleared")
	check_eq(waves.pending_count(), 0, "none of them left on the way")
	return true


## §8ям.7 with §8ж.1-2: the ambush is one wave - no second for the tenants to come with; they crush in where the
## second would have come, once 60 % of the ambush is down (`tier/wave_next_share`), all of them by one door.
func test_in_the_ambush_they_come_at_its_share_killed() -> bool:
	var decree := await _crowded_room(true)
	if decree == null:
		return true
	var waves := _director.ctx.waves as WaveDirector
	check_eq(waves.wave_count, 1, "control: the ambush one wave")
	var crowding := decree as CROWDING
	var due := crowding.due
	# All of the ambush in first (it comes out of its ways one after another).
	var waited := 0
	while waves.pending_count() > 0 and waited < 600:
		await physics_frames(1)
		waited += 1
	var size := waves.wave_size()
	check(size >= 5 and waves.pending_count() == 0, "control: the ambush in: %d (%d frames)" % [size, waited])
	var share := 1.0 - TierPlan.tuned(&"tier/wave_next_share")
	# One killed at a time: how many were down when they were sent.
	var kills := 0
	var sent_after := -1
	for i in 600:
		if crowding.sent > 0:
			sent_after = kills
			break
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and (enemy as Enemy).health != null and not (enemy as Enemy).health.is_dead() and (enemy as Enemy).is_active():
				(enemy as Enemy).health.apply_hit(HitInfo.make(99999.0, HitInfo.KIND_AREA))
				kills += 1
				break
		await physics_frames(3)
	var want := size - floori(share * size + 0.0001)
	check_eq(sent_after, want, "§8ям.7 the tenants once %d of the ambush's %d are down (60 %% of it killed)" % [want, size])
	check_eq(crowding.sent, due, "§8ям.7 all %d at once" % due)
	var ways: Array[int] = crowding.last_ways
	check_eq(ways.size(), 1, "§8ям.7 all by one way: %s" % [ways])
	return true


## §8ям.7 with §8ж.2: nothing of the ambush killed - the tenants come where its second wave would, at its
## timeout (`tier/wave_timeout`); the room clears once they are in and down.
func test_in_the_ambush_they_come_at_its_timeout() -> bool:
	_knob(&"brute/damage", 0.0)
	_knob(&"shooter/rivet_damage", 0.0)
	_knob(&"shooter/bottle_damage", 0.0)
	var decree := await _crowded_room(true)
	if decree == null:
		return true
	var waves := _director.ctx.waves as WaveDirector
	check_eq(waves.wave_count, 1, "control: the ambush one wave")
	var crowding := decree as CROWDING
	var due := crowding.due
	var clock := 3.0 / 60.0
	while crowding.sent == 0 and clock < 30.0:
		await physics_frames(1)
		clock += 1.0 / 60.0
	check_near(clock, TierPlan.tuned(&"tier/wave_timeout"), "§8ям.7 nothing killed: all %d at the ambush's timeout" % due, 0.1)
	check_eq(crowding.sent, due, "§8ям.7 all at once")
	var cleared := false
	for i in 900:
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and (enemy as Enemy).health != null and not (enemy as Enemy).health.is_dead():
				(enemy as Enemy).health.apply_hit(HitInfo.make(99999.0, HitInfo.KIND_AREA))
		await physics_frames(2)
		if _director.state != RunDirector.State.FIGHT:
			cleared = true
			break
	check(cleared, "control: the room cleared")
	check_eq(waves.pending_count(), 0, "none of them left on the way")
	var moved: float = crowding.counters.get("moved_in", -1.0)
	check_eq(roundi(moved), due, "its record: moved_in %d" % due)
	return true


## A run's ordinary fighting room on the flats' path of tier 1, «Уплотнение»
## forced (F1): a room of two waves and more, or (`ambush`) a skirmish - the ambush of one wave (§8ж.1);
## its decree, null with none.
func _crowded_room(ambush: bool = false) -> Decree:
	_knob(&"run/tiers", 1.0)
	_knob(&"player/max_hp", 5000.0)
	_knob(&"creep/damage", 0.0)
	# The kills' hit-stops would slow the game's clock against the frames counted.
	_knob(&"feel/hit_stop_scale", 1.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 31012)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	# §8н.7, §8як.10: a new game's intro comic over the shelter first - skipped as the player skips it.
	await RunSteps.past_the_intro(_director)
	_director.run.path = RoomTemplates.PATH_FLATS
	var room := 0
	for index in _director.plan().size():
		var type := _director.plan().type_of(index + 1)
		if Decree.fits(type) and index + 1 >= 2 and (type == Tiers.SKIRMISH) == ambush:
			room = index + 1
			break
	check(room > 0, "control: an ordinary fighting room (%s)" % ("the ambush" if ambush else "of two waves and more"))
	_knob(&"decree/force", float(Decree.in_order().find(&"crowding") + 1))
	_director.run.room = room
	_director.start_room()
	await physics_frames(3)
	var decree := _director.decree()
	check(decree != null and decree.id == &"crowding", "control: its decree")
	return decree


func _kill_wave(waves: WaveDirector, index: int) -> void:
	for i in 300:
		if waves.wave_index > index:
			return
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and (enemy as Enemy).health != null and not (enemy as Enemy).health.is_dead() and (enemy as Enemy).is_active():
				(enemy as Enemy).health.apply_hit(HitInfo.make(99999.0, HitInfo.KIND_AREA))
		await physics_frames(2)
