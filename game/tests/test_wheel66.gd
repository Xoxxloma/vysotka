## Task 66.10а (rules design.md «Пробник вертушки», §8яу.48-55; the author 16.12: «камора сама
## перещёлкивается, и мы можем на спецудар бить текущей»; «кулдаун спецудара !== кулдаун
## барабана»): under `drum/wheel` 1 the loop's drum clicks on by itself every N s, N drawn
## anew in 12-18; F fires the current chamber as often as it is ready, the hammer staying;
## the click passes the passive and the empty chambers, one firing chamber is always the
## current; Q nothing, or with `drum/wheel_q_click` 1 the click now for F's recharge;
## `drum/wheel` 0 - the drum as it was (no draw of its generator). The widget's «до щелчка»
## and its circle turning on a click, never on a shot. Task 70.3's three shots a stand and
## empty stands under three firing chambers: test_wheel70.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const WHEEL := preload("res://drum/drum_wheel.gd")
const SOURCE := &"test_wheel66"
const COOLDOWN := 6.0
## The rules' range of the click, s.
const LOW := 12.0
const HIGH := 18.0
const STEP := 0.05

var _player: Player
var _controller: DrumController
var _rng: RandomNumberGenerator
var _fired: Array[Dictionary] = []
var _clicks: Array[Dictionary] = []
var _denied: Array[int] = [0]
var _spun: Array[int] = [0]


func cleanup() -> void:
	super.cleanup()
	for each: Array in [[Events.drum_fired, _on_fired], [Events.drum_denied, _on_denied], [Events.drum_spun, _on_spun]]:
		if (each[0] as Signal).is_connected(each[1]):
			(each[0] as Signal).disconnect(each[1])
	Tuning.remove_modifiers(SOURCE)
	DrumController.numbers_of = -99


## The loop's rewards' drum (the wave in chamber 0) with `ids` put into chambers 1, 2 ...
## (EMPTY left empty); in a fight, charged; the wheel `wheel`, its Q `q_click`.
func _stage(ids: Array[StringName], wheel: float = 1.0, q_click: float = 0.0) -> void:
	DrumController.numbers_of = -99
	for pair: Array in [[&"drum/enabled", 1.0], [&"drum/preset", 7.0], [&"run/rewards", 1.0], [&"run/structure", 1.0], [&"psychosis/bonus_max", 0.0],
			[&"psychosis/start_accumulated", 0.0], [&"drum/cooldown", COOLDOWN], [&"drum/wheel", wheel], [&"drum/wheel_q_click", q_click]]:
		Tuning.add_modifier(SOURCE, pair[0], Tuning.Op.SET, pair[1])
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var holder := Node.new()
	add_node(holder)
	_controller = Stage.add_drum(holder, _player).drum
	_rng = RandomNumberGenerator.new()
	_rng.seed = 66
	_controller.setup(_rng)
	_controller.combat_active = true
	for i in ids.size():
		if ids[i] != DrumPresets.EMPTY:
			_controller.install(i + 1, ids[i])
	_fired.clear()
	_clicks.clear()
	_denied[0] = 0
	_spun[0] = 0
	Events.drum_fired.connect(_on_fired)
	Events.drum_denied.connect(_on_denied)
	Events.drum_spun.connect(_on_spun)
	_controller.wheel_clicked.connect(func(click: Dictionary) -> void: _clicks.append(click))


func _on_fired(result: Dictionary) -> void:
	_fired.append(result)


func _on_denied() -> void:
	_denied[0] += 1


func _on_spun() -> void:
	_spun[0] += 1


## The clicks of the wheel itself (not its settling off a passive chamber).
func _real_clicks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for click in _clicks:
		if not click.get("settled", false):
			out.append(click)
	return out


## `seconds` of the fight in STEP steps.
func _run(seconds: float) -> void:
	for i in roundi(seconds / STEP):
		_controller.advance(STEP)


## The fight goes on till the wheel's next click (at most a wait and a step). True when it came.
func _until_click() -> bool:
	var before := _real_clicks().size()
	for i in roundi((HIGH + 1.0) / STEP):
		_controller.advance(STEP)
		if _real_clicks().size() > before:
			return true
	return false


func _charge() -> void:
	_controller.advance(_controller.cooldown_left() + 0.01)


func test_the_knobs() -> bool:
	for pair: Array in [[&"drum/wheel", 0.0], [&"drum/wheel_min", LOW], [&"drum/wheel_max", HIGH], [&"drum/wheel_q_click", 0.0]]:
		check(WHEEL.TUNING.has(pair[0]), "F1 knob `%s`" % pair[0])
		check_near(WHEEL.TUNING.get(pair[0], -1.0), pair[1], "its default: %s" % pair[1], 0.0001)
	return true


## §8яу.48: `drum/wheel` 0 - F fires and the hammer turns on as ever, the time clicks
## nothing, Q spins and fires at random, the drum's generator draws nothing more.
func test_off_the_drum_is_as_it_was() -> bool:
	_stage([&"chain"], 0.0)
	check(not _controller.wheel_holds(), "the wheel off")
	check_near(_controller.wheel_share(), -1.0, "no ring", 0.0001)
	var state := _rng.state
	_run(40.0)
	check_eq(_rng.state, state, "§8яу.48 no draw of the drum's generator in 40 s of a fight")
	check(_clicks.is_empty(), "no click")
	check_eq(_controller.drum.hammer, 0, "the hammer stood")
	_controller.loop_shot()
	check_eq(_controller.drum.hammer, 1, "§8в.6 F's shot turned the hammer on, as ever")
	_charge()
	check(_controller.dry_click(), "§8яу.12 Q spins and fires")
	check_eq(_spun[0], 1, "its spin")
	check_eq(_fired.size(), 2, "both shots")
	return true


## §8яу.49: the click every N s, N in 12-18, drawn anew each time; the wait stands with no
## live enemies.
func test_the_click_comes_in_its_range_drawn_anew() -> bool:
	_stage([&"chain"])
	check(_controller.wheel_holds(), "control: the wheel holds")
	var times: Array[float] = []
	var at := [0.0]
	_controller.wheel_clicked.connect(func(click: Dictionary) -> void:
		if not click.get("settled", false):
			times.append(at[0]))
	for i in roundi(300.0 / STEP):
		at[0] += STEP
		_controller.advance(STEP)
	check(times.size() >= 300.0 / HIGH - 1 and times.size() <= 300.0 / LOW + 1, "§8яу.49 clicks in 300 s: %d" % times.size())
	var waits: Array[float] = []
	var last := 0.0
	for t in times:
		waits.append(t - last)
		last = t
	var lengths := {}
	for wait in waits:
		check(wait >= LOW - STEP - 0.001 and wait <= HIGH + STEP + 0.001, "§8яу.49 a wait in 12-18 s: %.2f" % wait)
		lengths[snappedf(wait, 0.5)] = true
	check(lengths.size() >= 3, "N drawn anew each time: %s" % [waits])
	_controller.combat_active = false
	var left := _controller.wheel.left
	_run(30.0)
	check_near(_controller.wheel.left, left, "§8яу.49 no live enemies: the wait stands", 0.0001)
	check(_controller.wheel_share() > 0.0 and _controller.wheel_share() <= 1.0, "the ring's share")
	return true


## §8яу.50: F fires the current chamber as often as it is ready, the hammer staying; its
## recharge the shot's, the fists cut it; the click's record counts the shots of its stand.
func test_f_fires_the_current_chamber_and_the_hammer_stays() -> bool:
	_stage([&"chain"])
	_controller.loop_shot()
	check_eq(_controller.drum.hammer, 0, "§8яу.50 the hammer stays after the shot")
	check_near(_controller.cooldown_left(), COOLDOWN, "F's recharge: the shot's 6 s", 0.001)
	check_eq(_controller.loop_shot()["outcome"], DrumController.LOOP_EMPTY, "uncharged: nothing")
	for i in 15:
		_controller.charge_by_fists(1)
	check(_controller.is_ready(), "§8в.5 the fists charge F")
	var again := _controller.loop_shot()
	check_eq(again["module"], &"wave", "§8яу.50 F again: the same chamber")
	check_eq(_fired.size(), 2, "two shots of one stand")
	for shot in _fired:
		check_eq(shot.get("chamber", -1), 0, "each of chamber 0, via F")
		check_eq(shot.get("via"), DrumController.VIA_F, "its via F")
	_run(HIGH + 0.2)
	var clicks := _real_clicks()
	check_eq(clicks.size(), 1, "control: one click")
	if clicks.size() == 1:
		check_eq([clicks[0]["from"], clicks[0]["to"], clicks[0]["module"], clicks[0]["shots"]], [0, 1, &"wave", 2], "the click: from the wave, its 2 shots")
	check_eq(_controller.shot_under_hammer(), &"chain", "§8яу.50 F's chamber now the next one")
	_controller.loop_shot()
	check_eq(_fired.back().get("module"), &"chain", "F fires it")
	check_eq(_controller.drum.hammer, 1, "and stays")
	return true


## §8яу.51: the wheel passes the passive and the empty chambers; one firing chamber is
## always the current; a hammer on a passive one settles on a firing one, no click.
## Task 70.3: with two firing chambers the wheel stops on all (test_wheel70) - here
## `drum/wheel_min_active` 0, the rule as it stands with three and more.
func test_the_wheel_passes_the_passive_and_the_empty() -> bool:
	_stage([&"kinetic", DrumPresets.EMPTY, &"chain"])
	Tuning.add_modifier(SOURCE, &"drum/wheel_min_active", Tuning.Op.SET, 0.0)
	check(ModuleDb.is_passive(&"kinetic") and _controller.drum.is_empty_chamber(2), "control: 1 passive, 2 empty")
	var visited: Array[int] = [_controller.drum.hammer]
	for i in 4:
		check(_until_click(), "control: a click")
		visited.append(_controller.drum.hammer)
	check_eq(visited, [0, 3, 0, 3, 0] as Array[int], "§8яу.51 only the firing ones, over the passive and the empty")
	_controller.drum.hammer = 1
	var before := _real_clicks().size()
	_controller.advance(STEP)
	check_eq(_controller.drum.hammer, 3, "§8яу.51 off the passive onto the next firing one")
	check_eq(_real_clicks().size(), before, "that is no click")
	check(not _clicks.is_empty() and _clicks.back().get("settled", false), "it says so (the widget turns)")
	return true


## Task 70.3: under `drum/wheel_min_active` 0 only (its default 3: test_wheel70).
func test_one_firing_chamber_is_always_the_current() -> bool:
	_stage([&"kinetic"])
	Tuning.add_modifier(SOURCE, &"drum/wheel_min_active", Tuning.Op.SET, 0.0)
	check(_until_click() and _until_click(), "control: clicks went")
	check_eq(_controller.drum.hammer, 0, "§8яу.51 one firing chamber: always the current")
	_controller.loop_shot()
	check_eq(_fired.back().get("module"), &"wave", "F fires it")
	check_eq(_controller.drum.hammer, 0, "and stays")
	return true


## §8яу.51: no firing chamber - F as without the wheel (a passive's misfire, the hammer on).
func test_no_firing_chamber_f_as_without_the_wheel() -> bool:
	_stage([])
	_controller.drum.setup_chambers([&"kinetic", DrumPresets.EMPTY, &"nozzle", DrumPresets.EMPTY, DrumPresets.EMPTY, DrumPresets.EMPTY] as Array[StringName])
	check(not _controller.wheel_holds(), "§8яу.51 no firing chamber: the wheel holds nothing")
	_controller.loop_shot()
	check_eq(_fired.back().get("outcome"), Drum.OUT_MISFIRE, "a passive's misfire")
	check_eq(_controller.drum.hammer, 2, "the hammer on, as without the wheel")
	return true


## §8яу.52: Q under the wheel nothing - no sound, no spin, no shot; `drum/wheel_q_click` 1:
## the click now, a new wait, F's recharge its price; uncharged or one firing chamber - denied.
func test_q_nothing_or_the_click_under_its_knob() -> bool:
	_stage([&"chain"])
	check(not _controller.dry_click(), "§8яу.52 Q does nothing")
	check_eq([_spun[0], _fired.size(), _denied[0], _controller.drum.hammer], [0, 0, 0, 0], "no spin, no shot, no refusal's sound, the hammer stood")
	check(_controller.is_ready(), "the charge kept")
	Tuning.add_modifier(SOURCE, &"drum/wheel_q_click", Tuning.Op.SET, 1.0)
	_run(3.0)
	check(_controller.dry_click(), "§8яу.52 `drum/wheel_q_click` 1: Q clicks")
	check_eq(_controller.drum.hammer, 1, "the hammer on the next firing one")
	check_near(_controller.cooldown_left(), COOLDOWN, "F's recharge its price", 0.001)
	check_near(_controller.wheel.left, _controller.wheel.total, "a new wait", 0.0001)
	check(_controller.wheel.total >= LOW and _controller.wheel.total <= HIGH, "in 12-18")
	var clicks := _real_clicks()
	check(clicks.size() == 1 and clicks[0]["q"], "the click by Q")
	check_eq([_spun[0], _fired.size()], [0, 0], "no spin, no shot")
	check(not _controller.dry_click(), "uncharged: no click")
	check_eq([_controller.drum.hammer, _denied[0]], [1, 1], "denied, the hammer stood")
	return true


func test_q_click_with_one_firing_chamber_denied() -> bool:
	_stage([&"kinetic"], 1.0, 1.0)
	check(not _controller.dry_click(), "§8яу.52 one firing chamber: nothing to click to")
	check_eq([_denied[0], _controller.drum.hammer], [1, 0], "denied")
	check(_controller.is_ready(), "the charge kept")
	return true


## §8яу.53: the widget's ring «до щелчка» while the wheel holds; its circle turns on a
## click, not after a shot.
func test_the_widget_turns_on_a_click_not_on_a_shot() -> bool:
	_stage([&"chain"])
	var widget := DrumWidget.new()
	widget.dial_look = true
	widget.size = Vector2(164.0, 200.0)
	add_node(widget)
	widget.bind(_controller)
	await frames(2)
	_controller.loop_shot()
	check(not widget.is_turning(), "§8яу.53 no turn after F")
	check_eq(widget.highlighted_chamber(), 0, "the current chamber lit")
	check(_until_click(), "control: a click")
	check(widget.is_turning(), "§8яу.53 the circle turns on the click")
	check_eq(widget.highlighted_chamber(), 1, "to the new current")
	check(_controller.wheel_share() > 0.9, "the ring full after the click: %.2f" % _controller.wheel_share())
	return true
