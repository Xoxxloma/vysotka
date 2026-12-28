## Acceptance under the wheel, rules §8яу.48-53 «Пробник вертушки», §8яу.66, §8яь.8, the catalog's
## «Пулемётная лента», «Заслон», in a real room of res://main.tscn with the real keys (F - drum_fire):
##   - «Пулемётная лента»: F's recharge −20 % (the loop's 6 s -> 4.8 s);
##   - «Заслон» (ур. 1): every third shot of the drum arms it; armed, it takes a blow
##     whole (the health stays), one blow at level 1 - the next one lands.
## F and the clicks themselves: test_qa_wheel66.
extends "res://tests/qa/qa_base.gd"

const LOOP := {
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"player/max_hp": 100000.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0,
}
## §8в: the loop's shot 6 s; «Лента» −20 %.
const BELT_COOLDOWN := 4.8
const FIRING := &"chain"


func _setup(run_seed: int, passive: StringName, more: Dictionary = {}) -> void:
	await start_main(run_seed, LOOP.merged(more, true))
	no_hit_stop()
	await physics_frames(10)
	var spot := player.global_position
	# The room's own waves gone (their creeps would strike too), two keepers hold the fight - in one tick.
	waves.stop()
	for way: Vector3 in [Vector3.LEFT, Vector3.BACK]:
		spawn(&"creep", spot + way * 7.0)
	await physics_frames(3)
	check_eq(director.state, RunDirector.State.FIGHT, "control: the fight goes on (the keepers)")
	drum.install(1, FIRING)
	drum.install(2, passive)
	aim(Vector3.RIGHT)
	await physics_frames(3)


func _done() -> void:
	release_all()
	await finish()
	Upgrades.clear()


func _until_ready(most: float = 8.0) -> void:
	var until := clock.now + most
	while not drum.is_ready() and clock.now < until:
		await physics_frames(1)


func test_the_belt_quickens_the_recharge() -> bool:
	await _setup(67321, &"kinetic")
	director.run.upgrades[&"belt"] = 1
	Upgrades.apply(director.run.upgrades)
	await _until_ready()
	var shots := fired.size()
	await tap(&"drum_fire")
	await game_seconds(0.1)
	check_eq(fired.size(), shots + 1, "§8яу.50 F fires under the wheel")
	check_near(float(drum.cooldown_left()), BELT_COOLDOWN * Tuning.f(&"drum/cooldown_scale", DrumController.TUNING[&"drum/cooldown_scale"]) - 0.1, "catalog «Лента»: F's recharge −20 %% (6 -> 4.8 s, x the loop's scale)", 0.1)
	await _done()
	return true


func test_the_screen_is_armed_by_the_third_shot() -> bool:
	await _setup(67322, &"screen", {&"creep/damage": 10.0})
	check(drum.wheel_holds(), "control: the wheel holds (a firing chamber, «Заслон» passive)")
	check(not player.has_screen(), "§8яу.66 no screen at the start (no door, no run's start)")
	for shot in 3:
		check(not player.has_screen(), "§8яу.66 no screen before the third shot")
		await _until_ready()
		await tap(&"drum_fire")
		await game_seconds(0.2)
	check_eq(fired.size(), 3, "control: F fired")
	check(player.has_screen(), "§8яу.66 the third shot sets the screen")
	var blocked: Array[StringName] = []
	var on_blocked := func(_hit: HitInfo, by: StringName) -> void: blocked.append(by)
	Events.hit_blocked.connect(on_blocked)
	var hp := player.health.hp
	var hits := player_hits.size()
	spawn(&"creep", player.global_position + Vector3.RIGHT * 1.5, true)
	var until := clock.now + 15.0
	while player_hits.size() < hits + 1 and not blocked.has(&"screen") and clock.now < until:
		await physics_frames(1)
	check(blocked.has(&"screen"), "§8яу.66 the next blow taken whole by the screen")
	check_near(player.health.hp, hp, "§8яу.66 the health stays", 0.01)
	until = clock.now + 15.0
	while player.health.hp >= hp - 0.01 and clock.now < until:
		await physics_frames(1)
	check(player.health.hp < hp - 0.01, "§8яу.66 ур. 1 - one blow: the next one lands (%.1f -> %.1f)" % [hp, player.health.hp])
	Events.hit_blocked.disconnect(on_blocked)
	await _done()
	return true
