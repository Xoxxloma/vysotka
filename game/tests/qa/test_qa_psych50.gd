## Acceptance, rules §8яу.18 (task 50, slice 2): the cards of the fourth style («Любитель хрома»,
## `psych`) in a fight of the real game (main.tscn, the drum's loop, the upgrades' power 1.5 - the
## table's numbers are «в игре при силе 1.5»). The psychosis over the floor comes as the rules bring
## it: by shots of a reflashed chamber (+10 each, §8яу.4), fired with RMB.
## - «Без тормозов»: the fists +3 % for every 4 units over the floor; «Нейроблок»: the damage taken
##   -3 % for every 4 units, never past -60 %; «Амплитуда»: the fists' reach +1 % a unit;
## - «Замыкание»: a breakdown strikes every enemy on screen for 100, no push; «Аварийный режим»: 6 s
##   after a breakdown the fists +100 %, the damage taken -50 %;
## - «Под напряжением»: at psychosis 40 and over an enemy that hit the hero is stunned 1 s, no more
##   often than once in 3 s;
## - «Перепрошивка»: taken, the chamber under the hammer is reflashed - its shot x1.5 and +10.
## The cards' rows as numbers (at 0 and 30 over the floor, «Резонанс», the pauses' knobs) are
## game-developer's test_psych50; here what the hero's fists, his health and the enemies show.
## Read by the code's names: Upgrades.apply(), DrumController (psychosis_over_floor(), psychosis_total(),
## add_psychosis()), PsychosisLoop.breaking(), the hits' tag `on_demand`, Enemy.is_stunned().
extends "res://tests/qa/qa_fight51.gd"

const POWER := 1.5
const PSY := {
	&"upgrade/power": POWER, &"psychosis/floor_mode": 1.0, &"psychosis/base_normal": 0.0,
	&"psychosis/base_handmade": 0.0,
}
const FIST := 10.0
const FIST_RANGE := 2.2
const CREEP_RADIUS := 0.4
## §8яу.4: an overclocked shot's psychosis.
const SHOT := 10.0
## §8яу.18's table, in the game.
const PER_4_UNITS := 0.03
const NUMB_MAX := 0.6
## Task 67 (game-developer): the psychosis adds the fists +60 % at the most (psy/fists_max).
const FISTS_MAX := 0.6
const REACH_PER_UNIT := 0.01
const ON_DEMAND := 100.0
const COMEDOWN_SEC := 6.0
const HAZE_FROM := 40.0
const HAZE_STUN := 1.0
const HAZE_EVERY := 3.0
## §8яу.3: an overclocked shot's damage x1.5; «Импульс Гарина» 25 (§3а's table).
const WAVE := 25.0
const OVERCLOCK := 1.5


func _done() -> void:
	Upgrades.clear()
	await finish()
	Tuning.remove_modifiers(&"tier_rewards")


## A punch (LMB) with `creep` standing `off` m in front: what its first blow took (-1: untouched).
func _punch(creep: Enemy, way: Vector3, off: float = 1.6) -> float:
	await game_seconds(0.8)
	creep.global_position = _centre + way * off
	creep.clear_knockback()
	place_player(_centre)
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


## The reflashed «Импульс Гарина» fired by F (§8ящ; charged first): the psychosis it added.
func _reflashed_shot(way: Vector3) -> float:
	check(await _to(&"wave"), "control: the reflashed «Импульс Гарина» under the hammer, charged")
	place_player(_centre)
	aim(way)
	await physics_frames(2)
	var before := drum.psychosis_total()
	var shots := fired.size()
	await tap(&"drum_fire")  # §8ящ (task 65): F shoots
	await game_seconds(STRIKE_OUT)
	check_eq(_shots_of(&"wave", shots).size(), 1, "control: the reflashed chamber fired by F")
	return drum.psychosis_total() - before


## «Без тормозов», «Нейроблок», «Амплитуда»: at the floor nothing; three reflashed shots (+30) - the
## fists +22.5 %, a blow taken -22.5 %, the fists' reach +30 %; far over the floor «Нейроблок» stops
## at -60 %.
func test_the_fists_and_the_skin_grow_with_the_psychosis_over_the_floor() -> bool:
	await _setup(50181, PSY)
	var way := _open_way(5.0)
	check(way != Vector3.ZERO, "control: 5 m of open floor from the centre")
	if way == Vector3.ZERO:
		await _done()
		return true
	var near := await _enemy(&"creep", _centre + way * 1.6)
	var far := await _enemy(&"creep", _centre - way * 3.0)
	check(await _put(0, &"wave", true), "control: «Импульс Гарина» reflashed in its chamber")
	Upgrades.apply({&"nobrakes": 1, &"numb": 1, &"sweep": 1})
	await physics_frames(3)
	check_near(drum.psychosis_over_floor(), 0.0, "control: the psychosis at its floor", 0.01)
	check_near(await _punch(near, way), FIST, "§8яу.18 at the floor «Без тормозов» adds nothing: a blow of 10", 0.01)
	check_near(await _taken_of_100(near), 100.0, "§8яу.18 at the floor «Нейроблок» takes nothing off: a blow of 100 takes 100", 0.01)
	# The far one's body just past the fists' own reach.
	var off := FIST_RANGE + CREEP_RADIUS + 0.45
	check_near(await _punch(far, way, off), -1.0, "control: at the floor a creep %.2f m off is out of the fists' 2.2 m" % off, 0.01)
	far.global_position = _centre - way * 3.0
	# Three shots of the reflashed chamber.
	var added := 0.0
	for i in 3:
		added += await _reflashed_shot(way)
		near.global_position = _centre + way * 1.6
		near.clear_knockback()
		far.global_position = _centre - way * 3.0
		far.clear_knockback()
	check_near(added, 3.0 * SHOT, "§8яу.4 three reflashed shots: +30 of psychosis", 0.01)
	var over := drum.psychosis_over_floor()
	check_near(over, 30.0, "control: 30 over the floor", 0.01)
	var fist := FIST * (1.0 + over / 4.0 * PER_4_UNITS)
	check_near(await _punch(near, way), fist, "§8яу.18 «Без тормозов» at 30 over the floor: the fists +22.5 %% - a blow of %.2f" % fist, 0.01)
	var taken := 100.0 * (1.0 - over / 4.0 * PER_4_UNITS)
	check_near(await _taken_of_100(near), taken, "§8яу.18 «Нейроблок» at 30 over the floor: -22.5 %% - a blow of 100 takes %.1f" % taken, 0.01)
	check(FIST_RANGE * (1.0 + over * REACH_PER_UNIT) > off - CREEP_RADIUS, "control: the fists' reach +30 % covers the far one's body")
	check(await _punch(far, way, off) > 0.0, "§8яу.18 «Амплитуда» at 30 over the floor: the fists reach +30 %% - the creep %.2f m off is struck" % off)
	far.global_position = _centre - way * 3.0
	# Far over the floor: the skin's limit.
	drum.add_psychosis(55.0)
	await physics_frames(3)
	over = drum.psychosis_over_floor()
	check(over > 80.0 and over < 100.0, "control: far over the floor, no breakdown yet: %.1f" % over)
	check_near(await _taken_of_100(near), 100.0 * (1.0 - NUMB_MAX), "§8яу.18 «Нейроблок» never past -60 %%: at %.0f over the floor a blow of 100 takes 40" % over, 0.01)
	over = drum.psychosis_over_floor()
	fist = FIST * (1.0 + minf(over / 4.0 * PER_4_UNITS, FISTS_MAX))
	check_near(await _punch(near, way), fist, "§8яу.18 «Без тормозов» at %.0f over the floor, task 67 never past +60 %%: a blow of %.2f" % [over, fist], 0.02)
	await _done()
	return true


## «Замыкание» and «Аварийный режим»: the psychosis brought to 100 by a reflashed shot - the
## breakdown strikes every enemy on screen for 100 with no push; from it 6 s the fists +100 % and the
## damage taken -50 %; then as before.
func test_a_breakdown_strikes_the_screen_and_arms_the_hero_for_six_seconds() -> bool:
	await _setup(50182, PSY)
	var way := _open_way(5.0)
	check(way != Vector3.ZERO, "control: 5 m of open floor from the centre")
	if way == Vector3.ZERO:
		await _done()
		return true
	var side := way.cross(Vector3.UP).normalized()
	var near := await _enemy(&"creep", _centre + way * 1.6)
	var others: Array[Enemy] = [await _enemy(&"creep", _centre - way * 3.0), await _enemy(&"creep", _centre + side * 3.5), await _enemy(&"creep", _centre - side * 3.5)]
	check(await _put(0, &"wave", true), "control: «Импульс Гарина» reflashed in its chamber")
	Upgrades.apply({&"on_demand": 1, &"comedown": 1})
	await physics_frames(3)
	check_near(await _punch(near, way), FIST, "control: before the breakdown a blow of 10", 0.01)
	check_near(await _taken_of_100(near), 100.0, "control: before the breakdown a blow of 100 takes 100", 0.01)
	drum.add_psychosis(93.0)
	await physics_frames(3)
	check(not PsychosisLoop.breaking(tree), "control: no breakdown at %.0f" % drum.psychosis_total())
	var from := enemy_hits.size()
	await _reflashed_shot(way)
	var began := clock.now
	check(PsychosisLoop.breaking(tree), "control: the reflashed shot's +10 brought the breakdown")
	var all: Array[Enemy] = [near]
	all.append_array(others)
	for enemy in all:
		var struck := hits_on(enemy, from).filter(func(h: Dictionary) -> bool: return h["tag"] == &"on_demand")
		check(struck.size() == 1 and is_equal_approx(float(struck[0]["amount"]), ON_DEMAND), "§8яу.18 «Замыкание»: the breakdown strikes each enemy on screen for 100: %s" % [struck.map(func(h: Dictionary) -> float: return h["amount"])])
		if struck.size() == 1:
			check_near(float(struck[0]["knockback"]), 0.0, "§8яу.18 «Замыкание»: no push", 0.01)
	# «Аварийный режим»: inside its 6 s (the table's knobs 0.667 at the power 1.5: +100.05 % and x0.5005).
	check_near(await _punch(near, way), FIST * 2.0, "§8яу.18 «Аварийный режим» after the breakdown: the fists +100 %% - a blow of 20", 0.02)
	check_near(await _taken_of_100(near), 50.0, "§8яу.18 «Аварийный режим» after the breakdown: the damage taken -50 %% - a blow of 100 takes 50", 0.1)
	check(clock.now - began < COMEDOWN_SEC, "control: measured inside the 6 s (%.1f s after the breakdown)" % (clock.now - began))
	await game_seconds(maxf(began + COMEDOWN_SEC + 0.3 - clock.now, 0.0))
	check_near(await _taken_of_100(near), 100.0, "§8яу.18 «Аварийный режим» 6 s later: a blow of 100 takes 100 again", 0.01)
	check_near(await _punch(near, way), FIST, "§8яу.18 «Аварийный режим» 6 s later: a blow of 10 again", 0.01)
	await _done()
	return true


## «Под напряжением»: under 40 a creep's blow on the hero does nothing to the creep; at 40 and over it
## is stunned for 1 s - and no more often than once in 3 s.
func test_under_voltage_the_one_who_hit_him_is_stunned_once_in_three_seconds() -> bool:
	await _setup(50183, PSY.merged({&"creep/damage": 8.0}, true))
	Upgrades.apply({&"haze": 1})
	await physics_frames(3)
	place_player(_centre)
	var creep := spawn(&"creep", _centre + Vector3(1.8, 0.0, 0.0), true)
	# Under 40: his blow lands, the creep is not stunned.
	var hits := player_hits.size()
	var until := clock.now + 6.0
	while player_hits.size() == hits and clock.now < until:
		await physics_frames(1)
	check(player_hits.size() > hits, "control: the creep struck the hero")
	await physics_frames(2)
	check(not creep.is_stunned(), "§8яу.18 «Под напряжением» under 40 of psychosis: the creep that hit him not stunned")
	drum.add_psychosis(HAZE_FROM + 5.0)
	await physics_frames(2)
	check(drum.psychosis_total() >= HAZE_FROM and not PsychosisLoop.breaking(tree), "control: psychosis %.0f, 40 and over" % drum.psychosis_total())
	# 10 s of his blows: [the blow's time, the creep stunned by it].
	var blows: Array = []
	var stun_began := -1.0
	var stun_ended := -1.0
	hits = player_hits.size()
	until = clock.now + 10.0
	while clock.now < until:
		await physics_frames(1)
		if player_hits.size() > hits:
			hits = player_hits.size()
			await physics_frames(1)
			blows.append([clock.now, creep.is_stunned()])
			if creep.is_stunned() and stun_began < 0.0:
				stun_began = clock.now
		if stun_began >= 0.0 and stun_ended < 0.0 and not creep.is_stunned():
			stun_ended = clock.now
	check(blows.size() >= 3, "control: the creep's blows on him in 10 s: %d" % blows.size())
	check(not blows.is_empty() and bool(blows[0][1]), "§8яу.18 «Под напряжением» at 40 and over: the creep that hit him stunned")
	check(stun_ended > 0.0 and absf((stun_ended - stun_began) - HAZE_STUN) <= 0.15, "§8яу.18 «Под напряжением»: stunned for 1 s (%.2f s)" % (stun_ended - stun_began))
	var stuns: Array[float] = []
	var inside := 0
	for blow: Array in blows:
		if bool(blow[1]):
			stuns.append(float(blow[0]))
		elif not stuns.is_empty() and float(blow[0]) - stuns[-1] < HAZE_EVERY:
			inside += 1
	check(inside >= 1, "§8яу.18 «Под напряжением»: a blow inside the 3 s after a stun stuns nobody: %s" % [blows])
	check(stuns.size() >= 2, "§8яу.18 «Под напряжением»: past the 3 s a blow stuns again: %s" % [blows])
	for index in range(1, stuns.size()):
		check(stuns[index] - stuns[index - 1] >= HAZE_EVERY - 0.05, "§8яу.18 «Под напряжением»: no more often than once in 3 s (%.2f s apart)" % (stuns[index] - stuns[index - 1]))
	await _done()
	return true


## «Перепрошивка»: taken out of a choice, the chamber under the hammer becomes reflashed - its shot
## strikes x1.5 («Импульс Гарина» 37.5) and adds 10 of psychosis.
func test_the_reflash_card_reflashes_the_chamber_under_the_hammer() -> bool:
	await start_main(50184, LOOP.merged(PSY, true))
	no_hit_stop()
	await physics_frames(5)
	_strike = player.get_node_or_null(^"WeaponMount/Strike") as Strike
	await clear_room(120.0)
	await physics_frames(8)
	check_eq(director.state, RunDirector.State.CLEARED, "control: the room cleared")
	_centre = _open_spot(3.0)
	drum.drum.hammer = 0
	check(drum.drum.module_at(0) == &"wave" and not drum.drum.is_overclocked_chamber(0), "control: the plain «Импульс Гарина» under the hammer")
	# E by a card of the room; «Перепрошивка» put among its three (the draw is the dice's, not this test's).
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
	director.set(&"_upgrade_offer", [&"overload"] as Array[StringName])
	check(bool(director.call(&"take_upgrade", &"overload")), "control: «Перепрошивка» taken out of the choice")
	await physics_frames(3)
	check(drum.drum.is_overclocked_chamber(0), "§8яу.18 «Перепрошивка»: the chamber under the hammer reflashed")
	# Its shot in the next room's fight: a creep 3 m off takes the wave's 25 x1.5; +10 of psychosis.
	var kind := &""
	for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_FLATS, Door.KIND_VENT, Door.KIND_REST]:
		if kind == &"" and door_of(k) != null:
			kind = k
	check(kind != &"" and await walk_through(kind), "control: on into the next room")
	await physics_frames(8)
	if director.state != RunDirector.State.FIGHT:
		check(false, "control: the next room a fight (%s)" % room_label())
		await _done()
		return true
	await stage()
	for enemy in waves.get_enemies():
		kill(enemy)
	_centre = _open_spot(3.0)
	check(drum.drum.is_overclocked_chamber(0), "control: the chamber reflashed in the next room still")
	var creep := await _enemy(&"creep", _centre + Vector3(3.0, 0.0, 0.0))
	var from := enemy_hits.size()
	var added := await _reflashed_shot(Vector3.RIGHT)
	var waves_hits := hits_on(creep, from).filter(func(h: Dictionary) -> bool: return h["tag"] != &"strike")
	check(waves_hits.size() == 1 and is_equal_approx(float(waves_hits[0]["amount"]), WAVE * OVERCLOCK), "§8яу.3 the reflashed chamber's shot x1.5: «Импульс Гарина» 37.5: %s" % [waves_hits.map(func(h: Dictionary) -> float: return h["amount"])])
	check_near(added, SHOT, "§8яу.4 and +10 of psychosis", 0.01)
	await _done()
	return true
