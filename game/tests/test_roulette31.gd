## Rules §8ям.10 (task 31.15): «Русская рулетка». While its room fights the
## drum recharges in half the time, the fists (the series, the strong strike's
## own blow) hit half as hard - the throws and the dash's strike as ever; every
## shot's chamber drawn among the firing ones (never an empty or - 38.2 - a
## passive one; none: in turn), an overclocked one (§8яу.1: in place of the
## cursed one) weighing decree/roulette_overclock_weight 1 (2: «на максимум»);
## over the hero «?» till the shot, then the drawn chamber; the record: shots,
## misfires, overclocked. All back as the room ends.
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
	check_near(ROULETTE.TUNING_OWN[&"decree/roulette_overclock_weight"], 1.0, "§8яу.1 an overclocked one weighs 1")
	check(Decree.exists(Decree.ROULETTE), "its script there")
	check_eq(Decree.FROM_TIER[Decree.ROULETTE], 2, "from tier 2")
	return true


## The draw: never an empty chamber; each loaded one about as often; an
## overclocked one (§8яу.1) as one of them at weight 1, twice as often at 2.
func test_the_draw() -> bool:
	var drum := Drum.new()
	drum.setup_chambers([&"lunge", &"wave", DrumPresets.EMPTY, &"stun", DrumPresets.EMPTY, &"chain"] as Array[StringName])
	check(drum.overclock(&"stun"), "control: «Помеха» overclocked")
	var rng := RandomNumberGenerator.new()
	rng.seed = 31015
	var seen := {}
	for i in DRAWS:
		var chamber: int = ROULETTE.draw_chamber(drum, rng)
		seen[chamber] = int(seen.get(chamber, 0)) + 1
	check(not seen.has(2) and not seen.has(4), "§8ям.10 never an empty chamber: %s" % seen)
	for chamber: int in [0, 1, 3, 5]:
		check_near(float(seen.get(chamber, 0)) / DRAWS, 1.0 / 4.0, "chamber %d about a quarter (the overclocked one too)" % chamber, 0.025)
	_knob(&"decree/roulette_overclock_weight", 2.0)
	var twice := 0
	for i in DRAWS:
		if ROULETTE.draw_chamber(drum, rng) == 3:
			twice += 1
	check_near(float(twice) / DRAWS, 2.0 / 5.0, "§8яу.1, §8ям.10 at 2 («на максимум») twice as often", 0.025)
	return true


## 38.2 (the author on question 50: «только стреляющие»): a passive chamber is
## never drawn, an overclocked one neither - the firing ones share the draw.
func test_a_passive_chamber_never_drawn() -> bool:
	var drum := Drum.new()
	drum.setup_augments([&"lunge", &"kinetic", &"wave", DrumPresets.EMPTY, &"screen", &"chain"] as Array[StringName])
	drum.overclock(&"kinetic")
	check(drum.is_passive_chamber(1) and drum.is_passive_chamber(4), "control: chambers 2 and 5 passive")
	var rng := RandomNumberGenerator.new()
	rng.seed = 38021
	var seen := {}
	for i in DRAWS:
		var chamber: int = ROULETTE.draw_chamber(drum, rng)
		seen[chamber] = int(seen.get(chamber, 0)) + 1
	check(not seen.has(1) and not seen.has(4), "38.2 a passive chamber never drawn: %s" % seen)
	for chamber: int in [0, 2, 5]:
		check_near(float(seen.get(chamber, 0)) / DRAWS, 1.0 / 3.0, "38.2 the three firing a third each: chamber %d" % chamber, 0.025)
	return true


## 38.2 (the lead): no firing chamber - the drum as with no roulette: the
## chamber of the shot in turn, the same every draw.
func test_no_firing_chamber_fires_in_turn() -> bool:
	var drum := Drum.new()
	drum.setup_augments([&"kinetic", DrumPresets.EMPTY, &"screen", &"nozzle", DrumPresets.EMPTY, DrumPresets.EMPTY] as Array[StringName])
	var rng := RandomNumberGenerator.new()
	rng.seed = 38022
	for hammer in drum.chamber_count():
		drum.hammer = hammer
		var in_turn := drum.shot_chamber(true)
		var off := 0
		for i in 50:
			if ROULETTE.draw_chamber(drum, rng) != in_turn:
				off += 1
		check_eq(off, 0, "38.2 hammer on %d: the shot in turn (chamber %d) every draw" % [hammer, in_turn])
		check_eq(drum.hammer, hammer, "the draw leaves the hammer")
	return true


## 38.2 in its room, the shots of the loop: a passive chamber never fires (no
## «ОСЕЧКА · <passive>», no misfire in its record), an overclocked one counted
## (§8ям.5); a drum of passives only - the shots in turn, as with no roulette.
func test_its_shots_never_on_a_passive() -> bool:
	await _fight()
	var controller := _controller()
	check(controller.combat_active and controller.is_loop(), "control: the loop's drum in the fight")
	var decree := _director.start_decree(Decree.ROULETTE)
	check(decree != null and decree.is_begun(), "control: started")
	await physics_frames(2)
	controller.drum.setup_augments([&"lunge", &"kinetic", &"wave", &"screen", &"nozzle", &"chain"] as Array[StringName])
	controller.drum.overclock(&"lunge")
	var passive := 0
	var shots := 0
	for i in 24:
		var result := _shot(controller)
		if result.is_empty():
			continue
		shots += 1
		if controller.drum.is_passive_chamber(int(result["chamber"])) or str(result.get("misfire_reason", "")) == Drum.REASON_PASSIVE:
			passive += 1
	check(shots >= 20, "control: the shots fired (%d)" % shots)
	check_eq(passive, 0, "38.2 never a passive chamber's shot")
	check_near(float(decree.counters.get("misfires", -1.0)), 0.0, "38.2 its record: no misfire from a passive", 0.001)
	check(float(decree.counters.get("overclocked", 0.0)) >= 1.0, "§8яу.1 its record counts the overclocked ones: %s" % [decree.counters])
	var layout: Array[StringName] = [&"kinetic", DrumPresets.EMPTY, &"screen", &"nozzle", DrumPresets.EMPTY, DrumPresets.EMPTY]
	controller.drum.setup_augments(layout)
	var twin := Drum.new()
	twin.setup_augments(layout)
	var rng := RandomNumberGenerator.new()
	var fired: Array[int] = []
	var in_turn: Array[int] = []
	for i in 6:
		var result := _shot(controller)
		if result.is_empty():
			continue
		fired.append(int(result["chamber"]))
		in_turn.append(int(twin.fire_chamber(false, rng, 0.0, true)["chamber"]))
	check(fired.size() >= 5, "control: the shots fired (%d)" % fired.size())
	check_eq(fired, in_turn, "38.2 no firing chamber: the shots in turn")
	_director.call(&"_end_decree")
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
	# A full drum (the loop's starts near empty): six active, one overclocked (§8яу.1).
	controller.drum.setup_chambers(DrumPresets.STEP_3_UP.duplicate())
	controller.drum.overclock(&"chain")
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
	var counts := {"shots": 0, "misfires": 0, "overclocked": 0}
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
		elif bool(result.get("overclocked", false)):
			counts["overclocked"] += 1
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
