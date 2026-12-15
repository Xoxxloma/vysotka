## Task 64.3 (the author on build task-60: «q выстреливает случайной каморой но
## барабан ВСЕГДА ВОЗВРАЩАЕТСЯ НА ТУ КАМОРУ НА КОТОРОЙ ОН БЫЛ … вставать должна та
## которая после выстрела»). Rules §8яу.12: after Q the hammer stands past the
## chamber that fired (the empty ones skipped, §8б.9), «дальше: …» names the
## chamber the strike (ПКМ) fires next. Checked on the loop's rewards' drum as the
## run lays it: the drum's hammer, the HUD circle (its chamber at twelve, the halo,
## «дальше»), the drum on the forearm, and the strike after Q.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const SOURCE := &"test_q_hammer64"
## Four loaded chambers of six: the wave (0) and these in 1-3; 4 and 5 empty.
const LOADED: Array[StringName] = [&"lunge", &"stun", &"chain"]

var _player: Player
var _controller: DrumController
var _fired: Array[Dictionary] = []


func cleanup() -> void:
	super.cleanup()
	if Events.drum_fired.is_connected(_on_fired):
		Events.drum_fired.disconnect(_on_fired)
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	DrumController.numbers_of = -99


func _on_fired(result: Dictionary) -> void:
	_fired.append(result)


func _stage(seed_value: int, loaded: Array[StringName] = LOADED) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", float(DrumPresets.LOOP))
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/structure", Tuning.Op.SET, 1.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var holder := Node.new()
	add_node(holder)
	_controller = Stage.add_drum(holder, _player).drum
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_controller.setup(rng)
	_controller.combat_active = true
	for i in loaded.size():
		_controller.install(i + 1, loaded[i])
	_fired.clear()
	if not Events.drum_fired.is_connected(_on_fired):
		Events.drum_fired.connect(_on_fired)


func _widget() -> DrumWidget:
	var widget := DrumWidget.new()
	widget.size = Vector2(300.0, 340.0)
	widget.bind(_controller)
	add_node(widget)
	return widget


## The chamber the HUD circle shows at twelve o'clock.
func _top(widget: DrumWidget) -> int:
	var top := -1
	var least := INF
	for chamber in widget.chamber_count():
		var y := widget.chamber_node(chamber).get_global_rect().get_center().y
		if y < least:
			least = y
			top = chamber
	return top


## The loaded chamber after `chamber` going round, the empty ones skipped (§8б.9).
func _past(chamber: int) -> int:
	var count := _controller.drum.chamber_count()
	for step in range(1, count + 1):
		var next := (chamber + step) % count
		if not _controller.drum.is_empty_chamber(next):
			return next
	return chamber


func test_after_q_the_hammer_and_the_drum_stand_past_the_chamber_that_fired() -> bool:
	_stage(6403)
	var widget := _widget()
	var arm := DrumArm.attach(_player, _controller)
	await frames(2)
	var count := _controller.drum.chamber_count()
	var moved := 0
	for press in 12:
		# The hammer put on each loaded chamber in turn before Q, as after strikes.
		var before: int = [0, 1, 2, 3][press % 4]
		_controller.drum.hammer = before
		Events.drum_changed.emit()
		_controller.advance(_controller.cooldown_left() + 0.01)
		_fired.clear()
		check(_controller.dry_click(), "control: Q acts, charged")
		var shot: Dictionary = _fired.back() if not _fired.is_empty() else {}
		check_eq(shot.get("via", &""), DrumController.VIA_Q, "control: the shot by Q")
		var drawn := int(shot.get("chamber", -1))
		var want := _past(drawn)
		var label := "press %d: the hammer on %d, Q fired %d" % [press, before, drawn]
		check_eq(_controller.drum.hammer, want, "§8яу.12 %s - the hammer past it on %d" % [label, want])
		if want != before:
			moved += 1
		# The spin on the circle and on the forearm: 0.5 s.
		await seconds(DrumTurn.SPIN_SEC + 0.15)
		check(not widget.is_turning() and not arm.is_turning(), "%s: the circle and the forearm stand" % label)
		check_eq(_top(widget), want, "§8яу.12 %s: the HUD circle has the chamber past it at twelve" % label)
		check_eq(widget.highlighted_chamber(), want, "§8яу.12 %s: the halo on it" % label)
		var def := ModuleDb.get_def(_controller.drum.module_at(want))
		check_eq(widget.next_text(), Strings.of(DrumWidget.NEXT_TEXT) % def.short, "§8яу.12 %s: «дальше» names it" % label)
		check_eq(posmod(roundi(arm.turned()), count), want, "§8яу.12 %s: the forearm's drum turned to it" % label)
		# ПКМ next: the strike fires the chamber «дальше» named.
		_controller.advance(_controller.cooldown_left() + 0.01)
		var strike := _controller.strike_shot()
		check_eq(int((_fired.back() as Dictionary).get("chamber", -1)), want, "§8яу.12 %s: the strike after it fires %d (%s)" % [label, want, strike.get("module", &"")])
	check(moved >= 6, "control: Q took the hammer off its chamber in most presses (%d of 12)" % moved)
	return true


## Task 64.3, the author's «окей делаем так» (§8яу.12): Q's spin lands on the chamber that
## fired - on the circle and on the forearm - it flashes (DrumTurn.Q_HOLD_SEC), then a
## click on to the hammer's chamber; the whole of it within the hero's hold
## drum/skip_lock 0.35 s. One loaded chamber: it lands on it and clicks round to it.
func test_q_lands_on_the_chamber_that_fired_then_clicks_on() -> bool:
	check(DrumTurn.Q_SEC <= Tuning.default_of(&"drum/skip_lock") + 0.0001, "64.3 the spin, the flash and the click within drum/skip_lock: %.2f s" % DrumTurn.Q_SEC)
	check(DrumTurn.Q_HOLD_SEC >= 0.12 and DrumTurn.Q_HOLD_SEC <= 0.2, "64.3 the flash about 0.15 s: %.2f" % DrumTurn.Q_HOLD_SEC)
	_stage(6431)
	var widget := _widget()
	var arm := DrumArm.attach(_player, _controller)
	await frames(2)
	var count := _controller.drum.chamber_count()
	var landed := 0
	for press in 8:
		_controller.drum.hammer = [0, 1, 2, 3][press % 4]
		Events.drum_changed.emit()
		_controller.advance(_controller.cooldown_left() + 0.01)
		_fired.clear()
		check(_controller.dry_click(), "control: Q acts")
		var drawn := int((_fired.back() as Dictionary).get("chamber", -1)) if not _fired.is_empty() else -1
		var want := _past(drawn)
		var label := "press %d: Q fired %d, the hammer on %d" % [press, drawn, want]
		await seconds(DrumTurn.Q_SPIN_SEC + DrumTurn.Q_HOLD_SEC * 0.5)
		check_eq(_top(widget), drawn, "64.3 %s - the circle stands on the one that fired" % label)
		check_eq(widget.glowing_chamber(), drawn, "64.3 %s - it flashes" % label)
		check_eq(posmod(roundi(arm.turned()), count), drawn, "64.3 %s - the forearm's drum on it" % label)
		check_eq(arm.flashing_chamber(), drawn, "64.3 %s - lit on the forearm" % label)
		if drawn != want:
			landed += 1
		await seconds(DrumTurn.Q_HOLD_SEC * 0.5 + DrumTurn.Q_CLICK_SEC + 0.05)
		check(not widget.is_turning() and not arm.is_turning(), "%s: the click done within the hold (%.2f s)" % [label, DrumTurn.Q_SEC])
		check_eq(_top(widget), want, "64.3 %s - then the click on to the hammer's" % label)
		check_eq(posmod(roundi(arm.turned()), count), want, "64.3 %s - the forearm's too" % label)
		check_eq(arm.flashing_chamber(), -1, "the flash out after the click")
	check(landed >= 4, "control: most presses landed off the hammer's chamber (%d of 8)" % landed)
	return true


func test_q_with_one_loaded_chamber_lands_and_clicks_round_to_it() -> bool:
	_stage(6432, [] as Array[StringName])
	var widget := _widget()
	await frames(2)
	var before := widget.turned()
	_controller.advance(_controller.cooldown_left() + 0.01)
	check(_controller.dry_click(), "control: Q acts")
	await seconds(DrumTurn.Q_SPIN_SEC + DrumTurn.Q_HOLD_SEC * 0.5)
	check_eq(_top(widget), 0, "64.3 one loaded: the circle lands on the wave")
	check_eq(widget.glowing_chamber(), 0, "64.3 it flashes")
	var landed := widget.turned()
	await seconds(DrumTurn.Q_HOLD_SEC * 0.5 + DrumTurn.Q_CLICK_SEC + 0.05)
	check_eq(_top(widget), 0, "64.3 the click round to it again (the hammer on it)")
	check(widget.turned() > landed + 0.5, "64.3 the click seen: it turned on after the flash (%.1f -> %.1f chambers)" % [landed, widget.turned()])
	check(landed - before >= float(_controller.drum.chamber_count()) - 0.01, "the spin a whole turn at least: %.1f" % (landed - before))
	return true
