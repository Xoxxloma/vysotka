## Task 67 (design «Уровни карт (задание 67)»; the critic's table
## .logs/critic/t67/levels.csv; the author's stretched curve, the journal of 67):
## the cards' levels in place of the copies and the rarity.
##   - A card comes new at 1 or a held one a level up; taking it raises its level, no
##     new place (RunState.upgrades: id -> level).
##   - A risky room's choice and the stairs' after a boss bring it `level/risk_step` 1
##     higher (a held one +2, a new one at 2); «Модернизация» and «Заявка» gone.
##   - The caps: the crit's chance of all sources 0.6, the psychosis' fists +60 %,
##     speed +50 %, reach +50 %; «Сервошарнир» 3.4 m, «Гидравлика» ×1.6, «Торсион»
##     +120 %, «Замыкание» 150 at level 3.
##   - The opening between the runs: stage 0 every card to 1 (a verb to 2), 1 the Trio
##     won - to 2, 2 the Brigade won or the 10th run - the rungs, 3 the 15th run - the
##     verbs and the neutral to 3, 4 the 20th - the crossings and all to 3;
##     `meta/unlock_stage` over the save; a run of one style - stage 2.
##   - The rung on the stairs after the run's first boss to a leading style.
extends TestCase

const SOURCE := &"test_card_levels67"
const LEVELS := preload("res://run/card_levels.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const PLAYER_SCENE := preload("res://player/player.tscn")
const META := "user://test_card_levels67_meta.cfg"

var _director: RunDirector
var _waves: WaveDirector


func cleanup() -> void:
	tree.paused = false
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	DirAccess.remove_absolute(META)
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A run director of «Шаг 3» with the rewards on, its run begun, the hero a stub.
func _build() -> void:
	_knob(&"run/rewards", 1.0)
	_knob(&"meta/shop", 0.0)
	var arena := Arena.new()
	add_node(arena)
	var player := CharacterBody3D.new()
	var health := Health.new()
	health.name = "Health"
	player.add_child(health)
	add_node(player)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", RunDirector.BOSS]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(arena, player, _waves, scenes)
	_director.begin(6767)
	await physics_frames(3)


## Opens a choice of `ids` with their levels rolled as the director rolls them, as E
## at the card does (the director's state CHOOSE).
func _open(ids: Array[StringName]) -> void:
	_director._upgrade_offer = ids
	_director._rewards_part.roll_levels(ids)
	_director._set_state(RunDirector.State.CHOOSE)


func test_a_card_rises_a_level_when_taken_again() -> bool:
	await _build()
	_open([Upgrades.KAREPIN, Upgrades.SERUM, Upgrades.SERVO] as Array[StringName])
	var card := Upgrades.card(Upgrades.KAREPIN)
	check_eq([card["level"], card["level_from"], card["level_top"]], [1, 0, 3], "new: «ур. 1», held 0, its top 3")
	check(_director.take_upgrade(Upgrades.KAREPIN), "taken")
	check_eq(_director.run.upgrades[Upgrades.KAREPIN], 1, "at level 1")
	check_near(Tuning.f(&"fists/damage_scale", 1.0), 1.15, "its level 1: +0.15 (power 1)")
	_open([Upgrades.KAREPIN, Upgrades.SERUM, Upgrades.SERVO] as Array[StringName])
	card = Upgrades.card(Upgrades.KAREPIN)
	check_eq([card["level"], card["level_from"]], [2, 1], "a held one comes «ур. 2» from 1")
	check_eq([card.get("line_from", ""), card["line"]], ["Урон кулака и сильного удара +15%.", "Урон кулака и сильного удара +30%."], "its line at both levels (power 1)")
	var held := _director.taken_upgrades().size()
	check(_director.take_upgrade(Upgrades.KAREPIN), "taken again")
	check_eq(_director.run.upgrades[Upgrades.KAREPIN], 2, "raised to level 2")
	check_eq(_director.taken_upgrades().size(), held, "no new place")
	check_near(Tuning.f(&"fists/damage_scale", 1.0), 1.3, "its level 2 alone: +0.3, no copies added")
	_director.run.upgrades[Upgrades.KAREPIN] = 3
	check(not Upgrades.candidates(_director.run.upgrades).has(Upgrades.KAREPIN), "at its top: no more in a choice")
	return true


func test_the_levels_numbers_by_the_table() -> bool:
	_knob(Upgrades.POWER, 1.5)
	var lines := {
		Upgrades.KAREPIN: ["Урон кулака и сильного удара +23%.", "Урон кулака и сильного удара +45%.", "Урон кулака и сильного удара +68%."],
		Upgrades.SERVO: ["Кулак достаёт на 2,8 м вместо 2,2.", "Кулак достаёт на 3,1 м вместо 2,2.", "Кулак достаёт на 3,4 м вместо 2,2."],
		Upgrades.SYNAPSE: ["+1 заряд рывка.", "+2 заряда рывка.", "+2 заряда рывка. Перезарядка рывка −25%."],
		Upgrades.REFLEX: ["Кулак бьёт на 30% чаще.", "Кулак бьёт на 55% чаще.", "Кулак бьёт на 75% чаще."],
		Upgrades.DAMPER: ["Входящий урон −23%.", "Входящий урон −35%.", "Входящий урон −42%."],
		&"keen_eye": ["Шанс крита +20%. Крит — двойной урон.", "Шанс крита +30%. Крит — двойной урон.", "Шанс крита +40%. Крит — двойной урон."],
		&"on_demand": ["Срыв бьёт каждого врага на экране на 100, не чаще раза в 30 с.", "Срыв бьёт каждого врага на экране на 125, не чаще раза в 30 с.", "Срыв бьёт каждого врага на экране на 150, не чаще раза в 25 с."],
	}
	for id: StringName in lines:
		for level in 3:
			check_eq(Upgrades.line(id, level + 1), lines[id][level], "the table: «%s» ур. %d" % [Upgrades.title_of(id), level + 1])
	# Laid at the level: «Гидравлика» ×1.6, «Торсион» +120 % over 3 s at 3 (their caps).
	Upgrades.apply({Upgrades.HYDRAULICS: 3, &"torsion": 3, &"opening": 2, &"bolt": 3})
	check_near(Tuning.f(PlayerDamage.KNOCKBACK_KEY, 1.0), 1.6, "«Гидравлика» ур. 3: ×1.6, its cap")
	check_near(Tuning.f(&"strike/torsion", 0.0), 1.2, "«Торсион» ур. 3: +120 %, its cap")
	check_near(Tuning.f(&"strike/torsion_sec", 0.0), 3.0, "over 3 s")
	check_near(Tuning.f(&"style/lunge_blows", 1.0), 2.0, "«Выпад» ур. 2: two blows after a dash")
	check_near(Tuning.f(&"bolt/stacks", 0.0), 4.0, "«Барабанная дробь» ур. 3: up to 4")
	check_near(Tuning.f(&"bolt/reset_sec", 0.0), 10.0, "and none after 10 s")
	Upgrades.apply({&"clip": 1})
	check_near(Tuning.f(&"clip/spare_rate", 1.0), 0.5, "«Конденсатор» ур. 1: its charge fills twice as long")
	check_near(Tuning.f(&"clip/spare", 0.0), 1.0, "one charge")
	Upgrades.apply({&"clip": 3})
	check_near(Tuning.f(&"clip/spare_rate", 0.5), 1.0, "ур. 3: at the shot's own recharge")
	check_near(Tuning.f(&"clip/spare", 0.0), 2.0, "two charges")
	Upgrades.apply({Upgrades.HYDRAULICS: 1})
	check_near(Tuning.f(&"bolt/stacks", 3.0), 3.0, "control: the card gone, its knob as it was")
	check_near(Tuning.f(PlayerDamage.KNOCKBACK_KEY, 1.0), 1.3, "«Гидравлика» ур. 1: ×1.3")
	return true


func test_the_caps_hold() -> bool:
	_knob(Upgrades.POWER, 1.5)
	check_near(Crit.TUNING[&"crit/chance_max"], 0.6, "the rule: crit/chance_max 0.6")
	Upgrades.apply({&"keen_eye": 3})
	check_near(Crit.chance(), 0.4, "«Глазомер» ур. 3: 40 %")
	Tuning.add_modifier(SOURCE, &"crit/chance", Tuning.Op.ADD, 0.3)
	check_near(Tuning.f(&"crit/chance", 0.0), 0.7, "control: the sources add to 70 %")
	check_near(Crit.chance(), 0.6, "all sources together never over 60 %")
	Upgrades.clear()
	# The psychosis' caps: the cards at 3, 60 over the floor (PsychEffects' live numbers).
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", float(DrumPresets.LOOP))
	DrumController.numbers_of = -99
	for row: Array in [[&"run/rewards", 1.0], [&"run/structure", 1.0], [&"psychosis/start_accumulated", 0.0], [&"psychosis/floor_mode", 1.0],
			[&"psychosis/base_normal", 0.0], [&"psychosis/base_handmade", 0.0], [&"psychosis/bonus_max", 0.0]]:
		_knob(row[0], row[1])
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 67
	rig.drum.setup(rng)
	rig.drum.combat_active = true
	Upgrades.apply({Upgrades.NOBRAKES: 3, Upgrades.N7: 3, &"sweep": 3})
	rig.drum.add_psychosis(60.0)
	await physics_frames(2)
	var now: PackedFloat64Array = holder.get_node(^"PsychEffects").call(&"numbers")
	check_near(now[0], 0.6, "«Без тормозов» ур. 3 at 60: +120 % held at psy/fists_max +60 %", 0.001)
	check_near(now[6], 0.6, "81.3 «Препарат Н-7» ур. 3 at 60: +240 % held at psy/held_max +60 %", 0.001)
	check_near(now[2], 1.5, "«Амплитуда» ур. 3 at 60: held at psy/reach_max +50 %", 0.001)
	Tuning.set_value(&"drum/preset", 1.0)
	DrumController.numbers_of = -99
	return true


func test_the_stages_cap_the_levels_and_the_rungs() -> bool:
	var rows := [
		# stage: [a plain card, a verb, a neutral one], rungs, crossings
		[0, [1, 2, 1], false, false],
		[1, [2, 2, 2], false, false],
		[2, [2, 2, 2], true, false],
		[3, [2, 3, 3], true, false],
		[4, [3, 3, 3], true, true],
	]
	for row: Array in rows:
		var at: int = row[0]
		check_eq([LEVELS.cap(Upgrades.KAREPIN, at), LEVELS.cap(&"keen_eye", at), LEVELS.cap(Upgrades.SERUM, at)], row[1], "stage %d: «Карепин», the verb «Глазомер», the neutral serum" % at)
		check_eq([LEVELS.rungs_open(at), LEVELS.crossings_open(at)], [row[2], row[3]], "stage %d: the rungs, the crossings" % at)
	for id: StringName in [&"torsion", &"hammer", &"keen_eye", &"opening", &"clip", &"tsiatim", &"overload", &"nobrakes"]:
		check_eq(LEVELS.cap(id, 0), 2, "the first run: the verb «%s» to 2" % Upgrades.title_of(id))
	check_eq([LEVELS.cap(&"heavy_hand", 4), LEVELS.cap(&"dash_ram", 4), LEVELS.cap(TeacherTasks.KONSPEKT, 4)], [1, 1, 1], "a rung, a crossing, a perk: no levels")
	# The draw by the stage.
	_knob(Styles.STEP_KEY, 2.0)
	_knob(LEVELS.STAGE_KEY, 0.0)
	check(not Upgrades.candidates({Upgrades.KAREPIN: 1}).has(Upgrades.KAREPIN), "stage 0: «Карепин» at 1 no more")
	check(Upgrades.candidates({&"torsion": 1}).has(&"torsion"), "stage 0: the verb «Торсион» at 1 a level up")
	check(not Upgrades.candidates({&"torsion": 2}).has(&"torsion"), "and not past 2")
	check_eq(Upgrades.card(&"torsion").get("level_cap"), 2, "the card says its ceiling")
	var run := RunState.new()
	for id: StringName in [&"karepin", &"reflex", &"damper", &"synapse"]:
		run.upgrades[id] = 1
		Styles.take(run, id)
	check(Styles.open_crossings(run).is_empty(), "stage 0: no crossing at 2 + 2")
	_knob(LEVELS.STAGE_KEY, 4.0)
	check(Styles.open_crossings(run).has(&"dash_ram"), "stage 4: the crossing opens")
	return true


func test_the_save_opens_the_stages() -> bool:
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	_knob(LEVELS.STAGE_KEY, -1.0)
	check_eq(LEVELS.stage(), 0, "a new save: stage 0")
	LEVELS.note_win(1)
	check_eq(LEVELS.saved_stage(), 1, "the Trio won: stage 1")
	LEVELS.note_win(2)
	check_eq(LEVELS.saved_stage(), 2, "the Brigade won: stage 2")
	LEVELS.note_win(2, true)
	check_eq(LEVELS.saved_stage(), 2, "the roof after tier 2 opens no more (its stage waits on tier 4)")
	DirAccess.remove_absolute(META)
	MetaStore.forget()
	check_eq([LEVELS.saved_stage(9), LEVELS.saved_stage(10), LEVELS.saved_stage(15), LEVELS.saved_stage(20)], [0, 2, 3, 4], "no boss won: the 10th, 15th, 20th run")
	# The run's door counts it and fixes its stage.
	for index in 9:
		MetaStore.add_count(LEVELS.RUNS)
	var run := RunState.new()
	LEVELS.begin_run(run)
	check_eq(MetaStore.count(LEVELS.RUNS), 10, "the run counted: the 10th")
	check_eq([run.unlock_stage, LEVELS.stage()], [2, 2], "the 10th run: stage 2, fixed for it")
	LEVELS.note_win(1)
	check_eq(LEVELS.stage(), 2, "a win in the run changes not its stage")
	var alone := RunState.new()
	alone.style_only = Styles.AGILE
	LEVELS.begin_run(alone)
	check_eq(alone.unlock_stage, 2, "§8яс.24 a run of one style: stage 2")
	return true


## R-106 (§8яь.5, the lead's (а)): a save of before the counters takes its wins from the
## tier it reached, once; a save with a counter is left as it is.
func test_an_old_save_s_tier_counts_its_wins() -> bool:
	MetaStore.path = META
	_knob(LEVELS.STAGE_KEY, -1.0)
	var cases := [[1, 0, [0, 0]], [2, 1, [1, 0]], [3, 2, [1, 1]]]
	for row: Array in cases:
		DirAccess.remove_absolute(META)
		MetaStore.forget()
		var old := ConfigFile.new()
		old.set_value(SaveFile.SECTION, SaveFile.VERSION_KEY, SaveFile.VERSION)
		old.set_value(MetaStore.SECTION, MetaStore.TIER_KEY, int(row[0]))
		old.set_value(MetaStore.SECTION, MetaStore.SCRAP_KEY, 300)
		old.save(META)
		check_eq(LEVELS.saved_stage(), int(row[1]), "an old save at tier %d: stage %d" % [row[0], row[1]])
		check_eq([MetaStore.count(LEVELS.WINS % 1), MetaStore.count(LEVELS.WINS % 2)], row[2], "tier %d: the wins over the Trio, the Brigade" % row[0])
		var run := RunState.new()
		LEVELS.begin_run(run)
		check_eq([run.unlock_stage, MetaStore.count(LEVELS.RUNS)], [int(row[1]), 1], "tier %d: the first run at stage %d, the runs from 0" % [row[0], row[1]])
		var file := ConfigFile.new()
		file.load(META)
		check_eq([int(file.get_value(MetaStore.SECTION, MetaStore.SCRAP_KEY, 0)), int(file.get_value(MetaStore.SECTION, MetaStore.TIER_KEY, 0))], [300, int(row[0])], "tier %d: the rest of the file as it was" % row[0])
	# Written once: a second run counts no more wins.
	LEVELS.begin_run(RunState.new())
	check_eq([MetaStore.count(LEVELS.WINS % 1), MetaStore.count(LEVELS.WINS % 2), MetaStore.count(LEVELS.RUNS)], [1, 1, 2], "the second run: the wins as they were")
	# A save of this version (a counter there) is never carried: tier 3 with one run and no wins stays at 0.
	DirAccess.remove_absolute(META)
	MetaStore.forget()
	MetaStore.reach_tier(3)
	MetaStore.add_count(LEVELS.RUNS)
	check(not LEVELS.carry_old_save(), "a save with its counters: nothing carried")
	check_eq([LEVELS.saved_stage(), MetaStore.count(LEVELS.WINS % 1)], [0, 0], "its stage its own: 0")
	return true


func test_the_knob_over_the_save() -> bool:
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	check_eq(roundi(LEVELS.TUNING[LEVELS.STAGE_KEY]), -1, "the knob -1 by default: the save's")
	var run := RunState.new()
	LEVELS.begin_run(run)
	for stage in 5:
		_knob(LEVELS.STAGE_KEY, float(stage))
		check_eq(LEVELS.stage(), stage, "meta/unlock_stage %d over the run's %d" % [stage, run.unlock_stage])
	_knob(LEVELS.STAGE_KEY, -1.0)
	check_eq(LEVELS.stage(), run.unlock_stage, "-1: the run's again")
	return true


func test_a_risky_room_and_the_stairs_bring_a_level_more() -> bool:
	await _build()
	var plan := _director.run.tier
	_director.run.room = 1
	check(not _director._rewards_part.risky_room(), "control: a plain room")
	_director.run.upgrades[Upgrades.KAREPIN] = 1
	_open([Upgrades.KAREPIN, Upgrades.SERUM] as Array[StringName])
	check_eq([Upgrades.offered_level(Upgrades.KAREPIN), Upgrades.offered_level(Upgrades.SERUM)], [2, 1], "a plain room: a level up, a new one at 1")
	plan.rooms[0]["decree"] = &"test"
	check(_director._rewards_part.risky_room(), "a decree's room: a risk")
	_open([Upgrades.KAREPIN, Upgrades.SERUM] as Array[StringName])
	check_eq([Upgrades.offered_level(Upgrades.KAREPIN), Upgrades.offered_level(Upgrades.SERUM)], [3, 2], "a risky room: +2 a held one, a new one at 2")
	check(_director.take_upgrade(Upgrades.SERUM), "taken")
	check_eq(_director.run.upgrades[Upgrades.SERUM], 2, "new at level 2")
	_knob(LEVELS.STAGE_KEY, 1.0)
	_open([Upgrades.KAREPIN] as Array[StringName])
	check_eq(Upgrades.offered_level(Upgrades.KAREPIN), 2, "never past the stage's cap (2 at stage 1)")
	plan.rooms[0].erase("decree")
	return true


func test_the_rung_comes_after_the_first_boss() -> bool:
	_knob(Styles.STEP_KEY, 2.0)
	_knob(Styles.KEY, 1.0)
	var run := RunState.new()
	for id: StringName in [&"karepin", &"torsion", &"hammer"]:
		run.upgrades[id] = 1
		Styles.take(run, id)
	check(not run.upgrades.has(&"heavy_hand"), "the third card brings no rung")
	check_eq(Styles.rung_due(run), &"", "no boss won: none")
	run.bosses_won = 1
	check_eq(Styles.rung_due(run), &"heavy_hand", "after the first boss: the leading style's")
	_knob(LEVELS.STAGE_KEY, 1.0)
	check_eq(Styles.rung_due(run), &"", "stage 1: no rungs yet")
	_knob(LEVELS.STAGE_KEY, 2.0)
	var few := RunState.new()
	few.bosses_won = 1
	for id: StringName in [&"karepin", &"torsion"]:
		Styles.take(few, id)
	check_eq(Styles.rung_due(few), &"", "two cards of it: none")
	run.upgrades[&"heavy_hand"] = 1
	check_eq(Styles.rung_due(run), &"", "once")
	return true


func test_the_director_gives_the_rung_on_the_stairs() -> bool:
	_knob(Styles.STEP_KEY, 2.0)
	_knob(Styles.KEY, 1.0)
	await _build()
	var rungs: Array = []
	_director.style_rung.connect(func(style: StringName, rung: StringName) -> void: rungs.append([style, rung]))
	for id: StringName in [&"keen_eye", &"opening", &"reflex"]:
		_director.run.upgrades[id] = 1
		Styles.take(_director.run, id)
	_director._rewards_part.grant_stairs_rung()
	check(not _director.run.upgrades.has(&"second_wind"), "before a boss: none")
	_director.run.bosses_won = 1
	_director._rewards_part.grant_stairs_rung()
	check_eq(_director.run.upgrades.get(&"second_wind", 0), 1, "after the first boss: «Болевая точка»")
	check_eq(rungs, [[Styles.AGILE, &"second_wind"]], "director.style_rung said it")
	check_near(Tuning.f(&"crit/mult", 2.0), 3.0, "on its knob: crit ×3 (the author's one variable)")
	return true


func test_no_request_and_no_refine() -> bool:
	_knob(Styles.STEP_KEY, 2.0)
	for id: StringName in [&"request", &"refine"]:
		check(not StyleCards.has(id) and not Upgrades.candidates({}).has(id), "task 67: no «%s»" % id)
	check(not _has_method(RunDirector, &"refine_choices"), "no «Модернизация» on the taken cards' list")
	return true


static func _has_method(script: Script, name: StringName) -> bool:
	for method: Dictionary in script.get_script_method_list():
		if StringName(method["name"]) == name:
			return true
	return false


## The run's summary (game-developer-3's UnlockNote): the stage the run began at and
## the next run's - a win over the Trio in it opens stage 1 for the next.
func test_the_summary_says_what_opened() -> bool:
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	_knob(LEVELS.STAGE_KEY, -1.0)
	var run := RunState.new()
	LEVELS.begin_run(run)
	check_eq(LEVELS.summary(run), {"unlock_from": 0, "unlock_to": 0}, "nothing won: nothing opened")
	LEVELS.note_win(1)
	check_eq(LEVELS.summary(run), {"unlock_from": 0, "unlock_to": 1}, "the Trio won: stage 1 for the next run")
	return true
