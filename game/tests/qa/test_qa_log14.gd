## Acceptance, rules 8ж.6 (task 14, D-050): the run's record - each room's time and the
## tier's; how many enemies were killed, in all and by kind; the room of the first brute;
## the health at each room's entry and exit; how much «Нанорем» gave back, when taken.
##
## The code (game-developer2): RunLog's room - hp_enter, hp_exit, hp_max, kills_by_role
## {creep, shooter, brute, support, kamikaze, jumper, boss, elite_<role>, phantom},
## nanorem_healed (its time: duration_sec); the tier - kills_total, kills_by_role,
## first_brute_room, first_brute_sec, nanorem_healed (its time: time_sec);
## WaveDirector.enemy_spawned(enemy). Until the code holds "first_brute_room", PENDING.
extends "res://tests/qa/qa_base.gd"

const MARK := "\"first_brute_room\""
## The health the hero is set to in each fighting room: below «Нанорем»'s 30 %.
const LOW := 12.0
const FIGHTING: Array[StringName] = [&"skirmish", &"fight", &"horde", &"elite"]
const QUIET := {
	&"run/structure": 1.0, &"player/max_hp": 100.0, &"creep/damage": 0.0, &"brute/damage": 0.0,
	&"shooter/rivet_damage": 0.0, &"shooter/bottle_damage": 0.0, &"wave/spawn_telegraph": 0.0,
	&"env/count_max": 0.0, &"psychosis/bonus_max": 0.0,
}


func _tier() -> Dictionary:
	return (main.get(&"run_log") as RunLog).tier_snapshot()


## The kind a record counts `enemy` under: its role, elite_<role> for an elite, phantom.
static func _kind(enemy: Node) -> String:
	var role := String(enemy.get(&"role"))
	if bool(enemy.get(&"is_phantom")) if enemy.get(&"is_phantom") != null else false:
		return "phantom"
	if bool(enemy.get(&"is_elite")):
		return "elite_" + role
	return role


static func _sum(counts: Dictionary) -> int:
	var total := 0
	for key: Variant in counts:
		total += int(counts[key])
	return total


## 6: rooms walked with «Нанорем» taken and the hero low at each fighting room's entry:
## each room's record - its kills by kind as they died, its health at entry and exit as
## the hero had it, its time, what «Нанорем» gave back; the tier's - its kills in all and
## by kind as the rooms' sum, the room and the second of the first brute as he came.
func test_the_record_of_kills_health_the_first_brute_and_the_nanorem() -> bool:
	if not awaits_text(MARK, "rules 8zh.6: the run's record"):
		return true
	await start_main(14601, QUIET)
	no_hit_stop()
	director.run.upgrades[&"nanorem"] = 1
	var start := clock.now
	var known := {}
	var died := {}
	var first_brute := {}
	var watch := func() -> void:
		if not is_instance_valid(waves):
			return
		for enemy in waves.get_enemies():
			if not is_instance_valid(enemy) or known.has(enemy.get_instance_id()):
				continue
			known[enemy.get_instance_id()] = _kind(enemy)
			if enemy.get(&"role") == &"brute" and first_brute.is_empty():
				first_brute["room"] = int(director.run.room)
				first_brute["sec"] = clock.now - start
			var kind: String = known[enemy.get_instance_id()]
			var count := func(_hit: HitInfo) -> void:
				died[kind] = int(died.get(kind, 0)) + 1
			(enemy as Enemy).health.died.connect(count, CONNECT_ONE_SHOT)
	tree.physics_frame.connect(watch)
	var rooms_checked := 0
	var all_kills := {}
	for step in 6:
		await physics_frames(3)
		var info: Dictionary = director.call(&"room_info")
		var type: StringName = info.get("type", &"")
		var fighting := FIGHTING.has(type)
		died.clear()
		# His health as he came in (the record's), then low for «Нанорем» to work.
		var hp_enter := player.health.hp
		if fighting:
			player.health.hp = LOW
		if director.state == RunDirector.State.FIGHT:
			await clear_room(150.0)
		await physics_frames(3)
		var hp_exit := player.health.hp
		var room_number := int(director.run.room)
		var kills := died.duplicate()
		for kind: String in kills:
			all_kills[kind] = int(all_kills.get(kind, 0)) + int(kills[kind])
		var kind := _a_door()
		if kind == &"" or not await walk_through(kind):
			break
		await physics_frames(3)
		if not fighting:
			continue
		var rooms: Array = (main.get(&"run_log") as RunLog).snapshot().get("rooms", [])
		var record: Dictionary = {}
		for row: Dictionary in rooms:
			if int(row.get("room", -1)) == room_number:
				record = row
		check(not record.is_empty(), "control: the record of room %d" % room_number)
		if record.is_empty():
			continue
		rooms_checked += 1
		var label := "room %d (%s)" % [room_number, type]
		check_near(float(record.get("hp_enter", -1.0)), hp_enter, "§8ж.6 %s: the health at its entry" % label, 0.6)
		check_near(float(record.get("hp_exit", -1.0)), hp_exit, "§8ж.6 %s: the health at its exit" % label, 0.6)
		check_near(float(record.get("hp_max", -1.0)), player.health.max_hp, "§8ж.6 %s: the most health" % label, 0.01)
		var recorded: Dictionary = record.get("kills_by_role", {})
		for k: String in kills:
			check_eq(int(recorded.get(k, 0)), int(kills[k]), "§8ж.6 %s: %s killed" % [label, k])
		check_eq(_sum(recorded), _sum(kills), "§8ж.6 %s: the kills in all" % label)
		check(float(record.get("duration_sec", -1.0)) > 0.0, "§8ж.6 %s: its time" % label)
		# No harm in this walk: what came back between entry and exit is the nanorem's.
		check_near(float(record.get("nanorem_healed", -1.0)), hp_exit - LOW, "§8ж.6 %s: what «Нанорем» gave back (from %.0f to %.2f)" % [label, LOW, hp_exit], 0.6)
	tree.physics_frame.disconnect(watch)
	check(rooms_checked >= 3, "control: fighting rooms' records checked: %d" % rooms_checked)
	var tier := _tier()
	var tier_kills: Dictionary = tier.get("kills_by_role", {})
	check_eq(int(tier.get("kills_total", -1)), _sum(tier_kills), "§8ж.6 the tier: the kills in all, the sum by kind")
	for k: String in all_kills:
		check(int(tier_kills.get(k, 0)) >= int(all_kills[k]), "§8ж.6 the tier: %s killed - %d in the rooms walked, %d recorded" % [k, all_kills[k], tier_kills.get(k, 0)])
	check(float(tier.get("time_sec", -1.0)) > 0.0, "§8ж.6 the tier's time")
	check(float(tier.get("nanorem_healed", -1.0)) > 0.0, "§8ж.6 the tier: what «Нанорем» gave back")
	check(not first_brute.is_empty(), "control: a brute came in the rooms walked (§8ж.3: from the first fight)")
	if not first_brute.is_empty():
		check_eq(int(tier.get("first_brute_room", -1)), int(first_brute["room"]), "§8ж.6 the room of the first brute")
		check_near(float(tier.get("first_brute_sec", -1.0)), float(first_brute["sec"]), "§8ж.6 the second of the first brute", 1.0)
	await finish()
	return true


func _a_door() -> StringName:
	var names := (Door as Script).get_script_constant_map()
	for key: String in ["KIND_FIGHT", "KIND_NEXT", "KIND_STAIRS", "KIND_VENT", "KIND_FLATS", "KIND_REST"]:
		if names.has(key) and door_of(names[key]) != null:
			return names[key]
	return &""
