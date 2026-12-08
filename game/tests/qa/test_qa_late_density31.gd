## Acceptance, rules 8yal.6 (task 31, the author on build task-30: «врагов бы ещё чуть больше в конце, на
## мой вкус»): tier 2's fighting rooms after the first rest - their waves x t2/late_density 1.2; the
## red cap t2/red_max as it was. game-developer: the knob in run/tiers.gd (its marker), the creeps'
## places of a wave x1.2 as t2/density does (§8с.12: «врагов в волне»).
## Two walks of one seed through tier 2 to the Brigade - the knob at 1.0, then at its default - the
## fight's door first, as test_qa_enemies21 walks it; each fighting room's enemies (skirmish, fight,
## horde, elite) counted over all its waves (an elite by its role, the phantoms out):
##   - the knob's default 1.2 (F1);
##   - before the first rest (the middle one of the plan): as many at the default as at 1.0;
##   - after it: never fewer in a room, and all of them together more - between x1.05 and x1.32 of
##     1.0's (the creeps' places are most of a wave, each wave rounded);
##   - the red ones (the fused, the fixers, the presses) at the default within t2/red_max 3, or no
##     more than at 1.0 where the guarantee put more.
extends "res://tests/qa/qa_base.gd"

const MARK := "&\"t2/late_density\":"
const KNOB := &"t2/late_density"
const LATE := 1.2
const LOW := 1.05
const HIGH := 1.32
const RED_MAX := 3
const FIGHTING: Array[StringName] = [&"skirmish", &"fight", &"horde", &"elite"]
const RED: Array[StringName] = [&"fused", &"fixer"]
const KNOBS := {
	&"wave/spawn_telegraph": 0.0, &"player/max_hp": 100000.0, &"psychosis/bonus_max": 0.0,
	&"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0,
	&"run/structure": 1.0, &"run/tiers": 2.0, &"run/start_tier": 2.0,
}
const SEEDS: Array[int] = [31601, 31602]


func test_tier_2_s_late_rooms_have_more_enemies() -> bool:
	if not awaits_text(MARK, "rules 8ял.6: t2/late_density"):
		return true
	MetaStore.reach_tier(2)
	var problems: Array[String] = []
	var notes: Array[String] = []
	var late_any := false
	for run_seed: int in SEEDS:
		var plain := await _walk(run_seed, 1.0)
		var dense := await _walk(run_seed, -1.0)
		check_near(float(dense.get("default", -1.0)), LATE, "§8ял.6 t2/late_density's default 1.2 (seed %d)" % run_seed, 0.001)
		var rooms_1: Array = plain["rooms"]
		var rooms_d: Array = dense["rooms"]
		if rooms_1.size() != rooms_d.size():
			problems.append("seed %d: the walks differ - %d rooms at 1.0, %d at the default" % [run_seed, rooms_1.size(), rooms_d.size()])
			continue
		var late_1 := 0
		var late_d := 0
		for n in rooms_1.size():
			var a: Dictionary = rooms_1[n]
			var b: Dictionary = rooms_d[n]
			var tag := "seed %d room %d (%s)" % [run_seed, int(a["number"]), a["type"]]
			if a["type"] != b["type"] or int(a["number"]) != int(b["number"]):
				problems.append("%s: the walks differ here - %s %s" % [tag, b["number"], b["type"]])
				break
			if not FIGHTING.has(StringName(a["type"])) or bool(a["vents"]):
				continue
			notes.append("%s%s %d/%d" % [int(a["number"]), "L" if a["late"] else "", int(a["total"]), int(b["total"])])
			if bool(a["late"]):
				late_any = true
				late_1 += int(a["total"])
				late_d += int(b["total"])
				if int(b["total"]) < int(a["total"]):
					problems.append("%s after the rest: %d at the default, fewer than %d at 1.0" % [tag, int(b["total"]), int(a["total"])])
			elif int(b["total"]) != int(a["total"]):
				problems.append("%s before the rest: %d at the default, %d at 1.0" % [tag, int(b["total"]), int(a["total"])])
			var red := int(b["red"])
			if red > maxi(RED_MAX, int(a["red"])):
				problems.append("%s: red %d at the default (1.0: %d) over t2/red_max %d" % [tag, red, int(a["red"]), RED_MAX])
		if late_1 > 0:
			var ratio := float(late_d) / float(late_1)
			notes.append("seed %d after the rest %d -> %d (x%.2f)" % [run_seed, late_1, late_d, ratio])
			if ratio < LOW or ratio > HIGH:
				problems.append("seed %d: after the rest x%.2f (%d against %d), not about x1.2 (%.2f-%.2f)" % [run_seed, ratio, late_d, late_1, LOW, HIGH])
	check(late_any, "control: fighting rooms after the first rest walked")
	check(problems.is_empty(), "§8ял.6 tier 2's late rooms x1.2: %s" % [problems])
	print("NOTE §8ял.6 room total at 1.0/default (L after the rest): %s" % [notes])
	return true


## One walk of tier 2 of `run_seed` with the knob at `value` (its default when below 0), to the
## Brigade: {"default": the knob's value, "rooms": [{number, type, vents, late, total, red}]}.
func _walk(run_seed: int, value: float) -> Dictionary:
	var knobs := KNOBS.duplicate()
	if value >= 0.0:
		knobs[KNOB] = value
	await start_main(run_seed, knobs)
	no_hit_stop()
	await physics_frames(5)
	var out := {"default": -1.0, "rooms": []}
	if not await _up_the_stairs():
		check(false, "control: tier 2's room 1 (seed %d)" % run_seed)
		await finish()
		return out
	var rested := false
	for step in 14:
		await physics_frames(3)
		var info: Dictionary = director.room_info()
		var type := StringName(info.get("type", &""))
		if type in [&"boss", &"rest_boss"]:
			break
		# After the tier's first rest: walked through, or the plan's rest before this room (a fork's
		# other door may pass it by).
		rested = rested or type == TierPlan.REST
		for index in mini(int(director.run.room) - 1, director.run.tier.size()):
			rested = rested or director.run.tier.rooms[index]["type"] == TierPlan.REST
		var counted: Dictionary = {}
		var red: Dictionary = {}
		var until := clock.now + 150.0
		while director.state == RunDirector.State.FIGHT and clock.now < until:
			for enemy in waves.get_enemies():
				if not is_instance_valid(enemy) or not (enemy is Enemy) or Phantom.is_phantom(enemy):
					continue
				var role := StringName(enemy.get(&"role"))
				counted[enemy.get_instance_id()] = true
				if RED.has(role):
					red[enemy.get_instance_id()] = true
				if (enemy as Enemy).is_active():
					kill(enemy)
			await physics_frames(1)
		var presses := 0
		for node in tree.get_nodes_in_group(&"machine_presses"):
			if main.is_ancestor_of(node):
				presses += 1
		(out["rooms"] as Array).append({
			"number": int(director.run.room), "type": type, "vents": StringName(info.get("path", &"")) == &"vent",
			"late": rested, "total": counted.size(), "red": red.size() + presses,
		})
		await physics_frames(5)
		if int(director.state) == int(RunDirector.State.VICTORY):
			break
		var kind := &""
		for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_REST, Door.KIND_VENT]:
			if door_of(k) != null:
				kind = k
				break
		if kind == &"" or not await walk_through(kind):
			break
	# The knob's value as the game has it (read by its rooms by now).
	out["default"] = Tuning.f(KNOB, -1.0)
	await finish()
	return out


## From the basement's stairs to tier 2's room 1 (as test_qa_enemies21).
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
	while int(director.run.room) == 0 and clock.now < until:
		await physics_frames(1)
	await physics_frames(3)
	return int(director.run.room) == 1
