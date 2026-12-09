## Acceptance, rules sections 5 (psychosis) and 6 (glitches).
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


## Fires a glitch through F: the glitch is put into the black chamber and the
## hammer turned to it (revolver mode).
func _glitch() -> void:
	drum.drum.load_glitch()
	drum.drum.hammer = Drum.BLACK
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	await tap(&"drum_fire")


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


## Runs real fight ticks until the black chamber holds a glitch; the seconds it took.
func _until_loaded(limit: float) -> float:
	var start := clock.now
	while not drum.drum.glitch_loaded and clock.now - start < limit:
		await physics_frames(1)
	return clock.now - start


func test_black_chamber_recharge_is_30_s_at_0_and_8_s_at_100_taken_when_it_starts() -> bool:
	# The run starts with an empty black chamber; with psychosis 9 it takes 30 - 22 x 0.09.
	# The first wave stays in the room the whole time: it does no damage and the
	# modules fired later in this test must not kill it.
	await start_main(1707, {&"creep/damage": 0.0, &"creep/hp": 1000.0})
	no_hit_stop()
	check(not drum.drum.glitch_loaded, "§5.5 the run starts with an empty black chamber")
	var took := await _until_loaded(40.0)
	check_near(took, 30.0 - 22.0 * 0.09, "§5.5 psychosis 9: the glitch loads after 28.0 s of fight", 3.0 * TICK)
	# Never more than one: half a minute more, the black chamber fires one glitch and then nothing.
	knob(&"drum/mode", 1.0)
	knob(&"drum/cooldown", 0.05)
	await game_seconds(30.0)
	drum.drum.hammer = Drum.BLACK
	await tap(&"drum_fire")
	check_eq(fired[fired.size() - 1]["outcome"], Drum.OUT_GLITCH, "control: the glitch fires")
	# After it psychosis is 21: the recharge is 30 - 22 x 0.21 = 25.4 s.
	var psychosis := drum.psychosis_total()
	check_near(psychosis, 21.0, "§6 the glitch added 12")
	for i in 7:
		await game_seconds(0.06)
		await tap(&"drum_fire")
	check_eq(fired[fired.size() - 1]["chamber"], Drum.BLACK, "control: the hammer is back on chamber 7")
	check_eq(fired[fired.size() - 1]["outcome"], Drum.OUT_MISFIRE, "§5.5 no second glitch was waiting: chamber 7 misfires")
	await finish()
	for row: Array in [[91.0, 8.0], [41.0, 19.0]]:
		await start_main(1708, {&"creep/damage": 0.0, &"psychosis/start_accumulated": row[0]})
		no_hit_stop()
		took = await _until_loaded(40.0)
		check_near(took, row[1], "§5.5 psychosis %d: the glitch loads after %s s" % [9 + int(row[0]), row[1]], 3.0 * TICK)
		await finish()
	return true


## Rules 5.5: the recharge time of the black chamber, 30 s at psychosis 0 and 8 s at 100.
static func _recharge_time(psychosis: float) -> float:
	return 30.0 - 22.0 * psychosis / 100.0


func test_psychosis_that_changes_during_a_recharge_does_not_change_its_time() -> bool:
	# Rules 5.5: the time is taken by psychosis when the recharge begins. The run
	# begins at psychosis 9; five seconds in it is raised to 43, and the glitch still
	# loads after the time of 9. The glitch fired at 43 adds 12: the next recharge
	# takes the time of 55, and psychosis lowered to 40 in the middle of it changes nothing.
	# The first wave stays the whole time: no damage, health enough for the heartburst.
	var knobs := {
		&"creep/damage": 0.0, &"creep/hp": 1000.0, &"drum/mode": 1.0,
		&"drum/misfire_per_strong": 0.0, &"drum/cooldown": 0.05,
	}
	await start_main(1722, knobs)
	no_hit_stop()
	var start := clock.now
	check_near(drum.psychosis_total(), 9.0, "control: the run begins at psychosis 9")
	await game_seconds(5.0)
	# Three handmade modules into the empty chambers 2, 4 and 6: base 9 + 3 x 8 = 33.
	drum.install(1, &"ram")
	drum.install(3, &"arson")
	drum.install(5, &"heartburst")
	drum.drum.hammer = 5
	await tap(&"drum_fire")
	check_near(drum.psychosis_total(), 43.0, "control: psychosis raised to 33 + 10 of the heartburst in the middle of the recharge")
	await _until_loaded(40.0)
	check(drum.drum.glitch_loaded, "control: the glitch loads")
	check_near(clock.now - start, _recharge_time(9.0), "§5.5 psychosis raised in the middle: the glitch still loads after the time of psychosis 9 (28.0 s)", 3.0 * TICK)
	# The glitch fired at 43 adds 12: the next recharge begins at 55.
	await game_seconds(0.1)
	drum.drum.hammer = Drum.BLACK
	await tap(&"drum_fire")
	check_eq(fired[fired.size() - 1]["outcome"], Drum.OUT_GLITCH, "control: the glitch fires")
	check_near(drum.psychosis_total(), 55.0, "control: 43 + 12")
	var second := clock.now - TICK
	await game_seconds(3.0)
	# The handmade modules swapped for ordinary ones: base 33 - 3 x 5 = 18, psychosis 40.
	drum.install(1, &"uppercut")
	drum.install(3, &"casing")
	drum.install(5, &"rewind")
	check_near(drum.psychosis_total(), 40.0, "control: psychosis lowered to 40 in the middle of the second recharge")
	await _until_loaded(40.0)
	check_near(clock.now - second, _recharge_time(55.0), "§5.5 psychosis lowered in the middle: the glitch loads after the time of psychosis 55 (17.9 s)", 3.0 * TICK)
	await finish()
	return true


func test_recharge_after_a_glitch_takes_the_psychosis_of_that_moment() -> bool:
	await _setup(1709, {&"drum/mode": 1.0, &"psychosis/start_accumulated": 41.0})
	spawn(&"creep", KEEPER)
	await physics_frames(1)
	await _glitch()
	# Psychosis 50 at the shot, 62 after it: the recharge starts at 62.
	check_near(drum.psychosis_total(), 62.0, "control: +12")
	var took := await _until_loaded(40.0)
	check_near(took, 30.0 - 22.0 * 0.62, "§5.5 the recharge after a glitch goes by the psychosis when it starts (62): 16.4 s", 3.0 * TICK)
	await finish()
	return true


func test_glitch_tier_goes_by_psychosis_at_the_shot_then_adds_12() -> bool:
	# Accumulated, then: total, expected tier (0 blind, 1 shock, 2 shock + enrage).
	var rows: Array[Array] = [[30.0, 39.0, 0], [31.0, 40.0, 1], [60.0, 69.0, 1], [61.0, 70.0, 2]]
	for row: Array in rows:
		await _setup(1710 + int(row[0]), {&"drum/mode": 1.0, &"psychosis/start_accumulated": row[0]})
		var creep := spawn(&"creep", KEEPER)
		await physics_frames(1)
		check_near(drum.psychosis_total(), row[1], "control: psychosis %d" % row[1])
		var hp := player.health.hp
		await _glitch()
		var label := "§6 psychosis %d: " % row[1]
		check(has_caption("СБОЙ", &"glitch"), label + "the caption says «СБОЙ»")
		check_eq(fired[fired.size() - 1].get("tier", -1), row[2], label + "tier %d" % row[2])
		check_near(drum.psychosis_total(), minf(row[1] + 12.0, 100.0), label + "+12 accumulated after the tier is chosen")
		if row[2] == 0:
			check_eq(blinds.size(), 1, label + "blindness")
			if blinds.size() == 1:
				check_near(blinds[0], 1.0, label + "the screen is dark for 1 s")
			check(overlay.hud.blind_overlay.visible, label + "the screen goes dark")
			check_near(player.health.hp, hp, label + "blindness does not hurt")
			check(not player.is_stunned(), label + "nor stun")
		else:
			check_eq(blinds.size(), 0, label + "no blindness")
			check_near(hp - player.health.hp, 10.0, label + "a shock of exactly 10")
			check(player.is_stunned(), label + "the hero is stunned")
		check_eq(creep.is_enraged(), row[2] == 2, label + ("the enemies are enraged" if row[2] == 2 else "the enemies are not enraged"))
		await finish()
	return true


func test_shock_is_exactly_10_past_psychosis_and_casing_never_kills_and_stuns_0_5_s() -> bool:
	# Psychosis 100 (bonus 0.5) and two casing charges: the shock is still 10.
	await _setup(1720, {&"drum/mode": 1.0, &"psychosis/start_accumulated": 91.0})
	spawn(&"creep", KEEPER)
	player.set_casing(2)
	await physics_frames(1)
	await _glitch()
	var shocked_at := clock.now - TICK
	check_near(player.health.hp, player.health.max_hp - 10.0, "§6 the shock takes exactly 10, past the psychosis defence")
	check_eq(player.get_casing(), 2, "§6 past the casing: its charges are untouched")
	var shots := fired.size()
	await tap(&"punch")
	await physics_frames(2)
	check(player.is_stunned(), "control: still stunned")
	check_eq(swings.size(), 0, "§6 a stunned hero does not punch")
	while player.is_stunned() and clock.now - shocked_at < 2.0:
		await physics_frames(1)
	check_near(clock.now - shocked_at, 0.5, "§6 the stun lasts 0.5 s", 3.0 * TICK)
	check_eq(fired.size(), shots, "control: nothing else fired")
	# It never kills: 5 health becomes 1, 1 stays 1.
	var wound := HitInfo.make(player.health.hp - 5.0, HitInfo.KIND_AREA)
	wound.true_damage = true
	await game_seconds(0.7)
	player.health.apply_hit(wound)
	check_near(player.health.hp, 5.0, "control: 5 health")
	await game_seconds(0.7)
	await _glitch()
	check_near(player.health.hp, 1.0, "§6 at 5 health the shock leaves 1")
	await game_seconds(0.7)
	await _glitch()
	check_near(player.health.hp, 1.0, "§6 at 1 health the shock leaves 1")
	check(not player.health.is_dead(), "§6 the shock never kills")
	await finish()
	return true


## Rules 6: the rage of a high glitch lasts 5 s - still on at 4.9, off at 5.1 -
## and the brute's rest after its slam is 0.6 x 1.2 s while it lasts.
func test_enrage_lasts_5_s_and_shortens_the_brute_s_rest() -> bool:
	var knobs := {&"drum/mode": 1.0, &"psychosis/start_accumulated": 61.0, &"brute/damage": 0.0}.merged(NO_PISTON)
	await start_main(1722, knobs)
	no_hit_stop()
	await stage()
	place_player(Vector3(-3.0, 0.0, 2.0))
	var brute := spawn(&"brute", Vector3(0.5, 0.0, 2.0), true)
	await physics_frames(2)
	await _glitch()
	var enraged_at := clock.now - TICK
	check(brute.is_enraged(), "control: psychosis 70, the glitch enrages the brute")
	var rest := await _state_time(brute, Brute.State.RECOVERY, 4.0)
	check(clock.now - enraged_at < 4.9, "control: the rest was measured inside the rage")
	check_near(rest, RULES[&"brute/recovery"] * 0.6, "§6 enraged, a brute rests 0.6 x %s s after its slam" % RULES[&"brute/recovery"], 2.0 * TICK)
	await game_seconds(4.9 - (clock.now - enraged_at))
	check(brute.is_enraged(), "§6 the rage is still on 4.9 s after the glitch")
	await game_seconds(0.2)
	check(not brute.is_enraged(), "§6 and over at 5.1 s")
	await finish()
	return true


## The speed of `enemy` over `seconds` of walking (metres per second of game time).
## The walks of `enemies` over the same `seconds`, m/s.
func _speeds(enemies: Array, seconds: float) -> Array[float]:
	var from: Array[Vector3] = []
	for enemy: Enemy in enemies:
		from.append(enemy.global_position)
	var start := clock.now
	await game_seconds(seconds)
	var result: Array[float] = []
	for i in enemies.size():
		result.append(flat_distance((enemies[i] as Enemy).global_position, from[i]) / (clock.now - start))
	return result


## How long `enemy` stays in `state` the next time it gets there (within `limit`).
func _state_time(enemy: Enemy, state: int, limit: float) -> float:
	var until := clock.now + limit
	# A state already under way is let pass: only a whole one is measured.
	while enemy.get(&"state") == state and clock.now < until:
		await physics_frames(1)
	while enemy.get(&"state") != state and clock.now < until:
		await physics_frames(1)
	var start := clock.now
	while enemy.get(&"state") == state and clock.now < until:
		await physics_frames(1)
	return clock.now - start


func test_enrage_speeds_enemies_1_5_shortens_their_rests_0_6_and_enrages_the_healer() -> bool:
	# The enemies do no damage here; the hero stands still and takes the shock. The healer's aura off
	# (§8як.18: its own rage +25 % would add to psychosis's - test_qa_aura28 has it); where it stands is
	# §8як.18's now (the crowd's middle), not «6-9 m off, in at 70».
	var knobs := {&"drum/mode": 1.0, &"psychosis/start_accumulated": 61.0, &"creep/damage": 0.0, &"brute/damage": 0.0, &"support/aura_radius": 0.0}.merged(NO_PISTON)
	await start_main(1721, knobs)
	no_hit_stop()
	await stage()
	place_player(Vector3(-10.0, 0.0, 2.0))
	var creep := spawn(&"creep", Vector3(8.0, 0.0, 2.0), true)
	var brute := spawn(&"brute", Vector3(6.0, 0.0, 5.0), true)
	await game_seconds(0.6)
	# Both in one window: since D-041 the brute walks 6 m/s and, measured after the
	# creep, it is in the crowd round the hero by then.
	var speeds := await _speeds([creep, brute], 0.4)
	var creep_speed: float = speeds[0]
	var brute_speed: float = speeds[1]
	var creep_wanted: float = RULES[&"creep/speed"]
	var brute_wanted: float = RULES[&"brute/speed"]
	check_near(creep_speed, creep_wanted, "§7 a creep runs %s m/s" % creep_wanted, 0.3)
	check_near(brute_speed, brute_wanted, "§7 a brute walks %s m/s" % brute_wanted, 0.25)
	# The healer after the walk measured and off its line: it goes to the crowd's middle now (§8як.18) and
	# met the brute head on (2.8 m/s).
	var support := spawn(&"support", Vector3(0.0, 0.0, -7.0), true)
	await physics_frames(2)
	await _glitch()
	check(creep.is_enraged() and brute.is_enraged() and support.is_enraged(), "§6 at 70 every enemy of the room is enraged")
	var enraged_at := clock.now
	# The brute back where it began, out of the crowd, for its enraged walk.
	brute.global_position = Vector3(6.0, 0.0, 5.0)
	await physics_frames(2)
	speeds = await _speeds([creep, brute], 0.3)
	creep_speed = speeds[0]
	brute_speed = speeds[1]
	check_near(creep_speed, creep_wanted * 1.5, "§6 enraged, a creep runs 1.5 x %s m/s" % creep_wanted, 0.45)
	check_near(brute_speed, brute_wanted * 1.5, "§6 enraged, a brute walks 1.5 x %s m/s" % brute_wanted, 0.35)
	# The rest after an attack: the creep at the hero (3 s after the rage, as before).
	await game_seconds(maxf(0.0, 3.0 - (clock.now - enraged_at)))
	var rest := await _state_time(creep, Creep.State.RECOVERY, 1.9)
	check(clock.now - enraged_at < 5.0, "control: the rest was measured inside the 5 s")
	check_near(rest, 0.6 * RULES[&"creep/recovery"], "§6 enraged, a creep rests 0.6 x %s s after its attack" % RULES[&"creep/recovery"], 2.0 * TICK)
	while clock.now - enraged_at < 5.1:
		await physics_frames(1)
	check(not creep.is_enraged() and not brute.is_enraged(), "§6 the rage lasts 5 s")
	rest = await _state_time(creep, Creep.State.RECOVERY, 3.0)
	check_near(rest, RULES[&"creep/recovery"], "§7 a calm creep rests %s s after its attack" % RULES[&"creep/recovery"], 2.0 * TICK)
	await finish()
	return true
