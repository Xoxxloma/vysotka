## Acceptance, task 67 under the wheel (`drum/wheel` 1 - the author's tuning.cfg since 16.12; rules design.md
## «Пробник вертушки» §8яу.48-53, §8яу.66, §8яь.8; the catalog's «Пулемётная лента», «Заслон»), in a real room
## of res://main.tscn with the real keys (F - drum_fire):
##   - «Пулемётная лента»: the wheel clicks twice as often - every 6-9 s in place of 12-18; F's recharge −10 %
##     (the loop's 6 s -> 5.4 s);
##   - «Заслон» (ур. 1): the wheel's click arms it, F's shot does not (with the wheel on); armed, it takes a blow
##     whole (the health stays), one blow at level 1 - the next one lands.
## F and the clicks themselves at wheel 1: test_qa_wheel66.
extends "res://tests/qa/qa_base.gd"

const LOOP := {
	&"drum/preset": 7.0, &"run/rewards": 1.0, &"run/structure": 1.0, &"grab/enabled": 0.0,
	&"psychosis/bonus_max": 0.0, &"drum/wheel": 1.0,
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"player/max_hp": 100000.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0,
}
## «Пробник вертушки» 49 and the catalog's «Лента» under the wheel: 12-18 s, «вдвое чаще» - 6-9 s.
const BELT_LOW := 6.0
const BELT_HIGH := 9.0
## §8в: the loop's shot 6 s; «Лента» −10 %.
const BELT_COOLDOWN := 5.4
const FIRING := &"chain"

var _clicks: Array[Array] = []


func _on_click(click: Dictionary) -> void:
	if not click.get("settled", false):
		_clicks.append([clock.now, click])


func _setup(run_seed: int, passive: StringName, more: Dictionary = {}) -> void:
	_clicks.clear()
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
	drum.wheel_clicked.connect(_on_click)
	aim(Vector3.RIGHT)
	await physics_frames(3)


func _done() -> void:
	if drum != null and is_instance_valid(drum) and drum.wheel_clicked.is_connected(_on_click):
		drum.wheel_clicked.disconnect(_on_click)
	release_all()
	await finish()
	Upgrades.clear()


func _until_click(most: float) -> bool:
	var count := _clicks.size()
	var until := clock.now + most
	while _clicks.size() == count and clock.now < until:
		await physics_frames(1)
	return _clicks.size() > count


func _until_ready(most: float = 8.0) -> void:
	var until := clock.now + most
	while not drum.is_ready() and clock.now < until:
		await physics_frames(1)


func test_the_belt_clicks_twice_as_often() -> bool:
	await _setup(67321, &"kinetic")
	check(drum.wheel_holds(), "control: the wheel holds")
	director.run.upgrades[&"belt"] = 1
	Upgrades.apply(director.run.upgrades)
	await physics_frames(2)
	# The wait drawn before the card runs out first (up to 18 s); the waits after it are the belt's.
	check(await _until_click(19.0), "control: a click within 18 s")
	for n in 3:
		if _clicks.is_empty():
			break
		var last: float = _clicks[-1][0]
		check(await _until_click(BELT_HIGH + 1.0), "«Лента»: click %d came" % (n + 2))
		if _clicks.size() < n + 2:
			break
		var wait: float = float(_clicks[-1][0]) - last
		check(wait >= BELT_LOW - 0.05 and wait <= BELT_HIGH + 0.05, "catalog «Лента» under the wheel: «вдвое чаще» - the wait %d in 6-9 s: %.2f" % [n + 1, wait])
	await _until_ready()
	var shots := fired.size()
	await tap(&"drum_fire")
	await game_seconds(0.1)
	check_eq(fired.size(), shots + 1, "§8яу.50 F fires under the wheel")
	check_near(float(drum.cooldown_left()), BELT_COOLDOWN - 0.1, "catalog «Лента»: F's recharge −10 %% (6 -> 5.4 s)", 0.1)
	await _done()
	return true


func test_the_screen_is_armed_by_the_click() -> bool:
	await _setup(67322, &"screen", {&"creep/damage": 10.0})
	check(drum.wheel_holds(), "control: the wheel holds (a firing chamber, «Заслон» passive)")
	check(not player.has_screen(), "§8яу.66 no screen at the start (no door, no run's start)")
	await _until_ready()
	await tap(&"drum_fire")
	await game_seconds(0.2)
	check(not fired.is_empty(), "control: F fired")
	check(not player.has_screen(), "§8яу.66 under the wheel F's shot sets no screen")
	check(await _until_click(19.0), "control: the wheel's click")
	check(player.has_screen(), "§8яу.66 the click sets the screen")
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
