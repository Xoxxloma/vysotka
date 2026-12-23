## Acceptance, rules §8a.9 «Награды»: scrap or nothing after a skirmish, a choice of two (three on the stairs) after
## a fight and the horde, one taken - the others go; scrap never in a choice, «-psychosis» from 30 psychosis, caps
## for a run (drum cooldown >= 4 s, fists <= +30 %); the paths' factors (§8a.6). PENDING until `reward/heal` is in.
extends "res://tests/qa/qa_base.gd"

const HEAL := &"heal"
const SCRAP := &"scrap"
const MAX_HP := &"max_hp"
const PUNCH := &"punch"
const PSYCHOSIS := &"psychosis"
const DRUM := &"drum_cooldown"
const CHOICES: Array[StringName] = [HEAL, MAX_HP, PUNCH, PSYCHOSIS, DRUM]

var taken: Array = []


## §8ян.7: the catalog's numbers and lines are at power 1 (`upgrade/power` 1; the game's x1.5, the lines by
## the knob) - the test of the catalog's; the power itself - test_upgrade_power33, test_qa_power33.
## §8яс.14: step 1 (`upgrade/styles_step` 1; the game's is 2) - the test of step 1's caps, pool or chambers
## (§8яс.10: step 2 has no caps, its own cards and augments).
## §8а.9's rewards are run/rewards 0's: at the default §8б replaces them (§8а) - this file checks them.
func pinned() -> Dictionary:
	return super().merged({&"upgrade/power": 1.0}).merged({&"upgrade/styles_step": 1.0}).merged({&"run/rewards": 0.0})


func _on_taken(kind: StringName, amount: float) -> void:
	taken.append([kind, amount])


static func global_script(name: StringName) -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == name:
			return load(entry["path"])
	return null


func test_the_numbers_and_who_gives_what() -> bool:
	var rewards := global_script(&"TierRewards")
	await start_main(6401)
	for key: StringName in [&"reward/heal", &"reward/scrap", &"reward/max_hp", &"reward/punch", &"reward/psychosis", &"reward/drum_cooldown", &"reward/module_scrap", &"path/stairs_scrap", &"path/vent_rewards"]:
		check(Tuning.has_key(key), "§8a.9 `%s` registered (its number: qa_base.RULES)" % key)
	await finish()
	var plan := global_script(&"TierPlan")
	var plan_names: Dictionary = plan.get_script_constant_map() if plan != null else {}
	var stairs: StringName = plan_names.get("STAIRS", &"stairs")
	var vent: StringName = plan_names.get("VENT", &"vent")
	var flats: StringName = plan_names.get("FLATS", &"flats")
	# How many to choose from, by the room's type and path.
	for row: Array in [[&"fight", flats, 2], [&"horde", vent, 2], [&"fight", stairs, 3], [&"horde", stairs, 3], [&"skirmish", flats, 2], [&"skirmish", stairs, 0], [&"skirmish", vent, 0], [&"elite", stairs, 0], [&"elite", flats, 0]]:
		check_eq(int(rewards.call(&"choice_size", row[0], row[1])), row[2], "§8a.9 after a %s on the %s path, %d to choose from" % [row[0], row[1], row[2]])
	# A skirmish pays scrap or nothing, half and half (400 draws: 200, sd 10).
	var rng := RandomNumberGenerator.new()
	rng.seed = 6402
	var pays := 0
	for i in 400:
		if bool(rewards.call(&"skirmish_pays", rng)):
			pays += 1
	check(pays >= 170 and pays <= 230, "§8a.9 a skirmish pays scrap half the time: %d of 400" % pays)
	# What a choice holds.
	var full: Array = rewards.call(&"candidates", 40.0, 0.0, 0.0, 6.0)
	check(not full.has(SCRAP), "§8a.9 scrap is never in a choice: %s" % [full])
	check(full.has(PSYCHOSIS), "§8a.9 «-psychosis» is offered at 40 psychosis: %s" % [full])
	check(not (rewards.call(&"candidates", 29.0, 0.0, 0.0, 6.0) as Array).has(PSYCHOSIS), "§8a.9 and not at 29")
	check((rewards.call(&"candidates", 30.0, 0.0, 0.0, 6.0) as Array).has(PSYCHOSIS), "§8a.9 but at 30")
	# The caps: offered while there is room, and what is given never passes them.
	check(not (rewards.call(&"candidates", 0.0, 0.3, 0.0, 6.0) as Array).has(PUNCH), "§8a.9 the fists' cap: no more at +30 %")
	check_near(float(rewards.call(&"punch_after", 0.25, 0.1)), 0.3, "§8a.9 +10 % on +25 % gives +30 %, not 35")
	check(not (rewards.call(&"candidates", 0.0, 0.0, 1.0 / 3.0, 6.0) as Array).has(DRUM), "§8a.9 the drum's cap: no more at 4 s (6 s cut by a third)")
	var cut := float(rewards.call(&"drum_cut_after", 0.3, 0.1, 6.0))
	check_near(6.0 * (1.0 - cut), 4.0, "§8a.9 -10 %% on 4.2 s stops at 4 s, not 3.6", 0.001)
	for i in 50:
		var drawn: Array = rewards.call(&"draw", full, 3, rng)
		var distinct: Dictionary = {}
		for kind in drawn:
			distinct[kind] = true
		check(drawn.size() == 3 and distinct.size() == 3, "§8a.9 the items of a choice always different: %s" % [drawn])
	# The paths: scrap x1.5 on the stairs, the numbers x0.7 in the vents.
	check_near(float(rewards.call(&"amount", SCRAP, stairs)), 15.0, "§8a.6 a skirmish's scrap on the stairs x1.5 (15)")
	check_near(float(rewards.call(&"amount", SCRAP, flats)), 10.0, "§8a.9 and 10 elsewhere")
	check_near(float(rewards.call(&"amount", HEAL, vent)), 21.0, "§8a.6 the vents: heal x0.7 (21)")
	check_near(float(rewards.call(&"amount", MAX_HP, vent)), 10.5, "§8a.6 the vents: max health x0.7 (10.5)")
	check_near(float(rewards.call(&"amount", HEAL, flats)), 30.0, "§8a.9 heal +30 on the flats")
	return true


## The real thing: a run of the tier to its first cleared fight or horde - its
## items lie in the room, all different, no scrap; one taken, the others go; what
## it gives is what the rules say.
func test_a_cleared_fight_lays_a_choice_and_one_taken_ends_it() -> bool:
	await start_main(6410, {
		&"player/max_hp": 1000.0, &"creep/damage": 0.0, &"brute/damage": 0.0,
		&"shooter/rivet_damage": 0.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0,
	})
	no_hit_stop()
	taken = []
	if Events.has_signal(&"reward_taken"):
		Events.connect(&"reward_taken", _on_taken)
	var pickups: Array[Node] = []
	for room in 8:
		var info: RoomInfo = director.call(&"room_info")
		if director.state == RunDirector.State.FIGHT:
			await clear_room(90.0)
		await physics_frames(5)
		if info.type == &"fight" or info.type == &"horde":
			pickups = tree.get_nodes_in_group(&"reward_pickups").filter(func(n: Node) -> bool: return main.is_ancestor_of(n))
			break
		var kind := next_door()
		if kind == &"" or not await walk_through(kind):
			break
	check(not pickups.is_empty(), "control: a fight or the horde was cleared and laid its items")
	if not pickups.is_empty():
		var kinds: Array = pickups.map(func(p: Node) -> StringName: return p.get(&"reward"))
		var distinct: Dictionary = {}
		for kind in kinds:
			distinct[kind] = true
		check(pickups.size() == 2 or pickups.size() == 3, "§8a.9 two items (three on the stairs): %s" % [kinds])
		check_eq(distinct.size(), pickups.size(), "§8a.9 all different: %s" % [kinds])
		check(not kinds.has(SCRAP), "§8a.9 no scrap among them: %s" % [kinds])
		var pick: Node = pickups[0]
		var kind: StringName = pick.get(&"reward")
		taken = []
		var hp := player.health.hp
		var max_hp := player.health.max_hp
		pick.emit_signal(&"taken", pick)
		await physics_frames(3)
		# Untyped: the others are freed by now, and a typed argument fails on a freed one.
		var left := pickups.filter(func(p: Variant) -> bool: return is_instance_valid(p) and not (p as Node).is_queued_for_deletion())
		check(left.is_empty(), "§8a.9 one taken, the others go: %d left" % left.size())
		check(taken.size() == 1 and taken[0][0] == kind, "§8a.9 Events.reward_taken says %s: %s" % [kind, taken])
		match kind:
			MAX_HP:
				check_near(player.health.max_hp - max_hp, 15.0, "§8a.9 +15 max health")
			HEAL:
				check_near(player.health.hp - hp, minf(30.0, max_hp - hp), "§8a.9 heals 30")
	if Events.has_signal(&"reward_taken"):
		Events.disconnect(&"reward_taken", _on_taken)
	# The reward taken stays on the knobs till a new run (source tier_rewards): not into the next file.
	Tuning.remove_modifiers(&"tier_rewards")
	await finish()
	return true
