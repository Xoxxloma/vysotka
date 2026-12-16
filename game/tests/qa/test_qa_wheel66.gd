## Acceptance, task 66.10а «Пробник вертушки» (rules design.md, §8яу.48-53; `[АВТОР]` 16.12: «камора сама
## перещёлкивается, и мы можем на спецудар бить текущей»; «кулдаун спецудара !== кулдаун барабана»), in a real
## room of res://main.tscn with the real keys (F - drum_fire, Q - drum_click):
##   - `drum/wheel` 1, the loop: the drum clicks on by itself every N s, N in 12-18 drawn anew, the time running
##     only with live enemies (48-49); on the click the ratchet's sound `drum_skip` (53);
##   - F fires the chamber under the hammer as often as it is ready - the hammer stays (50); its recharge the
##     shot's, 6 s in the loop;
##   - the click passes the passive and the empty chambers (51);
##   - Q does nothing: no sound, no pause, no shot, no refusal (52, `drum/wheel_q_click` 0 by default);
##   - `drum/wheel` 0 (the default): the loop as it was - no click in a fight, F turns the hammer on (§8в.6), Q
##     spins and fires (§8яу.12).
extends "res://tests/qa/qa_base.gd"

## The loop of task 10 (test_qa_loop10's LOOP): the rewards' drum, no grab, the enemies harmless and lasting.
## Task 70.3 (the author 17.12): with fewer than 3 firing chambers the wheel stops on all - two here, so
## `drum/wheel_min_active` 0 keeps 51's «passes the passive and the empty» (the rule with three and more).
const LOOP := {
	&"drum/preset": 7.0, &"run/rewards": 1.0, &"run/structure": 1.0, &"grab/enabled": 0.0, &"drum/wheel_min_active": 0.0,
	&"psychosis/bonus_max": 0.0,
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"player/max_hp": 100000.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0,
}
## «Пробник вертушки» 49: the click every 12-18 s.
const LOW := 12.0
const HIGH := 18.0
## §8в: the loop's recharge of the shot (F's own, 50).
const COOLDOWN := 6.0
## The loop's rewards' drum: the wave in chamber 0 (§8b.2); here a firing «Цепь» in 1, a passive «Кинетика» in 2.
const WAVE := &"wave"
const FIRING := &"chain"
const PASSIVE := &"kinetic"

## [the clock, the click] of the wheel's own clicks (not its settling off a passive chamber).
var _clicks: Array[Array] = []


func _on_click(click: Dictionary) -> void:
	if not click.get("settled", false):
		_clicks.append([clock.now, click])


func _setup(run_seed: int, wheel: float) -> void:
	_clicks.clear()
	await start_main(run_seed, LOOP.merged({&"drum/wheel": wheel}, true))
	no_hit_stop()
	await stage()
	var spot := _open_spot()
	check(spot.is_finite(), "control: open floor in the room")
	if not spot.is_finite():
		spot = arena.to_global(Vector3.ZERO)
	place_player(spot)
	aim(Vector3.RIGHT)
	# Live enemies of the room (the drum's time runs only with them), off the wave's 5 m.
	for way: Vector3 in [Vector3.LEFT, Vector3.BACK]:
		spawn(&"creep", spot + way * 7.0)
	drum.install(1, FIRING)
	drum.install(2, PASSIVE)
	drum.wheel_clicked.connect(_on_click)
	await physics_frames(3)


func _done() -> void:
	if drum != null and is_instance_valid(drum) and drum.wheel_clicked.is_connected(_on_click):
		drum.wheel_clicked.disconnect(_on_click)
	release_all()
	await finish()


## Free floor round the room's middle: the hero's body fits there and 2 m to each side.
func _open_spot() -> Vector3:
	var best := Vector3.INF
	var best_length := INF
	var half: Vector2 = arena.layout.size * 0.5
	var x := -half.x + 2.5
	while x <= half.x - 2.5:
		var z := -half.y + 2.5
		while z <= half.y - 2.5:
			var local := Vector3(x, 0.0, z)
			if local.length() < best_length:
				var free := true
				for way: Vector3 in [Vector3.ZERO, Vector3.RIGHT * 2.0, Vector3.LEFT * 2.0, Vector3.FORWARD * 2.0, Vector3.BACK * 2.0]:
					var at := arena.to_global(local + way)
					free = free and not player.body_blocked_at(at) and not arena.over_pit(at, Player.BODY_RADIUS)
				if free:
					best = arena.to_global(local)
					best_length = local.length()
			z += 0.5
		x += 0.5
	return best


func _hammer() -> int:
	return drum.drum.hammer


func _skips() -> int:
	var audio := main.get_node_or_null(^"AudioDirector")
	return int(audio.call(&"play_count", &"drum_skip")) if audio != null else -1


## Game seconds until F is charged (its recharge at most).
func _until_ready() -> void:
	var until := clock.now + COOLDOWN + 1.0
	while not drum.is_ready() and clock.now < until:
		await physics_frames(1)


## Game seconds until a click of the wheel's own comes (at most `most`); true if one did.
func _until_click(most: float) -> bool:
	var count := _clicks.size()
	var until := clock.now + most
	while _clicks.size() == count and clock.now < until:
		await physics_frames(1)
	return _clicks.size() > count


## How far the hero walks right in 0.3 s of the move key.
func _walk() -> float:
	var from := player.global_position
	hold(&"move_right")
	await game_seconds(0.3)
	release(&"move_right")
	await game_seconds(0.1)
	return flat_distance(from, player.global_position)


## 48-50, 53: under the wheel, clicks in the real room every 12-18 s with its sound; in a stand F fires the
## current chamber twice (6 s apart, the hammer staying); the click passes the passive chamber.
func test_the_wheel_clicks_f_fires_the_current() -> bool:
	await _setup(66101, 1.0)
	check(drum.wheel_holds(), "control: the wheel holds (the loop, a firing chamber)")
	# The first click (its wait may have started with room 1's wave): the stand after it is measured; F charged
	# before it and kept (no shot).
	await _until_ready()
	check(await _until_click(HIGH + 1.0), "49 a click of its own within 18 s")
	var skips := _skips()
	var stand_from := clock.now
	var at := _hammer()
	check(drum.is_ready(), "control: F charged after the click (no shot for 12 s and more)")
	var shots := fired.size()
	await tap(&"drum_fire")
	await game_seconds(0.1)
	check_eq(fired.size(), shots + 1, "50 F fires")
	if fired.size() > shots:
		check_eq(int(fired[-1].get("chamber", -1)), at, "50 F fires the chamber under the hammer (%d)" % at)
	check_eq(_hammer(), at, "50 the hammer stays after the shot")
	check_near(float(drum.cooldown_left()), COOLDOWN - 0.1, "50 F's recharge the loop's shot's 6 s", 0.1)
	# F again as soon as it is ready - before the next click (12 s at least): the same chamber.
	while not drum.is_ready() and clock.now < stand_from + LOW - 0.5:
		await physics_frames(1)
	check(drum.is_ready() and _clicks.size() == 1, "control: F ready again in the same stand")
	await tap(&"drum_fire")
	await game_seconds(0.1)
	check_eq(fired.size(), shots + 2, "50 F fires again in the stand")
	if fired.size() >= shots + 2:
		check_eq(int(fired[-1].get("chamber", -1)), at, "50 the same chamber again: «если барабан всё ещё на прошлой каморе — им можно бить и дальше»")
	check_eq(_hammer(), at, "50 the hammer still on it")
	# The next two clicks: each 12-18 s after the one before, to the next firing chamber (the passive passed).
	for n in 2:
		var before := _hammer()
		var last_at: float = _clicks[-1][0]
		check(await _until_click(HIGH + 1.0), "49 click %d came" % (n + 2))
		if _clicks.size() < n + 2:
			break
		var wait: float = float(_clicks[-1][0]) - last_at
		check(wait >= LOW - 0.05 and wait <= HIGH + 0.05, "49 the wait %d in 12-18 s: %.2f" % [n + 1, wait])
		var want := 1 if before == 0 else 0
		check_eq(_hammer(), want, "51 click %d: from chamber %d to the next firing one %d (the passive «%s» in 2 and the empties passed)" % [n + 2, before, want, PASSIVE])
	check(_skips() - skips >= 2, "53 the ratchet's click `drum_skip` on each click: %d for 2" % (_skips() - skips))
	print("NOTE 66.10а clicks at %s" % [_clicks.map(func(row: Array) -> String: return "%.2f:%d->%d" % [float(row[0]), int(row[1]["from"]), int(row[1]["to"])])])
	await _done()
	return true


## 52: Q under the wheel does nothing - no shot, no spin, no refusal, no sound, the hammer and the charge kept,
## and no pause of the hero (§8яу.12's `drum/skip_lock` would hold him).
func test_q_does_nothing_under_the_wheel() -> bool:
	await _setup(66102, 1.0)
	check(drum.wheel_holds(), "control: the wheel holds")
	await _until_ready()
	check(await _until_click(HIGH + 1.0), "control: a click")
	check(drum.is_ready(), "control: F charged")
	var plain := await _walk()
	check(plain > 0.5, "control: the hero walks %.2f m in 0.3 s" % plain)
	var at := _hammer()
	var counts := [fired.size(), spun, denied, _skips(), _clicks.size()]
	await tap(&"drum_click")
	var walked := await _walk()
	check_eq([fired.size(), spun, denied, _skips(), _clicks.size()], counts, "52 Q: no shot, no spin, no refusal, no sound, no click [shots, spins, refusals, drum_skip, clicks]")
	check_eq(_hammer(), at, "52 the hammer stood")
	check(drum.is_ready(), "52 F's charge kept")
	check(walked >= plain * 0.8, "52 no pause: the hero walks on after Q, %.2f m against %.2f" % [walked, plain])
	await _done()
	return true


## 48, §8в.6, §8яу.12: `drum/wheel` 0 - 30 s of a fight in the real room with no click; F's shot turns the hammer
## on; Q spins and fires.
func test_off_the_loop_as_it_was() -> bool:
	await _setup(66103, 0.0)
	check(not drum.wheel_holds(), "48 `drum/wheel` 0: no wheel")
	var at := _hammer()
	await game_seconds(30.0)
	check(_clicks.is_empty(), "48 no click in 30 s of a fight")
	check_eq(_hammer(), at, "48 the hammer stood")
	await _until_ready()
	check(drum.is_ready(), "control: F charged")
	var shots := fired.size()
	await tap(&"drum_fire")
	await game_seconds(0.1)
	check_eq(fired.size(), shots + 1, "§8ящ F fires")
	check(_hammer() != at, "§8в.6 F's shot turns the hammer on, as ever: %d -> %d" % [at, _hammer()])
	await _until_ready()
	var spins := spun
	await tap(&"drum_click")
	await game_seconds(0.6)
	check_eq(spun, spins + 1, "§8яу.12 Q spins")
	check_eq(fired.size(), shots + 2, "§8яу.12 and fires")
	await _done()
	return true
