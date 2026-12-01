## Acceptance, rules 8a.9 «Награды» (D-043; after the critic 2cd3ec4; R-35 for the
## paths). After a skirmish - scrap or nothing, half and half; on the flats' path a
## reward to choose after a skirmish too; after a fight and the horde a choice of two
## (three on the stairs): the items appear in the room, one taken - the others go;
## an elite gives no reward but its module; a rest heals. Scrap is never in a
## choice; «-psychosis» only from 30 psychosis; caps for a run: the drum's cooldown
## not under 4 s, the fists not over +30 %. Heal +30, scrap +10, max health +15,
## fists +10 %, psychosis -20, drum cooldown -10 %; the items of a choice always
## different. Paths: scrap x1.5 on the stairs, the numbers x0.7 in the vents.
##
## The code (game-developer's names, slice 2): TierRewards (choice_size,
## skirmish_pays, candidates, draw, amount), RewardPickup (group reward_pickups,
## reward, amount, taken), Events.reward_taken(kind, amount). Read by name at run
## time; until the code holds `reward/heal`, PENDING.
extends "res://tests/qa/qa_base.gd"

const HEAL := &"heal"
const SCRAP := &"scrap"
const MAX_HP := &"max_hp"
const PUNCH := &"punch"
const PSYCHOSIS := &"psychosis"
const DRUM := &"drum_cooldown"
const CHOICES: Array[StringName] = [HEAL, MAX_HP, PUNCH, PSYCHOSIS, DRUM]

var taken: Array = []


func _on_taken(kind: StringName, amount: float) -> void:
	taken.append([kind, amount])


static func global_script(name: StringName) -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == name:
			return load(entry["path"])
	return null


func test_the_numbers_and_who_gives_what() -> bool:
	if not awaits("reward/heal", "rules 8a.9: the rewards"):
		return true
	var rewards := global_script(&"TierRewards")
	await start_main(6401, {&"run/structure": 1.0})
	for row: Array in [[&"reward/heal", 30.0], [&"reward/scrap", 10.0], [&"reward/max_hp", 15.0], [&"reward/punch", 0.1], [&"reward/psychosis", 20.0], [&"reward/drum_cooldown", 0.1], [&"reward/module_scrap", 5.0], [&"path/stairs_scrap", 1.5], [&"path/vent_rewards", 0.7]]:
		check_near(Tuning.default_of(row[0]), row[1], "§8a.9 %s is %s" % [row[0], row[1]])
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
	if not awaits("reward/heal", "rules 8a.9: the choice in the room"):
		return true
	await start_main(6410, {
		&"run/structure": 1.0, &"player/max_hp": 1000.0, &"creep/damage": 0.0, &"brute/damage": 0.0,
		&"shooter/rivet_damage": 0.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0,
	})
	no_hit_stop()
	taken = []
	if Events.has_signal(&"reward_taken"):
		Events.connect(&"reward_taken", _on_taken)
	var pickups: Array[Node] = []
	for room in 8:
		var info: Dictionary = director.call(&"room_info")
		if director.state == RunDirector.State.FIGHT:
			await clear_room(90.0)
		await physics_frames(5)
		if info.get("type") == &"fight" or info.get("type") == &"horde":
			pickups = tree.get_nodes_in_group(&"reward_pickups").filter(func(n: Node) -> bool: return main.is_ancestor_of(n))
			break
		var kind := _a_door()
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
	await finish()
	return true


## A door the hero can walk through now: a fight's, the next's or a path's.
func _a_door() -> StringName:
	var names := (Door as Script).get_script_constant_map()
	for key: String in ["KIND_FIGHT", "KIND_NEXT", "KIND_STAIRS", "KIND_VENT", "KIND_FLATS"]:
		if names.has(key) and door_of(names[key]) != null:
			return names[key]
	return &""
