## Acceptance, rules 8b.12, 14-16 (task 8, D-044; 33613db): what the upgrades do and
## what a choice may offer, measured in the game. 14: three different, none taken as
## many times as the column «Раз» allows, none at a cap; the same one again later,
## stacked. 15: the fists' damage from upgrades not over +30 % (`reward/punch_max`),
## a shot to the drum ready not under 4 s (`reward/drum_cooldown_min`); «Без
## тормозов» and «Рефлекс Палова» outside the cap of damage. 16: «Сыворотка
## Неверова» max health +25; «Карепин» fists +0.15; «Сервошарнир» reach 2.8 m;
## «Синапс» +1 dash; «Рефлекс Палова» the series' interval and the finisher's pause
## / 1.2; «Тяга Кораблева» the run x 1.1 (task 51; x 1.15 before); «Туполинский разгон» the dash x 1.5 (5.25
## m in the dash's time, 0.2 s by rules 8g.13); «Гидравлика» the hero's push x 1.4; «Циатим-46» the drum's cooldown
## x 0.867 (§8яс, on both steps of the styles - the lead 10 Dec; x 0.8 before); «Демпфер» what he takes x 0.85; «Препарат Н-7» and «Без
## тормозов» by the psychosis over the floor since §8яу.18 (task 50). 12: «Разгон» never offered - §8яс (on both steps): it cuts
## the finisher's pause by 37 % (x 0.63 at the power 1) and may come in any choice.
##
## The code (game-developer's slice 8.1): Upgrades (candidates, draw, apply, clear) -
## the run's upgrades as knob modifiers. The director's part (the serum's heal, the
## +15 of «Без тормозов», the recuperator, the nanorem, the choice in the room) has
## its own suite. Read by name at run time; until the code holds `upgrade/karepin`,
## PENDING.
extends "res://tests/qa/qa_base.gd"

## The column «Раз» of rules 8b.16 (0: no limit); §8яс (on both steps): «Сыворотка» 2 (no limit before),
## «Разгон» 2 (1 before); §8яу.18 (task 50): «Без тормозов» 2 (1 before).
const TIMES := {
	&"serum": 2, &"karepin": 2, &"servo": 1, &"synapse": 2, &"reflex": 2, &"thrust": 2, &"tupolin": 1,
	&"windup": 2, &"hydraulics": 1, &"tsiatim": 2, &"recuperator": 1, &"damper": 2, &"nanorem": 1,
	&"n7": 2, &"nobrakes": 2,
}


## TIMES as the rules now give it (8yao.4-5's two once the game has them).
func _times() -> Dictionary:
	var out := _with_task_34(TIMES)
	out[&"nanorem"] = 2
	return out
## No harm and no psychosis bonus: the numbers are the upgrades' alone.
const CALM := {
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"module/lunge/speed": 1000.0, &"wave/spawn_telegraph": 0.0,
	&"run/rewards": 1.0,
}
## Rules 1.1-1.2, 2.1-2.3, 3a.1.
const SPEED := 7.0
const DASH := 3.5
const RANGE := 2.2
const INTERVAL := 0.28
const FINISHER_PAUSE := 0.45
## «Разгон» (§8яс, on both steps): the finisher's pause x 0.63 a card at the power 1 (−37 %; −55 % in the game).
const RAZGON := 0.63
## Task 67 (game-developer): the copies gone - a card's level 2 at the power 1 (the critic's table ÷ 1.5):
## «Разгон» −70 % in the game, «Циатим-46» −28 %, «Демпфер» −35 %.
const RAZGON_2 := 1.0 - 0.7 / 1.5
const TSIATIM_2 := 1.0 - 0.28 / 1.5
const DAMPER_2 := 1.0 - 0.35 / 1.5
const COOLDOWN := 6.0
## «Циатим-46» a card at the power 1 (§8яс, on both steps; 0.8 before).
const TSIATIM := 0.867
## The creep's body (its capsule, 0.4 m): the fists reach the body, rules 2.1.
const CREEP_RADIUS := 0.4


static func global_script(name: StringName) -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == name:
			return load(entry["path"])
	return null


func _up() -> Script:
	return global_script(&"Upgrades")


func _apply(taken: Dictionary) -> void:
	_up().call(&"apply", taken)


func _clear() -> void:
	_up().call(&"clear")


func _candidates(taken: Dictionary) -> Array:
	return _up().call(&"candidates", taken)


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, CALM.merged(knobs, true))
	no_hit_stop()
	await stage()
	await physics_frames(2)


## The catalog's table «Улучшения»: «Name» -> its effect line.
static func catalog_upgrades() -> Dictionary:
	var text := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../docs/catalog.md").simplify_path())
	var out: Dictionary = {}
	var inside := false
	for line in text.split("\n"):
		if line.begins_with("## "):
			inside = line.strip_edges() == "## Улучшения"
			continue
		if not inside or not line.begins_with("| «"):
			continue
		var cells := line.split("|")
		out[cells[1].strip_edges().trim_prefix("«").trim_suffix("»")] = cells[2].strip_edges()
	return out


## The catalog's cards of step 2 of the styles (§8яс.11): the «…» of the first sentence of its paragraph «Карты
## шага 2» in «Улучшения» (the next names the old cards changed on both steps).
static func catalog_step2() -> Array[String]:
	var text := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../docs/catalog.md").simplify_path())
	var out: Array[String] = []
	var inside := false
	for line in text.split("\n"):
		if line.begins_with("## "):
			inside = line.strip_edges() == "## Улучшения"
			continue
		if not inside or not line.begins_with("Карты шага 2"):
			continue
		var stop := line.find(". ")
		var sentence := line.substr(0, stop) if stop > 0 else line
		var at := sentence.find("«")
		while at >= 0:
			var close := sentence.find("»", at)
			if close < 0:
				break
			out.append(sentence.substr(at + 1, close - at - 1))
			at = sentence.find("«", close)
	return out


## An effect line as the catalog and a card may write it alike: the footnote star, a
## capital first letter, a final full stop and a space before «%» set aside.
static func plain(line: String) -> String:
	var out := line.replace("*", "").replace(" ", " ").replace(" %", "%").strip_edges().trim_suffix(".")
	return out.substr(0, 1).to_lower() + out.substr(1)


## 16: each upgrade's card - the catalog's name and its line of effect. §8яс (the lead): at step 1 of the styles
## the catalog's table but its paragraph «Карты шага 2»; at step 2 (upgrade/styles_step 2) the whole table, each
## card of the step's pool (Upgrades.pool) by its title and line.
func test_each_card_is_the_catalog_s_name_and_line() -> bool:
	await _setup(8340)
	var whole := catalog_upgrades()
	var step2 := catalog_step2()
	check(not step2.is_empty(), "control: the catalog's paragraph «Карты шага 2»: %s" % [step2])
	var catalog := whole.duplicate()
	for title in step2:
		check(whole.has(title), "control: «%s» of «Карты шага 2» in the table" % title)
		catalog.erase(title)
	var times_now := _times()
	check_eq(catalog.size(), times_now.size(), "control: the catalog lists %d upgrades" % times_now.size())
	var titles: Array = []
	for id: StringName in times_now:
		var card: Dictionary = _up().call(&"card", id)
		var title := String(card.get("title", ""))
		titles.append(title)
		check(catalog.has(title), "§8b.16 «%s» (%s) is a name of the catalog" % [title, id])
		var line := plain(String(card.get("line", "")))
		if catalog.has(title):
			check_eq(line, plain(String(catalog[title])), "§8b.16 «%s»: the catalog's line of effect" % title)
	# Step 2: the whole table, the step's pool - each card by its name and its line at the power 1 (the catalog's
	# column «Эффект (сила 1)»; the cards' lines by their knobs x the power since b3e908d2, e3752f4a, 9c8f375d).
	knob(&"upgrade/styles_step", 2.0)
	var pool: Array = _up().call(&"pool")
	check_eq(pool.size(), whole.size(), "§8яс.11 at step 2 the pool is the catalog's whole table (%d)" % whole.size())
	for id: StringName in pool:
		var card: Dictionary = _up().call(&"card", id)
		var title := String(card.get("title", ""))
		check(whole.has(title), "§8яс.11 «%s» (%s) of step 2's pool is a name of the catalog" % [title, id])
		if whole.has(title):
			check_eq(plain(String(card.get("line", ""))), plain(String(whole[title])), "§8яс.11 «%s»: the catalog's line of effect at step 2" % title)
	unknob(&"upgrade/styles_step")
	await finish()
	return true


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


## The first blow of a series on a creep whose body is `body` m ahead: its damage, -1
## for none.
func _first_blow(body: float = 1.0) -> float:
	await game_seconds(0.7)
	var ahead := _inward()
	var creep := await _enemy(&"creep", player.global_position + ahead * (body + CREEP_RADIUS))
	aim(ahead)
	var from := enemy_hits.size()
	await tap(&"punch")
	await game_seconds(0.25)
	var got := hits_on(creep, from)
	kill(creep)
	await physics_frames(2)
	return float(got[0]["amount"]) if not got.is_empty() else -1.0


## 15, 16: «Карепин» +15 % a time; the cap of +30 % holds the sum and stops the offer. §8яу.18 (task 50):
## «Без тормозов» (it was x 1.35 past the cap) +0.5 % a card for each unit of psychosis over the floor at the
## power 1 (+3 % each 4 in the game's 1.5; upgrade/nobrakes_per 0.005): at 40 over it 10 -> 12, two 14.
func test_the_fists_of_karepin_and_nobrakes_and_the_cap() -> bool:
	await _setup(8301)
	check_near(await _first_blow(), 10.0, "control: a first blow is 10")
	for row: Array in [[{&"karepin": 1}, 11.5, "«Карепин»: 10 x 1.15"], [{&"karepin": 2}, 13.0, "«Карепин» twice: 10 x 1.3 (the cap)"],
			[{&"reflex": 2}, 10.0, "«Рефлекс Палова» adds no damage"]]:
		_apply(row[0])
		check_near(await _first_blow(), float(row[1]), "§8b.15-16 %s" % row[2], 0.01)
	_clear()
	check_near(Tuning.default_of(&"upgrade/nobrakes_per"), 0.005, "§8яу.18 upgrade/nobrakes_per 0.005", 0.00001)
	for row: Array in [[1, 40.0], [2, 40.0], [1, 20.0]]:
		_apply({&"nobrakes": row[0]})
		drum.call(&"set_psychosis_total", drum.psychosis_floor() + float(row[1]))
		await physics_frames(3)
		var over := drum.psychosis_over_floor()
		check_near(await _first_blow(), 10.0 * (1.0 + 0.005 * over * float(row[0])), "§8яу.18 «Без тормозов» x%d at %.0f over the floor" % [row[0], over], 0.01)
	_clear()
	check_near(await _first_blow(), 10.0, "control: the upgrades taken off, 10 again")
	await finish()
	await _setup(8302, {&"reward/punch_max": 0.15})
	_apply({&"karepin": 2})
	check_near(await _first_blow(), 11.5, "§8b.15 reward/punch_max 0.15: two «Карепин» give +15 %, not +30 %", 0.01)
	check(_candidates({}).has(&"karepin"), "control: «Карепин» is offered under its cap")
	check(not _candidates({&"karepin": 1}).has(&"karepin"), "§8b.14 at the cap «Карепин» is not offered though «Раз» is 2")
	_clear()
	await finish()
	return true


## 14, 12: what a choice may offer - all («Разгон» too since §8яс); none taken «Раз» times; the
## serum always; «Циатим-46» not when it reached the 4 s; a draw: three different.
func test_a_choice_offers_three_different_but_the_spent_and_the_capped() -> bool:
	await _setup(8310)
	var times_now := _times()
	var all: Array[String] = []
	for id: StringName in times_now:
		all.append(String(id))
	all.sort()
	var offered: Array[String] = []
	for id in _candidates({}):
		offered.append(String(id))
	offered.sort()
	check_eq(offered, all, "§8b.14 x §8яс at the start every upgrade may come, «Разгон» too")
	# Task 67 (game-developer): the «Раз» gone - a card at its level 3 is not offered, at 2 it is (the tests'
	# stage 4: every card to 3).
	for id: StringName in times_now:
		check(not _candidates({id: 3}).has(id), "task 67 «%s» at its level 3 is not offered" % id)
		check(_candidates({id: 2}).has(id) or [&"karepin", &"tsiatim"].has(id), "task 67 «%s» at level 2 may come again" % id)
	# The levels alone, the caps out of the way.
	knob(&"reward/punch_max", 1.0)
	knob(&"reward/drum_cooldown_min", 0.0)
	for id: StringName in [&"karepin", &"tsiatim"]:
		check(_candidates({id: 2}).has(id), "control: «%s» at 2, the caps away: offered again" % id)
		check(not _candidates({id: 3}).has(id), "task 67 «%s» at 3 is not offered, the caps away" % id)
	unknob(&"reward/punch_max")
	unknob(&"reward/drum_cooldown_min")
	# «Циатим-46» at the cap: with the floor at 5.3 s one makes 6 s into 5.2, under it.
	check(_candidates({&"tsiatim": 1}).has(&"tsiatim"), "control: one «Циатим-46» (5.2 s) leaves room for the second")
	knob(&"reward/drum_cooldown_min", 5.3)
	check(not _candidates({&"tsiatim": 1}).has(&"tsiatim"), "§8b.14 «Циатим-46» at the cap of the drum is not offered")
	unknob(&"reward/drum_cooldown_min")
	# The draws: three different of what may come.
	var rng := RandomNumberGenerator.new()
	rng.seed = 8311
	var states: Array[Dictionary] = [{}, {&"karepin": 2, &"servo": 1, &"tupolin": 1}, {&"serum": 3, &"nobrakes": 1, &"n7": 2, &"damper": 1}]
	var bad := 0
	for i in 200:
		var taken: Dictionary = states[i % states.size()]
		var drawn: Array = _up().call(&"draw", taken, rng)
		var may := _candidates(taken)
		var distinct: Dictionary = {}
		for id in drawn:
			distinct[id] = true
		if drawn.size() != 3 or distinct.size() != 3 or drawn.any(func(id: StringName) -> bool: return not may.has(id)):
			bad += 1
			if bad <= 3:
				failures.append("§8b.14 a draw for %s: %s" % [taken, drawn])
	check_eq(bad, 0, "§8b.14 200 draws: three different, all of what may come")
	await finish()
	return true


## 16: the reach, the tempo, the run and the dash.
func test_reach_tempo_run_and_dash() -> bool:
	await _setup(8320)
	var speed := await _run_speed()
	check_near(speed, SPEED, "control: the hero runs 7 m/s", 0.15)
	var dash := await _dash_length()
	check_near(dash, DASH, "control: a dash is 3.5 m", 0.15)
	check(await _first_blow(RANGE + 0.2) < 0.0, "control: the fists do not reach a body 2.4 m off")
	# Task 67: «Сервошарнир» and «Туполин» at level 2 - their 2.8 m and ×1.5 at the power 1 (level 1: 2.6 m, ×1.33).
	_apply({&"servo": 2, &"reflex": 1, &"thrust": 1, &"tupolin": 2, &"synapse": 1})
	check(await _first_blow(2.7) > 0.0, "§8b.16 «Сервошарнир»: the fists reach a body 2.7 m off")
	check(await _first_blow(3.0) < 0.0, "§8b.16 «Сервошарнир»: not 3.0 m (2.8)")
	check_near(await _run_speed(), SPEED * 1.1, "§8b.16 «Тяга Кораблева»: 7.7 m/s", 0.15)
	check_near(await _dash_length(), DASH * 1.5, "§8b.16 «Туполинский разгон»: a dash of 5.25 m", 0.15)
	# «Синапс»: a second dash right after the first.
	await game_seconds(1.0)
	aim(_inward())
	await tap(&"dash")
	await game_seconds(0.2)
	check(not player.is_dashing(), "control: the first dash is over")
	await tap(&"dash")
	await physics_frames(1)
	check(player.is_dashing(), "§8b.16 «Синапс»: a second dash at once, before the 0.6 s")
	await game_seconds(0.5)
	# «Рефлекс Палова»: the hammered key on a bag.
	var gaps := await _hammered_gaps()
	check(gaps[0].size() >= 3 and gaps[1].size() >= 1, "control: punches and finishers thrown: %s" % [gaps])
	for gap: float in gaps[0]:
		check_near(gap, INTERVAL / 1.2, "§8b.16 «Рефлекс Палова»: a series' punches 0.233 s apart", 1.5 * TICK)
	for gap: float in gaps[1]:
		check_near(gap, FINISHER_PAUSE / 1.2, "§8b.16 «Рефлекс Палова»: after the finisher 0.375 s", 1.5 * TICK)
	_clear()
	await finish()
	return true


## §8яс (step 2 of the styles, on both steps - the lead 10 Dec; code b3e908d2): «Разгон» cuts the pause after the
## series' third punch - 0.45 x 0.63 = 0.28 s, twice 0.18 s; the series' own interval as it was.
func test_razgon_cuts_the_finisher_s_pause() -> bool:
	await _setup(8350)
	for row: Array in [[{&"windup": 1}, FINISHER_PAUSE * RAZGON, "once: 0.45 x 0.63 = 0.28 s"],
			[{&"windup": 2}, FINISHER_PAUSE * RAZGON_2, "task 67 ур. 2: 0.45 x 0.53 = 0.24 s"]]:
		_apply(row[0])
		await game_seconds(0.5)
		var gaps := await _hammered_gaps()
		check(gaps[0].size() >= 3 and gaps[1].size() >= 1, "control: punches and finishers thrown: %s" % [gaps])
		for gap: float in gaps[0]:
			check_near(gap, INTERVAL, "§8яс «Разгон» %s: a series' punches 0.28 s apart as before" % row[2], 2.0 * TICK)
		for gap: float in gaps[1]:
			check_near(gap, float(row[1]), "§8яс «Разгон» %s after the finisher" % row[2], 2.0 * TICK)
		_clear()
	await finish()
	return true


## The hero's speed over 0.3 s after 0.3 s of running into the room.
func _run_speed() -> float:
	await game_seconds(0.5)
	var start := player.global_position
	var action := move_action(_inward())
	hold(action)
	await game_seconds(0.3)
	var from := player.global_position
	await game_seconds(0.3)
	var speed := flat_distance(player.global_position, from) / 0.3
	release(action)
	await game_seconds(0.3)
	place_player(start)
	await physics_frames(2)
	return speed


## The way of one dash by the aim, standing: from the press to its last tick.
func _dash_length() -> float:
	await game_seconds(1.0)
	var start := player.global_position
	aim(_inward())
	await tap(&"dash")
	var until := clock.now + 0.5
	while player.is_dashing() and clock.now < until:
		await physics_frames(1)
	var way := flat_distance(player.global_position, start)
	await game_seconds(0.3)
	place_player(start)
	await physics_frames(2)
	return way


## The punch key hammered every other tick for 2 s at a bag: the gaps between punches
## of a series and the gaps after a finisher.
func _hammered_gaps() -> Array:
	knob(&"brute/hp", 100000.0)
	var bag := await _enemy(&"brute", player.global_position + _inward() * 1.6)
	aim(_inward())
	var from := enemy_hits.size()
	var end := clock.now + 2.0
	var tick := 0
	while clock.now < end:
		if tick % 2 == 0:
			Input.action_press(&"punch")
		else:
			Input.action_release(&"punch")
		tick += 1
		await physics_frames(1)
	release(&"punch")
	await physics_frames(6)
	var series: Array[float] = []
	var after: Array[float] = []
	# The fists' blows only: a push of the bag into another (§8яш.1, `bump`) is no punch of the series.
	var hits: Array[Dictionary] = []
	hits.assign(hits_on(bag, from).filter(func(hit: Dictionary) -> bool: return hit["tag"] == &"" or hit["tag"] == Fists.FINISHER_TAG))
	for i in range(1, hits.size()):
		var gap: float = hits[i]["t"] - hits[i - 1]["t"]
		if hits[i - 1]["tag"] == Fists.FINISHER_TAG:
			after.append(gap)
		else:
			series.append(gap)
	kill(bag)
	return [series, after]


## 16: the push, the drum's cooldown and its 4 s, what the hero takes, the gains of
## psychosis, the max health.
func test_push_cooldown_harm_psychosis_and_health() -> bool:
	await _setup(8330)
	# «Гидравлика»: the finisher's 12 m/s x 1.4.
	check_near(await _finisher_push(), 12.0, "control: a finisher pushes 12 m/s", 0.01)
	_apply({&"hydraulics": 3})
	check_near(await _finisher_push(), 16.8, "§8b.16 «Гидравлика» ур. 3 (task 67): 12 x 1.4 = 16.8 m/s - with the friction 1.96 times as far", 0.01)
	# «Циатим-46»: 6 s x 0.867; twice 4.51, over the cap's 4 s (§8яс: 3.84 held at 4 before).
	var creep := spawn(&"creep", player.global_position + _inward() * 9.0)
	await physics_frames(3)
	for row: Array in [[{}, COOLDOWN, "control: a shot's cooldown 6 s"], [{&"tsiatim": 1}, COOLDOWN * TSIATIM, "§8b.16 «Циатим-46»: 6 x 0.867 = 5.2 s"],
			[{&"tsiatim": 2}, COOLDOWN * TSIATIM_2, "task 67 «Циатим-46» ур. 2: 4.88, over the cap's 4 s"]]:
		_apply(row[0])
		if not drum.is_ready():
			drum.advance(drum.cooldown_left() + 0.001)
		await tap(&"drum_fire")
		await physics_frames(1)
		check_near(drum.cooldown_total(), float(row[1]), String(row[2]), 0.001)
	# «Демпфер»: a blow of 8 lands as 6.8; twice 5.78.
	for row: Array in [[{}, 8.0], [{&"damper": 1}, 6.8], [{&"damper": 2}, 8.0 * DAMPER_2]]:
		_apply(row[0])
		var hp := player.health.hp
		player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_MELEE, creep, Vector3.FORWARD))
		await physics_frames(1)
		check_near(hp - player.health.hp, float(row[1]), "§8b.16 «Демпфер» %s: a blow of 8 takes %.2f" % [row[0], float(row[1])], 0.01)
		await game_seconds(0.7)
	# The psychosis of a shot: §8яу.1, 4 (task 50) - no cursed chamber's +12; an overclocked shot +10.
	# «Препарат Н-7» and «Без тормозов» are reworked by §8яу.18 (slice 2: their own acceptance then).
	_apply({})
	drum.install(2, &"stun", true)
	drum.drum.hammer = 2
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	var before := drum.psychosis_accumulated()
	var count := fired.size()
	await tap(&"drum_fire")
	await physics_frames(2)
	check(fired.size() > count and bool(fired[count].get("overclocked", false)), "control: the overclocked «Помеха» fired")
	check_near(drum.psychosis_accumulated() - before, 10.0, "§8яу.4 an overclocked shot +10", 0.001)
	await game_seconds(1.2)
	# «Сыворотка Неверова»: the max health +25 a time (the heal is the director's).
	_apply({})
	var max_hp := player.health.max_hp
	_apply({&"serum": 2})
	await physics_frames(2)
	check_near(player.health.max_hp - max_hp, 50.0, "§8b.16 «Сыворотка Неверова» ур. 2: the max health +50")
	_clear()
	kill(creep)
	await finish()
	return true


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


## Rules 8yao.4-5 (task 34): «Хронослед» and «Жёсткая посадка», each taken once - counted once the game's
## upgrades (Upgrades.ALL) hold them.
const TASK_34 := {&"chronotrail": 1, &"hard_landing": 1}


static func _with_task_34(times: Dictionary) -> Dictionary:
	var out := times.duplicate()
	var known: Array = global_script(&"Upgrades").get_script_constant_map().get("ALL", [])
	for id: StringName in TASK_34:
		if known.has(id):
			out[id] = TASK_34[id]
	return out
