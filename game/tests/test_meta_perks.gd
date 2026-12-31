## The shelter's lasting purchases (rules §8л): the meta file's steps and scrap, buying a step at a
## time, the engineer's reset, the rows of the three, one modifier a purchase, the active augments'
## pool, the teacher's notebook and its perks; «Конспект»'s slow, «Техника безопасности»'s charge.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")
const AMPOULES_SOURCE := &"test_meta_perks_ampoules"


func pinned() -> Dictionary:
	# Its numbers are of a hero of 100 hp, not the game's default.
	return OLD_HERO


func cleanup() -> void:
	super.cleanup()
	MetaPerks.clear()
	Tuning.remove_modifiers(AMPOULES_SOURCE)
	# The knobs' own defaults: default_of() of a key nobody has read yet is 0.
	Tuning.set_value(&"meta/enabled", MetaPerks.TUNING[&"meta/enabled"])
	Tuning.set_value(&"meta/health/price_1", float(MetaPerks.PRICES[&"health"][0]))
	Tuning.set_value(&"meta/price_scale", MetaPerks.TUNING[&"meta/price_scale"])


## §8л.7 (TestCase.pin): each test its own empty meta file.
func test_each_test_starts_with_an_empty_meta() -> bool:
	check(MetaStore.file().contains("meta_test_"), "the test's own file: %s" % MetaStore.file())
	check_eq(MetaStore.scrap(), 0, "no scrap")
	check(MetaStore.all_steps().is_empty(), "no steps")
	check_eq(MetaStore.tier_reached(), 1, "tier 1")
	check(MetaStore.tasks_done().is_empty(), "no tasks")
	MetaStore.add_scrap(100)
	MetaStore.set_steps(&"health", 2)
	return true


func test_and_the_next_has_none_of_it() -> bool:
	check_eq(MetaStore.scrap(), 0, "the scrap of the test before is gone")
	check_eq(MetaStore.steps(&"health"), 0, "and its steps")
	return true


## §8л.5: a step at a time, in order, for its price; short - nothing; locked - nothing.
func test_buying_a_step_at_a_time() -> bool:
	MetaStore.add_scrap(80)
	check_eq(MetaPerks.state(&"health"), MetaPerks.BUY, "«Здоровье»: buy")
	check(MetaPerks.buy(&"health"), "step 1 bought")
	check_eq(MetaStore.scrap(), 60, "for 20")
	check(MetaPerks.buy(&"health"), "step 2 bought")
	check_eq(MetaStore.scrap(), 5, "for 55")
	check_eq(MetaPerks.state(&"health"), MetaPerks.SHORT, "step 3 of 90: short")
	check(not MetaPerks.buy(&"health"), "not bought")
	check_eq(MetaStore.scrap(), 5, "nothing taken")
	check_eq(MetaStore.steps(&"health"), 2, "two steps")
	MetaStore.add_scrap(5000)
	check_eq(MetaPerks.state(&"series"), MetaPerks.LOCKED, "«Серия» (ярус 2) locked at tier 1")
	check(not MetaPerks.buy(&"series"), "not sold")
	check_eq(MetaPerks.state(&"revive_hp"), MetaPerks.LOCKED, "«Живучесть» (ярус 3) locked")
	MetaPerks.open_tier(2)
	check(MetaPerks.buy(&"series"), "«Серия» sold at tier 2")
	check_eq(MetaPerks.state(&"series"), MetaPerks.DONE, "all bought")
	check_eq(MetaPerks.state(&"revive_hp"), MetaPerks.LOCKED, "tier 3 still locked at tier 2")
	check(MetaPerks.buy(&"notebook") and MetaPerks.buy(&"notebook"), "the notebook's two pages")
	check_eq(MetaPerks.state(&"notebook"), MetaPerks.SOON, "pages 3-5: soon")
	return true


## §8л.6: the reset gives back what was paid but the notebook's, at the prices paid.
func test_the_reset_keeps_the_notebook() -> bool:
	MetaStore.add_scrap(500)
	for id: StringName in [&"health", &"fists", &"notebook", &"health"]:
		check(MetaPerks.buy(id), "control: «%s» bought" % id)
	# §8л.15: «Кулаки» 1 for 50.
	check_eq(MetaStore.scrap(), 500 - 20 - 50 - 40 - 55, "control: paid")
	check_eq(MetaPerks.spent(), 20 + 50 + 55, "spent() is what the reset gives: not the notebook's 40")
	check_eq(MetaStore.spent(), 20 + 50 + 40 + 55, "MetaStore.spent(): all paid")
	Tuning.set_value(&"meta/health/price_1", 999.0)
	check_eq(MetaPerks.reset(), 125, "the reset gives back 125, a price changed or not")
	check_eq(MetaStore.scrap(), 460, "the scrap less the notebook's page")
	check_eq(MetaStore.steps(&"health"), 0, "«Здоровье» gone")
	check_eq(MetaStore.steps(&"notebook"), 1, "the page stays open")
	check_eq(MetaPerks.spent(), 0, "nothing more to give back")
	MetaStore.add_task_done(TeacherTasks.LESSON_ARMOR)
	MetaPerks.reset()
	check(MetaStore.tasks_done().has(TeacherTasks.LESSON_ARMOR), "the tasks done stay")
	MetaPerks.wipe()
	check(MetaStore.tasks_done().is_empty() and MetaStore.steps(&"notebook") == 0, "F1 «сбросить мету»: tasks and pages gone")
	check_eq(MetaStore.scrap(), 460, "the scrap kept")
	return true


## §8л.5: the rows of each in the order of the tables, with their state and price.
func test_the_rows_of_the_three() -> bool:
	MetaStore.add_scrap(50)
	var doctor := MetaPerks.rows(MetaPerks.DOCTOR)
	var ids: Array = doctor.map(func(row: Dictionary) -> StringName: return row["id"])
	check_eq(ids, [&"health", &"rest", &"guard", &"threshold", &"profit", &"feed", &"second_wind", &"revive_hp"], "§8м.1 the doctor's rows: at once, tier 2, tier 3 (task 80: «Живучесть» last), those of the ampoules out")
	var health: Dictionary = doctor[0]
	check_eq(health["title"], "Здоровье", "its title")
	check_eq(health["line"], "+10 к максимуму здоровья", "the next step's line")
	check_eq([health["bought"], health["steps"], health["price"], health["state"]], [0, 5, 20, MetaPerks.BUY], "0 of 5, 20, buy")
	check_eq((doctor[1] as Dictionary)["state"], MetaPerks.SHORT, "«Отдых» 60 of 50: short")
	check_eq([(doctor[3] as Dictionary)["state"], (doctor[3] as Dictionary)["tier"]], [MetaPerks.LOCKED, 2], "«Порог»: locked, tier 2")
	check_eq([(doctor[6] as Dictionary)["tier"], (doctor[7] as Dictionary)["tier"]], [2, 3], "task 80.2: «Вторая попытка» tier 2, «Живучесть» tier 3")
	var engineer := MetaPerks.rows(MetaPerks.ENGINEER)
	check_eq(engineer.map(func(row: Dictionary) -> StringName: return row["id"]), [
		&"fists", &"aim", &"calibration", &"drive", &"cock",
		&"long_dash", &"armor", &"servo", &"pneumo", &"booster", &"clock",
		&"dash_charge", &"series", &"sight_bar", &"trail", &"unfold",
		&"second_module"], "§8м.1, §8л.15, §8яу.21 the engineer's seventeen in the catalog's order: at once, tier 2, tiers 3-4")
	check_eq((engineer[4] as Dictionary)["line"], "перезарядка барабана −0,6 с", "«Взвод» 1: −0,6 с")
	var teacher := MetaPerks.rows(MetaPerks.TEACHER)
	check_eq([(teacher[0] as Dictionary)["id"], (teacher[0] as Dictionary)["steps"]], [&"notebook", 5], "the notebook: five pages in all")
	check_eq(Strings.of(Strings.key_of(&"SHOP_TALK", MetaPerks.TEACHER)), "тетрадь", "the teacher's talk: «тетрадь»")
	return true


## The doctor's rows that act on the ampoules alone: with a run that gives none neither shown nor sold, a step bought
## stays in the save; the run gives them again - shown as bought and sold.
func test_the_rows_of_the_ampoules_go_and_come_with_them() -> bool:
	const OF_AMPOULES: Array[StringName] = [&"stabilizer", &"purge"]
	var shown := func() -> Array[StringName]:
		var ids: Array[StringName] = []
		for row: Dictionary in MetaPerks.rows(MetaPerks.DOCTOR):
			if OF_AMPOULES.has(row["id"]) and (row["bought"] as int) == MetaStore.steps(row["id"] as StringName):
				ids.append(row["id"])
		return ids
	check(not PsychosisLoop.gives_ampoules(), "control: a run of the game gives none")
	MetaPerks.open_tier(2)
	MetaStore.add_scrap(5000)
	MetaStore.buy_step(&"stabilizer", 70)
	var scrap := MetaStore.scrap()
	check_eq(shown.call(), [] as Array[StringName], "no row of them, the one bought too")
	for id in OF_AMPOULES:
		check(not MetaPerks.buy(id), "«%s» is not sold" % MetaPerks.title(id))
	check_eq([MetaStore.scrap(), MetaStore.steps(&"stabilizer")], [scrap, 1], "nothing paid, the bought step kept")
	Tuning.add_modifier(AMPOULES_SOURCE, &"psychosis/ampoules", Tuning.Op.SET, 1.0)
	check_eq(shown.call(), OF_AMPOULES, "a run that gives one: both rows, the bought step in its row")
	check(MetaPerks.buy(&"stabilizer") and MetaPerks.buy(&"purge"), "both sold")
	check_eq([MetaStore.steps(&"stabilizer"), MetaStore.steps(&"purge")], [2, 1], "the steps")
	return true


## §8м: the seven new rows - whose, their steps and prices, when sold, the
## first step's line.
func test_the_seven_rows_of_8m() -> bool:
	MetaStore.add_scrap(5000)
	var want := {
		&"armor": [MetaPerks.ENGINEER, [100, 140, 270, 540], 1, "броня +8: серая полоска над здоровьем, полная на отдыхе"],
		&"servo": [MetaPerks.ENGINEER, [65, 95, 215], 1, "скорость атаки +6 %"],
		&"pneumo": [MetaPerks.ENGINEER, [115, 170], 1, "сильный удар: урон +20 %"],
		&"series": [MetaPerks.ENGINEER, [270], 2, "третий удар серии — дугой 180°"],
		&"trail": [MetaPerks.ENGINEER, [310], 2, "рывок оставляет шлейф: враги в нём замедлены на 1,5 с"],
		&"feed": [MetaPerks.DOCTOR, [150, 230], 2, "каждый 15-й враг за забег — +3 здоровья"],
	}
	for id: StringName in want:
		var spec: Array = want[id]
		var prices: Array = spec[1]
		var found := MetaPerks.rows(spec[0]).filter(func(row: Dictionary) -> bool: return row["id"] == id)
		check_eq(found.size(), 1, "«%s» a row of the %s" % [id, spec[0]])
		if found.is_empty():
			continue
		var row: Dictionary = found[0]
		check_eq([row["steps"], row["price"]], [prices.size(), prices[0]], "«%s» its steps and first price" % id)
		check_eq(row["state"], MetaPerks.BUY if spec[2] == 1 else MetaPerks.LOCKED, "«%s» sold from tier %d" % [id, spec[2]])
		check_eq(row["line"], spec[3], "«%s» its line" % id)
		for step in prices.size():
			check_eq(MetaPerks.price_of(id, step + 1), int(prices[step]), "«%s» step %d's price" % [id, step + 1])
	check_eq(MetaPerks.line(&"armor", 2), "броня +4: серая полоска над здоровьем, полная на отдыхе", "§8яц.5 «Броня» 2: +4")
	MetaPerks.open_tier(2)
	for id: StringName in [&"series", &"trail", &"feed"]:
		check_eq(MetaPerks.state(id), MetaPerks.BUY, "«%s» sold at tier 2" % id)
	return true


## §8м.6: every price × meta/price_scale, rounded; the reset gives back what was
## paid, whatever the scale is then.
func test_the_price_scale() -> bool:
	Tuning.set_value(&"meta/price_scale", 0.9)
	check_eq(MetaPerks.price_of(&"health", 1), 18, "«Здоровье» 1: 20 × 0.9")
	check_eq(MetaPerks.price_of(&"armor", 1), 90, "«Броня» 1: 100 × 0.9")
	check_eq(MetaPerks.price_of(&"servo", 1), 59, "«Сервопривод» 1: 65 × 0.9 rounded")
	check_eq(MetaPerks.price_of(&"health", 3), 81, "«Здоровье» 3: 90 × 0.9")
	check_eq(MetaPerks.price_of(&"rest", 1), 54, "«Отдых» 1: 60 × 0.9")
	Tuning.set_value(&"meta/price_scale", 1.1)
	check_eq(MetaPerks.price_of(&"rest", 2), 143, "«Отдых» 2: 130 × 1.1")
	Tuning.set_value(&"meta/price_scale", 0.9)
	MetaStore.add_scrap(100)
	check_eq((MetaPerks.rows(MetaPerks.DOCTOR)[0] as Dictionary)["price"], 18, "the row shows the scaled price")
	check(MetaPerks.buy(&"health"), "«Здоровье» 1 bought")
	check_eq(MetaStore.scrap(), 82, "for 18")
	Tuning.set_value(&"meta/price_scale", 1.0)
	check_eq(MetaPerks.spent(), 18, "the reset would give back the 18 paid")
	check_eq(MetaPerks.reset(), 18, "and does")
	check_eq(MetaStore.scrap(), 100, "all the scrap back")
	return true


## §8яу.16: a save that bought «Храповик», a perk the game no longer has: it loads, no row shows it, it
## lays nothing, and the shop sells and resets as ever.
func test_a_save_with_a_perk_that_is_gone() -> bool:
	const GONE := &"ratchet"
	MetaStore.add_scrap(180 + 20)
	MetaStore.buy_step(GONE, 180)
	MetaPerks.open_tier(2)
	check_eq(MetaStore.steps(GONE), 1, "control: the save holds it")
	var shown: Array[StringName] = []
	for who: StringName in MetaPerks.ROWS:
		for row: Dictionary in MetaPerks.rows(who):
			shown.append(row["id"])
	check(not shown.is_empty() and not shown.has(GONE), "no row of the three shows it")
	check(not MetaPerks.buy(GONE), "nobody sells it")
	var held := func(key: StringName) -> bool: return Tuning.has_modifiers(key)
	var before := Tuning.keys().filter(held)
	MetaPerks.apply()
	check_eq(Tuning.keys().filter(held), before, "it lays nothing on the knobs")
	check(MetaPerks.buy(&"health"), "the shop sells the rest: «Здоровье»")
	MetaPerks.apply()
	check(Tuning.has_modifiers(MetaPerks.MAX_HP), "and what it sold acts")
	MetaPerks.reset()
	check(MetaStore.all_steps().is_empty(), "§8л.6 the engineer's reset clears both")
	return true


## Rules §8яяг.13: what one chamber a run left with nothing to give - a save that bought it all keeps every word (the
## steps, what was paid, the scrap, its version), no row shows it, nobody sells it; the engineer's reset pays it back.
func test_a_save_with_the_purchases_one_chamber_a_run_left_empty() -> bool:
	const PAID: Dictionary[StringName, int] = {&"mod_arson": 150, &"mod_decoy": 150, &"mod_chain": 150, &"mod_white_noise": 150, &"mod_casing": 200, &"start_pick": 820, &"reorder": 140}
	MetaPerks.open_tier(3)
	MetaStore.add_scrap(5000)
	for id in PAID:
		check(not MetaPerks.buy(id), "«%s» is not sold" % MetaPerks.title(id))
		MetaStore.buy_step(id, PAID[id])
	var before := FileAccess.get_file_as_string(MetaStore.file())
	check(before.contains("mod_arson"), "control: the save holds them")
	SaveFile.reset()
	for who: StringName in MetaPerks.ROWS:
		for row: Dictionary in MetaPerks.rows(who):
			var title: String = row["title"]
			check(not PAID.has(row["id"]) and not title.is_empty(), "%s: no row of an empty purchase: %s" % [who, row["id"]])
	MetaPerks.apply()
	for id in PAID:
		check_eq(MetaStore.steps(id), 1, "«%s» still bought" % MetaPerks.title(id))
		check(not MetaPerks.buy(id), "«%s» not sold again" % MetaPerks.title(id))
	check_eq(FileAccess.get_file_as_string(MetaStore.file()), before, "the save word for word as it was")
	check_eq(MetaPerks.scrap(), 5000 - 1760, "the scrap too")
	check_eq(MetaPerks.reset(), 1760, "the player's own reset pays them back as any")
	return true


## §8л.1а: one modifier a purchase, its steps summed; nothing with meta/enabled 0.
func test_the_effects_laid_as_one_a_purchase() -> bool:
	for id: StringName in [&"health", &"guard", &"drive", &"long_dash", &"stabilizer", &"cock"]:
		MetaStore.set_steps(id, 3 if id != &"long_dash" else 2)
	MetaStore.set_steps(&"sight_bar", 2)
	MetaStore.set_steps(&"threshold", 2)
	MetaStore.set_steps(&"profit", 1)
	MetaStore.set_steps(&"fists", 3)
	var reach := Tuning.f(MetaPerks.MODULE_REACH, 1.0)
	MetaPerks.apply()
	check_near(Tuning.f(&"player/max_hp", Player.TUNING_DEFAULTS[&"player/max_hp"]), 130.0, "«Здоровье» 3: +30")
	check_near(Tuning.f(&"player/damage_taken_scale", 1.0), 0.84, "«Защита» 3: ×0.84")
	check_near(Tuning.f(&"player/speed", 7.0), 7.0 * 1.12, "«Привод» 3: ×1.12")
	check_near(Tuning.f(&"player/dash_speed", 17.5), 17.5 * 1.30, "«Длинный рывок» 2: ×1.30")
	# Rules §8яа.7: two steps; with the floor the ampoule's rise -1 a step.
	check_near(Tuning.f(&"psychosis/overclock_shot", 10.0), 10.0, "«Стабилизатор» with the floor: an overclocked shot as it is")
	check_near(PsychosisLoop.tuned(&"psychosis/ampoule_floor"), 3.0, "«Стабилизатор» (3 bought, 2 count): the ampoule +3")
	check_near(Tuning.f(MetaPerks.MODULE_REACH, 1.0) - reach, 0.1, "§8л.15 «Прицельная планка» +10 % (one step, an old save's 2 too)")
	check_near(Tuning.f(&"psychosis/glitch_mid", 40.0), 50.0, "«Порог» 2: 50")
	check_near(Tuning.f(&"psychosis/glitch_high", 70.0), 80.0, "and 80")
	check_near(Tuning.f(&"scrap/psychosis_40", 1.25), 1.4, "§8яу.10 «Навар» 1: ×1.4")
	check_near(Tuning.f(&"scrap/psychosis_70", 1.5), 1.8, "§8яу.10 and ×1.8")
	check_eq(MetaPerks.line(&"profit", 1), "лом за психоз ×1,4 и ×1,8", "§8яу.10 its line, step 1")
	check_eq(MetaPerks.line(&"profit", 2), "лом за психоз ×1,5 и ×2", "§8яу.10 step 2")
	check_near(Tuning.f(&"fists/damage_scale", 1.0), 1.2, "«Кулаки» 3: +0.20")
	var base := Tuning.base(&"drum/cooldown", DrumController.TUNING[&"drum/cooldown"])
	check_near(Tuning.f(&"drum/cooldown", 10.0), base - 1.2, "«Взвод» 3: −1.2 s, outside the floor")
	Tuning.set_value(&"meta/enabled", 0.0)
	MetaPerks.apply()
	check(not Tuning.has_modifiers(&"player/max_hp") or is_equal_approx(Tuning.f(&"player/max_hp", Player.TUNING_DEFAULTS[&"player/max_hp"]), Tuning.base(&"player/max_hp", Player.TUNING_DEFAULTS[&"player/max_hp"])), "meta/enabled 0: nothing laid")
	return true


## §8л.10: four actives at the start (§8яо.1-2: and «Четвёртое измерение»; §8л.15:
## «Манекен» bought); the engineer's modules join.
func test_the_pool_of_actives() -> bool:
	check_eq(MetaPerks.augment_pool(), [&"wave", &"lunge", &"stun", &"heartburst", &"slowtime", &"rail", &"harpoon"] as Array[StringName], "five at the start and §8яу.32's two")
	MetaStore.set_steps(&"mod_arson", 1)
	check(MetaPerks.augment_pool().has(&"arson"), "«Керогаз» bought: in the pool")
	MetaStore.set_steps(&"mod_decoy", 1)
	check(MetaPerks.augment_pool().has(&"decoy"), "§8л.15 «Манекен» bought: in the pool")
	Tuning.set_value(&"meta/enabled", 0.0)
	var opening: Array[StringName] = []
	opening.assign(ModuleDb.augment_actives().filter(func(id: StringName) -> bool: return ModuleDb.get_def(id).starts_open))
	check_eq(MetaPerks.augment_pool(), opening, "meta/enabled 0: the start's own (each row's starts_open)")
	return true


## §8л.12: no free page; page 1 three active; a task done - the next in its place,
## its page of lore open, its perk open (in the choice when passed).
func test_the_notebook() -> bool:
	check(TeacherTasks.tasks().is_empty(), "no page, no tasks")
	MetaStore.set_steps(&"notebook", 2)
	check_eq(TeacherTasks.active_ids(), [TeacherTasks.LESSON_ARMOR, TeacherTasks.LESSON_CURSED, TeacherTasks.LESSON_PSY40] as Array[StringName], "page 1's three active")
	MetaStore.add_task_done(TeacherTasks.LESSON_CURSED)
	check(TeacherTasks.active_ids().has(TeacherTasks.DRILL_HAZARDS), "page 2's first in its place")
	check_eq(TeacherTasks.perks_open(), [TeacherTasks.KONSPEKT] as Array[StringName], "«Конспект» open")
	var lore := TeacherTasks.lore()
	check(bool((lore[1] as Dictionary)["open"]) and not bool((lore[0] as Dictionary)["open"]), "its page of lore open, the others not")
	check(Upgrades.candidates({}, TeacherTasks.perks_open()).has(TeacherTasks.KONSPEKT), "in the choice when passed")
	check(not Upgrades.candidates({TeacherTasks.KONSPEKT: 1}, TeacherTasks.perks_open()).has(TeacherTasks.KONSPEKT), "once a run")
	check(not Upgrades.candidates({}).has(TeacherTasks.KONSPEKT), "not without the run's pool")
	check(bool(Upgrades.card(null, TeacherTasks.KONSPEKT).get("teacher", false)), "its card «перк учителя»")
	return true


## «Конспект»: the enemy walks half as fast for its whole time (the walk is pace() × WorldTime.of,
## pace() itself the aura's and the ladder's).
func test_an_enemy_slowed() -> bool:
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	add_node(dummy)
	await physics_frames(2)
	check_near(dummy.pace() * WorldTime.of(dummy), 1.0, "control: its pace")
	dummy.slow(0.2, 0.5)
	check(dummy.is_slowed(), "slowed")
	check_near(dummy.pace() * WorldTime.of(dummy), 0.5, "half as fast")
	await physics_frames(18)
	check(not dummy.is_slowed(), "after 0.2 s no more")
	check_near(dummy.pace() * WorldTime.of(dummy), 1.0, "its pace again")
	return true


## «Техника безопасности» (`shpargalka`): a charge of the dash back, never past the most.
func test_a_dash_charge_given_back() -> bool:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	await frames(2)
	var most := player.get_max_dash_charges()
	check_eq(player.give_dash_charges(1), 0, "full: none given")
	player.set(&"_dash_charges", 0)
	check_eq(player.give_dash_charges(1), 1, "one given")
	check_eq(player.get_dash_charges(), mini(1, most), "a charge")
	return true
