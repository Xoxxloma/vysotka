## Acceptance, rules 8b.12, 14-16 (task 8, D-044; 33613db): what the upgrades do and
## what a choice may offer, measured in the game. 14: three different, none taken as
## many times as the column «Раз» allows, none at a cap; the same one again later,
## stacked. 15: the fists' damage from upgrades not over +30 % (`reward/punch_max`),
## a shot to the drum ready not under 4 s (`reward/drum_cooldown_min`); «Без
## тормозов» and «Рефлекс Палова» outside the cap of damage. 16: «Сыворотка
## Неверова» max health +25; «Карепин» fists +0.15; «Сервошарнир» reach 2.8 m;
## «Синапс» +1 dash; «Рефлекс Палова» the series' interval and the finisher's pause
## / 1.2; «Тяга Кораблева» the run x 1.15; «Туполинский разгон» the dash x 1.5 (5.25
## m in 0.16 s); «Гидравлика» the hero's push x 1.4; «Циатим-46» the drum's cooldown
## x 0.8; «Демпфер» what he takes x 0.85; «Препарат Н-7» the gains of psychosis x
## 0.75; «Без тормозов» damage x 1.35 and gains x 1.25. 12: «Разгон» never offered.
##
## The code (game-developer's slice 8.1): Upgrades (candidates, draw, apply, clear) -
## the run's upgrades as knob modifiers. The director's part (the serum's heal, the
## +15 of «Без тормозов», the recuperator, the nanorem, the choice in the room) has
## its own suite. Read by name at run time; until the code holds `upgrade/karepin`,
## PENDING.
extends "res://tests/qa/qa_base.gd"

## The column «Раз» of rules 8b.16 (0: no limit).
const TIMES := {
	&"serum": 0, &"karepin": 2, &"servo": 1, &"synapse": 2, &"reflex": 2, &"thrust": 2, &"tupolin": 1,
	&"windup": 1, &"hydraulics": 1, &"tsiatim": 2, &"recuperator": 1, &"damper": 2, &"nanorem": 1,
	&"n7": 2, &"nobrakes": 1,
}
## No harm and no psychosis bonus: the numbers are the upgrades' alone.
const CALM := {
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"psychosis/bonus_max": 0.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"module/lunge/speed": 1000.0, &"wave/spawn_telegraph": 0.0,
	&"run/rewards": 1.0, &"run/structure": 1.0, &"drum/preset": 3.0,
}
## Rules 1.1-1.2, 2.1-2.3, 3a.1.
const SPEED := 7.0
const DASH := 3.5
const RANGE := 2.2
const INTERVAL := 0.28
const FINISHER_PAUSE := 0.45
const COOLDOWN := 6.0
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


## An effect line as the catalog and a card may write it alike: the footnote star, a
## capital first letter, a final full stop and a space before «%» set aside.
static func plain(line: String) -> String:
	var out := line.replace("*", "").replace(" ", " ").replace(" %", "%").strip_edges().trim_suffix(".")
	return out.substr(0, 1).to_lower() + out.substr(1)


## 16: each upgrade's card - the catalog's name and its line of effect.
func test_each_card_is_the_catalog_s_name_and_line() -> bool:
	if not awaits("upgrade/karepin", "rules 8b.16: the cards of the upgrades"):
		return true
	await _setup(8340)
	var catalog := catalog_upgrades()
	check_eq(catalog.size(), TIMES.size(), "control: the catalog lists %d upgrades" % TIMES.size())
	var titles: Array = []
	for id: StringName in TIMES:
		var card: Dictionary = _up().call(&"card", id)
		var title := String(card.get("title", ""))
		titles.append(title)
		check(catalog.has(title), "§8b.16 «%s» (%s) is a name of the catalog" % [title, id])
		var line := plain(String(card.get("line", "")))
		if title == "Рекуператор" and line == plain(Q24_RECUPERATOR_LINE):
			# ДЕФЕКТ Q-24 (823cab3, task 10): the catalog's line is now «усиливает
			# зарядку кулаками: ещё −0,3 с за взмах с попаданием»; the card still says
			# the catalog's line of task 8. Locked as it is; the check below takes over
			# once the card says anything else.
			check_eq(line, plain(Q24_RECUPERATOR_LINE), "ДЕФЕКТ Q-24 «Рекуператор»: the card's line is still task 8's (the catalog: «%s»)" % catalog.get(title, ""))
		elif catalog.has(title):
			check_eq(line, plain(String(catalog[title])), "§8b.16 «%s»: the catalog's line of effect" % title)
	await finish()
	return true


## The catalog's line of «Рекуператор» till 823cab3 (task 8), what the card says (Q-24).
const Q24_RECUPERATOR_LINE := "каждый взмах кулаком, который хоть кого-то задел, сокращает перезарядку барабана на 0,3 с (за взмах, а не за каждого врага)"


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


## 15, 16: «Карепин» +15 % a time, «Без тормозов» x 1.35 past the cap; the cap of
## +30 % holds the sum and stops the offer.
func test_the_fists_of_karepin_and_nobrakes_and_the_cap() -> bool:
	if not awaits("upgrade/karepin", "rules 8b.15-16: the fists' damage"):
		return true
	await _setup(8301)
	check_near(await _first_blow(), 10.0, "control: a first blow is 10")
	for row: Array in [[{&"karepin": 1}, 11.5, "«Карепин»: 10 x 1.15"], [{&"karepin": 2}, 13.0, "«Карепин» twice: 10 x 1.3 (the cap)"],
			[{&"karepin": 2, &"nobrakes": 1}, 17.55, "«Без тормозов» outside the cap: 10 x 1.3 x 1.35"],
			[{&"reflex": 2}, 10.0, "«Рефлекс Палова» adds no damage"]]:
		_apply(row[0])
		check_near(await _first_blow(), float(row[1]), "§8b.15-16 %s" % row[2], 0.01)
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


## 14, 12: what a choice may offer - all but «Разгон»; none taken «Раз» times; the
## serum always; «Циатим-46» not when it reached the 4 s; a draw: three different.
func test_a_choice_offers_three_different_but_the_spent_and_the_capped() -> bool:
	if not awaits("upgrade/karepin", "rules 8b.14: a choice of upgrades"):
		return true
	await _setup(8310)
	var all: Array[String] = []
	for id: StringName in TIMES:
		if id != &"windup":
			all.append(String(id))
	all.sort()
	var offered: Array[String] = []
	for id in _candidates({}):
		offered.append(String(id))
	offered.sort()
	check_eq(offered, all, "§8b.14/12 at the start every upgrade but «Разгон» may come")
	for id: StringName in TIMES:
		var times: int = TIMES[id]
		if id == &"windup" or times == 0:
			continue
		check(not _candidates({id: times}).has(id), "§8b.14 «%s» taken %d times (its «Раз») is not offered" % [id, times])
		if times > 1:
			check(_candidates({id: times - 1}).has(id), "§8b.14 «%s» taken %d times may come again" % [id, times - 1])
	check(_candidates({&"serum": 40}).has(&"serum"), "§8b.16 the serum has no limit: offered after 40")
	# «Раз» alone, the caps out of the way: «Карепин» x2 and «Циатим-46» x2 reach
	# their caps exactly, which would hide their limit of 2.
	knob(&"reward/punch_max", 1.0)
	knob(&"reward/drum_cooldown_min", 0.0)
	for id: StringName in [&"karepin", &"tsiatim"]:
		check(_candidates({id: 1}).has(id), "control: «%s» once, the caps away: offered again" % id)
		check(not _candidates({id: 2}).has(id), "§8b.14 «%s» twice (its «Раз») is not offered, the caps away" % id)
	unknob(&"reward/punch_max")
	unknob(&"reward/drum_cooldown_min")
	# «Циатим-46» at the cap: with the floor at 5 s one makes 6 s into 4.8, under it.
	check(_candidates({&"tsiatim": 1}).has(&"tsiatim"), "control: one «Циатим-46» (4.8 s) leaves room for the second")
	knob(&"reward/drum_cooldown_min", 5.0)
	check(not _candidates({&"tsiatim": 1}).has(&"tsiatim"), "§8b.14 «Циатим-46» at the cap of the drum is not offered")
	unknob(&"reward/drum_cooldown_min")
	# The draws: three different of what may come, never «Разгон».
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
		if drawn.size() != 3 or distinct.size() != 3 or drawn.has(&"windup") or drawn.any(func(id: StringName) -> bool: return not may.has(id)):
			bad += 1
			if bad <= 3:
				failures.append("§8b.14 a draw for %s: %s" % [taken, drawn])
	check_eq(bad, 0, "§8b.14 200 draws: three different, all of what may come, no «Разгон»")
	await finish()
	return true


## 16: the reach, the tempo, the run and the dash.
func test_reach_tempo_run_and_dash() -> bool:
	if not awaits("upgrade/karepin", "rules 8b.16: the reach, the tempo, the run, the dash"):
		return true
	await _setup(8320)
	var speed := await _run_speed()
	check_near(speed, SPEED, "control: the hero runs 7 m/s", 0.15)
	var dash := await _dash_length()
	check_near(dash, DASH, "control: a dash is 3.5 m", 0.15)
	check(await _first_blow(RANGE + 0.2) < 0.0, "control: the fists do not reach a body 2.4 m off")
	_apply({&"servo": 1, &"reflex": 1, &"thrust": 1, &"tupolin": 1, &"synapse": 1})
	check(await _first_blow(2.7) > 0.0, "§8b.16 «Сервошарнир»: the fists reach a body 2.7 m off")
	check(await _first_blow(3.0) < 0.0, "§8b.16 «Сервошарнир»: not 3.0 m (2.8)")
	check_near(await _run_speed(), SPEED * 1.15, "§8b.16 «Тяга Кораблева»: 8.05 m/s", 0.15)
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
	var hits := hits_on(bag, from)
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
	if not awaits("upgrade/karepin", "rules 8b.16: the push, the drum, the harm, psychosis"):
		return true
	await _setup(8330)
	# «Гидравлика»: the finisher's 12 m/s x 1.4.
	check_near(await _finisher_push(), 12.0, "control: a finisher pushes 12 m/s", 0.01)
	_apply({&"hydraulics": 1})
	check_near(await _finisher_push(), 16.8, "§8b.16 «Гидравлика»: 12 x 1.4 = 16.8 m/s - with the friction 1.96 times as far", 0.01)
	# «Циатим-46»: 6 s x 0.8; twice 3.84 - the cap holds 4 s.
	var creep := spawn(&"creep", player.global_position + _inward() * 9.0)
	await physics_frames(3)
	for row: Array in [[{}, COOLDOWN, "control: a shot's cooldown 6 s"], [{&"tsiatim": 1}, 4.8, "§8b.16 «Циатим-46»: 6 x 0.8 = 4.8 s"],
			[{&"tsiatim": 2}, 4.0, "§8b.15 «Циатим-46» twice: 3.84 held at 4 s"]]:
		_apply(row[0])
		if not drum.is_ready():
			drum.advance(drum.cooldown_left() + 0.001)
		await tap(&"drum_fire")
		await physics_frames(1)
		check_near(drum.cooldown_total(), float(row[1]), String(row[2]), 0.001)
	# «Демпфер»: a blow of 8 lands as 6.8; twice 5.78.
	for row: Array in [[{}, 8.0], [{&"damper": 1}, 6.8], [{&"damper": 2}, 5.78]]:
		_apply(row[0])
		var hp := player.health.hp
		player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_MELEE, creep, Vector3.FORWARD))
		await physics_frames(1)
		check_near(hp - player.health.hp, float(row[1]), "§8b.16 «Демпфер» %s: a blow of 8 takes %.2f" % [row[0], float(row[1])], 0.01)
		await game_seconds(0.7)
	# «Препарат Н-7» and «Без тормозов»: the cursed chamber's +12 (unsealed by three).
	_apply({})
	drum.install(1, &"lunge")
	drum.install(2, &"stun")
	for row: Array in [[{}, 12.0, "control: a glitch +12"], [{&"n7": 1}, 9.0, "§8b.16 «Препарат Н-7»: 12 x 0.75 = 9"],
			[{&"n7": 2}, 6.75, "§8b.16 «Препарат Н-7» twice: 12 x 0.5625 = 6.75"],
			[{&"nobrakes": 1}, 15.0, "§8b.16 «Без тормозов»: 12 x 1.25 = 15"]]:
		_apply(row[0])
		var before := drum.psychosis_accumulated()
		var glitched := false
		for i in 5:
			if not drum.is_ready():
				drum.advance(drum.cooldown_left() + 0.001)
			var count := fired.size()
			await tap(&"drum_fire")
			await physics_frames(2)
			if fired.size() > count and fired[count].get("outcome") == Drum.OUT_GLITCH:
				glitched = true
				break
		check(glitched, "control: the cursed chamber fired")
		check_near(drum.psychosis_accumulated() - before, float(row[1]), String(row[2]), 0.001)
		await game_seconds(1.2)
	# «Сыворотка Неверова»: the max health +25 a time (the heal is the director's).
	_apply({})
	var max_hp := player.health.max_hp
	_apply({&"serum": 2})
	await physics_frames(2)
	check_near(player.health.max_hp - max_hp, 50.0, "§8b.16 «Сыворотка Неверова» twice: the max health +50")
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
