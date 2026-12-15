## Acceptance, rules sections 5 (psychosis) and 6 (glitches). §8яу.1, 7 (task 50): no black chamber,
## no glitches (its recharge, the tiers, the shock, the rage gone with it); a clean shot adds no
## psychosis, an overclocked one +10.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 2.0)
const KEEPER := Vector3(10.0, 0.0, 5.0)
const STARTERS: Array[StringName] = [&"wave", &"chain", &"stim"]


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, knobs)
	no_hit_stop()
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)


static func _ahead(distance: float, degrees: float) -> Vector3:
	return HERO + Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(degrees)) * distance


func test_base_is_3_per_module_8_per_handmade_and_changes_at_once() -> bool:
	await _setup(1701)
	spawn(&"creep", KEEPER)
	await physics_frames(1)
	check_near(drum.psychosis_base(), rules_base(STARTERS), "§5.2 the starting drum gives a base of 9")
	check_near(drum.psychosis_total(), 9.0, "§5.1 psychosis = base + accumulated (0)")
	check_near(overlay.hud.psychosis_bar.shown_total(), 9.0, "§5.1 the scale shows it")
	drum.install(1, &"ram")
	check_near(drum.psychosis_base(), 9.0 + 8.0, "§5.2 a handmade module adds 8 at once")
	drum.install(4, &"heartburst")
	check_near(drum.psychosis_base(), 9.0 + 8.0 - 3.0 + 8.0, "§5.2 a replacement changes the base at once (stim 3 out, heartburst 8 in)")
	check_near(drum.psychosis_total(), 22.0, "§5.1 and the total follows")
	await finish()
	await _setup(1702, {&"drum/start_modules": 5.0})
	var five: Array[StringName] = [&"wave", &"chain", &"stim", &"casing", &"ram"]
	check_near(drum.psychosis_base(), rules_base(five), "§5.2 five starting modules (ram handmade) give 20")
	await finish()
	return true


func test_accumulated_starts_from_its_knob_and_never_exceeds_100_minus_base() -> bool:
	await _setup(1703, {&"psychosis/start_accumulated": 30.0})
	spawn(&"creep", KEEPER)
	check_near(drum.psychosis_accumulated(), 30.0, "§5.3 accumulated starts from psychosis/start_accumulated")
	check_near(drum.psychosis_total(), 39.0, "§5.1 total 9 + 30")
	await finish()
	await _setup(1704, {&"psychosis/start_accumulated": 95.0})
	spawn(&"creep", KEEPER)
	check_near(drum.psychosis_accumulated(), 91.0, "§5.3 accumulated is never more than 100 - base")
	check_near(drum.psychosis_total(), 100.0, "§5.1 psychosis tops out at 100")
	drum.install(1, &"ram")
	check_near(drum.psychosis_accumulated(), 100.0 - 17.0, "§5.3 a bigger base lowers the cap at once")
	check_near(drum.psychosis_total(), 100.0, "§5.1 still 100")
	drum.install(4, &"rage")
	await _fire_rage()
	check_near(drum.psychosis_total(), 100.0, "§5.3 a mad module at the top adds nothing over 100")
	await finish()
	return true


func _fire_rage() -> void:
	knob(&"drum/mode", 1.0)
	knob(&"drum/misfire_per_strong", 0.0)
	drum.drum.hammer = 4
	await tap(&"drum_fire")


func test_bonus_raises_every_damage_of_the_hero_and_lowers_what_he_takes() -> bool:
	# 9 + 41 = 50: bonus 0.5 x 50 / 100 = 0.25.
	var wave: float = RULES[&"mod/wave_damage"]
	await _setup(1705, {&"psychosis/start_accumulated": 41.0, &"brute/hp": 1000.0, &"drum/mode": 1.0, &"mod/wave_damage": wave})
	var bag := spawn(&"brute", _ahead(1.5, 0.0))
	await physics_frames(2)
	check_near(drum.psychosis_total(), 50.0, "control: psychosis 50")
	check_eq(overlay.hud.psychosis_bar.bonus_text(), "+25 %", "§5.4 the bonus is written next to the scale")
	await tap(&"punch")
	await physics_frames(6)
	check_near(damage_on(bag), 12.5, "§1.5/§5.4 a punch: 10 x 1.25", 0.001)
	var from := enemy_hits.size()
	await game_seconds(0.5)
	await tap(&"drum_fire")
	check_near(damage_on(bag, from), wave * 1.25, "§1.5/§5.4 the wave: its damage x 1.25", 0.001)
	player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_AREA))
	# From his maximum (100; 120 since task 32 T1): the defence is the subject, not the number.
	check_near(player.health.hp, player.health.max_hp - 20.0, "§5.4 what the hero takes: 25 / 1.25", 0.001)
	await finish()
	# 9 + 91 = 100: +50 % dealt, -33 % taken.
	await _setup(1706, {&"psychosis/start_accumulated": 91.0, &"creep/hp": 1000.0})
	var thrown := spawn(&"creep", _ahead(1.5, 0.0))
	await physics_frames(2)
	check_eq(overlay.hud.psychosis_bar.bonus_text(), "+50 %", "§5.4 at 100 the scale says +50 %")
	await tap(&"grab")
	await physics_frames(1)
	await tap(&"grab")
	while thrown.is_thrown():
		await physics_frames(1)
	check_near(damage_on(thrown), 37.5, "§1.5/§5.4 a throw at 100: 25 x 1.5", 0.001)
	player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_CONTACT))
	check_near(player.health.hp, player.health.max_hp - 8.0 / 1.5, "§5.4 at 100 a creep's 8 becomes 5.33 (-33 %)", 0.001)
	await finish()
	return true


## §8яу.4, 7 (task 50): the old drum's clean shots (the wave, the chain) leave psychosis where it was;
## the same chain overclocked +10 a shot (psychosis/overclock_shot).
func test_a_clean_shot_adds_no_psychosis_an_overclocked_one_10() -> bool:
	await _setup(1709, {&"drum/mode": 1.0, &"psychosis/start_accumulated": 21.0})
	spawn(&"creep", KEEPER)
	await physics_frames(1)
	var before := drum.psychosis_total()
	check_near(before, 30.0, "control: psychosis 9 + 21")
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
