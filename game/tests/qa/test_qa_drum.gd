## Acceptance, rules section 3: the drum in a fight, "Рулетка" and "Наган".
extends "res://tests/qa/qa_base.gd"

## The hero and a lone enemy far from him: the room has somebody alive, and no
## module reaches him (the chain reaches 7 m, the heartburst 7 m).
const HERO := Vector3(-8.0, 0.0, 5.0)
const KEEPER := Vector3(10.0, 0.0, 5.0)
## Rules 3.1: the filling order and the chamber (1..7) each starting module goes to.
const STARTERS: Array[StringName] = [&"wave", &"chain", &"stim", &"casing", &"ram"]
const STARTER_CHAMBERS: Array[int] = [1, 3, 5, 2, 4]
const NO_GLITCH := {&"psychosis/black_recharge_low": 100000.0, &"psychosis/black_recharge_high": 100000.0}

var keeper: Enemy


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, knobs)
	no_hit_stop()
	await stage()
	place_player(HERO)
	aim(Vector3.LEFT)
	keeper = spawn(&"creep", KEEPER)
	await physics_frames(2)


## Rules numbering 1..7 of what the drum holds.
func _chambers() -> Array[StringName]:
	var out: Array[StringName] = []
	for chamber in 6:
		out.append(drum.drum.module_at(chamber))
	return out


func test_seven_chambers_filled_by_drum_start_modules_in_the_rules_order() -> bool:
	for count: int in [3, 5, 1]:
		await _setup(1500 + count, {&"drum/start_modules": float(count)})
		var wanted: Array[StringName] = [&"", &"", &"", &"", &"", &""]
		for i in count:
			wanted[STARTER_CHAMBERS[i] - 1] = STARTERS[i]
		check_eq(_chambers(), wanted, "§3.1 drum/start_modules %d fills chambers 1-6 as the rules say" % count)
		check(not drum.drum.glitch_loaded, "§3.1/§5.5 the black chamber (7) starts empty")
		check_eq(Drum.CHAMBERS, 7, "§3.1 seven chambers")
		await finish()
	return true


func test_drum_works_only_while_enemies_live_spawn_marks_included() -> bool:
	await start_main(1510, {&"drum/mode": 1.0})
	no_hit_stop()
	var marked := 0
	for enemy in waves.get_enemies():
		if not (enemy as Enemy).is_active():
			marked += 1
	check_eq(marked, waves.alive_count(), "control: every enemy of the first wave is under its spawn mark")
	await tap(&"drum_fire")
	check_eq(fired.size(), 1, "§3.2 enemies under their spawn marks count: F fires")
	check(not overlay.hud.drum_widget.is_dimmed(), "§3.2 the widget is lit")
	# The room is emptied.
	await stage()
	var cooldown := drum.cooldown_left()
	var recharge := drum.recharge_left()
	check(cooldown > 0.0 and recharge > 0.0, "control: the cooldown and the recharge are running")
	await game_seconds(2.0)
	check_near(drum.cooldown_left(), cooldown, "§3.2 without enemies the cooldown stands")
	check_near(drum.recharge_left(), recharge, "§3.2 and the black chamber recharge stands")
	check(overlay.hud.drum_widget.is_dimmed(), "§3.2 the widget is dimmed")
	# Ready, but nobody to shoot at: F, Q and R do nothing.
	knob(&"drum/cooldown", 0.0)
	drum.drum.hammer = 0
	drum.advance(100.0)
	var hammer := drum.drum.hammer
	for action: StringName in [&"drum_fire", &"drum_click", &"drum_spin"]:
		await tap(action)
		await physics_frames(1)
	check_eq(fired.size(), 1, "§3.2 F and Q do nothing without enemies")
	check_eq(spun, 0, "§3.2 R does nothing without enemies")
	check_eq(drum.drum.hammer, hammer, "§3.2 the hammer does not move")
	# An enemy appears: the timers go on.
	unknob(&"drum/cooldown")
	spawn(&"creep", KEEPER)
	await game_seconds(1.0)
	check(drum.recharge_left() < recharge - 0.9, "§3.2 with an enemy the recharge runs again")
	await finish()
	return true


## Hammers `action` every other tick until the drum acts (fired or spun grows) or
## `limit` s pass. Returns the game time of the act, -1 when there was none.
func _hammer(action: StringName, limit: float) -> float:
	var shots := fired.size()
	var spins := spun
	var until := clock.now + limit
	var tick := 0
	while clock.now < until:
		if tick % 2 == 0:
			Input.action_press(action)
		else:
			Input.action_release(action)
		var before := clock.now
		await physics_frames(1)
		tick += 1
		if fired.size() > shots or spun > spins:
			Input.action_release(action)
			return before
	Input.action_release(action)
	return -1.0


func test_f_acts_at_once_then_10_s_of_cooldown_after_a_module_a_misfire_and_a_click() -> bool:
	await _setup(1511, {&"drum/mode": 1.0})
	var enemy_hp := keeper.health.hp
	var hero_hp := player.health.hp
	var psychosis := drum.psychosis_total()
	# Chamber 1: the wave.
	var pressed := clock.now
	await tap(&"drum_fire")
	check_eq(fired.size(), 1, "§3.3 F acts at once")
	if fired.size() == 1:
		check_near(fired[0]["t"] - pressed, TICK, "§3.3 on the tick the key is read", TICK + 0.0001)
		check_eq(fired[0]["outcome"], Drum.OUT_MODULE, "§3.4 a loaded chamber fires its module")
	var last: float = fired[0]["t"] if fired.size() == 1 else clock.now
	check(has_caption(TITLES[&"wave"], &"module"), "§3.5/§10.5/§8b.23 the caption names the module")
	# Chamber 2: empty, a misfire; it comes 10 s after the shot.
	denied = 0
	var at := await _hammer(&"drum_fire", 11.0)
	check_near(at - last, 10.0, "§3.3 the next F acts 10 s after the shot", 3.0 * TICK)
	check(denied > 10, "§3.3 F during the cooldown is only denied (the not-ready sound): %d" % denied)
	check_eq(fired.size(), 2, "§3.3 nothing fires during the cooldown")
	if fired.size() == 2:
		check_eq(fired[1]["outcome"], Drum.OUT_MISFIRE, "§3.4 an empty chamber misfires")
		check_eq(fired[1]["chamber"], 1, "§3.10 the second shot is chamber 2")
	check(has_caption("ОСЕЧКА", &"misfire"), "§3.5 a misfire says «ОСЕЧКА»")
	check_near(keeper.health.hp, enemy_hp, "§3.5 a misfire does nothing else: the enemy is untouched")
	check_near(player.health.hp, hero_hp, "§3.5 the hero is untouched")
	check_near(drum.psychosis_total(), psychosis, "§3.5 psychosis is unchanged")
	last = at
	# Chamber 3: a dry click, also 10 s after the misfire.
	at = await _hammer(&"drum_click", 11.0)
	check_near(at - last, 10.0, "§3.3 the cooldown after a misfire is 10 s too", 3.0 * TICK)
	if fired.size() == 3:
		check_eq(fired[2]["outcome"], Drum.OUT_SKIP, "§3.12 Q skips the chamber")
	last = at
	at = await _hammer(&"drum_fire", 11.0)
	check_near(at - last, 10.0, "§3.3 the cooldown after a dry click is 10 s too", 3.0 * TICK)
	if fired.size() == 4:
		check_eq(fired[3]["chamber"], 3, "§3.10/§3.12 after the click the hammer moved on: chamber 4 fires")
	await finish()
	return true


func test_revolver_fires_chamber_after_chamber_and_goes_round() -> bool:
	var knobs := NO_GLITCH.duplicate()
	knobs[&"drum/mode"] = 1.0
	knobs[&"drum/cooldown"] = 0.2
	await _setup(1512, knobs)
	check_eq(drum.drum.hammer, 0, "§3.10 the hammer starts on chamber 1")
	# Rules 3.1 and 3.4: 1 wave, 2 empty, 3 chain, 4 empty, 5 stim, 6 empty, 7 black (no glitch), 1 again.
	var wanted: Array[StringName] = [
		Drum.OUT_MODULE, Drum.OUT_MISFIRE, Drum.OUT_MODULE, Drum.OUT_MISFIRE,
		Drum.OUT_MODULE, Drum.OUT_MISFIRE, Drum.OUT_MISFIRE, Drum.OUT_MODULE,
	]
	for i in wanted.size():
		await _hammer(&"drum_fire", 1.0)
	check_eq(fired.size(), 8, "control: eight shots")
	for i in mini(fired.size(), 8):
		check_eq(fired[i]["chamber"], i % 7, "§3.10 shot %d is chamber %d" % [i + 1, i % 7 + 1])
		check_eq(fired[i]["outcome"], wanted[i], "§3.4 shot %d (chamber %d)" % [i + 1, i % 7 + 1])
	check(has_caption(TITLES[&"chain"], &"module") and has_caption(TITLES[&"stim"], &"module"), "§3.5/§8b.23 the captions name the modules")
	# The black chamber with a glitch: the glitch fires.
	drum.drum.load_glitch()
	for i in (Drum.BLACK - drum.drum.hammer + 7) % 7:
		await _hammer(&"drum_click", 1.0)
	check_eq(drum.drum.hammer, Drum.BLACK, "control: clicks bring the hammer to chamber 7")
	check(drum.drum.glitch_loaded, "control: the glitch is loaded")
	await _hammer(&"drum_click", 1.0)
	check(drum.drum.glitch_loaded, "§3.12 a click on the black chamber leaves the glitch in it")
	check_eq(fired[fired.size() - 1]["outcome"], Drum.OUT_SKIP, "§3.12 the click is a skip")
	check(has_caption("ПРОПУСК", &"skip"), "§3.12 the caption says «ПРОПУСК»")
	for i in 6:
		await _hammer(&"drum_click", 1.0)
	await _hammer(&"drum_fire", 1.0)
	check_eq(fired[fired.size() - 1]["outcome"], Drum.OUT_GLITCH, "§3.4 the black chamber with a glitch fires the glitch")
	check(has_caption("СБОЙ", &"glitch"), "§6 the caption says «СБОЙ»")
	check(not drum.drum.glitch_loaded, "§5.5 the glitch is spent")
	await finish()
	return true


func test_spin_needs_a_ready_drum_and_locks_f_q_r_for_3_s() -> bool:
	await _setup(1513, {&"drum/mode": 1.0})
	await tap(&"drum_fire")
	check_eq(fired.size(), 1, "control: a shot")
	await tap(&"drum_spin")
	await physics_frames(1)
	check_eq(spun, 0, "§3.11 R during the cooldown does nothing")
	var at := await _hammer(&"drum_spin", 11.0)
	check(at > 0.0 and spun == 1, "§3.11 R works on a ready drum")
	var spun_at := at
	denied = 0
	for action: StringName in [&"drum_fire", &"drum_click", &"drum_spin"]:
		await tap(action)
		await physics_frames(1)
	check_eq(fired.size(), 1, "§3.11 after a spin F and Q do nothing")
	check_eq(spun, 1, "§3.11 nor R")
	check_eq(denied, 3, "§3.11 each is denied")
	at = await _hammer(&"drum_fire", 4.0)
	check_near(at - spun_at, 3.0, "§3.11 the drum is locked for 3 s after the spin", 3.0 * TICK)
	await finish()
	return true


func test_spin_lands_on_any_of_seven_chambers() -> bool:
	await _setup(1514, NO_GLITCH.merged({&"drum/mode": 1.0}))
	var counts: Array[int] = [0, 0, 0, 0, 0, 0, 0]
	var spins := 700
	for i in spins:
		drum.advance(3.5)
		drum.spin()
		counts[drum.drum.hammer] += 1
	# 100 expected per chamber, sigma about 9.3.
	for chamber in 7:
		check(counts[chamber] >= 70 and counts[chamber] <= 130, "§3.11 the spin lands on chamber %d about 1/7 of the time: %d of %d" % [chamber + 1, counts[chamber], spins])
	await finish()
	return true


func test_dry_click_needs_a_ready_drum_and_skips_without_effect() -> bool:
	await _setup(1515, {&"drum/mode": 1.0})
	place_player(KEEPER + Vector3(-2.0, 0.0, 0.0))
	await physics_frames(2)
	var hp := keeper.health.hp
	await tap(&"drum_click")
	await physics_frames(1)
	check_eq(fired.size(), 1, "§3.12 Q on a ready drum")
	if fired.size() == 1:
		check_eq(fired[0]["outcome"], Drum.OUT_SKIP, "§3.12 skips the chamber under the hammer")
		check_eq(fired[0]["module"], &"wave", "§3.12 the wave of chamber 1")
	check_near(keeper.health.hp, hp, "§3.12 without its effect: the enemy 2 m away is untouched")
	check_eq(drum.drum.hammer, 1, "§3.10 the drum turns by one after Q")
	check(not drum.is_ready(), "§3.12 a full cooldown follows")
	check_near(drum.cooldown_left(), 10.0, "§3.12 of 10 s", 2.0 * TICK)
	await tap(&"drum_click")
	await physics_frames(1)
	check_eq(fired.size(), 1, "§3.12 Q during the cooldown does nothing")
	await finish()
	return true


func test_peek_shows_the_hammer_and_a_spin_hides_it_until_the_next_f_or_q() -> bool:
	var knobs := NO_GLITCH.merged({&"drum/mode": 1.0, &"drum/peek": 1.0, &"drum/cooldown": 0.2, &"drum/spin_cooldown": 0.2})
	await _setup(1516, knobs)
	var widget := overlay.hud.drum_widget
	check_eq(widget.highlighted_chamber(), 0, "§3.13 with peeking the chamber under the hammer (1) is lit")
	await _hammer(&"drum_fire", 1.0)
	check_eq(widget.highlighted_chamber(), 1, "§3.13 the light follows the hammer")
	await _hammer(&"drum_spin", 1.0)
	check_eq(widget.highlighted_chamber(), -1, "§3.13 after a spin the light goes out")
	await game_seconds(0.5)
	check_eq(widget.highlighted_chamber(), -1, "§3.13 and stays out")
	var hammer := drum.drum.hammer
	await _hammer(&"drum_click", 1.0)
	check_eq(widget.highlighted_chamber(), (hammer + 1) % 7, "§3.13 Q brings it back on the chamber under the hammer")
	await _hammer(&"drum_spin", 1.0)
	await _hammer(&"drum_fire", 1.0)
	check(widget.highlighted_chamber() >= 0, "§3.13 F brings it back too")
	knob(&"drum/peek", 0.0)
	await physics_frames(1)
	check_eq(widget.highlighted_chamber(), -1, "§3.13 without peeking the hammer is not shown")
	knob(&"drum/peek", 1.0)
	knob(&"drum/mode", 0.0)
	await physics_frames(1)
	check_eq(widget.highlighted_chamber(), -1, "§3.13 nor in the roulette")
	await finish()
	return true


func test_roulette_fires_any_of_seven_chambers_evenly_and_ignores_q_and_r() -> bool:
	await _setup(1517, NO_GLITCH)
	for action: StringName in [&"drum_click", &"drum_spin"]:
		await tap(action)
		await physics_frames(1)
	check_eq(fired.size(), 0, "§3.9 Q does nothing in the roulette")
	check_eq(spun, 0, "§3.9 R does nothing in the roulette")
	var counts: Array[int] = [0, 0, 0, 0, 0, 0, 0]
	var shots := 1400
	for i in shots:
		drum.advance(10.0)
		drum.fire()
	for shot in fired:
		counts[shot["chamber"]] += 1
	check_eq(fired.size(), shots, "control: every shot fired")
	# 200 expected per chamber, sigma about 13.
	for chamber in 7:
		check(counts[chamber] >= 155 and counts[chamber] <= 245, "§3.9 chamber %d comes up about 1/7 of the time: %d of %d" % [chamber + 1, counts[chamber], shots])
	await finish()
	return true


func test_misfire_tax_is_10_percent_per_strong_module_and_spares_the_black_chamber() -> bool:
	await _setup(1518, NO_GLITCH)
	# Three strong modules into the empty chambers 2, 4 and 6: the tax is 30 %.
	drum.install(1, &"uppercut")
	drum.install(3, &"rage")
	drum.install(5, &"rewind")
	var shots := 1400
	for i in shots:
		drum.advance(10.0)
		drum.fire()
	var loaded := 0
	var misfired := 0
	var black := 0
	var black_misfired := 0
	for shot in fired:
		if shot["chamber"] == Drum.BLACK:
			black += 1
			if shot["outcome"] == Drum.OUT_MISFIRE:
				black_misfired += 1
		else:
			loaded += 1
			if shot["outcome"] == Drum.OUT_MISFIRE:
				misfired += 1
	var share := float(misfired) / maxf(loaded, 1.0)
	# About 1200 loaded shots: 30 % +- 3 sigma (1.3 %).
	check(share > 0.26 and share < 0.34, "§3.6 three strong modules: a loaded chamber misfires 30 %% of the time, got %.3f of %d" % [share, loaded])
	check_eq(black_misfired, black, "§3.4 the black chamber without a glitch always misfires")
	await finish()
	# Four strong modules (40 %): the black chamber with a glitch never misfires.
	await _setup(1519, NO_GLITCH.merged({&"drum/mode": 1.0}))
	drum.install(1, &"uppercut")
	drum.install(3, &"rage")
	drum.install(5, &"rewind")
	drum.install(4, &"heartburst")
	var glitches_fired := 0
	for i in 30:
		drum.advance(10.0)
		drum.drum.load_glitch()
		drum.drum.hammer = Drum.BLACK
		drum.fire()
		if fired[fired.size() - 1]["outcome"] == Drum.OUT_GLITCH:
			glitches_fired += 1
	check_eq(glitches_fired, 30, "§3.6 the tax never touches the black chamber: 30 glitches out of 30 at a 40 % tax")
	await finish()
	# Ordinary modules only: no tax at all.
	await _setup(1520, NO_GLITCH)
	for i in 700:
		drum.advance(10.0)
		drum.fire()
	var plain_misfires := 0
	for shot in fired:
		if shot["module"] != &"" and shot["outcome"] == Drum.OUT_MISFIRE:
			plain_misfires += 1
	check_eq(plain_misfires, 0, "§3.6 without strong modules a loaded chamber never misfires")
	await finish()
	return true


func test_modules_are_never_spent_and_fire_without_a_target() -> bool:
	await _setup(1521, NO_GLITCH.merged({&"drum/mode": 1.0}))
	var before := _chambers()
	# The chain with nobody within 7 m, the stimulator at full health.
	drum.drum.hammer = 2
	await tap(&"drum_fire")
	check(has_caption(TITLES[&"chain"], &"module"), "§3.7 the chain without a target still goes off with its caption")
	check(not drum.is_ready(), "§3.7 and costs the cooldown")
	check_near(keeper.health.hp, 30.0, "control: nobody was in reach")
	drum.advance(10.0)
	drum.drum.hammer = 4
	await tap(&"drum_fire")
	check(has_caption(TITLES[&"stim"], &"module"), "§3.7 the stimulator at full health still goes off")
	check(not drum.is_ready(), "§3.7 and costs the cooldown")
	for i in 5:
		drum.advance(10.0)
		drum.drum.hammer = 0
		drum.fire()
	check_eq(_chambers(), before, "§3.7 modules are not spent: the drum holds what it held")
	await finish()
	return true


func test_drum_switched_off_does_nothing_and_hides_itself() -> bool:
	await _setup(1522, {&"drum/enabled": 0.0, &"drum/mode": 1.0})
	for action: StringName in [&"drum_fire", &"drum_click", &"drum_spin"]:
		await tap(action)
		await physics_frames(1)
	check_eq(fired.size(), 0, "§3.8 drum/enabled 0: F and Q do nothing")
	check_eq(spun, 0, "§3.8 R does nothing")
	check_eq(denied, 0, "§3.8 not even the not-ready sound")
	check(not overlay.hud.drum_widget.visible, "§3.8 the drum widget is hidden")
	check(not overlay.hud.psychosis_bar.visible, "§3.8 the psychosis scale is hidden")
	check_near(drum.psychosis_total(), 0.0, "§3.8 psychosis is 0")
	check_near(Tuning.f(&"player/damage_scale", 1.0), 1.0, "§3.8 no psychosis bonus on the hero's damage")
	check_near(Tuning.f(&"player/damage_taken_scale", 1.0), 1.0, "§3.8 nor on what he takes")
	await finish()
	return true
