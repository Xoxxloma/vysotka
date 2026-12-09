## Rules §8ям.10 (task 31.15): «Русская рулетка». While its room fights the
## drum recharges in half the time, the fists (the series, the strong strike's
## own blow) hit half as hard - the throws and the dash's strike as ever; every
## shot's chamber drawn among the loaded ones and the open cursed one (never an
## empty or a sealed one; a passive one misfires as ever), the cursed one
## weighing decree/roulette_cursed_weight 1 (2: «на максимум»); over the hero
## «?» till the shot, then the drawn chamber; the record: shots, misfires,
## cursed. All back as the room ends.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const ROULETTE := preload("res://run/decrees/roulette.gd")
const SOURCE := &"test_roulette31"
const DRAWS := 4000

var _scene: Node
var _director: RunDirector


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	_director = null
	Tuning.remove_modifiers(SOURCE)
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The real scene, tier 1's first room (a fight): the decree started in it.
func _fight() -> RunDirector:
	_knob(&"run/tiers", 1.0)
	# The loop's drum whatever a test before set (some set drum/preset's value).
	_knob(&"drum/preset", float(DrumPresets.LOOP))
	_knob(&"drum/enabled", 1.0)
	_knob(&"creep/hp", 5000.0)
	_knob(&"player/max_hp", 5000.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 31015)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	var waited := 0
	while _director.state != RunDirector.State.FIGHT and waited < 600:
		await physics_frames(1)
		waited += 1
	# The wave in (past its spawn marks): the drum in the fight.
	var controller := _controller()
	while (controller == null or not controller.combat_active) and waited < 900:
		await physics_frames(1)
		waited += 1
		controller = _controller()
	return _director


func _controller() -> DrumController:
	return _director.get(&"_drum") as DrumController


## A shot of the loop now: the drum made ready first.
func _shot(controller: DrumController) -> Dictionary:
	controller.set(&"_cooldown_left", 0.0)
	var heard: Array[Dictionary] = []
	var listen := func(result: Dictionary) -> void: heard.append(result)
	Events.drum_fired.connect(listen)
	controller.strike_shot()
	Events.drum_fired.disconnect(listen)
	return heard[0] if not heard.is_empty() else {}


func test_the_numbers() -> bool:
	check_near(ROULETTE.TUNING_OWN[&"decree/roulette_reload"], 0.5, "§8ям.10 the recharge in half the time")
	check_near(ROULETTE.TUNING_OWN[&"decree/roulette_fists"], 0.5, "§8ям.10 the fists half as hard")
	check_near(ROULETTE.TUNING_OWN[&"decree/roulette_cursed_weight"], 1.0, "§8ям.10 the cursed one weighs 1")
	check(Decree.exists(Decree.ROULETTE), "its script there")
	check_eq(Decree.FROM_TIER[Decree.ROULETTE], 2, "from tier 2")
	return true


## The draw: never an empty or a sealed chamber; each loaded one about as
## often; the cursed one (loaded with its glitch) as one of them at weight 1,
## twice as often at 2.
func test_the_draw() -> bool:
	var drum := Drum.new()
	drum.setup_chambers([&"lunge", &"wave", DrumPresets.EMPTY, DrumPresets.CURSED, &"stun", DrumPresets.EMPTY, &"chain"] as Array[StringName])
	drum.glitch_loaded = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 31015
	var seen := {}
	for i in DRAWS:
		var chamber: int = ROULETTE.draw_chamber(drum, rng)
		seen[chamber] = int(seen.get(chamber, 0)) + 1
	check(not seen.has(2) and not seen.has(5), "§8ям.10 never an empty chamber: %s" % seen)
	var cursed := drum.black_chamber()
	check_near(float(seen.get(cursed, 0)) / DRAWS, 1.0 / 5.0, "the cursed one as one of the five", 0.025)
	for chamber: int in [0, 1, 4, 6]:
		check_near(float(seen.get(chamber, 0)) / DRAWS, 1.0 / 5.0, "chamber %d about a fifth" % chamber, 0.025)
	_knob(&"decree/roulette_cursed_weight", 2.0)
	var twice := 0
	for i in DRAWS:
		if ROULETTE.draw_chamber(drum, rng) == cursed:
			twice += 1
	check_near(float(twice) / DRAWS, 2.0 / 6.0, "§8ям.10 at 2 («на максимум») twice as often", 0.025)
	drum.sealed = true
	var sealed := 0
	for i in 500:
		if ROULETTE.draw_chamber(drum, rng) == cursed:
			sealed += 1
	check_eq(sealed, 0, "§8ям.10 the sealed cursed one never")
	return true


## 31.15b (QA's test_qa_decree_roulette31 on 79a7b8c: seed 31001, room 2·1 - an
## open cursed chamber with no glitch in it drawn 53 of 400 at weight 1, 100 at
## 2, «ОСЕЧКА · пусто»): open but empty of its glitch it is an empty chamber -
## never drawn at any weight; the four loaded a quarter each. Loaded again: drawn
## by its weight.
func test_the_cursed_one_empty_of_its_glitch_is_never_drawn() -> bool:
	var drum := Drum.new()
	drum.setup_chambers([&"lunge", &"wave", DrumPresets.EMPTY, DrumPresets.CURSED, &"stun", DrumPresets.EMPTY, &"chain"] as Array[StringName])
	drum.sealed = false
	drum.glitch_loaded = false
	var cursed := drum.black_chamber()
	var rng := RandomNumberGenerator.new()
	rng.seed = 31016
	for weight: float in [1.0, 2.0]:
		_knob(&"decree/roulette_cursed_weight", weight)
		var seen := {}
		for i in DRAWS:
			var chamber: int = ROULETTE.draw_chamber(drum, rng)
			seen[chamber] = int(seen.get(chamber, 0)) + 1
		check_eq(int(seen.get(cursed, 0)), 0, "31.15b open, no glitch in it: never drawn at weight %.0f" % weight)
		for chamber: int in [0, 1, 4, 6]:
			check_near(float(seen.get(chamber, 0)) / DRAWS, 0.25, "weight %.0f: chamber %d a quarter" % [weight, chamber], 0.025)
	drum.glitch_loaded = true
	var drawn := 0
	for i in DRAWS:
		if ROULETTE.draw_chamber(drum, rng) == cursed:
			drawn += 1
	check_near(float(drawn) / DRAWS, 2.0 / 6.0, "31.15b open and loaded: drawn by its weight (2)", 0.025)
	return true


func test_in_its_room() -> bool:
	await _fight()
	check_eq(_director.state, RunDirector.State.FIGHT, "control: a fight")
	var controller := _controller()
	check(controller.combat_active and controller.is_loop(), "control: the loop's drum in the fight")
	var keys: Array[StringName] = [&"drum/cooldown", &"fists/damage", &"fists/finisher_damage", &"strike/damage", &"player/dash_strike_damage", &"fists/damage_scale", &"throw/damage"]
	var before := {}
	for key in keys:
		before[key] = Tuning.f(key, 0.0)
	var decree := _director.start_decree(Decree.ROULETTE)
	check(decree != null and decree.is_begun(), "control: started")
	await physics_frames(2)
	check_near(Tuning.f(&"drum/cooldown", 0.0), float(before[&"drum/cooldown"]) * 0.5, "§8ям.10 the recharge in half the time", 0.001)
	for key: StringName in [&"fists/damage", &"fists/finisher_damage", &"strike/damage"]:
		check_near(Tuning.f(key, 0.0), float(before[key]) * 0.5, "§8ям.10 %s half" % key, 0.001)
	for key: StringName in [&"player/dash_strike_damage", &"fists/damage_scale", &"throw/damage"]:
		check_near(Tuning.f(key, 0.0), float(before[key]), "§8ям.10 %s as ever (the dash's strike, the throws)" % key, 0.001)
	check(controller.is_drawn() and not controller.hammer_visible(), "§8ям.10 drawn: nothing under the hammer")
	# A full drum (the loop's starts near empty): six active and the cursed one.
	controller.drum.setup_chambers(DrumPresets.STEP_3_UP.duplicate())
	controller.drum.sealed = false
	# DrumLoop puts the mark over him in its frame once the drum is the loop's: waited for.
	var mark: ChamberMark = null
	for i in 30:
		mark = _scene.get(&"player").get_node_or_null(NodePath(ChamberMark.NODE_NAME)) as ChamberMark
		if mark != null:
			break
		await frames(1)
	check(mark != null, "control: the chamber mark over him")
	if mark != null:
		await frames(2)
		check_eq(String(mark.shown.get("text", "")), ChamberMark.DRAWN_TEXT, "§8ям.10 over him «?» before the shot")
		# 33.9 (the author: «а это была рулетка — я не увидел»): on the roulette's own sign, amber, bright.
		check_eq(StringName(mark.shown.get("sign", &"")), Decree.ROULETTE, "33.9 over him the roulette's drum")
		check(Color(mark.shown.get("color", Color.BLACK)).is_equal_approx(Decree.AMBER) and bool(mark.shown.get("bright", false)), "33.9 in the Housekeeper's amber, bright: %s" % [mark.shown])
	var chambers := {}
	var counts := {"shots": 0, "misfires": 0, "cursed": 0}
	for i in 24:
		var result := _shot(controller)
		if result.is_empty():
			continue
		var chamber := int(result["chamber"])
		chambers[chamber] = true
		check(not controller.drum.is_skipped(chamber), "never a skipped chamber (%d)" % chamber)
		counts["shots"] += 1
		if result["outcome"] == Drum.OUT_MISFIRE:
			counts["misfires"] += 1
		elif result["outcome"] == Drum.OUT_GLITCH:
			counts["cursed"] += 1
		if i == 0 and mark != null:
			await frames(1)
			var drawn := ChamberMark.of_chamber(controller, chamber)
			check_eq(StringName(mark.shown.get("icon", &"")), StringName(drawn.get("icon", &"")) if StringName(drawn.get("icon", &"")) != &"" else &"", "§8ям.10 over him the drawn chamber as it fires")
	check(chambers.size() >= 3, "§8ям.10 the chambers drawn, not in turn: %d of them" % chambers.size())
	if mark != null:
		# 33.9: the drum recharging after the shots, the drawn one's NAME_SEC gone - its sign still bright.
		await seconds(ChamberMark.NAME_SEC + 0.1)
		check(not controller.can_act(), "control: the drum recharging")
		check(StringName(mark.shown.get("sign", &"")) == Decree.ROULETTE and bool(mark.shown.get("bright", false)), "33.9 its sign bright while the drum recharges: %s" % [mark.shown])
	for what: String in counts:
		check_near(float(decree.counters.get(what, -1.0)), float(counts[what]), "§8ям.10 its record: %s" % what, 0.001)
	check_eq(decree.record().get("id", ""), "roulette", "its record's id")
	_director.call(&"_end_decree")
	await physics_frames(2)
	for key in keys:
		check_near(Tuning.f(key, 0.0), float(before[key]), "the room left: %s back" % key, 0.001)
	check(not controller.is_drawn(), "the room left: in turn again")
	return true
