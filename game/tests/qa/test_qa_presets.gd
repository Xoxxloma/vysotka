## Acceptance, rules 3a (cf008ce, 151644a after the critic, 1f58d9b R-31): the
## drum presets of the autonomous run 1. `drum/preset` 0-6: 0 no drum; 1 step 1 -
## 3 chambers (wave, lunge, stun) in order, no Q/R; 2 step 2 - the same with Q;
## 3 step 3 - 7 chambers (wave, lunge, stun, chain, arson, casing, cursed) in
## order with Q; 4 4A revolver - step 3, Q a dry click spending the whole
## cooldown, R a spin; 5 4B random - any of the seven, no Q/R, no highlight; 6 the
## concept - wave, lunge, empty, stun, empty, heartburst, cursed, at random, the
## tax of the strong. In 1-6: a cooldown of 6 s after any shot. Q of steps 2-3:
## only with the drum ready, one chamber on without a shot, no cooldown spent,
## the hero held 0.35 s (no walk, punch or dash). R (4A): a random chamber, the
## highlight off till the next F or Q, F/Q/R off 1.5 s. The cursed chamber (3-4B)
## always a glitch, +12 psychosis; no misfires in 1-4B; psychosis only with the
## cursed chamber (3-6); drum/empty_mode 0 by default; no modules from elites.
## Until the code holds `drum/preset`, each test says PENDING (qa_base.awaits).
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 0.75)
const STEP_1_2: Array[StringName] = [&"wave", &"lunge", &"stun"]
const STEP_3: Array[StringName] = [&"wave", &"lunge", &"stun", &"chain", &"arson", &"casing", &"cursed"]
## The lunge flies at once here: these tests count chambers, and F waits out a
## flight (rules 3a's lunge has its own suite).
const CALM := {
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"player/max_hp": 100000.0,
	&"module/lunge/speed": 1000.0,
}


func _setup(run_seed: int, preset: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, CALM.merged({&"drum/preset": float(preset)}).merged(knobs, true))
	no_hit_stop()
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	# A live enemy far off: the drum acts only in a fight.
	spawn(&"creep", Vector3(10.0, 0.0, 6.0))
	await physics_frames(3)


func _ready_drum() -> void:
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)


## Presses F with the drum ready until a shot comes (F waits while the hero
## flies a lunge or is held by Q: up to 1.5 s); its record, or {} when none came.
func _shoot() -> Dictionary:
	for attempt in 15:
		_ready_drum()
		var before := fired.size()
		await tap(&"drum_fire")
		await physics_frames(2)
		if fired.size() > before:
			return fired[before]
		await game_seconds(0.1)
	return {}


## What a shot fired: the module; "cursed" for a glitch; "empty" for an empty
## chamber's misfire; "cursed_misfire" for the cursed chamber with no glitch
## loaded (the concept, rules 5.5); "misfire" for the tax's (a module there).
static func what(shot: Dictionary) -> StringName:
	if shot.is_empty():
		return &"nothing"
	var module: StringName = shot.get("module", &"")
	match shot.get("outcome", &""):
		Drum.OUT_MODULE:
			return module
		Drum.OUT_GLITCH:
			return &"cursed"
		Drum.OUT_MISFIRE:
			match shot.get("misfire_reason", ""):
				Drum.REASON_EMPTY:
					return &"empty"
				Drum.REASON_BLACK_EMPTY:
					return &"cursed_misfire"
			return &"misfire"
	return StringName(shot.get("outcome", &""))


func test_steps_1_to_4a_fire_their_chambers_in_order() -> bool:
	if not awaits("drum/preset", "rules 3a: the chambers of each preset in order"):
		return true
	for row: Array in [[1, STEP_1_2], [2, STEP_1_2], [3, STEP_3], [4, STEP_3]]:
		await _setup(4600 + row[0], row[0])
		var order: Array[StringName] = row[1]
		var seen: Array[StringName] = []
		for i in order.size() + 2:
			seen.append(what(await _shoot()))
		var wanted: Array[StringName] = order.duplicate()
		wanted.append(order[0])
		wanted.append(order[1])
		check_eq(seen, wanted, "§3a preset %d fires its %d chambers in order, round and round" % [row[0], order.size()])
		await finish()
	return true


func test_step_1_is_the_default_and_empty_mode_0() -> bool:
	if not awaits("drum/preset", "rules 3a: «Шаг 1» by default"):
		return true
	# Rules 8d.21 (task 13): the drum's loop (7) the code's default once its interface is
	# in; step 1 stays under its knob, named here.
	var loop_default := code_holds("провернуть камору")
	legacy_drum = false
	await start_main(4610, CALM.merged({&"drum/preset": 1.0}) if loop_default else CALM)
	legacy_drum = true
	no_hit_stop()
	await stage()
	place_player(HERO)
	spawn(&"creep", Vector3(10.0, 0.0, 6.0))
	await physics_frames(3)
	if loop_default:
		check_near(Tuning.default_of(&"drum/preset"), 7.0, "§8d.21 the preset by default is the loop (7)")
	else:
		check_near(Tuning.default_of(&"drum/preset"), 1.0, "§3a the preset by default is step 1")
	check_near(Tuning.default_of(&"drum/empty_mode"), 0.0, "§3a.7 (R-31) drum/empty_mode is 0 by default")
	var seen: Array[StringName] = []
	for i in 3:
		seen.append(what(await _shoot()))
	check_eq(seen, STEP_1_2, "§3a by default: wave, lunge, stun")
	await finish()
	return true


## Q of steps 2 and 3: only with the drum ready; one chamber on, no cooldown
## spent, the hero held 0.35 s. A cooldown of 6 s after a shot.
func test_q_steps_one_chamber_only_when_ready_and_holds_the_hero() -> bool:
	if not awaits("drum/preset", "rules 3a: Q of steps 2 and 3"):
		return true
	for preset in [2, 3]:
		await _setup(4620 + preset, preset)
		var shot := await _shoot()
		check_eq(what(shot), &"wave", "control: the first shot is the wave")
		check_near(drum.cooldown_left(), 6.0, "§3a.1 preset %d: a cooldown of 6 s after a shot" % preset, 3.0 * TICK)
		# Q in the cooldown: nothing.
		await tap(&"drum_click")
		_ready_drum()
		check_eq(what(await _shoot()), &"lunge", "§3a.3 preset %d: Q in the cooldown does nothing - the next shot is the lunge" % preset)
		# The lunge's flight over. Q with the drum ready: stun -> chain (step 3) or
		# stun -> wave (step 2).
		await game_seconds(0.8)
		place_player(HERO)
		await physics_frames(2)
		_ready_drum()
		var at := player.global_position
		var swung := swings.size()
		await tap(&"drum_click")
		check(drum.is_ready(), "§3a.3 preset %d: Q spends no cooldown" % preset)
		hold(&"move_up")
		Input.action_press(&"punch")
		Input.action_press(&"dash")
		await game_seconds(0.25)
		check(flat_distance(player.global_position, at) < 0.05, "§3a.3 preset %d: for 0.35 s after Q the hero does not walk" % preset)
		check(swings.size() == swung and not player.is_dashing(), "§3a.3 preset %d: nor punches nor dashes" % preset)
		Input.action_release(&"punch")
		Input.action_release(&"dash")
		await game_seconds(0.3)
		check(flat_distance(player.global_position, at) > 0.3, "§3a.3 preset %d: after 0.35 s he walks again" % preset)
		release(&"move_up")
		check_eq(what(await _shoot()), &"chain" if preset == 3 else &"wave", "§3a.3 preset %d: Q stepped over the stun" % preset)
		await finish()
	# Step 1 has no Q.
	await _setup(4621, 1)
	await _shoot()
	_ready_drum()
	await tap(&"drum_click")
	check_eq(what(await _shoot()), &"lunge", "§3a step 1: Q does nothing - the next shot is the lunge")
	await finish()
	return true


## 4A, the revolver: Q a dry click - the chamber skipped, the whole cooldown
## spent; R a random chamber, the highlight off till the next F or Q, F/Q/R off
## 1.5 s. R does nothing elsewhere.
func test_4a_q_spends_the_cooldown_and_r_spins() -> bool:
	if not awaits("drum/preset", "rules 3a: the revolver 4A"):
		return true
	await _setup(4630, 4)
	_ready_drum()
	await tap(&"drum_click")
	check_near(drum.cooldown_left(), 6.0, "§3a.4 4A: Q, a dry click, spends the whole cooldown", 3.0 * TICK)
	check_eq(what(await _shoot()), &"lunge", "§3a.4 4A: the dry click skipped the wave")
	await finish()
	await _setup(4631, 4)
	_ready_drum()
	await tap(&"drum_spin")
	var spun_at := clock.now
	check(not drum.hammer_visible(), "§3a.4 after R the next chamber is not highlighted")
	var before := fired.size()
	await game_seconds(1.0)
	await tap(&"drum_fire")
	check_eq(fired.size(), before, "§3a.4 F is off 1 s after R")
	await game_seconds(1.6 - (clock.now - spun_at))
	var shot := await _shoot()
	check(not shot.is_empty(), "§3a.4 1.6 s after R, F fires")
	check(drum.hammer_visible(), "§3a.4 after the next F the highlight is back")
	await finish()
	for preset in [1, 2, 3, 5]:
		await _setup(4632 + preset, preset)
		_ready_drum()
		var hammer := drum.drum.hammer
		await tap(&"drum_spin")
		check_eq(drum.drum.hammer, hammer, "§3a preset %d: R does nothing" % preset)
		check(drum.is_ready(), "§3a preset %d: nor takes the drum away" % preset)
		await finish()
	return true


## 4B: any of the seven at random; Q and R do nothing; no highlight; the cursed
## chamber always a glitch; no misfires.
func test_4b_fires_any_of_seven_at_random_without_q_r_or_highlight() -> bool:
	if not awaits("drum/preset", "rules 3a: 4B at random"):
		return true
	await _setup(4640, 5)
	check(not drum.hammer_visible(), "§3a.5 4B: the next chamber is not highlighted")
	# 245 shots: 35 a chamber, sd 5.5; below 19 is 3 sd off.
	var counts: Dictionary = {}
	for i in 245:
		var shot := what(await _shoot())
		counts[shot] = int(counts.get(shot, 0)) + 1
	for id in STEP_3:
		check(int(counts.get(id, 0)) >= 19, "§3a.5 4B: %s comes about 1 in 7: %d of 245 (%s)" % [id, counts.get(id, 0), counts])
	check(not counts.has(&"misfire") and not counts.has(&"empty"), "§3a.8 4B: no misfires, the cursed chamber always a glitch: %s" % [counts])
	_ready_drum()
	var hammer := drum.drum.hammer
	await tap(&"drum_click")
	check_eq(drum.drum.hammer, hammer, "§3a.5 4B: Q does nothing")
	check(drum.is_ready(), "§3a.5 4B: nor spends the cooldown")
	await finish()
	return true


## The cursed chamber (3-4B): always a glitch, +12 psychosis, then the cooldown of
## 6 s; psychosis only where the cursed chamber is (hidden and 0 in steps 1-2).
func test_the_cursed_chamber_always_glitches_and_psychosis_lives_only_with_it() -> bool:
	if not awaits("drum/preset", "rules 3a: the cursed chamber"):
		return true
	for preset in [3, 4]:
		await _setup(4650 + preset, preset)
		for i in 6:
			await _shoot()
		var before := drum.psychosis_accumulated()
		var shot := await _shoot()
		check_eq(what(shot), &"cursed", "§3a.6 preset %d: the seventh chamber is the cursed one, a glitch" % preset)
		check_near(drum.psychosis_accumulated() - before, 12.0, "§3a.6 preset %d: +12 psychosis" % preset, 0.001)
		check_near(drum.cooldown_left(), 6.0, "§3a.1 preset %d: a cooldown of 6 s after the cursed shot too" % preset, 3.0 * TICK)
		check(overlay.hud.psychosis_bar.is_visible_in_tree(), "§3a.9 preset %d: the psychosis scale is shown" % preset)
		await finish()
	for preset in [1, 2]:
		await _setup(4660 + preset, preset)
		for i in 4:
			await _shoot()
		check_near(drum.psychosis_total(), 0.0, "§3a.9 preset %d: psychosis is 0" % preset)
		check(not overlay.hud.psychosis_bar.is_visible_in_tree(), "§3a.9 preset %d: its scale is hidden" % preset)
		await finish()
	return true


## No misfires in 1-4B (the tax 0); in the concept the tax of the two strong
## (10 % each) and the empty chambers by drum/empty_mode - 0 a misfire, 1 skipped.
func test_misfires_only_in_the_concept_and_its_empty_chambers() -> bool:
	if not awaits("drum/preset", "rules 3a: the empty chambers and the tax"):
		return true
	for preset in [1, 2, 3, 4]:
		await _setup(4670 + preset, preset)
		var misfires := 0
		for i in 14:
			var shot := what(await _shoot())
			if shot == &"misfire" or shot == &"empty":
				misfires += 1
		check_eq(misfires, 0, "§3a.8 preset %d: no misfires" % preset)
		await finish()
	# 105 shots: 30 empty (2 in 7), about 15 of the tax (20 % of the loaded 5 in 7).
	await _setup(4675, 6, {&"drum/empty_mode": 0.0})
	var counts: Dictionary = {}
	for i in 105:
		var shot := what(await _shoot())
		counts[shot] = int(counts.get(shot, 0)) + 1
	check(int(counts.get(&"empty", 0)) > 15, "§3a.7 empty_mode 0: the empty chambers misfire (2 in 7): %s" % [counts])
	check(int(counts.get(&"misfire", 0)) > 4, "§3a.8 the concept: the tax of the strong (20 %%) misfires too: %s" % [counts])
	check(not counts.has(&"nothing"), "control: every F of the concept gave a shot: %s" % [counts])
	for id: StringName in [&"chain", &"arson", &"casing"]:
		check(not counts.has(id), "§3a the concept loads no %s" % id)
	await finish()
	await _setup(4676, 6, {&"drum/empty_mode": 1.0})
	counts = {}
	for i in 70:
		var shot := what(await _shoot())
		counts[shot] = int(counts.get(shot, 0)) + 1
	check(not counts.has(&"empty"), "§3a.7 empty_mode 1: the empty chambers are skipped: %s" % [counts])
	check(int(counts.get(&"wave", 0)) > 5 and int(counts.get(&"stun", 0)) > 5, "control: the loaded chambers fire: %s" % [counts])
	await finish()
	return true


## Every preset: no modules from elites; a preset (set as the F1 panel does)
## starts a new run.
func test_no_loot_and_a_preset_starts_a_new_run() -> bool:
	if not awaits("drum/preset", "rules 3a: no loot, a new run"):
		return true
	for preset in [1, 3, 6]:
		await _setup(4680 + preset, preset)
		check_near(Tuning.f(&"loot/module_chance", -1.0), 0.0, "§3a preset %d: no modules from elites" % preset)
		await finish()
	await _setup(4685, 1)
	catch_restarts()
	unknob(&"drum/preset")
	edit_base(&"drum/preset", 3.0)
	await physics_frames(3)
	check(not restarts.is_empty(), "§3a a preset starts a new run")
	await finish()
	return true


## Q-15, fixed in 9281b53: the knobs keep 10 s, 3 s and 0.6 (the table Numbers);
## a preset 1-6 puts its 6 s, 1.5 s and 0 (rules 3a); -1 puts back the knobs' own.
func test_a_preset_puts_its_numbers_and_minus_1_puts_back_the_knobs_own() -> bool:
	if not awaits("drum/preset", "rules 3a: the presets' numbers"):
		return true
	for preset in [1, 4]:
		await _setup(4690 + preset, preset)
		check_near(Tuning.f(&"drum/cooldown", -1.0), 6.0, "§3a.1 preset %d: the cooldown is 6 s" % preset)
		check_near(Tuning.f(&"drum/spin_cooldown", -1.0), 1.5, "§3a.4 preset %d: the spin locks 1.5 s" % preset)
		check_near(Tuning.f(&"loot/module_chance", -1.0), 0.0, "§3a preset %d: no modules from elites" % preset)
		await finish()
	await start_main(4695)
	check_near(Tuning.f(&"drum/cooldown", -1.0), 10.0, "§3.3 preset -1 (as before): the cooldown is 10 s again")
	check_near(Tuning.f(&"drum/spin_cooldown", -1.0), 3.0, "§3.11 preset -1: the spin locks 3 s")
	check_near(Tuning.f(&"loot/module_chance", -1.0), 0.6, "§8.9 preset -1: elites drop a module 60 %% of the time")
	await finish()
	return true


## «Концепт целиком» (9281b53): any of the seven at random; Q and R do nothing;
## no highlight; the psychosis scale shown; the cursed chamber glitches only
## with its glitch recharged (rules 5.5), otherwise it misfires.
func test_the_concept_q_r_off_and_its_cursed_chamber_by_the_recharge() -> bool:
	if not awaits("drum/preset", "rules 3a: the whole concept"):
		return true
	var never := {&"psychosis/black_recharge_low": 100000.0, &"psychosis/black_recharge_high": 100000.0}
	await _setup(4696, 6, never)
	check(not drum.hammer_visible(), "§3a.5 the concept: the next chamber is not highlighted")
	check(overlay.hud.psychosis_bar.is_visible_in_tree(), "§3a.9 the concept: the psychosis scale is shown")
	_ready_drum()
	var hammer := drum.drum.hammer
	await tap(&"drum_click")
	await tap(&"drum_spin")
	check_eq(drum.drum.hammer, hammer, "§3a.5 the concept: Q and R do nothing")
	check(drum.is_ready(), "§3a.5 nor spend the cooldown")
	var counts: Dictionary = {}
	for i in 70:
		var shot := what(await _shoot())
		counts[shot] = int(counts.get(shot, 0)) + 1
	check(int(counts.get(&"cursed", 0)) <= 1, "§5.5 no recharge, no glitch: the cursed chamber glitches once at most: %s" % [counts])
	check(int(counts.get(&"cursed_misfire", 0)) >= 3, "§5.5 the cursed chamber with no glitch misfires: %s" % [counts])
	await finish()
	var soon := {&"psychosis/black_recharge_low": 0.01, &"psychosis/black_recharge_high": 0.01}
	await _setup(4697, 6, soon)
	counts = {}
	for i in 70:
		var shot := what(await _shoot())
		counts[shot] = int(counts.get(shot, 0)) + 1
	check(int(counts.get(&"cursed", 0)) >= 3 and not counts.has(&"cursed_misfire"), "§5.5 recharged each time, the cursed chamber always glitches: %s" % [counts])
	await finish()
	return true
