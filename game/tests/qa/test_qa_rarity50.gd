## Acceptance, rules §8яу.25-29 (task 50, slice 2; the author: «есть ли смысл нам делать 2-3 версии
## одной карты? аля коммон рар и мификл?») with task 51's line of «Тяга» (§8яу.25): the upgrades'
## rarity, in the real game (main.tscn):
## 25. three levels, numbers only: the card's gain x1 / x1.5 / x2 («Карепин»); the soft ladders - the
##     defence x1 / x1.15 / x1.25 («Демпфер»), the pace x1 / x1.25 / x1.5 («Тяга Кораблева», on the
##     pace's ladder since task 51: +15 / +19 / +22.5 % of the run at the game's power 1.5);
## 26. no level for the whole numbers («Синапс»: one dash more at any level);
## 27. the chance by the tier - tier 1: 80 / 17 / 3 %, tier 2: 60 / 30 / 10 %; a risk (a decree's
##     room) a step up: no common card; (after a boss none under «отлаженная»: test_qa_stairs51);
## 28. «Модернизация»: one taken card a step up, picked on the list of the taken ones, once; never a
##     card with no level; «Допуск» (the teacher's, two steps): a rare card in a choice +5 % a step;
## 29. the level said by its word on the card.
## The numbers at `upgrade/power` 1.5, the game's (§8яу.18: «числа в игре при силе 1.5»). The chances
## are counted over real choices of a cleared room (E by a card, a key for a card); the cards for them
## are laid by the director's own function, the run's taken cards emptied between the choices so that
## the pool stays whole. The dice themselves (6000 rolls) are game-developer's test_rarity50.
## Read by the code's names: Upgrades.apply(taken, rarities), Upgrades.card(id) (rarity: -1 none,
## 0 / 1 / 2); the director's offered_upgrades(), get_upgrade_pickups(), take_upgrade(), start_decree();
## the overlay's swap_screen (is_refining(), ids(), row(id)); MetaStore.set_steps().
extends "res://tests/qa/qa_fight51.gd"

const POWER := 1.5
## The catalog's gains at the power 1: «Карепин» +15 % of the fists, «Демпфер» -15 % taken, «Тяга» +10 % of the run.
const KAREPIN := 0.15
const DAMPER := 0.15
const THRUST := 0.10
const FIST := 10.0
const RUN_SPEED := 7.0
const LADDER := [1.0, 1.5, 2.0]
const LADDER_DEFENCE := [1.0, 1.15, 1.25]
const LADDER_PACE := [1.0, 1.25, 1.5]
const WORDS := {1: "отлаженная", 2: "эталонная"}
## §8яу.26: the cards with no level among those a choice of step 1 offers.
const NO_LEVEL: Array[StringName] = [&"synapse", &"tsiatim", &"recuperator"]
const CHOICES := 120
## The shares' tolerance, in points: three sigmas of some 200 cards.
const POINTS := 0.09


func _fresh_meta(tier: int = 1) -> void:
	MetaStore.path = qa_meta_path("rarity50")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	if tier >= 2:
		MetaStore.add_story_return()
		MetaStore.reach_tier(2)


func _done() -> void:
	Upgrades.clear()
	await finish()
	Tuning.remove_modifiers(&"tier_rewards")
	if MetaStore.path != "":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""


## The run's taken cards as the test wants them (a setup, not a choice): `taken` id -> times,
## `levels` id -> its copies' levels.
func _hold(taken: Dictionary, levels: Dictionary = {}) -> void:
	director.run.upgrades.clear()
	director.run.rarities.clear()
	for id: StringName in taken:
		director.run.upgrades[id] = int(taken[id])
	for id: StringName in levels:
		director.run.rarities[id] = levels[id]
	Upgrades.apply(director.run.upgrades, director.run.rarities)
	await physics_frames(2)


## A punch (LMB) on `creep` standing 1.6 m in front: what its first blow took.
func _punch(creep: Enemy, at: Vector3, way: Vector3) -> float:
	await game_seconds(0.8)
	creep.global_position = at + way * 1.6
	creep.clear_knockback()
	place_player(at)
	aim(way)
	await physics_frames(2)
	var from := enemy_hits.size()
	await tap(&"punch")
	await game_seconds(0.4)
	var blows := hits_on(creep, from)
	return float(blows[0]["amount"]) if not blows.is_empty() else -1.0


## What a blow of 100 takes off the hero.
func _taken_of_100(by: Enemy) -> float:
	var hp := player.health.hp
	player.hurtbox.take_hit(HitInfo.make(100.0, HitInfo.KIND_MELEE, by, Vector3.FORWARD))
	await physics_frames(1)
	var lost := hp - player.health.hp
	await game_seconds(0.7)
	return lost


## The hero's run along `way` from `at`, m/s.
func _run_speed(at: Vector3, way: Vector3) -> float:
	place_player(at)
	await game_seconds(0.3)
	var action := move_action(way)
	hold(action)
	await game_seconds(0.25)
	var from := player.global_position
	await game_seconds(0.25)
	var speed := flat_distance(player.global_position, from) / 0.25
	release(action)
	await game_seconds(0.3)
	return speed


## 25, 26: a level multiplies the card's gain, measured on the hero - the fists' blow («Карепин» x1 /
## x1.5 / x2), a blow taken («Демпфер», the defence's soft ladder), his run («Тяга», the pace's
## ladder, task 51); «Синапс» has no level: one dash more whatever its copy says.
func test_a_level_multiplies_the_card_s_gain() -> bool:
	await _setup(50251, {&"upgrade/power": POWER})
	var way := _open_way(7.0)
	# The run is measured along a key's own way (the keys run along the axes).
	var run_way := _open_way(5.0, 90)
	check(way != Vector3.ZERO and run_way != Vector3.ZERO, "control: open floor from the centre - 7 m, and 5 m along a key's way")
	if way == Vector3.ZERO or run_way == Vector3.ZERO:
		await _done()
		return true
	check_near(Tuning.default_of(&"upgrade/power"), POWER, "control: the game's power of the upgrades 1.5")
	var creep := await _enemy(&"creep", _centre + way * 1.6)
	await _hold({})
	check_near(await _punch(creep, _centre, way), FIST, "control: a fist's blow with no card: 10", 0.01)
	check_near(await _taken_of_100(creep), 100.0, "control: a blow of 100 with no card takes 100", 0.01)
	creep.global_position = _centre - run_way * 3.0
	var plain := await _run_speed(_centre, run_way)
	check_near(plain, RUN_SPEED, "control: his run with no card 7 m/s", 0.15)
	var dashes := player.get_max_dash_charges()
	for level in 3:
		var word: String = WORDS.get(level, "обычная")
		await _hold({&"karepin": 1}, {&"karepin": [level]})
		var fist := FIST * (1.0 + KAREPIN * POWER * float(LADDER[level]))
		check_near(await _punch(creep, _centre, way), fist, "§8яу.25 «Карепин» %s: the gain x%.1f - a blow of %.3f" % [word, float(LADDER[level]), fist], 0.01)
		await _hold({&"damper": 1}, {&"damper": [level]})
		var taken := 100.0 * (1.0 - DAMPER * POWER * float(LADDER_DEFENCE[level]))
		check_near(await _taken_of_100(creep), taken, "§8яу.25 «Демпфер» %s: the defence's soft ladder x%.2f - a blow of 100 takes %.2f" % [word, float(LADDER_DEFENCE[level]), taken], 0.01)
		await _hold({&"thrust": 1}, {&"thrust": [level]})
		var run := RUN_SPEED * (1.0 + THRUST * POWER * float(LADDER_PACE[level]))
		creep.global_position = _centre - run_way * 3.0
		check_near(await _run_speed(_centre, run_way), run, "§8яу.25 (task 51) «Тяга» %s: the pace's ladder x%.2f - his run %.2f m/s (+%.1f %%)" % [word, float(LADDER_PACE[level]), run, THRUST * POWER * float(LADDER_PACE[level]) * 100.0], 0.15)
		await _hold({&"synapse": 1}, {&"synapse": [level]})
		check_eq(player.get_max_dash_charges(), dashes + 1, "§8яу.26 «Синапс» has no level: one dash more at «%s» too" % word)
		check_eq(int(Upgrades.card(&"synapse").get("rarity", 0)), -1, "§8яу.26 «Синапс»'s card says no level")
	# The author's number (task 51: «перк на +34% скорости бега слишком жёсткий»): the best «Тяга» now +22.5 %.
	await _hold({&"thrust": 1}, {&"thrust": [2]})
	creep.global_position = _centre - run_way * 3.0
	var best := await _run_speed(_centre, run_way)
	check(best / plain < 1.26, "task 51.1 the best «Тяга» no +34 %% of the run: +%.1f %%" % ((best / plain - 1.0) * 100.0))
	await _hold({})
	await _done()
	return true


## `count` real choices in the cleared room the hero is in: E by a card, the three read, a key takes
## one. The counts by level [common, rare, special] of the offered cards with a level; `words`: every
## card of a level over the common one said its word on its card.
func _levels_of(count: int, problems: PackedStringArray) -> Array[int]:
	var seen: Array[int] = [0, 0, 0]
	var part: Object = director.get(&"_rewards_part")
	for i in count:
		if (director.call(&"get_upgrade_pickups") as Array).is_empty():
			part.call(&"_lay_upgrades", 1)
			await physics_frames(2)
		var cards: Array = director.call(&"get_upgrade_pickups")
		if cards.is_empty():
			problems.append("choice %d: no card laid" % i)
			break
		place_player((cards[0] as Node3D).global_position + Vector3(0.6, 0.0, 0.0))
		await physics_frames(2)
		await tap(&"interact")
		await physics_frames(2)
		if director.state != RunDirector.State.CHOOSE:
			problems.append("choice %d: E by the card opened no choice (state %d)" % [i, director.state])
			break
		var texts := " | ".join(visible_texts(overlay.cards)) if i < 12 else ""
		for id: StringName in director.call(&"offered_upgrades"):
			var level := int(Upgrades.card(id).get("rarity", -1))
			if NO_LEVEL.has(id) and level != -1:
				problems.append("§8яу.26 «%s» offered with a level %d" % [id, level])
			if level >= 0:
				seen[level] += 1
			if level >= 1 and i < 12 and not texts.contains(WORDS[level]):
				problems.append("§8яу.29 «%s» of level %d does not say «%s» on its card" % [id, level, WORDS[level]])
		await press_key(KEY_1)
		await physics_frames(2)
		if tree.paused or director.state == RunDirector.State.CHOOSE:
			problems.append("choice %d: the key took no card" % i)
			break
		# The run's cards emptied: the next choice's pool whole again.
		await _hold({})
	return seen


func _shares(seen: Array[int]) -> Array[float]:
	var all := float(seen[0] + seen[1] + seen[2])
	return [seen[0] / maxf(all, 1.0), seen[1] / maxf(all, 1.0), seen[2] / maxf(all, 1.0)]


func _check_shares(seen: Array[int], wanted: Array, what: String) -> void:
	var shares := _shares(seen)
	check(seen[0] + seen[1] + seen[2] >= 150, "control: %s - cards with a level counted: %s" % [what, seen])
	for level in 3:
		check(absf(shares[level] - float(wanted[level])) <= POINTS, "%s: level %d in %.0f %% of the cards, the rule's %.0f %% (%s)" % [what, level, shares[level] * 100.0, float(wanted[level]) * 100.0, seen])


## 27, 29: the levels of a real choice by the tier - tier 1's cleared room 80 / 17 / 3 %, tier 2's
## 60 / 30 / 10 %; a card over the common level says its word.
func test_the_choice_s_levels_come_by_the_tier() -> bool:
	for tier: int in [1, 2]:
		_fresh_meta(tier)
		await start_main(50270 + tier, LOOP.merged({&"run/tiers": 2.0, &"run/start_tier": float(tier), &"t2/enemy_dmg": 0.0}, true))
		no_hit_stop()
		await physics_frames(5)
		if tier == 2:
			check(bool(director.call(&"on_stairs")), "control: tier 2 begins on its stairs")
			var exit: Node3D = director.call(&"basement_exit")
			var nearest: Door = null
			for door in arena.get_doors():
				if nearest == null or door.global_position.distance_to(exit.global_position) < nearest.global_position.distance_to(exit.global_position):
					nearest = door
			var stand := nearest.get_entry_point() + nearest.global_basis.z * 0.8 if nearest != null else exit.global_position
			place_player(Vector3(stand.x, 0.0, stand.z))
			await physics_frames(3)
			await tap(&"interact")
			await game_seconds(1.0)
		check(int(director.run.level) == tier and int(director.run.room) == 1, "control: tier %d's room 1: %s" % [tier, room_label()])
		await clear_room(120.0)
		await physics_frames(8)
		check_eq(director.state, RunDirector.State.CLEARED, "control: the room cleared")
		check(not bool(director.get(&"_rewards_part").call(&"risky_room")), "control: no risk in this room")
		var problems := PackedStringArray()
		var seen := await _levels_of(CHOICES, problems)
		check(problems.is_empty(), "tier %d's choices: %s" % [tier, "; ".join(problems)])
		_check_shares(seen, [0.8, 0.17, 0.03] if tier == 1 else [0.6, 0.3, 0.1], "§8яу.27 tier %d" % tier)
		await _done()
	return true


## 27: a risk a step up - in a decree's room no common card comes (common -> rare, rare -> special).
## 28: «Допуск», two steps bought: a rare card in a choice +10 % (tier 1: 70 / 27 / 3 %).
func test_a_risk_and_the_teacher_s_pass_lift_the_levels() -> bool:
	# The risk: a decree in tier 1's room.
	_fresh_meta()
	await start_main(50275, LOOP)
	no_hit_stop()
	await physics_frames(5)
	check(director.call(&"start_decree", &"roulette") != null, "control: a decree on in the room")
	await clear_room(120.0)
	await physics_frames(8)
	check_eq(director.state, RunDirector.State.CLEARED, "control: the decree's room cleared")
	var problems := PackedStringArray()
	var seen := await _levels_of(40, problems)
	check(problems.is_empty(), "the risky room's choices: %s" % "; ".join(problems))
	check(seen[1] + seen[2] >= 50, "control: cards with a level counted: %s" % [seen])
	check_eq(seen[0], 0, "§8яу.27 a risk a step up: no common card in a decree's room: %s" % [seen])
	var special := _shares(seen)[2]
	check(absf(special - 0.2) <= 0.14, "§8яу.27 a risk a step up: tier 1's 17 %% of rare become special with its 3 %% - %.0f %% (%s)" % [special * 100.0, seen])
	await _done()
	# «Допуск»: the teacher's two steps bought before the run.
	_fresh_meta()
	MetaStore.set_steps(&"blat", 2)
	await start_main(50276, LOOP)
	no_hit_stop()
	await physics_frames(5)
	check_eq(MetaPerks.steps_acting(&"blat"), 2, "control: «Допуск»'s two steps act in the run")
	await clear_room(120.0)
	await physics_frames(8)
	problems = PackedStringArray()
	seen = await _levels_of(CHOICES, problems)
	check(problems.is_empty(), "the choices with «Допуск»: %s" % "; ".join(problems))
	_check_shares(seen, [0.7, 0.27, 0.03], "§8яу.28 «Допуск» x2 on tier 1 (a rare card +5 % a step)")
	await _done()
	return true


## 28: «Модернизация» - taken, the list of the taken cards opens (the game still, no way out but a
## pick): the cards with a level under «эталонная» only; the pick goes a step up - the fists' blow
## from «Карепин»'s x1 to x1.5 - once.
func test_the_modernisation_lifts_a_taken_card_a_step() -> bool:
	_fresh_meta()
	await start_main(50281, LOOP.merged({&"upgrade/power": POWER}, true))
	no_hit_stop()
	await physics_frames(5)
	await clear_room(120.0)
	await physics_frames(8)
	check_eq(director.state, RunDirector.State.CLEARED, "control: the room cleared")
	_centre = _open_spot(2.0)
	var way := Vector3.RIGHT
	var creep := await _enemy(&"creep", _centre + way * 1.6)
	await _hold({&"karepin": 1, &"synapse": 1, &"damper": 1}, {&"karepin": [0], &"damper": [2]})
	check_near(await _punch(creep, _centre, way), FIST * (1.0 + KAREPIN * POWER), "control: the common «Карепин»'s blow 12.25", 0.01)
	# E by a card of the room; «Модернизация» put among its three (the draw is the dice's, not this test's).
	var part: Object = director.get(&"_rewards_part")
	if (director.call(&"get_upgrade_pickups") as Array).is_empty():
		part.call(&"_lay_upgrades", 1)
		await physics_frames(2)
	var card := (director.call(&"get_upgrade_pickups") as Array)[0] as Node3D
	place_player(card.global_position + Vector3(0.6, 0.0, 0.0))
	await physics_frames(2)
	await tap(&"interact")
	await physics_frames(2)
	check_eq(director.state, RunDirector.State.CHOOSE, "control: a choice open")
	director.set(&"_upgrade_offer", [&"refine"] as Array[StringName])
	check(bool(director.call(&"take_upgrade", &"refine")), "control: «Модернизация» taken out of the choice")
	await frames(4)
	var swap := overlay.swap_screen
	check(swap.is_refining() and tree.paused, "§8яу.28 «Модернизация» taken: the list of the taken cards open, the game still")
	check_eq(swap.ids(), [&"karepin"] as Array[StringName], "§8яу.28 on it the cards it may lift: not «Синапс» (no level), not the «эталонный» «Демпфер», not itself")
	await press_key(KEY_ESCAPE)
	await frames(2)
	check(swap.is_refining(), "§8яу.28 no way out but a pick (Esc)")
	var row := swap.row(&"karepin")
	check(row != null, "control: «Карепин»'s row")
	if row != null:
		await click(row)
		await frames(3)
	check(not swap.is_open() and not tree.paused, "§8яу.28 picked: the list shut, the game goes on")
	check_eq(Upgrades.rarity_of(&"karepin"), 1, "§8яу.28 «Карепин» a step up: «отлаженный»")
	check_near(await _punch(creep, _centre, way), FIST * (1.0 + KAREPIN * POWER * 1.5), "§8яу.28 his blow by the lifted card: 13.375", 0.01)
	check((director.call(&"refine_choices") as Array).is_empty(), "§8яу.28 once: nothing more to lift by it")
	await _done()
	return true
