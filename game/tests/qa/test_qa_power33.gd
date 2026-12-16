## Acceptance, rules 8yan.7 (task 33.8, e56c5f97; the author on build task-31d: «я был вкачан на полную и умер на
## втором уровне - должно было быть легче»): each run upgrade's gain x upgrade/power 1.5 - an addition times it,
## a factor's share over 1 or under 1 times it (Карепин +15 % -> +22.5 %, Рефлекс x1.2 -> x1.3, Демпфер x0.85 ->
## x0.775); the cards by the knob; the drum's recharge x drum/cooldown_scale 0.75 - in the drum's loop only, at
## each recharge's start. Both in F1 (the author turns them on playtests); TestCase pins both 1, so the catalog's
## numbers elsewhere stand - here the rule's values set. game-developer2's 33.8: the serum's +38 (whole). The caps
## of 8b.15 grow with the power (8yan.7's last point, the author 10 Dec, a6cd8724): the fists' cap reward/punch_max
## x power (+45 % at 1.5: two «Карепин» whole), the drum's floor reward/drum_cooldown_min / power (2.67 s: two
## «Циатим» 3.84 s since §8яс, the loop's x0.75 over it); one measure for all who meet them («Рекуператор» too). Measured as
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
## «Циатим-46» (§8яс, step 2 of the styles, on both steps - the lead 10 Dec; e5434572): 0.867 a card at the power 1
## (−13 %), its share x1.5 in the game - 0.8005 (−20 %); twice 0.641 (before: 0.8 at the power 1, 0.7 and 0.49
## in the game).
const TSIATIM_AT_1 := 0.867
const TSIATIM := 1.0 - (1.0 - TSIATIM_AT_1) * POWER
## Task 67 (game-developer): «Циатим-46» ур. 2 in the game, −28 % (its two copies, ×0.64, gone).
const TSIATIM_2 := 1.0 - 0.28
## The drum's floor of 8b.15 at the power 1 (reward/drum_cooldown_min).
const FLOOR := 4.0
## The floor raised for the caps' test: 6.6 / 1.5 = 4.4 s, between one «Циатим» (4.8) and two (3.84) at 1.5.
const FLOOR_HIGH := 6.6
const CREEP_RADIUS := 0.4

var _ready_times: Array[float] = []


## The two knobs as the game has them (F1), and the fists: «Карепин» 10 x (1 + 0.15 x 1.5); twice +45 % whole -
## the cap +30 % x 1.5 (8yan.7's last point); «Без тормозов» (§8яу.18, task 50) +3 % in the game for each 4 of
## psychosis over the floor (upgrade/nobrakes_per 0.005 x 1.5): at 40 over it 10 x 1.3, at 0 nothing.
func test_the_knobs_and_the_fists() -> bool:
	if not await _setup(33801):
		return true
	check_near(Tuning.default_of(&"upgrade/power"), POWER, "§8ян.7 upgrade/power 1.5 in the game", 0.001)
	check_near(Tuning.default_of(&"drum/cooldown_scale"), SCALE, "§8ян.7 drum/cooldown_scale 0.75 in the game", 0.001)
	check_near(await _first_blow(), 10.0, "control: a first blow is 10")
	for row: Array in [[{&"karepin": 1}, 12.25, "«Карепин»: 10 x 1.225"], [{&"karepin": 2}, 14.5, "«Карепин» twice: +45 % whole, the cap +30 % x 1.5"]]:
		_apply(row[0])
		check_near(await _first_blow(), float(row[1]), "§8ян.7 %s" % row[2], 0.02)
	_clear()
	# Over the floor as the drum has it (0 asked: the old model's base of the modules stays over it).
	for asked: float in [0.0, 40.0]:
		_apply({&"nobrakes": 1})
		drum.call(&"set_psychosis_total", drum.psychosis_floor() + asked)
		await physics_frames(3)
		var over := drum.psychosis_over_floor()
		check_near(await _first_blow(), 10.0 * (1.0 + 0.03 / 4.0 * over), "§8яу.18 «Без тормозов» at %.0f over the floor: +3 %% each 4" % over, 0.02)
	_clear()
	var card: Dictionary = _up().call(&"card", &"karepin")
	check(String(card.get("line", "")).contains("23"), "§8ян.7 «Карепин»'s card by the knob (+22.5 %% as 23): «%s»" % card.get("line", ""))
	await finish()
	return true


## «Гидравлика» 12 x 1.6; «Циатим-46» 6 x 0.8, twice 6 x 0.64 (over the floor 4 / 1.5); «Демпфер» 8 x 0.775;
## «Препарат Н-7» 12 x 0.625; «Без тормозов»'s price as it was (its gains x1.25 - a price, not a gain:
## game-developer2); «Сыворотка» +38.
func test_push_cooldown_harm_psychosis_and_health() -> bool:
	if not await _setup(33802):
		return true
	_apply({&"hydraulics": 1})
	check_near(await _finisher_push(), 15.6, "§8ян.7 «Гидравлика» ур. 1 (task 67): 12 x 1.3", 0.02)
	var creep := spawn(&"creep", player.global_position + _inward() * 9.0)
	await physics_frames(3)
	for row: Array in [[{}, COOLDOWN, "control: a shot's cooldown 6 s (outside the loop: the scale untouched)"],
			[{&"tsiatim": 1}, COOLDOWN * TSIATIM, "§8ян.7 «Циатим-46»: 6 x 0.8 (0.867 at the power 1)"],
			[{&"tsiatim": 2}, COOLDOWN * TSIATIM_2, "task 67 «Циатим-46» ур. 2: 6 x 0.72, over the floor 4 s / 1.5"]]:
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
	# §8яу.1, 4 (task 50): the psychosis of a shot - no cursed chamber's +12; an overclocked shot +10 (no power
	# on it). «Препарат Н-7» and «Без тормозов» by the power are reworked by §8яу.18 (slice 2: their acceptance then).
	_apply({})
	drum.install(2, &"stun", true)
	check_near(await _overclocked_gain(2), 10.0, "§8яу.4 an overclocked shot +10, whatever the power", 0.001)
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


## The drum's recharge in its loop (preset 7): drum/cooldown x 0.75 at a shot; at the scale 1 as it was. Two
## «Циатим» (8yan.7's last point; 0.867 a card since §8яс): 6 x 0.64 = 3.84 over the floor 4 / 1.5, the loop's
## x0.75 over it - about 2.9 s.
func test_the_drum_recharges_faster_in_its_loop() -> bool:
	for scale: float in [SCALE, 1.0]:
		if not await _setup(33803, {&"drum/preset": 7.0, &"drum/cooldown_scale": scale}):
			return true
		var base := game_knob(&"drum/cooldown")
		var creep := spawn(&"creep", player.global_position + _inward() * 9.0)
		await physics_frames(3)
		check(await _loop_shot(), "control: a shot fired (the strong strike, the drum's loop)")
		check_near(drum.cooldown_total(), base * scale, "§8ян.7 in the loop a shot's recharge drum/cooldown %.2f x %.2f" % [base, scale], 0.01)
		_apply({&"tsiatim": 2})
		check(await _loop_shot(), "control: a shot with two «Циатим» fired")
		check_near(drum.cooldown_total(), maxf(base * TSIATIM_2, FLOOR / POWER) * scale,
				"§8ян.7 in the loop «Циатим» ур. 2: %.2f x 0.72 over the floor 4 / 1.5, then x %.2f" % [base, scale], 0.01)
		_clear()
		kill(creep)
		await finish()
	return true


## The caps x the power (8yan.7's last point), their knobs lowered for the upgrades to reach them: reward/punch_max
## 0.15 at 1.5 is +22.5 % - two «Карепин» 12.25 (11.5 at the power 1); at 0.2 (+30 %) the second still offered
## after one (+22.5 %). The floor reward/drum_cooldown_min 6.6 at 1.5 is 4.4 s (6.6 over the base 6 at the power
## 1): one «Циатим» 4.8 free and the second offered, two 3.84 held at 4.4 (4.5 / 1.5 = 3 before §8яс, under two
## of 0.867 a card).
func test_the_caps_grow_with_the_power() -> bool:
	if not await _setup(33804, {&"reward/punch_max": 0.15, &"reward/drum_cooldown_min": FLOOR_HIGH}):
		return true
	_apply({&"karepin": 2})
	check_near(await _first_blow(), 12.25, "§8ян.7 the fists' cap 0.15 x 1.5: two «Карепин» 12.25, not 11.5", 0.02)
	_clear()
	knob(&"reward/punch_max", 0.2)
	check(_up().call(&"candidates", {&"karepin": 1}).has(&"karepin"), "§8б.14 x §8ян.7 one «Карепин» (+22.5 %) under the cap 0.2 x 1.5: the second offered")
	unknob(&"reward/punch_max")
	check(_up().call(&"candidates", {&"tsiatim": 1}).has(&"tsiatim"), "§8б.14 x §8ян.7 one «Циатим» (4.8 s) over the floor 6.6 / 1.5: the second offered")
	var creep := spawn(&"creep", player.global_position + _inward() * 9.0)
	await physics_frames(3)
	for row: Array in [[{&"tsiatim": 1}, COOLDOWN * TSIATIM, "one «Циатим» 4.8 free over the floor 6.6 / 1.5 = 4.4 s (not held at 6.6)"],
			[{&"tsiatim": 2}, FLOOR_HIGH / POWER, "two «Циатим» 3.84 held at the floor 6.6 / 1.5 = 4.4 s"]]:
		_apply(row[0])
		if not drum.is_ready():
			drum.advance(drum.cooldown_left() + 0.001)
		await tap(&"drum_fire")
		await physics_frames(1)
		check_near(drum.cooldown_total(), float(row[1]), "§8ян.7 %s" % row[2], 0.001)
	_clear()
	kill(creep)
	await finish()
	return true


## «Рекуператор» with two «Циатим» at 1.5 (the recharge 3.84): swings over three cut it to the floor - the drum ready
## 4 / 1.5 = 2.67 s after the shot, not at 3.84, not at the old 4 (8yan.7's last point; the power 1:
## test_qa_rewards8). Brutes for bags (a finisher hardly moves them), after the shot's wave; a creep far off keeps
## the fight on.
func test_the_recuperator_meets_the_floor_over_the_power() -> bool:
	if not await _setup(33805, {&"brute/hp": 100000.0}):
		return true
	director.run.upgrades[&"recuperator"] = 1
	director.run.upgrades[&"tsiatim"] = 2
	_apply(director.run.upgrades)
	var ahead := _inward()
	var side := ahead.cross(Vector3.UP)
	var keeper := spawn(&"creep", player.global_position - ahead * 9.0)
	await physics_frames(3)
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	_ready_times.clear()
	Events.drum_ready.connect(_on_drum_ready)
	await tap(&"drum_fire")
	var shot_at := clock.now
	await physics_frames(1)
	check_near(drum.cooldown_total(), COOLDOWN * TSIATIM_2, "§8ян.7 «Циатим» ур. 2 at 1.5: the recharge 6 x 0.72, over the floor", 0.001)
	var bags: Array[Enemy] = []
	for offset in [-1.2, 0.0, 1.2]:
		bags.append(await _enemy(&"brute", player.global_position + ahead * 1.6 + side * offset))
	aim(ahead)
	while _ready_times.is_empty() and clock.now < shot_at + 4.5:
		await tap(&"punch")
		await physics_frames(2)
	Events.drum_ready.disconnect(_on_drum_ready)
	check(not _ready_times.is_empty(), "control: the drum got ready")
	if not _ready_times.is_empty():
		check_near(_ready_times[0] - shot_at, FLOOR / POWER, "§8ян.7 «Рекуператор» and two «Циатим» at 1.5: ready 4 / 1.5 = 2.67 s after the shot", 2.0 * TICK)
	for bag in bags:
		kill(bag)
	kill(keeper)
	_clear()
	await finish()
	return true


## The caps' other readers at 1.5, one case each (8yan.7's last point; the lead: each reads them its own way): a
## tier's +10 % to the fists still offered at the run's +30 % (the cap +45 %); its -10 % to the recharge on -50 %
## stops the base 6 s at 4 / 1.5 = 2.67 s; «Наладчик в отгуле» (8sh.6) at the run's +30 %: +10 % to the fists, not
## grey. The event room as test_resident_deals reaches it (tier 1's, the director's own start of a room).
func test_the_tier_rewards_and_the_off_shift_by_the_power() -> bool:
	if not await _setup(33806, {&"tier/event_rooms": 1.0}):
		return true
	check(TierRewards.candidates(0.0, 0.3, 0.0, COOLDOWN).has(TierRewards.PUNCH),
			"§8ян.7 a tier's +10 % to the fists offered at the run's +30 % (the cap 0.3 x 1.5)")
	var cut := TierRewards.drum_cut_after(0.5, 0.1, COOLDOWN)
	check_near(COOLDOWN * (1.0 - cut), FLOOR / POWER, "§8ян.7 a tier's -10 % to the recharge on -50 %: 6 s stops at 4 / 1.5 = 2.67 s", 0.001)
	var room := 0
	for index in director.run.tier.size():
		if director.run.tier.type_of(index + 1) == TierPlan.EVENT:
			room = index + 1
	check(room > 0, "control: tier 1 has an event room")
	director.run.room = room
	director.next_event = ResidentEvents.OFF_SHIFT
	director.call(&"_start_tier_room")
	await physics_frames(3)
	check(director.resident() != null, "control: the off-shift's resident there")
	director.run.punch = 0.3
	var row: Dictionary = {}
	for each: Dictionary in director.event_rows():
		if StringName(each["id"]) == &"opt_2":
			row = each
	check(bool(row.get("on", false)) and String(row.get("text", "")).contains("10"),
			"§8ш.6 x §8ян.7 «Наладчик в отгуле» at the run's +30 %%: +10 %% to the fists, not grey: «%s»" % row.get("text", ""))
	tree.paused = false
	await finish()
	return true


func _on_drum_ready() -> void:
	_ready_times.append(clock.now)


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


## The psychosis the overclocked chamber `chamber` brings, fired by F (§8яу.4).
func _overclocked_gain(chamber: int) -> float:
	var before := drum.psychosis_accumulated()
	drum.drum.hammer = chamber
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	var count := fired.size()
	await tap(&"drum_fire")
	await physics_frames(2)
	if fired.size() > count and bool(fired[count].get("overclocked", false)):
		return drum.psychosis_accumulated() - before
	check(false, "control: the overclocked chamber fired")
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


## A shot in the drum's loop: F (§8ящ, task 65 - the strong strike no longer shoots), the drum
## charged first; true once Events.drum_fired came (1.5 s at most).
func _loop_shot() -> bool:
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	var count := fired.size()
	await tap(&"drum_fire")
	var until := clock.now + 1.5
	while fired.size() <= count and clock.now < until:
		await physics_frames(1)
	return fired.size() > count
