## Acceptance, rules sections 5 (psychosis) and 6 (glitches) as §8яа.1 and §8в.12 leave them: no base
## of the modules, no bonus. §8яу.1, 7 (task 50): no black chamber, no glitches (its recharge, the
## tiers, the shock, the rage gone with it); a clean shot adds no psychosis, an overclocked one +10.
## On the game's drum, the loop (§8в; its F, §8ящ.2).
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 2.0)
const KEEPER := Vector3(10.0, 0.0, 5.0)


## The game as it comes (qa_base: code_defaults): psychosis with its floor and no base (§8яа.1).
func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	code_defaults = true
	await start_main(run_seed, knobs)
	no_hit_stop()
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)


func test_accumulated_starts_from_its_knob_and_never_exceeds_100() -> bool:
	await _setup(1703, {&"psychosis/start_accumulated": 30.0, &"drum/preset": 7.0})
	spawn(&"creep", KEEPER)
	check_near(drum.psychosis_accumulated(), 30.0, "§5.3 accumulated starts from psychosis/start_accumulated")
	check_near(drum.psychosis_total(), 30.0, "§5.1 with §8яа.1: total 30, no base")
	await finish()
	await _setup(1704, {&"psychosis/start_accumulated": 95.0, &"drum/preset": 7.0})
	spawn(&"creep", KEEPER)
	check_near(drum.psychosis_total(), 95.0, "control: psychosis 95")
	drum.install(4, &"rage")
	await _fire_rage()
	check_near(drum.psychosis_total(), 100.0, "§5.3 a mad module at the top adds nothing over 100")
	await finish()
	return true


func _fire_rage() -> void:
	drum.drum.hammer = 4
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await tap(&"drum_fire")


## §8яу.4, 7 (task 50): clean shots (the wave, the chain) leave psychosis where it was;
## the same chain overclocked +10 a shot (psychosis/overclock_shot).
func test_a_clean_shot_adds_no_psychosis_an_overclocked_one_10() -> bool:
	await _setup(1709, {&"drum/preset": 7.0, &"psychosis/start_accumulated": 21.0})
	spawn(&"creep", KEEPER)
	drum.install(2, &"chain")
	await physics_frames(1)
	var before := drum.psychosis_total()
	check_near(before, 21.0, "control: psychosis 21")
	for chamber: int in [0, 2]:
		drum.drum.hammer = chamber
		if not drum.is_ready():
			drum.advance(drum.cooldown_left() + 0.001)
		await tap(&"drum_fire")
		check(fired.size() > 0 and fired[-1]["outcome"] == Drum.OUT_MODULE, "control: chamber %d fired" % (chamber + 1))
	check_near(drum.psychosis_total(), before, "§8яу.7 two clean shots: no psychosis")
	check(drum.drum.overclock(&"chain"), "control: «Разрядник» overclocked")
	drum.drum.hammer = 2
	drum.advance(drum.cooldown_left() + 0.001)
	await tap(&"drum_fire")
	check_near(drum.psychosis_total() - before, 10.0, "§8яу.4 the overclocked shot: +10")
	check(not has_caption("СБОЙ", &"glitch"), "§8яу.1 no glitch")
	await finish()
	return true
