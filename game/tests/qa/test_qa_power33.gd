## Acceptance, rules 8yan.7 (task 33.8, e56c5f97; the author on build task-31d: «я был вкачан на полную и умер на
## втором уровне - должно было быть легче»): each run upgrade's gain x upgrade/power 1.5 - an addition times it,
## a factor's share over 1 or under 1 times it (Карепин +15 % -> +22.5 %, Рефлекс x1.2 -> x1.3, Демпфер x0.85 ->
## x0.775); the cards by the knob; the drum's recharge x drum/cooldown_scale 0.75 - in the drum's loop only, at
## each recharge's start. Both in F1 (the author turns them on playtests); TestCase pins both 1, so the catalog's
## numbers elsewhere stand - here the rule's values set. game-developer2's 33.8 as he wrote it: the serum's +38
## (whole), the caps of 8b.15 as they were (the fists' +30 %, the drum's 4 s from the base 6 s). Measured as
## test_qa_upgrades does (its helpers copied: extending it would run its tests again). PENDING till the game has
## upgrade/power.
extends "res://tests/qa/qa_base.gd"

const POWER := 1.5
const SCALE := 0.75
const CALM := {
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"psychosis/bonus_max": 0.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"module/lunge/speed": 1000.0, &"wave/spawn_telegraph": 0.0,
	&"run/rewards": 1.0, &"run/structure": 1.0, &"drum/preset": 3.0,
	&"upgrade/power": POWER, &"drum/cooldown_scale": SCALE,
}
const COOLDOWN := 6.0
const CREEP_RADIUS := 0.4


## The two knobs as the game has them (F1), and the fists: «Карепин» 10 x (1 + 0.15 x 1.5); «Без тормозов» past
## the cap x (1 + 0.35 x 1.5); the cap of +30 % holds two «Карепин» (0.45 over it).
func test_the_knobs_and_the_fists() -> bool:
	if not await _setup(33801):
		return true
	check_near(Tuning.default_of(&"upgrade/power"), POWER, "§8ян.7 upgrade/power 1.5 in the game", 0.001)
	check_near(Tuning.default_of(&"drum/cooldown_scale"), SCALE, "§8ян.7 drum/cooldown_scale 0.75 in the game", 0.001)
	check_near(await _first_blow(), 10.0, "control: a first blow is 10")
	for row: Array in [[{&"karepin": 1}, 12.25, "«Карепин»: 10 x 1.225"], [{&"karepin": 2}, 13.0, "«Карепин» twice: the cap's +30 %"],
			[{&"karepin": 1, &"nobrakes": 1}, 12.25 * 1.525, "«Без тормозов» past the cap: 12.25 x 1.525"]]:
		_apply(row[0])
		check_near(await _first_blow(), float(row[1]), "§8ян.7 %s" % row[2], 0.02)
	_clear()
	var card: Dictionary = _up().call(&"card", &"karepin")
	check(String(card.get("line", "")).contains("23"), "§8ян.7 «Карепин»'s card by the knob (+22.5 %% as 23): «%s»" % card.get("line", ""))
	await finish()
	return true


## «Гидравлика» 12 x 1.6; «Циатим-46» 6 x 0.7 (twice held at 4 s); «Демпфер» 8 x 0.775; «Препарат Н-7» 12 x
## 0.625; «Без тормозов»'s price as it was (its gains x1.25 - a price, not a gain: game-developer2); «Сыворотка»
## +38.
func test_push_cooldown_harm_psychosis_and_health() -> bool:
	if not await _setup(33802):
		return true
	_apply({&"hydraulics": 1})
	check_near(await _finisher_push(), 19.2, "§8ян.7 «Гидравлика»: 12 x 1.6", 0.02)
	var creep := spawn(&"creep", player.global_position + _inward() * 9.0)
	await physics_frames(3)
	for row: Array in [[{}, COOLDOWN, "control: a shot's cooldown 6 s (outside the loop: the scale untouched)"],
			[{&"tsiatim": 1}, 4.2, "§8ян.7 «Циатим-46»: 6 x 0.7"], [{&"tsiatim": 2}, 4.0, "§8ян.7 «Циатим-46» twice: held at 4 s"]]:
		_apply(row[0])
		if not drum.is_ready():
			drum.advance(drum.cooldown_left() + 0.001)
		await tap(&"drum_fire")
		await physics_frames(1)
		check_near(drum.cooldown_total(), float(row[1]), String(row[2]), 0.001)
	for row: Array in [[{&"damper": 1}, 6.2]]:
		_apply(row[0])
		var hp := player.health.hp
		player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_MELEE, creep, Vector3.FORWARD))
		await physics_frames(1)
		check_near(hp - player.health.hp, float(row[1]), "§8ян.7 «Демпфер»: a blow of 8 takes 8 x 0.775", 0.01)
		await game_seconds(0.7)
	_apply({})
	drum.install(1, &"lunge")
	drum.install(2, &"stun")
	for row: Array in [[{&"n7": 1}, 7.5, "§8ян.7 «Препарат Н-7»: 12 x 0.625"], [{&"nobrakes": 1}, 15.0, "§8ян.7 «Без тормозов»'s price as it was: 12 x 1.25"]]:
		_apply(row[0])
		check_near(await _glitch_gain(), float(row[1]), String(row[2]), 0.001)
		await game_seconds(1.2)
	_apply({})
	var max_hp := player.health.max_hp
	_apply({&"serum": 1})
	await physics_frames(2)
	check_near(player.health.max_hp - max_hp, 38.0, "§8ян.7 «Сыворотка Неверова»: +25 x 1.5, whole - +38")
	_clear()
	kill(creep)
	await finish()
	return true


## The drum's recharge in its loop (preset 7): drum/cooldown x 0.75 at a shot; at the scale 1 as it was.
func test_the_drum_recharges_faster_in_its_loop() -> bool:
	for scale: float in [SCALE, 1.0]:
		if not await _setup(33803, {&"drum/preset": 7.0, &"drum/cooldown_scale": scale}):
			return true
		var base := game_knob(&"drum/cooldown")
		var creep := spawn(&"creep", player.global_position + _inward() * 9.0)
		await physics_frames(3)
		check(await _loop_shot(), "control: a shot fired (the strong strike, the drum's loop)")
		check_near(drum.cooldown_total(), base * scale, "§8ян.7 in the loop a shot's recharge drum/cooldown %.2f x %.2f" % [base, scale], 0.01)
		kill(creep)
		await finish()
	return true


## The run's start for these: false (and PENDING) while the game has no upgrade/power.
func _setup(run_seed: int, knobs: Dictionary = {}) -> bool:
	await start_main(run_seed, CALM.merged(knobs, true))
	no_hit_stop()
	await stage()
	await physics_frames(2)
	if Tuning.default_of(&"upgrade/power") <= 0.0:
		pending("§8ян.7 the upgrades' power - awaits upgrade/power in the game")
		await finish()
		return false
	return true


static func _up() -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == &"Upgrades":
			return load(entry["path"])
	return null


func _apply(taken: Dictionary) -> void:
	_up().call(&"apply", taken)


func _clear() -> void:
	_up().call(&"clear")


## The cursed chamber's gain of psychosis at its shot (fired till it comes, at most 5).
func _glitch_gain() -> float:
	var before := drum.psychosis_accumulated()
	for i in 5:
		if not drum.is_ready():
			drum.advance(drum.cooldown_left() + 0.001)
		var count := fired.size()
		await tap(&"drum_fire")
		await physics_frames(2)
		if fired.size() > count and fired[count].get("outcome") == Drum.OUT_GLITCH:
			return drum.psychosis_accumulated() - before
	check(false, "control: the cursed chamber fired")
	return -1.0


## An enemy of `role` at `at`, waited till it has stepped in (is_active).
func _enemy(role: StringName, at: Vector3) -> Enemy:
	var enemy := spawn(role, at)
	var until := clock.now + 1.5
	while not enemy.is_active() and clock.now < until:
		await physics_frames(1)
	await physics_frames(1)
	return enemy


## Into the room from where the hero stands.
func _inward() -> Vector3:
	var to := arena.global_position - player.global_position
	to.y = 0.0
	return to.normalized() if to.length() > 0.5 else Vector3.FORWARD


## The first blow of a series on a creep 1 m ahead: its damage, -1 for none.
func _first_blow() -> float:
	await game_seconds(0.7)
	var ahead := _inward()
	var creep := await _enemy(&"creep", player.global_position + ahead * (1.0 + CREEP_RADIUS))
	aim(ahead)
	var from := enemy_hits.size()
	await tap(&"punch")
	await game_seconds(0.25)
	var got := hits_on(creep, from)
	kill(creep)
	await physics_frames(2)
	return float(got[0]["amount"]) if not got.is_empty() else -1.0


## The push of a finisher on a creep: the third punch of a series, its knockback.
func _finisher_push() -> float:
	await game_seconds(0.7)
	var ahead := _inward()
	var creep := await _enemy(&"creep", player.global_position + ahead * (1.0 + CREEP_RADIUS))
	aim(ahead)
	var from := enemy_hits.size()
	for i in 3:
		await tap(&"punch")
		await game_seconds(0.32)
	await physics_frames(3)
	var push := -1.0
	for hit in hits_on(creep, from):
		if hit["tag"] == Fists.FINISHER_TAG:
			push = float(hit["knockback"])
	kill(creep)
	await physics_frames(2)
	return push


## A shot in the drum's loop: the strong strike (its key is the grab's - «ПКМ - сильный удар / выстрел»), the
## drum charged first; true once Events.drum_fired came (1.5 s at most).
func _loop_shot() -> bool:
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	var count := fired.size()
	await tap(&"grab")
	var until := clock.now + 1.5
	while fired.size() <= count and clock.now < until:
		await physics_frames(1)
	return fired.size() > count
