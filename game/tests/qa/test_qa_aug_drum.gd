## Acceptance, rules 8b.1-6 and the preamble (task 8, D-044; a942ec0, c1bb9da,
## 33613db, e054673): the drum of the rewards.
## The preamble: `run/rewards` 1 by default and `drum/preset` 1; 8b works in the tier
## (`run/structure` 1) with the presets 3 («Шаг 3») and 4 («Наган 4А»); at 0-2, 4B
## and 6, with `run/rewards` 0 and in the two levels of section 8 the drum of 3a.
## 1: a chamber is active (a module fires), passive (a misfire «ОСЕЧКА · «Имя»», the
## whole cooldown, the drum turns on) or empty (skipped); §8яу.1 (task 50): no cursed one -
## six chambers, no seal, no «КАМОРА ВСКРЫТА» (3 gone).
## 2: a run starts with the wave in chamber 1, the rest empty, no tax.
## 4 as §8яу.12-14 changed it: step 3's Q - the drum spins and fires a loaded chamber
## drawn evenly (an active its shot, a passive its misfire), for the charge, the hero
## held 0.35 s; one loaded chamber - Q fires it; 4A - the dry click costs the whole
## cooldown as before.
## 5: the next chamber seen always, after a spin of 4A too; a spin lands evenly on
## the loaded chambers (active, passive).
## 6: a passive augment is 3 of the psychosis base (the old base, qa_base LEGACY_22).
##
## The code (game-developer2's slice 8.2): DrumController rewards(), install(),
## step(), spin(), hammer_visible(); Drum chamber_info(), module_ids(); the
## passives' ids (ModuleDb.passive_ids).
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


## What a shot fired: the module; "passive:<id>" for a passive chamber's misfire;
## "empty" or "misfire" for the others.
static func what(shot: Dictionary) -> StringName:
	if shot.is_empty():
		return &"nothing"
	var module: StringName = shot.get("module", &"")
	match shot.get("outcome", &""):
		Drum.OUT_MODULE:
			return module
		Drum.OUT_MISFIRE:
			match String(shot.get("misfire_reason", "")):
				"passive":
					return StringName("passive:" + String(module))
				Drum.REASON_EMPTY:
					return &"empty"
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
	await _setup(8101, STEP_3)
	check_near(Tuning.default_of(&"run/rewards"), 1.0, "§8b run/rewards is 1 by default")
	# Rules 8d.21 (task 13): the drum's loop the code's default once its interface is in.
	check_near(Tuning.default_of(&"drum/preset"), 7.0, "§8d.21 drum/preset 7 by default")
	await finish()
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


## 2, 1: the wave in chamber 1, chambers 2-6 empty (§8яу.1: six chambers, no cursed one);
## the empty ones skipped - every shot is the wave; no misfire.
func test_a_run_starts_with_the_wave_alone_and_the_rest_is_skipped() -> bool:
	for preset in [STEP_3, NAGAN]:
		await _setup(8140 + preset, preset)
		var info := drum.drum.chamber_info(0)
		check_eq(info["module"], &"wave", "§8b.2 preset %d: chamber 1 holds the wave («Импульс Гарина»)" % preset)
		for chamber in range(1, 6):
			check_eq(drum.drum.chamber_info(chamber)["content"], Drum.HOLDS_EMPTY, "§8b.2 preset %d: chamber %d is empty" % [preset, chamber + 1])
		check_eq(drum.drum.chamber_count(), 6, "§8яу.1 preset %d: six chambers, no seventh cursed one" % preset)
		var before := drum.psychosis_accumulated()
		var seen: Array[StringName] = []
		for i in 9:
			seen.append(what(await _shoot()))
		var wanted: Array[StringName] = []
		wanted.resize(9)
		wanted.fill(&"wave")
		check_eq(seen, wanted, "§8b.1 preset %d: the empty chambers are skipped - the wave every shot" % preset)
		check_near(drum.psychosis_accumulated(), before, "§8яу.7 preset %d: clean shots add no psychosis" % preset)
		check_near(drum.cooldown_left(), COOLDOWN, "§3a.1 preset %d: a shot's cooldown 6 s" % preset, 3.0 * TICK)
		await finish()
	return true


## 4 as §8яу.12 has it: step 3 with one loaded chamber - Q fires it (the wave), for the charge
## (6 s), the hero held 0.35 s; no «ПРОПУСК» (it was: Q does nothing, 33613db).
func test_q_with_one_loaded_chamber_fires_it() -> bool:
	await _setup(8150, STEP_3)
	_ready_drum()
	var shots := fired.size()
	var captions_before := captions.size()
	var at := player.global_position
	await tap(&"drum_click")
	var pressed := clock.now - TICK
	var inward := _inward()
	hold(move_action(inward))
	await game_seconds(0.25)
	var held := flat_distance(player.global_position, at)
	await game_seconds(0.3)
	release(move_action(inward))
	check_eq(fired.size() - shots, 1, "§8яу.12 one loaded chamber: Q fires it")
	if fired.size() > shots:
		check_eq(what(fired[shots]), &"wave", "§8яу.12 the wave")
		check_eq(fired[shots].get("via"), &"q", "§8яу.33 the shot's record says Q")
	check_near(drum.cooldown_left() + (clock.now - pressed), COOLDOWN, "§8яу.12 the charge spent: the cooldown 6 s", 3.0 * TICK)
	check(held < 0.05, "§8яу.12 the hero held 0.35 s after Q (%.2f m in 0.25 s)" % held)
	check(flat_distance(player.global_position, at) > 0.3, "§8яу.12 then walks")
	check(not has_caption("ПРОПУСК", &"", captions_before), "§8яу.14 no step, no «ПРОПУСК»")
	check(has_caption(TITLES[&"wave"], &"", captions_before), "§8яу.12 the caption names the wave")
	await finish()
	return true


## 1: a passive augment's chamber - a dry misfire «ОСЕЧКА · «Имя»» for 1 s, the whole
## cooldown, nothing hit, no psychosis; the drum turns on to the next loaded chamber.
func test_a_passive_chamber_misfires_by_name_with_the_whole_cooldown() -> bool:
	for preset in [STEP_3, NAGAN]:
		await _setup(8160 + preset, preset)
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
		check_near(drum.psychosis_accumulated(), psychosis, "§8b.1, §8яу.4 preset %d: nor adds psychosis (a plain passive)" % preset)
		check_eq(what(await _shoot()), &"wave", "§8b.1 preset %d: the drum turned on - over the empty ones to the wave" % preset)
		await finish()
	return true


## 4 as §8яу.12-14 changed it: step 3's Q - a loaded chamber drawn evenly (the wave and three
## passives: 3000 presses, each a quarter, ±3 points as §8яу.34 asks at 6000 - 3.8 sd here); an
## active fires its module, a passive misfires; each the charge (6 s - a passive's too, no
## «Храповик»); the hammer past the drawn one. 4A: the dry click 6 s always, as before.
func test_q_of_step_3_fires_a_loaded_chamber_drawn_evenly_for_the_charge() -> bool:
	await _setup(8180, STEP_3)
	drum.install(1, &"kinetic")
	drum.install(2, &"five_year")
	drum.install(3, &"screen")
	await physics_frames(2)
	_ready_drum()
	var shots := fired.size()
	var at := player.global_position
	await tap(&"drum_click")
	var pressed := clock.now - TICK
	check_eq(fired.size() - shots, 1, "§8яу.12 Q by the key fires one chamber")
	if fired.size() > shots:
		var shot: Dictionary = fired[shots]
		check_near(drum.cooldown_left() + (clock.now - pressed), COOLDOWN, "§8яу.12 Q with %s: the charge spent, 6 s" % what(shot), 3.0 * TICK)
		check_eq(drum.drum.hammer, (int(shot["chamber"]) + 1) % 4, "§8яу.12 the hammer past the drawn chamber")
	var inward := _inward()
	hold(move_action(inward))
	await game_seconds(0.25)
	check(flat_distance(player.global_position, at) < 0.05, "§8яу.12 the hero is held 0.35 s")
	await game_seconds(0.3)
	release(move_action(inward))
	check(flat_distance(player.global_position, at) > 0.3, "§8яу.12 then walks")
	# 3000 presses straight.
	var counts: Dictionary = {}
	var cost_passive := true
	for i in 3000:
		_ready_drum()
		var before := fired.size()
		drum.dry_click()
		if fired.size() == before:
			failures.append("control: Q of a ready drum fired nothing")
			break
		var seen := what(fired[before])
		counts[seen] = int(counts.get(seen, 0)) + 1
		if seen.begins_with("passive:"):
			cost_passive = cost_passive and is_equal_approx(drum.cooldown_left(), COOLDOWN)
	for id: StringName in [&"wave", &"passive:kinetic", &"passive:five_year", &"passive:screen"]:
		var share := float(counts.get(id, 0)) / 3000.0
		check(absf(share - 0.25) <= 0.03, "§8яу.12, 34 Q draws %s a quarter of the time ±3 points: %.3f (%s)" % [id, share, counts])
	check_eq(counts.keys().size(), 4, "§8яу.12 only the loaded chambers come up: %s" % [counts])
	check(cost_passive, "§8яу.12, 16 a passive's misfire through Q costs the whole charge without «Храповик»")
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
## on the loaded chambers - never on an empty one.
func test_the_next_chamber_is_seen_and_a_spin_lands_evenly_on_the_loaded() -> bool:
	for preset in [STEP_3, NAGAN]:
		await _setup(8190 + preset, preset)
		check(drum.hammer_visible(), "§8b.5 preset %d: the next chamber is seen at the start" % preset)
		await _shoot()
		check(drum.hammer_visible(), "§8b.5 preset %d: and after a shot" % preset)
		await finish()
	# Three loaded: {wave 1, kinetic 3, lunge 5}.
	await _setup(8195, NAGAN)
	drum.install(2, &"kinetic")
	drum.install(4, &"lunge")
	_ready_drum()
	await tap(&"drum_spin")
	check(drum.hammer_visible(), "§8b.5 (33613db) 4A: after a spin the next chamber is still seen")
	check(int(drum.forecast().get("chamber", -1)) >= 0, "§8b.5 4A: the forecast names it")
	var counts := _spins(300)
	check_eq(_sorted_keys(counts), [0, 2, 4] as Array[int], "§8b.5 a spin lands on the loaded chambers only: %s" % [counts])
	check(_chi_square(counts, [0, 2, 4], 300) < 13.82, "§8b.5 evenly on the three (χ² < 13.82, p > 0.001): %s" % [counts])
	# A fourth joins the draw (§8яу.1: no cursed chamber to unseal any more).
	drum.install(5, &"stun")
	counts = _spins(400)
	check_eq(_sorted_keys(counts), [0, 2, 4, 5] as Array[int], "§8b.5 the fourth joins the draw: %s" % [counts])
	check(_chi_square(counts, [0, 2, 4, 5], 400) < 16.27, "§8b.5 evenly on the four (χ² < 16.27, p > 0.001): %s" % [counts])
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
	await _setup(8200, STEP_3)
	check_near(drum.psychosis_base(), 3.0, "§8b.6 the wave alone: 3")
	for row: Array in [[1, &"kinetic", 6.0], [2, &"arson", 14.0], [3, &"heartburst", 22.0], [4, &"lunge", 25.0], [5, &"stun", 28.0]]:
		drum.install(int(row[0]), row[1])
		check_near(drum.psychosis_base(), float(row[2]), "§8b.6 + %s: %.0f" % [row[1], float(row[2])])
	# Full (six chambers, §8яу.1): a replacement anywhere.
	drum.install(1, &"chain")
	check_near(drum.psychosis_base(), 28.0, "§8b.6 «Кинетик» (3) replaced by the chain (3): 28")
	drum.install(2, &"casing")
	check_near(drum.psychosis_base(), 23.0, "§8b.6 the arson (8) replaced by the casing (3): 23")
	await finish()
	return true
