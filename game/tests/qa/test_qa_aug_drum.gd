## Acceptance, rules 8b.1-6 and the preamble (task 8, D-044; a942ec0, c1bb9da,
## 33613db, e054673): the drum of the rewards.
## The preamble: `run/rewards` 1 by default and `drum/preset` 1; 8b works in the tier
## (`run/structure` 1) with the presets 3 («Шаг 3») and 4 («Наган 4А»); at 0-2, 4B
## and 6, with `run/rewards` 0 and in the two levels of section 8 the drum of 3a.
## 1: a chamber is active (a module fires), passive (a misfire «ОСЕЧКА · «Имя»», the
## whole cooldown, the drum turns on), empty (skipped) or the cursed one (3a.6).
## 2: a run starts with the wave in chamber 1, the rest empty, no tax.
## 3: the cursed chamber sealed - no shot, skipped - till 3 augments are in the drum
## (`drum/cursed_unseal`), then «КАМОРА ВСКРЫТА» for 1.5 s.
## 4: step 3 - Q with a passive or the unsealed cursed chamber under the hammer costs
## half the cooldown (`drum/passive_skip_cost` 0.5), with an active one nothing; one
## chamber the hammer can stand on - Q does nothing, no pause; 4A - the dry click
## costs the whole cooldown as before.
## 5: the next chamber seen always, after a spin of 4A too; a spin lands evenly on
## the loaded chambers (active, passive, the unsealed cursed one).
## 6: a passive augment is 3 of the psychosis base.
##
## The code (game-developer2's slice 8.2): DrumController rewards(), install(),
## step(), spin(), hammer_visible(); Drum chamber_info(), module_ids(); the
## passives' ids (ModuleDb.passive_ids). Until the code holds `drum/cursed_unseal`,
## PENDING.
extends "res://tests/qa/qa_base.gd"

const STEP_3 := 3
const NAGAN := 4
## Rules 3a.1: the presets' cooldown.
const COOLDOWN := 6.0
const ACTIVES: Array[StringName] = [&"wave", &"lunge", &"stun", &"chain", &"arson", &"casing", &"heartburst"]
const STEP_3_MODULES: Array[StringName] = [&"wave", &"lunge", &"stun", &"chain", &"arson", &"casing"]
## The lunge flies at once here: these tests count chambers (rules 3a's lunge has its
## own suite). No hazards, no harm.
const CALM := {
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"player/max_hp": 100000.0,
	&"module/lunge/speed": 1000.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0,
}
## 8b: the tier and the rewards.
const REWARDS := {&"run/rewards": 1.0, &"run/structure": 1.0}


func _setup(run_seed: int, preset: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, CALM.merged(REWARDS).merged({&"drum/preset": float(preset)}).merged(knobs, true))
	no_hit_stop()
	await stage()
	# A live enemy away from the hero: the drum acts only in a fight.
	spawn(&"creep", player.global_position + _inward() * 9.0)
	await physics_frames(3)


## Into the room from where the hero stands.
func _inward() -> Vector3:
	var to := arena.global_position - player.global_position
	to.y = 0.0
	return to.normalized() if to.length() > 0.5 else Vector3.FORWARD


func _ready_drum() -> void:
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)


## Presses F with the drum ready until a shot comes; its record, or {} when none came.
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


## What a shot fired: the module; "cursed" for a glitch; "passive:<id>" for a passive
## chamber's misfire; "empty", "cursed_misfire" or "misfire" for the others.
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
			match String(shot.get("misfire_reason", "")):
				"passive":
					return StringName("passive:" + String(module))
				Drum.REASON_EMPTY:
					return &"empty"
				Drum.REASON_BLACK_EMPTY:
					return &"cursed_misfire"
			return &"misfire"
	return StringName(shot.get("outcome", &""))


func _sorted(ids: Array[StringName]) -> Array[String]:
	var out: Array[String] = []
	for id in ids:
		out.append(String(id))
	out.sort()
	return out


## The preamble: where 8b works and where the drum of 3a stays.
func test_8b_only_in_the_tier_at_step_3_and_4a_with_run_rewards_1() -> bool:
	if not awaits("run/rewards", "rules 8b (preamble): run/rewards"):
		return true
	await _setup(8101, STEP_3)
	check_near(Tuning.default_of(&"run/rewards"), 1.0, "§8b run/rewards is 1 by default")
	# Rules 8d.21 (task 13): the drum's loop the code's default once its interface is in.
	if code_holds("провернуть камору"):
		check_near(Tuning.default_of(&"drum/preset"), 7.0, "§8d.21 drum/preset 7 by default")
	else:
		check_near(Tuning.default_of(&"drum/preset"), 1.0, "§8b (33613db) drum/preset stays 1 by default")
	await finish()
	if not awaits("drum/cursed_unseal", "rules 8b.2: the drum of the rewards"):
		return true
	for preset in [STEP_3, NAGAN]:
		await _setup(8102 + preset, preset)
		check_eq(drum.drum.module_ids(), [&"wave"] as Array[StringName], "§8b.2 preset %d, run/rewards 1, the tier: the wave alone" % preset)
		await finish()
	# Off: the presets 1, 2, 4B (5) and 6 with run/rewards 1.
	for row: Array in [[1, [&"wave", &"lunge", &"stun"]], [2, [&"wave", &"lunge", &"stun"]],
			[5, STEP_3_MODULES], [6, [&"wave", &"lunge", &"stun", &"heartburst"]]]:
		await _setup(8110 + int(row[0]), int(row[0]))
		var wanted: Array[StringName] = []
		wanted.assign(row[1])
		check_eq(_sorted(drum.drum.module_ids()), _sorted(wanted), "§8b preset %d: rules 8a and the drum of 3a, not 8b" % row[0])
		await finish()
	# Off: run/rewards 0 at 3 and 4A; the two levels of section 8 (R-39).
	for preset in [STEP_3, NAGAN]:
		await _setup(8120 + preset, preset, {&"run/rewards": 0.0})
		check_eq(drum.drum.module_ids(), STEP_3_MODULES, "§8b run/rewards 0, preset %d: the six modules of 3a" % preset)
		await finish()
		await _setup(8130 + preset, preset, {&"run/structure": 0.0})
		check_eq(drum.drum.module_ids(), STEP_3_MODULES, "§8b (R-39) run/structure 0, preset %d: not 8b, the six of 3a" % preset)
		await finish()
	return true


## The playtest's two arms (33613db) start the drum of 8b.
func test_the_playtest_configs_arm_8b() -> bool:
	for row: Array in [["task-8_step3.cfg", STEP_3], ["task-8_nagan.cfg", NAGAN]]:
		var config := ConfigFile.new()
		var path := ProjectSettings.globalize_path("res://").path_join("../docs/playtest/" + String(row[0])).simplify_path()
		check_eq(config.load(path), OK, "control: %s is read" % row[0])
		check_near(float(config.get_value("tuning", "run/rewards", -1.0)), 1.0, "§8b %s: run/rewards 1" % row[0])
		check_near(float(config.get_value("tuning", "drum/preset", -1.0)), float(row[1]), "§8b %s: the preset %d" % [row[0], row[1]])
	return true


## 2, 1: the wave in chamber 1, chambers 2-6 empty, 7 the cursed one sealed; the
## empty and the sealed ones skipped - every shot is the wave; no misfire, no glitch.
func test_a_run_starts_with_the_wave_alone_and_the_rest_is_skipped() -> bool:
	if not awaits("drum/cursed_unseal", "rules 8b.1-3: the start of the drum"):
		return true
	for preset in [STEP_3, NAGAN]:
		await _setup(8140 + preset, preset)
		var info := drum.drum.chamber_info(0)
		check_eq(info["module"], &"wave", "§8b.2 preset %d: chamber 1 holds the wave («Импульс Гарина»)" % preset)
		for chamber in range(1, 6):
			check_eq(drum.drum.chamber_info(chamber)["content"], Drum.HOLDS_EMPTY, "§8b.2 preset %d: chamber %d is empty" % [preset, chamber + 1])
		check_eq(drum.drum.black_chamber(), 6, "§8b.1 preset %d: chamber 7 is the cursed one" % preset)
		var before := drum.psychosis_accumulated()
		var seen: Array[StringName] = []
		for i in 9:
			seen.append(what(await _shoot()))
		var wanted: Array[StringName] = []
		wanted.resize(9)
		wanted.fill(&"wave")
		check_eq(seen, wanted, "§8b.1-3 preset %d: the empty chambers and the sealed one are skipped - the wave every shot" % preset)
		check_near(drum.psychosis_accumulated(), before, "§8b.3 preset %d: the sealed chamber never glitches" % preset)
		check_near(drum.cooldown_left(), COOLDOWN, "§3a.1 preset %d: a shot's cooldown 6 s" % preset, 3.0 * TICK)
		await finish()
	return true


## 4: in step 3 with one chamber the hammer can stand on, Q does nothing: no turn,
## no cooldown, no pause, no «ПРОПУСК».
func test_q_with_one_loaded_chamber_does_nothing() -> bool:
	if not awaits("drum/cursed_unseal", "rules 8b.4: Q with the wave alone"):
		return true
	await _setup(8150, STEP_3)
	_ready_drum()
	var at := player.global_position
	var steps_before := fired.filter(func(f: Dictionary) -> bool: return f.get("outcome") == Drum.OUT_STEP).size()
	var captions_before := captions.size()
	await tap(&"drum_click")
	var inward := _inward()
	hold(move_action(inward))
	await game_seconds(0.2)
	release(move_action(inward))
	check(drum.is_ready(), "§8b.4 (33613db) one chamber: Q spends no cooldown")
	check_eq(fired.filter(func(f: Dictionary) -> bool: return f.get("outcome") == Drum.OUT_STEP).size(), steps_before, "§8b.4 one chamber: Q turns nothing")
	check(flat_distance(player.global_position, at) > 0.5, "§8b.4 one chamber: no pause of 0.35 s - the hero walks at once (%.2f m in 0.2 s)" % flat_distance(player.global_position, at))
	check(not has_caption("ПРОПУСК", &"", captions_before), "§8b.4 one chamber: no «ПРОПУСК»")
	check_eq(what(await _shoot()), &"wave", "control: the wave fires next")
	await finish()
	return true


## 1: a passive augment's chamber - a dry misfire «ОСЕЧКА · «Имя»» for 1 s, the whole
## cooldown, nothing hit, no psychosis; the drum turns on to the next loaded chamber.
func test_a_passive_chamber_misfires_by_name_with_the_whole_cooldown() -> bool:
	if not awaits("drum/cursed_unseal", "rules 8b.1: the passive's misfire"):
		return true
	for preset in [STEP_3, NAGAN]:
		# The seal by its knob at 3 (task 32 T1 makes its default 2: with two augments the cursed one would be open
		# and the hammer stop on it - another rule's case, the unseal's own test's).
		await _setup(8160 + preset, preset, {&"drum/cursed_unseal": 3.0})
		drum.install(2, &"kinetic")
		check_eq(what(await _shoot()), &"wave", "control: the wave first")
		# A creep right by the hero: a shot of anything would reach it.
		var near := spawn(&"creep", player.global_position + _inward() * 1.5)
		await physics_frames(3)
		var hits_before := enemy_hits.size()
		var psychosis := drum.psychosis_accumulated()
		var shot := await _shoot()
		check_eq(what(shot), &"passive:kinetic", "§8b.1 preset %d: chamber 3 holds «Кинетик» - a passive one: a misfire" % preset)
		check_eq(overlay.hud.shot_caption.shown_text(), "ОСЕЧКА · «Кинетик»", "§8b.1 preset %d: the caption word for word" % preset)
		var since := clock.now - float(shot.get("t", clock.now))
		check_near(overlay.hud.shot_caption.time_left() + since, 1.0, "§10.5 for 1 s from the shot", 2.0 * TICK + 0.001)
		check_near(drum.cooldown_left(), COOLDOWN, "§8b.1 preset %d: the whole cooldown" % preset, 3.0 * TICK)
		check(hits_on(near, hits_before).is_empty(), "§8b.1 preset %d: the misfire hits nothing" % preset)
		check_near(drum.psychosis_accumulated(), psychosis, "§8b.1 preset %d: nor adds psychosis" % preset)
		check_eq(what(await _shoot()), &"wave", "§8b.1 preset %d: the drum turned on - over the empty and the sealed ones to the wave" % preset)
		await finish()
	return true


## 3: sealed with 1 and 2 augments; the third (a passive one counts) unseals it -
## «КАМОРА ВСКРЫТА» for 1.5 s; then it fires a glitch of 3a.6 (+12).
const DRUM_CODE := "res://drum/drum_controller.gd"
const UNSEAL_32 := "&\"drum/cursed_unseal\": 2.0"


func test_the_cursed_chamber_unseals_with_the_third_augment() -> bool:
	if not awaits("drum/cursed_unseal", "rules 8b.3: the seal"):
		return true
	await _setup(8170, STEP_3, {&"drum/cursed_unseal": 3.0})
	# Its default by the rule: 3 (8b.3), 2 since task 32 T1 (the author's balance, 8в.11) - by the code's own line.
	code_holds("")
	var unseal_rule := 2.0 if String(_game_sources.get(DRUM_CODE, "")).contains(UNSEAL_32) else 3.0
	check_near(Tuning.default_of(&"drum/cursed_unseal"), unseal_rule, "§8b.3 drum/cursed_unseal's default is %d" % int(unseal_rule))
	# The seal itself with the knob at 3 (the test's): sealed with 1 and 2 augments, the third unseals it.
	drum.install(1, &"lunge")
	var seen: Array[StringName] = []
	for i in 5:
		seen.append(what(await _shoot()))
	check_eq(seen, [&"wave", &"lunge", &"wave", &"lunge", &"wave"] as Array[StringName], "§8b.3 two augments: still sealed, never fired")
	await game_seconds(1.2)
	drum.install(4, &"kinetic")
	await physics_frames(1)
	check_eq(overlay.hud.shot_caption.shown_text(), "КАМОРА ВСКРЫТА", "§8b.3 the third (a passive one) unseals it: «КАМОРА ВСКРЫТА»")
	check_near(overlay.hud.shot_caption.time_left(), 1.5, "§8b.3 for 1.5 s", 2.0 * TICK + 0.001)
	# The hammer is past the wave now (chamber 2, the lunge).
	seen = []
	var psychosis := drum.psychosis_accumulated()
	for i in 4:
		seen.append(what(await _shoot()))
	check_eq(seen, [&"lunge", &"passive:kinetic", &"cursed", &"wave"] as Array[StringName], "§8b.3 unsealed: the cursed chamber fires by the preset")
	check_near(drum.psychosis_accumulated() - psychosis, 12.0, "§3a.6 its glitch: +12 psychosis", 0.001)
	await finish()
	return true


## 4: step 3 - Q with an active one free; with a passive one or the unsealed cursed
## one half the cooldown (3 s), the hero held 0.35 s; 4A - the dry click 6 s always.
func test_q_of_step_3_prices_a_passive_and_the_cursed_half_the_cooldown() -> bool:
	if not awaits("drum/cursed_unseal", "rules 8b.4: the price of a step"):
		return true
	await _setup(8180, STEP_3)
	check_near(Tuning.default_of(&"drum/passive_skip_cost"), 0.5, "§8b.4 drum/passive_skip_cost is 0.5")
	drum.install(1, &"lunge")
	drum.install(2, &"kinetic")
	# The hammer on the wave: wave -> lunge -> kinetic -> cursed -> wave.
	for row: Array in [[&"wave", 0.0], [&"lunge", 0.0], [&"kinetic", COOLDOWN * 0.5], [&"cursed", COOLDOWN * 0.5]]:
		_ready_drum()
		await tap(&"drum_click")
		# Still before the walk: the lock began with Q.
		var at := player.global_position
		var label := "§8b.4 step 3: Q with %s under the hammer" % row[0]
		check_near(drum.cooldown_left(), float(row[1]), label + " costs %.1f s" % float(row[1]), 3.0 * TICK)
		var inward := _inward()
		hold(move_action(inward))
		await game_seconds(0.25)
		check(flat_distance(player.global_position, at) < 0.05, label + ": the hero is held 0.35 s")
		await game_seconds(0.3)
		release(move_action(inward))
		check(flat_distance(player.global_position, at) > 0.3, label + ": then walks")
		# Standing still again before the next Q.
		await game_seconds(0.3)
	check_eq(what(await _shoot()), &"wave", "§8b.4 four steps went round to the wave")
	await finish()
	await _setup(8181, NAGAN)
	drum.install(1, &"kinetic")
	for under in [&"wave", &"kinetic"]:
		_ready_drum()
		await tap(&"drum_click")
		check_near(drum.cooldown_left(), COOLDOWN, "§8b.4 4A: the dry click with %s under the hammer costs the whole 6 s" % under, 3.0 * TICK)
	await finish()
	return true


## 5: the next chamber is seen always, in 4A after a spin too; a spin lands evenly
## on the loaded chambers - never on an empty one or the sealed one.
func test_the_next_chamber_is_seen_and_a_spin_lands_evenly_on_the_loaded() -> bool:
	if not awaits("drum/cursed_unseal", "rules 8b.5: the highlight and the spin"):
		return true
	for preset in [STEP_3, NAGAN]:
		await _setup(8190 + preset, preset)
		check(drum.hammer_visible(), "§8b.5 preset %d: the next chamber is seen at the start" % preset)
		await _shoot()
		check(drum.hammer_visible(), "§8b.5 preset %d: and after a shot" % preset)
		await finish()
	# Three loaded, the cursed one kept sealed: {wave 1, kinetic 3, lunge 5}.
	await _setup(8195, NAGAN, {&"drum/cursed_unseal": 4.0})
	drum.install(2, &"kinetic")
	drum.install(4, &"lunge")
	_ready_drum()
	await tap(&"drum_spin")
	check(drum.hammer_visible(), "§8b.5 (33613db) 4A: after a spin the next chamber is still seen")
	check(int(drum.forecast().get("chamber", -1)) >= 0, "§8b.5 4A: the forecast names it")
	var counts := _spins(300)
	check_eq(_sorted_keys(counts), [0, 2, 4] as Array[int], "§8b.5 a spin lands on the loaded chambers only: %s" % [counts])
	check(_chi_square(counts, [0, 2, 4], 300) < 13.82, "§8b.5 evenly on the three (χ² < 13.82, p > 0.001): %s" % [counts])
	# The fourth unseals the cursed one: it joins the draw.
	drum.install(5, &"stun")
	counts = _spins(400)
	check_eq(_sorted_keys(counts), [0, 2, 4, 5, 6] as Array[int], "§8b.5 the unsealed cursed one joins the draw: %s" % [counts])
	check(_chi_square(counts, [0, 2, 4, 5, 6], 400) < 18.47, "§8b.5 evenly on the five (χ² < 18.47, p > 0.001): %s" % [counts])
	await finish()
	return true


## `count` spins of the ready drum: chamber -> how many times the hammer landed there.
func _spins(count: int) -> Dictionary:
	var out: Dictionary = {}
	for i in count:
		_ready_drum()
		if not drum.spin():
			failures.append("control: a spin of the ready drum was refused")
			break
		var at := drum.drum.hammer
		out[at] = int(out.get(at, 0)) + 1
	_ready_drum()
	return out


static func _sorted_keys(counts: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for key in counts:
		out.append(int(key))
	out.sort()
	return out


static func _chi_square(counts: Dictionary, cells: Array, total: int) -> float:
	var expected := float(total) / float(cells.size())
	var sum := 0.0
	for cell in cells:
		var seen := float(counts.get(cell, 0))
		sum += (seen - expected) * (seen - expected) / expected
	return sum


## 6: a passive augment is 3 of the base, the actives as rules 4 (the arson and the
## heartburst handmade 8, the lunge and the stun ordinary 3); at once at an install
## and a replacement.
func test_a_passive_counts_3_in_the_psychosis_base() -> bool:
	if not awaits("drum/cursed_unseal", "rules 8b.6: the psychosis base"):
		return true
	await _setup(8200, STEP_3)
	check_near(drum.psychosis_base(), 3.0, "§8b.6 the wave alone: 3")
	for row: Array in [[1, &"kinetic", 6.0], [2, &"arson", 14.0], [3, &"heartburst", 22.0], [4, &"lunge", 25.0], [5, &"stun", 28.0]]:
		drum.install(int(row[0]), row[1])
		check_near(drum.psychosis_base(), float(row[2]), "§8b.6 + %s: %.0f" % [row[1], float(row[2])])
	# Full: a replacement anywhere but the cursed one.
	drum.install(1, &"chain")
	check_near(drum.psychosis_base(), 28.0, "§8b.6 «Кинетик» (3) replaced by the chain (3): 28")
	drum.install(2, &"casing")
	check_near(drum.psychosis_base(), 23.0, "§8b.6 the arson (8) replaced by the casing (3): 23")
	await finish()
	return true
