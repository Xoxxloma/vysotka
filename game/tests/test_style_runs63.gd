## Rules §8яс.17-23 (task 63.2; the author: «мне нужно сделать по 2-3 забега каждым
## типом … генерить карточки так чтобы я собирал один тип»): a run of one style.
## «Стиль забега» kept in the player's settings, fixed in a run at the shelter's
## door (before the first room without it); then every choice of upgrades (gifts
## too) and of augmentations holds only its cards and the neutral ones, the
## crossings only with it in their pair - two of its own open them; it leads from
## the first choice; the run's record says it in its header. «Любой» as before.
extends TestCase

const SOURCE := &"test_style_runs63"
const PLAYER_SCENE := preload("res://player/player.tscn")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
## The choices a style's check counts over (the rules: 200).
const DRAWS := 200
## A simulated run's choices; DRAWS / CHOICES runs.
const CHOICES := 10
## The teacher's three perks, each of a style (STYLE_OF): in the bag as a run has them.
const PERKS: Array[StringName] = [&"shpargalka", &"otlichnik", &"konspekt"]
const SETTINGS_FILE := "user://test_style_runs63.cfg"

var _director: RunDirector


## What the run director is to the log (test_run_summary36's few signals).
class DirectorStub:
	extends Node

	signal room_started(info: Dictionary)
	signal run_ended(summary: Dictionary)
	signal restart_requested(run_seed: int)
	signal install_offered(module_id: StringName)
	signal state_changed(state: int)

	var run: RunState


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if FileAccess.file_exists(SETTINGS_FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_FILE))
	super()


## Step 2 of the styles (the new cards, the crossings), the marks on.
func _step2() -> void:
	Tuning.add_modifier(SOURCE, Styles.STEP_KEY, Tuning.Op.SET, 2.0)
	Tuning.add_modifier(SOURCE, Styles.KEY, Tuning.Op.SET, 1.0)


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _run(style: StringName) -> RunState:
	var run := RunState.new()
	run.style_only = style
	return run


## Card `id` taken in `run` as the director takes it: its count, its style's record.
func _take(run: RunState, id: StringName) -> void:
	run.upgrades[id] = int(run.upgrades.get(id, 0)) + 1
	Styles.take(run, id)


## What is wrong with card `id` in a run of `style` ("" nothing): another style's
## card, a crossing without it in its pair.
func _foreign(id: StringName, style: StringName) -> String:
	if StyleCards.crossings().has(id):
		return "" if StyleCards.pair(id).has(style) else "the crossing «%s» %s" % [id, StyleCards.pair(id)]
	var own := Styles.style_of(id)
	return "" if own == &"" or own == style else "«%s» of %s" % [id, own]


## Runs of CHOICES choices of upgrades each, a card taken from each, DRAWS in all:
## {foreign: [...], crossings: n, own: n, styles: {style: n}}.
func _draw_runs(style: StringName) -> Dictionary:
	var out := {"foreign": [], "crossings": 0, "own": 0, "styles": {}}
	var pick := _rng(63)
	for index in DRAWS / CHOICES:
		var run := _run(style)
		for choice in CHOICES:
			var ids := Styles.draw_upgrades(run, _rng(index * 100 + choice), PERKS)
			for id in ids:
				var wrong := _foreign(id, style) if style != &"" else ""
				if not wrong.is_empty():
					(out["foreign"] as Array).append(wrong)
				out["crossings"] = int(out["crossings"]) + (1 if StyleCards.crossings().has(id) else 0)
				out["own"] = int(out["own"]) + (1 if style != &"" and Styles.style_of(id) == style else 0)
				var of := Styles.style_of(id)
				if of != &"":
					out["styles"][of] = int(out["styles"].get(of, 0)) + 1
			if not ids.is_empty():
				_take(run, ids[pick.randi_range(0, ids.size() - 1)])
	return out


## §8яс.17: «Стиль забега» - «любой» by default, kept in the settings' file between
## launches; an unknown code is «любой».
func test_the_choice_is_kept() -> bool:
	check_eq(Settings.DEFAULTS[&"run/style"], "", "§8яс.17 «любой» by default")
	check_eq(Styles.chosen(), &"", "none chosen: any")
	Settings.path = SETTINGS_FILE
	Settings.reload()
	Settings.set_run_style(Styles.SHOOTER)
	check_eq(Styles.chosen(), Styles.SHOOTER, "the shooter chosen")
	Settings.reload()
	check_eq(Styles.chosen(), Styles.SHOOTER, "§8яс.17 kept: the file read again")
	Settings.set_run_style(&"tank")
	check_eq(Styles.chosen(), &"", "an unknown code: any")
	return true


## §8яс.17: the button cycles «любой» → the four → «любой», its words the player's
## names; mid-run another than the run's says «со следующего забега».
func test_the_button_cycles_the_styles() -> bool:
	var button: Button = (load("res://ui/run_style_button.gd") as GDScript).new()
	add_node(button)
	check_eq(button.text, "Стиль забега: любой", "§8яс.17 «любой» first")
	var seen: Array[String] = []
	for press in 5:
		button.emit_signal(&"pressed")
		seen.append(button.text)
	check_eq(seen, ["Стиль забега: Тяжеловес", "Стиль забега: Проныра", "Стиль забега: Стрелок", "Стиль забега: Любитель хрома", "Стиль забега: любой"], "§8яс.17 each press the next, after the last «любой»")
	button.emit_signal(&"pressed")
	button.set(&"run", _run(Styles.SHOOTER))
	button.call(&"refresh")
	check_eq(button.text, "Стиль забега: Тяжеловес (со следующего забега)", "§8яс.17 mid-run in a shooter's run: from the next")
	button.set(&"run", _run(Styles.HEAVY))
	button.call(&"refresh")
	check_eq(button.text, "Стиль забега: Тяжеловес", "the run's own: no more words")
	return true


## §8яс.18, 20, 23: each style - DRAWS choices of upgrades (step 2, the teacher's
## perks in the bag) hold none of another style; the crossings come, only with it.
func test_the_upgrades_of_one_style() -> bool:
	_step2()
	for style: StringName in Styles.ORDER:
		var drawn := _draw_runs(style)
		check_eq(drawn["foreign"], [], "§8яс.18 %s: no card of another style in %d choices" % [style, DRAWS])
		check(int(drawn["own"]) > DRAWS, "control: %s's own cards come: %d" % [style, drawn["own"]])
		check(int(drawn["crossings"]) > 0, "§8яс.20 %s: its crossings come: %d" % [style, drawn["crossings"]])
	return true


## §8яс.18: the gifts («Фора», the queue's: Upgrades.draw with held_back(run, true)) too.
func test_the_gifts_of_one_style() -> bool:
	_step2()
	for style: StringName in Styles.ORDER:
		var run := _run(style)
		var wrong: Array[String] = []
		for seed_value in DRAWS:
			for id in Upgrades.draw(run.upgrades, _rng(seed_value), PERKS, Styles.held_back(run, true)):
				if not _foreign(id, style).is_empty():
					wrong.append(_foreign(id, style))
		check_eq(wrong, [] as Array[String], "§8яс.18 %s: no gift of another style in %d" % [style, DRAWS])
	return true


## §8яс.18: the augmentations' choices (Styles.modules_only) - none of another
## style, an active one and a passive one still (§8б.8); `styles/only_modules` 0
## as ever.
func test_the_augments_of_one_style() -> bool:
	_step2()
	var drum := Drum.new()
	for style: StringName in Styles.ORDER:
		var run := _run(style)
		var wrong: Array[String] = []
		for seed_value in DRAWS:
			var ids := Augments.draw_offer(drum, _rng(seed_value), 3, [], Styles.leading(run), Styles.leading_slots(run), 0.0, [], Styles.modules_only(run))
			for id in ids:
				if not _foreign(id, style).is_empty():
					wrong.append(_foreign(id, style))
			check(ids.any(func(id: StringName) -> bool: return not ModuleDb.is_passive(id)) and ids.any(func(id: StringName) -> bool: return ModuleDb.is_passive(id)), "§8б.8 %s: an active and a passive: %s" % [style, ids])
		check_eq(wrong, [] as Array[String], "§8яс.18 %s: no augmentation of another style in %d" % [style, DRAWS])
	var run := _run(Styles.AGILE)
	Tuning.add_modifier(SOURCE, Styles.ONLY_MODULES_KEY, Tuning.Op.SET, 0.0)
	check_eq(Styles.modules_only(run), &"", "§8яс.18 styles/only_modules 0: the drum's choices as ever")
	return true


## §8яс.19-20: the chosen style leads from the first choice («Заявка» not held
## back); its crossings open with two of its own.
func test_it_leads_and_opens_its_crossings() -> bool:
	_step2()
	var run := _run(Styles.AGILE)
	check_eq(Styles.leading(run), Styles.AGILE, "§8яс.19 leads before its first card")
	check(not Styles.held_back(run).has(Styles.REQUEST), "«Заявка» may come at once")
	check_eq(Styles.open_crossings(run), [] as Array[StringName], "no card: none open")
	_take(run, &"reflex")
	check_eq(Styles.open_crossings(run), [] as Array[StringName], "one: none open")
	_take(run, &"synapse")
	var open := Styles.open_crossings(run)
	open.sort()
	var wanted: Array[StringName] = []
	for id in StyleCards.crossings():
		if StyleCards.pair(id).has(Styles.AGILE):
			wanted.append(id)
	wanted.sort()
	check_eq(open, wanted, "§8яс.20 two of its own: its six crossings open")
	check_eq(wanted.size(), 6, "control: six with the agile one")
	return true


## §8яс.22: «любой» - as before: no leading style before the first card, a crossing
## at 2 + 2, held_back as before, the drum's choices roll for roll; the cards of
## all four styles come.
func test_any_style_as_before() -> bool:
	_step2()
	var run := _run(&"")
	check_eq(Styles.leading(run), &"", "§8яс.3 none before the first card")
	check_eq(Styles.held_back(run), [Styles.REQUEST] as Array[StringName], "«Заявка» held back")
	for id: StringName in [&"karepin", &"windup", &"reflex"]:
		_take(run, id)
	check(not Styles.open_crossings(run).has(&"dash_ram"), "§8яс.11 2 + 1: none open")
	_take(run, &"synapse")
	check(Styles.open_crossings(run).has(&"dash_ram"), "§8яс.11 2 + 2: «Наскок» open")
	check(not Styles.open_crossings(run).has(&"spark"), "§8яс.11 not a pair without two shooter's")
	check(Styles.held_back(run).is_empty(), "nothing held back with a style leading")
	var drum := Drum.new()
	for seed_value in 30:
		check_eq(Augments.draw_offer(drum, _rng(seed_value), 3, [], Styles.leading(run), 1, 0.0, [], Styles.modules_only(run)),
			Augments.draw_offer(drum, _rng(seed_value), 3, [], Styles.leading(run)), "§8яс.22 the augmentations as before (seed %d)" % seed_value)
	var drawn := _draw_runs(&"")
	for style: StringName in Styles.ORDER:
		check(int(drawn["styles"].get(style, 0)) > 0, "§8яс.22 «любой»: %s's cards come (%d)" % [style, drawn["styles"].get(style, 0)])
	return true


## §8яс.17: the director fixes the chosen style in a run before its first room
## (no shelter: run/basement 0); a new run takes the choice as it is then.
func test_the_director_fixes_it_for_the_run() -> bool:
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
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
	Settings.set_run_style(Styles.PSYCH)
	_director.begin(4242)
	await physics_frames(2)
	check_eq(_director.run.style_only, Styles.PSYCH, "§8яс.17 the run of «Любитель хрома»")
	Settings.set_run_style(Styles.HEAVY)
	check_eq(_director.run.style_only, Styles.PSYCH, "§8яс.17 chosen mid-run: this run's stays")
	_director.begin(4243)
	await physics_frames(2)
	check_eq(_director.run.style_only, Styles.HEAVY, "§8яс.17 the next run's the new one")
	return true


## §8яс.21: the run's record says its style in its header ("" any).
func test_the_record_says_the_style() -> bool:
	for style: StringName in [Styles.SHOOTER, &""]:
		var player := PLAYER_SCENE.instantiate() as Player
		add_node(player)
		var controller := DrumController.new()
		add_node(controller)
		var director := DirectorStub.new()
		director.run = RunState.start(4242)
		director.run.style_only = style
		add_node(director)
		var run_log := RunLog.new()
		add_node(run_log)
		var rng := RandomNumberGenerator.new()
		rng.seed = 4242
		controller.setup(rng)
		run_log.setup(director, controller, player)
		director.room_started.emit({"level": 1, "room": 1, "rooms": 6, "levels": 2, "fight": true, "kind": &"fight", "choice": false, "layout": &"open", "waves": 2})
		await physics_frames(1)
		check_eq(str(run_log.snapshot()["header"].get("run_style", "-")), String(style), "§8яс.21 the header's run_style «%s»" % style)
		run_log.free()
	return true
