## Acceptance, rules §7а.5 (task 60.4, 5f3718a3; the author: «трехликая стала интереснее, может ей
## скорости добавить в последней трети в разбегах и атаках как у бригады чтоб было интереснее»): in
## phase 3 the Trio goes 1.15 times faster (`boss/phase_3_pace`, as the Brigade's phase 3): the
## windups of all three faces 1.15 times shorter, the cleaner's runs 15 -> 17.25 m/s; phases 1 and 2
## as before - the windups of §7а.4's pairs «phase 1 / phases 2-3», her run 15 m/s.
## She is brought to each phase the way the fight does it (test_qa_boss: short turns of phase 1, her
## health under 35 % in phase 2, the timer's change into phase 3); each blow is started by her
## `perform` (the F1 panel's and the tests' way in) after `become`, and timed by her state: the
## windup from its start to its blow, the run by her speed.
## R-100 (§7а.2, open with the author): the floor «всё дальнее и по площади — от 0.5 с, черпак 0.3 с»
## does not hold in phase 3 (0.43 and 0.26 s) - taken as the rule's own [РЕШЕНИЕ] says: the knives and
## the keys 0.435 s here.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 0.75)
const CALM := {&"player/max_hp": 100000.0, &"psychosis/bonus_max": 0.0, &"env/count_max": 0.0}
const PACE := 1.15
## §7а.4: [face, blow, phase 1, phases 2-3] - the cook's knives, the mop's sweep, the keys. (Her ladle
## is a series that closes in first - its 0.3 s not timed alone by her state.)
const BLOWS: Array[Array] = [
	[&"cook", &"knives", 0.5, 0.5],
	[&"cleaner", &"mop", 0.75, 0.6],
	[&"concierge", &"keys", 0.7, 0.5],
]
## §7а.4: the general cleaning - 15 m/s; 18 since task 68.4 (the author 16.12).
const RUN := 18.0

var _phases: Array[int] = []


func _on_phase(phase: int) -> void:
	_phases.append(phase)


func _setup(run_seed: int, knobs: Dictionary) -> Enemy:
	await start_main(run_seed, CALM.merged(knobs, true))
	no_hit_stop()
	await stage()
	place_player(HERO)
	var boss: Enemy = (load("res://enemies/%s.tscn" % "boss") as PackedScene).instantiate()
	boss.setup(player, arena.nav)
	boss.position = HERO + Vector3(6.0, 0.0, 0.0)
	waves.add_child(boss)
	waves.call(&"_track", boss)
	_phases = []
	boss.connect(&"phase_changed", _on_phase)
	var until := clock.now + 3.0
	while clock.now < until and not boss.is_active():
		await physics_frames(1)
	return boss


func _states(boss: Enemy) -> Dictionary:
	return boss.get_script().get_script_constant_map().get("State", {})


func _calm(boss: Enemy) -> void:
	var until := clock.now + 4.0
	while clock.now < until and bool(boss.call(&"is_glitching")):
		await physics_frames(1)
	await game_seconds(0.2)


## The windup of `blow` as `who` now, s: from its start to its blow (her state out of WINDUP).
func _windup(boss: Enemy, who: StringName, blow: StringName) -> float:
	await _calm(boss)
	place_player(HERO)
	boss.call(&"become", who)
	await physics_frames(1)
	var windup := int(_states(boss).get("WINDUP", -99))
	boss.call(&"perform", blow)
	var began := clock.now
	var until := clock.now + 2.0
	while clock.now < until and int(boss.get(&"state")) == windup and StringName(boss.get(&"attack")) == blow:
		place_player(HERO)
		await physics_frames(1)
	var took := clock.now - began
	await game_seconds(1.5)
	return took


## The cleaner's general cleaning now: her top speed in its first run, m/s.
func _run(boss: Enemy) -> float:
	await _calm(boss)
	boss.global_position = HERO + Vector3(8.0, 0.0, 0.0)
	place_player(HERO)
	boss.call(&"become", &"cleaner")
	await physics_frames(1)
	boss.call(&"perform", &"charge")
	var charging := int(_states(boss).get("CHARGE", -99))
	var until := clock.now + 3.0
	while clock.now < until and int(boss.get(&"state")) != charging:
		place_player(HERO)
		await physics_frames(1)
	var fastest := 0.0
	while clock.now < until and int(boss.get(&"state")) == charging:
		await physics_frames(1)
		fastest = maxf(fastest, flat((boss as CharacterBody3D).velocity).length())
	await game_seconds(2.5)
	return fastest


func _measure(boss: Enemy, phase: int) -> void:
	check_eq(int(boss.get(&"phase")), phase, "control: phase %d" % phase)
	for row: Array in BLOWS:
		var want: float = float(row[2]) if phase == 1 else float(row[3])
		var said := "as §7а.4 says"
		if phase == 3:
			want /= PACE
			said = "§7а.4's ÷1.15"
		var took := await _windup(boss, row[0], row[1])
		check_near(took, want, "§7а.5 phase %d: the %s's %s winds up %.3f s (%s)" % [phase, row[0], row[1], want, said], 1.2 * TICK)
	var want_run := RUN * (PACE if phase == 3 else 1.0)
	check_near(await _run(boss), want_run, "§7а.5 phase %d: the cleaner runs %.2f m/s" % [phase, want_run], 0.3)


func test_phase_1_as_before() -> bool:
	var boss := await _setup(60401, {&"boss/switch_sec_1": 1000.0})
	check(boss != null, "control: the Trio")
	await _measure(boss, 1)
	await finish()
	return true


func test_phase_2_as_before() -> bool:
	var boss := await _setup(60402, {&"boss/switch_sec_1": 1.0, &"boss/switch_sec_2": 1000.0})
	var until := clock.now + 15.0
	while clock.now < until and not 2 in _phases:
		await physics_frames(1)
	check(2 in _phases, "control: phase 2 after phase 1's three turns: %s" % [_phases])
	await _measure(boss, 2)
	await finish()
	return true


## Phase 3: phase 2 first (§8в.16г), her health under 35 % - phase 3 at the end of its first turn.
func test_phase_3_quicker_by_1_15() -> bool:
	var boss := await _setup(60403, {
		&"boss/switch_sec_1": 1.0, &"boss/switch_sec_2": 2.0, &"boss/switch_sec_3_min": 1000.0, &"boss/switch_sec_3_max": 1000.0,
	})
	var until := clock.now + 15.0
	while clock.now < until and not 2 in _phases:
		await physics_frames(1)
	check(2 in _phases, "control: phase 2: %s" % [_phases])
	await _calm(boss)
	boss.hurtbox.take_hit(HitInfo.make(boss.health.hp - boss.health.max_hp * 0.30, HitInfo.KIND_MELEE, player))
	until = clock.now + 10.0
	while clock.now < until and not 3 in _phases:
		await physics_frames(1)
	check(3 in _phases, "control: phase 3 under 35 %%: %s" % [_phases])
	await _measure(boss, 3)
	await finish()
	return true
