## Acceptance, rules §8л: buying the perks - the steps in order for their price, the reset, the
## doctor's and the engineer's steps, the three selling on their screens (the rest in test_qa_perks17).
extends "res://tests/qa/qa_perks.gd"

## The prices of each step, in order (the rules' tables).
const PRICES := {
	&"health": [40, 55, 90, 150, 240],
	&"rest": [60, 130, 280],
	&"guard": [80, 120, 260],
	&"stabilizer": [70, 100, 230],
	&"purge": [270],
	&"threshold": [170, 410],
	&"profit": [200, 510],
	&"fists": [50, 80, 180],
	&"aim": [55, 85, 195],
	&"calibration": [75, 125, 285],
	&"drive": [50, 75, 160],
	&"cock": [85, 135, 300],
	&"mod_arson": [150],
	&"mod_decoy": [150],
	&"long_dash": [65, 105],
	&"mod_casing": [200],
	## §8яу.16: one step, 180.
	&"ratchet": [180],
	&"mod_chain": [150],
	&"dash_charge": [610],
	&"notebook": [40, 60],
	&"scouting": [170],
	&"reroll": [270, 680],
	&"head_start": [480, 1140],
}
const DOCTOR: Array[StringName] = [&"health", &"rest", &"guard", &"stabilizer", &"purge", &"threshold", &"profit"]
const ENGINEER: Array[StringName] = [&"fists", &"aim", &"calibration", &"drive", &"cock", &"mod_arson", &"mod_decoy", &"mod_chain", &"long_dash", &"mod_casing", &"ratchet", &"dash_charge"]
const TEACHER: Array[StringName] = [&"notebook", &"scouting", &"reroll", &"head_start"]
## «Доступно: ярус 2»; «Вторая попытка» after the first win over the Trio (meta/second_wind/tier).
const TIER_2: Array[StringName] = [&"purge", &"threshold", &"profit", &"second_wind", &"mod_casing", &"ratchet", &"dash_charge", &"reroll", &"head_start"]
## Tiers 3-4: seen with a lock, not sold in this pass - whose and which tier.
const LATER := {&"revive_hp": [&"doctor", 3], &"start_pick": [&"engineer", 3], &"second_module": [&"engineer", 4], &"tier_map": [&"teacher", 3], &"choice_four": [&"teacher", 3]}
const REST_STEP := 10.0
const GUARD := [0.08, 0.04, 0.04]
const DRIVE := [0.06, 0.03, 0.03]
const LONG_DASH := 0.15
## §8яу.16: «Храповик» - a misfire through Q half the charge (drum/q_misfire_cost 0.5).
const Q_MISFIRE_COST := 0.5
## «Порог»: the levels of §8в.12 (psychosis/glitch_mid, glitch_high) - the phantoms, the
## screen's glitches, the bar and the scrap's multipliers - move as one.
const THRESHOLDS := [Vector2(40, 70), Vector2(45, 75), Vector2(50, 80)]
## §8яу.10: the scrap by psychosis x1.25 / x1.5, «Навар» x1.4 / x1.8 and x1.5 / x2.
const PROFIT := [Vector2(1.25, 1.5), Vector2(1.4, 1.8), Vector2(1.5, 2.0)]
const THRUST := 1.1
const DAMPER := 0.85
## Rules 1.1-1.2, 2.1: the hero's run, his dash, a first blow on a creep.
const SPEED := 7.0
const DASH := 3.5
const SHELTER_WALK := 1.75
## §8ян.7: the catalog's numbers and lines are at power 1 (`upgrade/power` 1; the game's x1.5, the lines by
## the knob) - the test of the catalog's; the power itself - test_upgrade_power33, test_qa_power33.
func pinned() -> Dictionary:
	return super().merged({&"upgrade/power": 1.0})


## The prices of `id`'s steps as the rules now have them (8ya-a.7: «Стабилизатор» 2 with the ampoule).
func _prices(id: StringName) -> Array:
	var prices: Array = PRICES[id]
	if id == &"stabilizer":
		return prices.slice(0, 2)
	return prices


## The sum of the prices of the first `count` steps of `id`.
static func _cost(id: StringName, count: int) -> int:
	var sum := 0
	for i in count:
		sum += int(PRICES[id][i])
	return sum


## Of the four ways the move keys go, the one with the most open floor ahead of the hero's body (three rays,
## his middle and 0.35 m to each side): a prop in the way slows the run.
func _open_way() -> Vector3:
	var space := player.get_world_3d().direct_space_state
	var best := Vector3.FORWARD
	var farthest := -1.0
	for way: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
		var side := way.cross(Vector3.UP)
		var free := 8.0
		for offset: float in [-0.35, 0.0, 0.35]:
			var from := player.global_position + Vector3.UP * 0.5 + side * offset
			var query := PhysicsRayQueryParameters3D.create(from, from + way * 8.0)
			query.exclude = [player.get_rid()]
			var hit := space.intersect_ray(query)
			if not hit.is_empty():
				free = minf(free, from.distance_to(hit["position"]))
		if free > farthest:
			farthest = free
			best = way
	return best


func _run_speed() -> float:
	await game_seconds(0.5)
	var start := player.global_position
	var action := move_action(_open_way())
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


func _dash_length() -> float:
	await game_seconds(1.0)
	var start := player.global_position
	aim(_open_way())
	await tap(&"dash")
	var until := clock.now + 0.5
	while player.is_dashing() and clock.now < until:
		await physics_frames(1)
	var way := flat_distance(player.global_position, start)
	await game_seconds(0.3)
	place_player(start)
	await physics_frames(2)
	return way


## What a blow of 8 takes off the hero.
func _harm(source: Node3D) -> float:
	var hp := player.health.hp
	player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_MELEE, source, Vector3.FORWARD))
	await physics_frames(1)
	var took := hp - player.health.hp
	player.health.hp = player.health.max_hp
	await game_seconds(0.7)
	return took


# --- 7: the isolation ---------------------------------------------------------------------

## 5, 3: each knob of price the rules' price; a step at a time, in order, for its price;
## short of scrap nothing; «ярус 2» rows not sold before the first win, sold after;
## tiers 3-4 never; kept in meta.cfg for the next run.
func test_steps_bought_in_order_for_their_price() -> bool:
	for id: StringName in PRICES:
		var prices := _prices(id)
		for i in prices.size():
			var key := StringName("meta/%s/price_%d" % [id, i + 1])
			# The rules' prices are qa_base.RULES's (test_qa_numbers); here those only catalog.md gives (R-n).
			if RULES.has(key):
				continue
			check_near(Tuning.default_of(key), float(prices[i]), "§8л, catalog.md the price of «%s» step %d: %d" % [id, i + 1, prices[i]])
	_fresh(700)
	await _setup(17040)
	var scrap := MetaStore.scrap()
	for i in 5:
		check(_buy(&"health"), "§8л «Здоровье» step %d bought" % (i + 1))
		check_eq(scrap - MetaStore.scrap(), int(PRICES[&"health"][i]), "§8л «Здоровье» step %d costs %d" % [i + 1, PRICES[&"health"][i]])
		scrap = MetaStore.scrap()
	check(not _buy(&"health"), "§8л «Здоровье» has five steps, no sixth")
	check_eq(MetaStore.scrap(), scrap, "§8л nothing taken for it")
	check_eq(_spent(), _cost(&"health", 5), "§8л spent: %d" % _cost(&"health", 5))
	# Short of scrap: 700 - 575 = 125 left; «Отдых» 1 for 60, then 65 short of its 130.
	check(_buy(&"rest"), "control: «Отдых» 1 bought")
	var left := MetaStore.scrap()
	check(left < int(PRICES[&"rest"][1]), "control: short of scrap for «Отдых» 2: %d" % left)
	check(not _buy(&"rest"), "§8л.5 short of scrap: not bought")
	check_eq(MetaStore.scrap(), left, "§8л.5 and nothing taken")
	# Tier 2 and later.
	MetaStore.add_scrap(5000)
	# §8яг.4: «ярус 2» opens at the Trio's fall (tier_reached 2), not with a breakthrough.
	check_eq(int(_store().call(&"tier_reached")), 1, "§8л.3, §8яг.4 tier 1 reached: tier 2 not yet")
	for id in TIER_2:
		check(not _buy(id), "§8л.3, §8яг.4 «%s» (ярус 2) not sold before tier 2 is reached" % id)
	for id: StringName in LATER:
		check(not _buy(id), "§8л.14 «%s» (ярус %d) not sold in this pass" % [id, LATER[id][1]])
	_perks().call(&"open_tier", 2)
	check_eq(int(_store().call(&"tier_reached")), 2, "§8л.8 F1 «открыть ярус 2»")
	for id in TIER_2:
		check(_buy(id), "§8л.3 «%s» sold at tier 2" % id)
	for id: StringName in LATER:
		check(not _buy(id), "§8л.14 «%s» still not sold at tier 2" % id)
	await finish()
	# Kept for good: the next run reads them.
	await _setup(17041)
	check_eq(_steps(&"health"), 5, "§8л.7 «Здоровье» 5 kept in meta.cfg")
	check_eq(int(_store().call(&"tier_reached")), 2, "§8л.7 the tier reached kept")
	check(ConfigFile.new().load(MetaStore.file()) == OK, "control: the meta file %s" % MetaStore.file())
	await finish()
	_gone()
	return true


## 6: the engineer's reset gives back exactly what was spent at the three - at the prices
## paid, though a price changed in F1 - but «Тетрадь»: its pages stay open; the
## steps go, their effects with them. F1 «сбросить мету» wipes the purchases and the tier
## and keeps the scrap.
func test_the_reset_gives_back_what_was_spent() -> bool:
	_fresh(1000)
	await _setup(17050)
	var before := MetaStore.scrap()
	for id: StringName in [&"health", &"health", &"fists", &"drive", &"notebook"]:
		check(_buy(id), "control: «%s» bought" % id)
	_perks().call(LAY)
	await physics_frames(2)
	var paid := _cost(&"health", 2) + _cost(&"fists", 1) + _cost(&"drive", 1)
	var notebook := _cost(&"notebook", 1)
	check_eq(before - MetaStore.scrap(), paid + notebook, "control: paid %d" % (paid + notebook))
	check_near(player.health.max_hp, Tuning.default_of(&"player/max_hp") + 2.0 * HEALTH_STEP, "control: «Здоровье» 2 laid")
	edit_base(&"meta/health/price_1", 999.0)
	var back := int(_perks().call(&"reset"))
	check_eq(back, paid, "§8л.6 the reset gives back what was spent but «Тетрадь»: %d, a price changed or not" % paid)
	check_eq(MetaStore.scrap(), before - notebook, "§8л.6 the scrap as before the buys, less the notebook's %d" % notebook)
	for id: StringName in [&"health", &"fists", &"drive"]:
		check_eq(_steps(id), 0, "§8л.6 «%s» reset" % id)
	check_eq(_steps(&"notebook"), 1, "§8л.6 «Тетрадь» not in the reset: its page stays")
	check_eq(_spent(), 0, "§8л.6 nothing left for a reset to give")
	_perks().call(LAY)
	await physics_frames(2)
	check_near(player.health.max_hp, Tuning.default_of(&"player/max_hp"), "§8л.6 laid after it, the effects go: the max health as its knob")
	# F1 «сбросить мету».
	edit_base(&"meta/health/price_1", float(PRICES[&"health"][0]))
	_perks().call(&"open_tier", 2)
	check(_buy(&"health"), "control: «Здоровье» bought again")
	var scrap := MetaStore.scrap()
	_perks().call(&"wipe")
	check_eq(_steps(&"health"), 0, "§8л.8 «сбросить мету» wipes the purchases")
	check_eq(int(_store().call(&"tier_reached")), 1, "§8л.8 and the tier")
	check_eq(MetaStore.scrap(), scrap, "§8л.8 the scrap untouched")
	await finish()
	_gone()
	return true


# --- the doctor's and the engineer's effects -----------------------------------------------

## The doctor: «Здоровье» +10 a step; «Защита» -8/-4/-4 % (x0.84 at three), with «Демпфер»
## multiplied; «Отдых» +10 heal a step; «Стабилизатор» (§8яа.7) the ampoule lifts the floor 1 less a step
## (+5 -> +4 -> +3); at tier 2 «Сброс» (§8яа.7) +1 ampoule a run, «Порог» the levels of psychosis 45/75 and
## 50/80 (psychosis/glitch_mid, glitch_high: the phantoms, the glitches, the bar and the
## scrap as one), «Навар» the scrap's multipliers x1.4 / x1.8, x1.5 / x2 (§8яу.10).
func test_the_doctor_s_steps() -> bool:
	_fresh(20000)
	_perks().call(&"open_tier", 2)
	await _setup(17060)
	var source := spawn(&"creep", player.global_position + _inward() * 9.0)
	await physics_frames(3)
	var max_hp := player.health.max_hp
	check_near(max_hp, Tuning.default_of(&"player/max_hp"), "control: the max health as its knob")
	for i in 5:
		await _bought(&"health")
		check_near(player.health.max_hp - max_hp, HEALTH_STEP * (i + 1), "§8л «Здоровье» %d: +%.0f" % [i + 1, HEALTH_STEP * (i + 1)])
	check_near(await _harm(source), 8.0, "control: a blow of 8 takes 8", 0.01)
	for i in 3:
		await _bought(&"guard")
		check_near(await _harm(source), 8.0 * (1.0 - _sum(GUARD, i + 1)), "§8л.1а «Защита» %d: x%.2f" % [i + 1, 1.0 - _sum(GUARD, i + 1)], 0.01)
	_apply({&"damper": 1})
	check_near(await _harm(source), 8.0 * 0.84 * DAMPER, "§8л.1а «Защита» 3 x «Демпфер»: 8 x 0.84 x 0.85 = 5.71", 0.01)
	_clear()
	var heal := Tuning.f(&"tier/rest_heal", 0.0)
	for i in 3:
		await _bought(&"rest")
		check_near(Tuning.f(&"tier/rest_heal", 0.0) - heal, REST_STEP * (i + 1), "§8л «Отдых» %d: the rest heals +%.0f" % [i + 1, REST_STEP * (i + 1)])
	var ampoules := Tuning.f(&"psychosis/ampoules", 0.0)
	await _bought(&"purge")
	check_near(Tuning.f(&"psychosis/ampoules", 0.0) - ampoules, 1.0, "§8яа.7 «Сброс»: +1 ampoule a run", 0.001)
	for i in 3:
		if i > 0:
			await _bought(&"threshold")
		var want: Vector2 = THRESHOLDS[i]
		check_near(Tuning.f(&"psychosis/glitch_mid", 0.0), want.x, "§8л «Порог» %d: the first level at %.0f" % [i, want.x])
		check_near(Tuning.f(&"psychosis/glitch_high", 0.0), want.y, "§8л «Порог» %d: the second at %.0f" % [i, want.y])
	for i in 3:
		if i > 0:
			await _bought(&"profit")
		var want: Vector2 = PROFIT[i]
		check_near(Tuning.f(&"scrap/psychosis_40", 0.0), want.x, "§8л «Навар» %d: the scrap x%.2f at the first level" % [i, want.x])
		check_near(Tuning.f(&"scrap/psychosis_70", 0.0), want.y, "§8л «Навар» %d: x%.2f at the second" % [i, want.y])
	# «Стабилизатор» (§8яа.7, 2 steps): the ampoule lifts the floor +5 -> +4 -> +3.
	var lift := Tuning.f(&"psychosis/ampoule_floor", 0.0)
	check_near(lift, 5.0, "§8яа.3 control: the ampoule lifts the floor 5", 0.001)
	for i in _prices(&"stabilizer").size():
		await _bought(&"stabilizer")
		check_near(Tuning.f(&"psychosis/ampoule_floor", 0.0), lift - float(i + 1), "§8яа.7 «Стабилизатор» %d: the ampoule lifts the floor %.0f" % [i + 1, lift - float(i + 1)], 0.001)
	kill(source)
	await finish()
	_gone()
	return true


## The engineer: «Привод» +6/+3/+3 % (x1.12), with «Тяга» multiplied, the shelter's walk as
## it was; «Длинный рывок» +15 % a step (x1.30 at two); «Храповик» (§8яу.16) one step - a
## misfire through Q half the charge (drum/ratchet 1, drum/q_misfire_cost 0.5); «Второй заряд рывка» +1, with two «Синапс» 4.
func test_the_engineer_s_steps() -> bool:
	_fresh(20000)
	_perks().call(&"open_tier", 2)
	await _setup(17070)
	check_near(await _run_speed(), SPEED, "control: the hero runs 7 m/s", 0.15)
	for i in 3:
		await _bought(&"drive")
		check_near(await _run_speed(), SPEED * (1.0 + _sum(DRIVE, i + 1)), "§8л.1а «Привод» %d: x%.2f" % [i + 1, 1.0 + _sum(DRIVE, i + 1)], 0.15)
	_apply({&"thrust": 1})
	check_near(await _run_speed(), SPEED * 1.12 * THRUST, "§8л.1а «Привод» 3 x «Тяга»: 7 x 1.12 x 1.1 = 8.62", 0.2)
	_clear()
	check_near(await _dash_length(), DASH, "control: a dash 3.5 m", 0.15)
	for i in 2:
		await _bought(&"long_dash")
		check_near(await _dash_length(), DASH * (1.0 + LONG_DASH * (i + 1)), "§8л.1а «Длинный рывок» %d: x%.2f" % [i + 1, 1.0 + LONG_DASH * (i + 1)], 0.15)
	check_near(Tuning.f(&"drum/ratchet", 0.0), 0.0, "control: no «Храповик» yet")
	check_near(Tuning.f(&"drum/q_misfire_cost", 0.0), Q_MISFIRE_COST, "§8яу.16 drum/q_misfire_cost 0.5")
	await _bought(&"ratchet")
	check_near(Tuning.f(&"drum/ratchet", 0.0), 1.0, "§8яу.16 «Храповик» bought: on (drum/ratchet 1)")
	check(not _buy(&"ratchet"), "§8яу.16 «Храповик» has one step, no second")
	var charges := Tuning.f(&"player/dash_charges", 0.0)
	await _bought(&"dash_charge")
	check_near(Tuning.f(&"player/dash_charges", 0.0) - charges, 1.0, "§8л «Второй заряд рывка»: +1")
	_apply({&"synapse": 2})
	check_near(Tuning.f(&"player/dash_charges", 0.0), charges + 3.0, "§8л with two «Синапс» up to 4: %.0f" % Tuning.f(&"player/dash_charges", 0.0))
	_clear()
	await finish()
	# The shelter's walk as it was, «Привод» 3 laid.
	await start_shelter(17071, SHELTER)
	await physics_frames(10)
	check(bool(director.call(&"in_basement")), "control: in the shelter")
	_perks().call(LAY)
	await physics_frames(2)
	# «Привод» leaves the shelter's walk as it is - the knob's (1.75, 2.6 since §8яд.6).
	var shelter_walk := Tuning.f(&"hero/shelter_speed", SHELTER_WALK)
	check_near(await _shelter_walk(), shelter_walk, "§8л «Привод» 3 laid: in the shelter the walk as it was, %.2f m/s (hero/shelter_speed)" % shelter_walk, 0.1)
	await finish()
	_gone()
	return true


## The hero's walk in the shelter: in from its door, the fastest of 0.5 s.
func _shelter_walk() -> float:
	var door := _door()
	if door == null:
		return -1.0
	var inward := Vector3(door.global_basis.z.x, 0.0, door.global_basis.z.z).normalized()
	place_player(door.get_entry_point() + inward * 1.4)
	await physics_frames(3)
	var action := move_action(inward)
	hold(action)
	var fastest := 0.0
	for i in 30:
		await physics_frames(1)
		fastest = maxf(fastest, Vector2(player.velocity.x, player.velocity.z).length())
	release(action)
	await physics_frames(5)
	return fastest


# --- 4, 5: the screens of the three --------------------------------------------------------

## Into a talk with `who` and E on its line: the screen open; false when it did not.
func _open_shop(who: StringName) -> bool:
	var place: Node = _places().get(who)
	if place == null:
		return false
	place_player(TRIO.ask_place(place, &"talk_from"))
	await physics_frames(5)
	await tap(&"interact")
	await game_seconds(0.5)
	# §8н.14: through the dialogue's lines to the choice.
	await to_the_choice()
	await tap(&"interact")
	await frames(3)
	var screen := _screen()
	return screen != null and bool(screen.call(&"is_open"))


func _row(id: StringName) -> Dictionary:
	return _screen().call(&"row_info", id)


## Moves the focus to `id`'s row by S (W from below) as a player would and presses Enter.
func _press_row(id: StringName) -> void:
	var row: Control = _screen().call(&"row", id)
	for i in 30:
		if row.has_focus():
			break
		await press_key(KEY_S)
		await frames(1)
	check(row.has_focus(), "control: S brings the focus to «%s»" % id)
	if not row.has_focus():
		return
	await press_key(KEY_ENTER)
	await frames(2)


## 4-5: in a talk with the doctor and the engineer «E — улучшения · лом N», with the teacher
## «E — тетрадь · лом N»; E opens his screen and pauses the game; the rows his, by the rules' tables,
## each with its title, the next step's line, its steps (●○), price and state; tier 2's
## «откроется после победы над Трёхликой», tiers 3-4 «откроется на ярусе 3/4»; the scrap;
## a step bought by Enter as a player would, for its price; short of scrap «мало лома»;
## all bought «всё куплено»; Esc closes it and the talk goes on; no one-run buys.
func test_the_three_sell_on_their_screens() -> bool:
	_fresh(150)
	await start_shelter(17080, SHELTER)
	await physics_frames(10)
	check(bool(director.call(&"in_basement")), "control: in the shelter")
	var rows := {&"doctor": DOCTOR, &"engineer": ENGINEER, &"teacher": TEACHER}
	for who: StringName in [&"doctor", &"engineer", &"teacher"]:
		var place: Node = _places().get(who)
		check(place != null, "control: the %s" % who)
		if place == null:
			continue
		place_player(TRIO.ask_place(place, &"talk_from"))
		await physics_frames(5)
		await tap(&"interact")
		await game_seconds(0.5)
		await to_the_choice()
		var line := "%s · лом %d" % ["E — тетрадь" if who == &"teacher" else "E — улучшения", MetaStore.scrap()]
		check_eq(_offer(), line, "§8л.5 talking to the %s: «%s»" % [who, line])
		check(not _offer().contains("купить"), "§8л.4 no one-run buy: %s" % _offer())
		await tap(&"interact")
		await frames(3)
		var screen := _screen()
		check(screen != null and bool(screen.call(&"is_open")), "§8л.5 E opens the %s's screen" % who)
		if screen == null or not bool(screen.call(&"is_open")):
			continue
		check_eq(screen.call(&"who"), who, "§8л.5 his screen")
		check(tree.paused, "§8л.5 the game paused")
		check_eq(String(screen.call(&"scrap_text")), "Лом: %d" % MetaStore.scrap(), "§8л.5 the scrap on it")
		for id: StringName in rows[who]:
			var info := _row(id)
			check(String(info.get("title", "")) != "" and String(info.get("line", "")) != "", "§8л.5 «%s»: a title and the next step's line: %s" % [id, info])
			check_eq(int(info.get("steps", -1)), 5 if id == &"notebook" else _prices(id).size(), "§8л.5 «%s» its steps" % id)
			check_eq(int(info.get("price", -1)), int(PRICES[id][0]), "§8л.5 «%s» the first step's price" % id)
			if TIER_2.has(id):
				check_eq(String(info.get("state_text", "")), "откроется после победы над Трёхликой", "§8л.3 «%s» locked till the first win" % id)
		for id: StringName in LATER:
			if LATER[id][0] == who:
				var info := _row(id)
				check_eq(String(info.get("state", "")), "locked", "§8л.14 «%s» seen locked" % id)
				check_eq(String(info.get("state_text", "")), "откроется на ярусе %d" % LATER[id][1], "§8л.14 «%s» «откроется на ярусе %d»" % [id, LATER[id][1]])
		check(not _talking_ended(), "control: the talk goes on under the screen")
		await press_key(KEY_ESCAPE)
		await frames(3)
		check(not bool(screen.call(&"is_open")), "§8л.5 Esc closes the screen")
		check(not tree.paused, "§8л.5 the game goes on")
		check(director.call(&"talking_ally") != null, "§8л.5 and the talk goes on")
		await press_key(KEY_ESCAPE)
		await physics_frames(10)
	# Buying at the doctor's: 150 of scrap - «Здоровье» 40, 55, then 90 short.
	check(await _open_shop(&"doctor"), "control: the doctor's screen")
	var screen := _screen()
	if screen != null and bool(screen.call(&"is_open")):
		check_eq(String(_row(&"health").get("state", "")), "buy", "§8л.5 «Здоровье» «купить»")
		check_eq(String(_row(&"health").get("state_text", "")), "купить", "§8л.5 its text")
		await press_key(KEY_SPACE)
		await frames(2)
		check_eq(_steps(&"health"), 0, "§8л.5 the space does not buy")
		await _press_row(&"health")
		check_eq(_steps(&"health"), 1, "§8л.5 Enter on the row buys a step")
		check_eq(MetaStore.scrap(), 110, "§8л.5 for 40")
		check_eq(String(screen.call(&"pips_text", &"health")), "●○○○○", "§8л.5 its steps ●○○○○")
		check_eq(int(_row(&"health").get("price", -1)), 55, "§8л.5 the next step 55")
		check_eq(String(screen.call(&"scrap_text")), "Лом: 110", "§8л.5 the scrap on the screen")
		await _press_row(&"health")
		check_eq(_steps(&"health"), 2, "§8л.5 the second step")
		check_eq(String(_row(&"health").get("state", "")), "short", "§8л.5 55 left for 90: «мало лома»")
		check_eq(String(_row(&"health").get("state_text", "")), "мало лома", "§8л.5 its text")
		await _press_row(&"health")
		check_eq(_steps(&"health"), 2, "§8л.5 short of scrap: Enter buys nothing")
		check_eq(MetaStore.scrap(), 55, "§8л.5 and takes nothing")
		# All bought.
		MetaStore.add_scrap(1000)
		screen.call(&"buy", &"health")
		screen.call(&"buy", &"health")
		screen.call(&"buy", &"health")
		await frames(2)
		check_eq(String(_row(&"health").get("state", "")), "done", "§8л.5 five steps: «всё куплено»")
		check_eq(String(_row(&"health").get("state_text", "")), "всё куплено", "§8л.5 its text")
		await press_key(KEY_ESCAPE)
		await frames(3)
		await press_key(KEY_ESCAPE)
		await physics_frames(10)
	# The engineer's reset: «Сбросить всё — вернуть N лома», asked, Esc back, then yes.
	check(await _open_shop(&"engineer"), "control: the engineer's screen")
	screen = _screen()
	if screen != null and bool(screen.call(&"is_open")):
		var spent := _spent()
		var reset := screen.find_child("Reset", true, false) as Button
		check(reset != null and reset.text == "Сбросить всё — вернуть %d лома" % spent, "§8л.6 the reset's line: %s" % (reset.text if reset != null else "none"))
		var scrap := MetaStore.scrap()
		screen.call(&"ask_reset")
		await frames(2)
		check(bool(screen.call(&"is_asking_reset")), "§8л.6 the reset asks first")
		await press_key(KEY_ESCAPE)
		await frames(2)
		check(not bool(screen.call(&"is_asking_reset")) and bool(screen.call(&"is_open")), "§8л.6 Esc steps back to the list")
		check_eq(_steps(&"health"), 5, "§8л.6 nothing reset by «Отмена»")
		screen.call(&"ask_reset")
		await frames(2)
		await press_key(KEY_ENTER)
		await frames(3)
		check_eq(_steps(&"health"), 0, "§8л.6 yes: the doctor's steps reset at the engineer's")
		check_eq(MetaStore.scrap(), scrap + spent, "§8л.6 %d back" % spent)
		await press_key(KEY_ESCAPE)
		await frames(3)
		await press_key(KEY_ESCAPE)
		await physics_frames(10)
	await finish()
	_gone()
	return true


func _talking_ended() -> bool:
	return director.call(&"talking_ally") == null
