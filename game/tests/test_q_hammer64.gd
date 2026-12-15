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


func _stage(seed_value: int) -> void:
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
	for i in LOADED.size():
		_controller.install(i + 1, LOADED[i])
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
