## Rules §8яс.24а (task 82; the author: «дай мне просто прокачку после примерно 15
## забегов» - nothing to buy or press): `meta/start_preset` 15 - a general run takes
## the purchases «15 забегов» at the shelter's door, not the save's: about 6200 scrap
## (the author's save: 6226 by his 14th run; at most 6300), the rows a player who has
## won the Trio and the Brigade sees (tiers 1-2, of tier 3 none fits), in the order
## bought - tier 1's first; the notebook 1-2, «Разведка путей», «Вторая попытка» 1,
## «Переброс» 1 in it. The run's stages fixed at the door: the cards' 3 (the 15th run),
## the house's 2 (the Brigade won). The save - its purchases, scrap and tasks - as it
## was; the save's purchases do not act in it; no teacher's task counts; the header's
## meta_preset «15 забегов». The knob 0 - the save's, as before.
extends TestCase

const SOURCE := &"test_runs15_preset82"
const PLAYER_SCENE := preload("res://player/player.tscn")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const META_PRESETS := preload("res://run/meta_presets.gd")
const LEVELS := preload("res://run/card_levels.gd")
const SETTINGS_FILE := "user://test_runs15_preset82.cfg"
## The task's numbers.
const KNOB := &"meta/start_preset"
const BUDGET_MAX := 6300
const BUDGET_MIN := 5800
const NAME := "15 забегов"
const CARDS_STAGE := 3
const HOUSE_STAGE := 2
## A player who has won the Trio and the Brigade sees the rows of tiers 1-3.
const TIER_SEEN := 3
## The save the author's preset run must not touch.
const SAVE_STEPS: Dictionary[StringName, int] = {&"health": 5, &"fists": 1, &"dash_charge": 1}
const SAVE_SCRAP := 6226

var _director: RunDirector


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	MetaStore.lay_preset(null, {})
	if FileAccess.file_exists(SETTINGS_FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_FILE))
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The director over stubs (test_style_runs63's), the stage the save's (not TestCase's 4),
## «любой» style, a save of its own: purchases, scrap, a teacher's task done.
func _stage(start_preset: float) -> void:
	Settings.path = SETTINGS_FILE
	Settings.reload()
	Settings.set_run_style(&"")
	_knob(&"meta/shop", 0.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(LEVELS.STAGE_KEY, -1.0)
	_knob(KNOB, start_preset)
	MetaStore.new_game()
	for id: StringName in SAVE_STEPS:
		MetaStore.set_steps(id, SAVE_STEPS[id])
	MetaStore.add_scrap(SAVE_SCRAP)
	MetaStore.add_task_done(TeacherTasks.TASKS[0]["id"])
	var arena := Arena.new()
	add_node(arena)
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	var waves := WaveDirector.new()
	add_node(waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {
		&"creep": StubEnemy.make_scene(&"creep", "Крип"),
		&"brute": StubEnemy.make_scene(&"brute", "Громила"),
		&"support": StubEnemy.make_scene(&"support", "Поддержка"),
		&"shooter": StubEnemy.make_scene(&"shooter", "Стрелок"),
		RunDirector.BOSS: StubEnemy.make_scene(RunDirector.BOSS, "Трёхликая"),
	}
	_director.setup(arena, player, waves, scenes)


## The list itself: about 6200 at the prices now, the rows a winner of two bosses sees,
## each row's steps in order, tier 1's before tier 2's, the task's rows in it.
func test_the_list() -> bool:
	MetaPerks.register()
	check(Tuning.has_key(KNOB), "§8яс.24а meta/start_preset in F1")
	check_eq(int(Tuning.default_of(KNOB)), 0, "§8яс.24а meta/start_preset off by default")
	var total := 0
	var seen: Dictionary[StringName, int] = {}
	var last_tier := 1
	for id: StringName in META_PRESETS.RUNS_15:
		check(MetaPerks.DEFS.has(id) and bool(MetaPerks.DEFS[id][5]), "«%s» a row made" % id)
		var step := int(seen.get(id, 0)) + 1
		seen[id] = step
		check(step <= int(MetaPerks.DEFS[id][3]), "«%s» %d: a step sold now" % [id, step])
		total += MetaPerks.price_of(id, step)
		var tier := MetaPerks.opens_on(id)
		check(tier <= TIER_SEEN, "«%s»: tier %d, open to a winner of the Trio and the Brigade" % [id, tier])
		check(tier >= last_tier, "«%s»: the rows opened earlier bought first" % id)
		last_tier = maxi(last_tier, tier)
	check(total <= BUDGET_MAX and total >= BUDGET_MIN, "§8яс.24а about 6200 scrap (≤ %d): %d" % [BUDGET_MAX, total])
	check(int(seen.get(&"notebook", 0)) >= 1 and int(seen.get(&"notebook", 0)) <= 2, "the notebook 1-2")
	check_eq(int(seen.get(&"scouting", 0)), 1, "«Разведка путей»")
	check_eq(int(seen.get(&"second_wind", 0)), 1, "«Вторая попытка» 1")
	check_eq(int(seen.get(&"reroll", 0)), 1, "«Переброс» 1")
	return true


## The knob 15: the door lays the list over any save, fixes stages 3 / 2, counts no
## teacher's task; the save's purchases, scrap and tasks untouched; the shelter the save's.
func test_the_door_takes_the_preset() -> bool:
	_stage(15.0)
	var tasks_before := MetaStore.tasks_done()
	_director.begin(8200)
	await physics_frames(2)
	check(MetaStore.preset_on(), "§8яс.24а a general run on the preset")
	check_eq(MetaStore.all_steps(), META_PRESETS.runs_15(), "§8яс.24а the purchases «15 забегов», not the save's")
	check_eq(MetaPerks.steps_acting(&"health"), int(META_PRESETS.runs_15().get(&"health", 0)), "the save's «Здоровье» 5 does not act")
	check_eq(MetaPerks.steps_acting(&"dash_charge"), 0, "the save's «Второй заряд рывка» does not act")
	check_eq(MetaPerks.steps_acting(&"second_wind"), 1, "«Вторая попытка» 1 acts")
	check_eq((_director._player as Player).revive.lives, 1, "the hero leaves with one life")
	check_eq([_director.run.unlock_stage, _director.run.house_stage], [CARDS_STAGE, HOUSE_STAGE], "§8яс.24а stages: the cards' 3, the house's 2")
	check_eq(Upgrades.LEVELS.stage(), CARDS_STAGE, "the run's cards at stage 3")
	check_eq(Upgrades.LEVELS.house_stage(), HOUSE_STAGE, "the house at stage 2")
	check_eq(META_PRESETS.name_now(), NAME, "§8яс.24а the header's meta_preset «15 забегов»")
	check(_director._teacher == null or _director._teacher.counted().is_empty(), "no teacher's task counts in such a run")
	check_eq(MetaStore.scrap(), SAVE_SCRAP, "the save's scrap as it was")
	check_eq(MetaStore.tasks_done(), tasks_before, "the save's tasks as they were")
	var file := ConfigFile.new()
	file.load(MetaStore.file())
	var file_steps: Dictionary[StringName, int] = {}
	for key in file.get_section_keys(MetaStore.STEPS_SECTION):
		if int(file.get_value(MetaStore.STEPS_SECTION, key, 0)) > 0:
			file_steps[StringName(key)] = int(file.get_value(MetaStore.STEPS_SECTION, key, 0))
	check_eq(file_steps, SAVE_STEPS, "the save's file keeps its purchases")
	_director._talks_part._start_basement()
	check(not MetaStore.preset_on(), "the shelter shows and sells the save's")
	check_eq(MetaStore.all_steps(), SAVE_STEPS, "the save's purchases in the shelter")
	return true


## The knob 0: the save's purchases and stages, as before.
func test_off_is_the_save() -> bool:
	_stage(0.0)
	_director.begin(8210)
	await physics_frames(2)
	check(not MetaStore.preset_on(), "§8яс.24а the knob 0: no preset")
	check_eq(MetaStore.all_steps(), SAVE_STEPS, "the save's purchases act")
	check_eq([_director.run.unlock_stage, _director.run.house_stage], [0, 0], "the save's stages: a new save, no win")
	check(META_PRESETS.name_now() != NAME, "the header's meta_preset not «15 забегов»")
	return true
