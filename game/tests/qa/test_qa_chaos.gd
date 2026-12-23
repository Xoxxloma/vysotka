## Acceptance: chaos. Random presses of every fight action on the real scene,
## a minute of game time per seed, with the hero healed so the minute is spent
## fighting. Every few seconds the room is helped along (what is alive is killed)
## and a cleared room is left through a door, so rooms, waves, loot and the
## install screen all come up. Every tick the run is checked for states that
## must never happen; script and engine errors are caught by the gate's log scan.
extends "res://tests/qa/qa_base.gd"

const GAME_SECONDS := 60.0
## A run in which hit-stops pile up must still end: at most this many ticks.
const TICK_LIMIT := 9000
const ASSIST_EVERY := 8.0
const PRESS_CHANCE: Dictionary[StringName, float] = {
	&"move_left": 0.08, &"move_right": 0.08, &"move_up": 0.08, &"move_down": 0.08,
	&"punch": 0.2, &"grab": 0.06, &"dash": 0.04, &"drum_fire": 0.05,
	&"drum_click": 0.03, &"drum_spin": 0.03, &"interact": 0.08,
}
const MAX_REPORTED := 12
const NOTE_READER := preload("res://ui/note_reader.gd")
## The overlay's registry of the screens the run's offers open (each named by its offer's kind).
const SCREENS := preload("res://ui/screens.gd")
## Rules 8ч.1: a note's window takes no closing key before 0.3 s.
const NOTE_LOCK_SEC := 0.3
## Presses of its key before a window that stays up is a problem, and frames after each for the world to go on.
const SHUT_PRESSES := 4
const SHUT_FRAMES := 4

var _problems: PackedStringArray = []
var _slow_ticks: int = 0
## Ticks in a row the drum's live flag has disagreed with the room.
var _drum_wrong_ticks: int = 0
## The windows over the room the chaos opened and shut, by name: how many times.
var _windows: Dictionary[StringName, int] = {}


func _problem(text: String) -> void:
	if _problems.size() < MAX_REPORTED and not _problems.has(text):
		_problems.append(text)


func _chaos(run_seed: int, knobs: Dictionary) -> Dictionary:
	_problems = PackedStringArray()
	_slow_ticks = 0
	_drum_wrong_ticks = 0
	_windows = {}
	await start_main(run_seed, knobs)
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed
	var next_assist := ASSIST_EVERY
	var ticks := 0
	var rooms := 1
	var installs := 0
	var start_fired := fired.size()
	while clock.now < GAME_SECONDS and ticks < TICK_LIMIT:
		player.health.heal(1000.0)
		match director.state:
			RunDirector.State.FIGHT, RunDirector.State.CLEARED:
				_press_randomly(rng)
				if ticks % 20 == 0:
					aim(Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)))
			RunDirector.State.INSTALL:
				release_all()
				installs += 1
				_install_randomly(rng)
			_:
				break
		if clock.now >= next_assist:
			next_assist = clock.now + ASSIST_EVERY
			rooms += await _assist(rng)
		await physics_frames(1)
		ticks += 1
		if not await _shut_window():
			_check_invariants()
	release_all()
	var summary := {
		"ticks": ticks, "game_seconds": clock.now, "rooms": rooms, "shots": fired.size() - start_fired,
		"swings": swings.size(), "installs": installs, "kills": deaths.size(),
		"problems": _problems.duplicate(), "windows": _windows.duplicate(),
	}
	# Back to rest: no frozen time, no paused tree once the presses stop.
	await game_seconds(0.5)
	if Engine.time_scale < 0.999:
		_problem("time is still slowed half a second after the last press")
	# The rewards taken (§8а.9) stay on the knobs till a new run (source tier_rewards): not into the next test.
	Tuning.remove_modifiers(TierRewards.SOURCE)
	await finish()
	return summary


## The install screen's answer at random: a chamber (scrap when it is refused), scrap, or leave.
func _install_randomly(rng: RandomNumberGenerator) -> void:
	match rng.randi_range(0, 2):
		0:
			if not director.install(rng.randi_range(0, 5)):
				director.scrap()
		1:
			director.scrap()
		_:
			director.leave()


## The room helped along: in a fight most of what is alive is killed; a cleared room is left through an open door
## at random. 1 when a door was walked through, else 0.
func _assist(rng: RandomNumberGenerator) -> int:
	if director.state == RunDirector.State.FIGHT:
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and (enemy as Enemy).is_active() and rng.randf() < 0.7:
				kill(enemy)
		return 0
	if director.state != RunDirector.State.CLEARED:
		return 0
	release_all()
	# A dash pressed by the chaos just before still runs: let it end first.
	# Its own limit: a state that never ends fails the test instead of hanging the gate.
	var cap := clock.now + 10.0
	while player.is_dashing() and clock.now < cap:
		await physics_frames(1)
	await physics_frames(2)
	var kinds: Array[StringName] = []
	for door in arena.get_doors():
		if door.is_open():
			kinds.append(door.kind)
	if not kinds.is_empty() and await walk_through(kinds[rng.randi_range(0, kinds.size() - 1)]):
		return 1
	return 0


## A window over the room that a press of the chaos opened (E on a note, a resident, a rest's offer): the tree stands
## while the run fights or is cleared. Shut as a player shuts it - the keys let go, then its key as a key of the
## keyboard (the windows take key events; the chaos holds actions, which never close one): E on a note once its 0.3 s
## are up (rules 8ч.1: E, Esc or A, not before 0.3 s), Esc on the others (8ш.2 «Уйти», 8л.13 and 8м.3 no swap, 8л.5).
## True when one was up; one still up after SHUT_PRESSES presses is a problem.
func _shut_window() -> bool:
	var state := director.state
	if not tree.paused or (state != RunDirector.State.FIGHT and state != RunDirector.State.CLEARED):
		return false
	release_all()
	var shown := _window_up()
	_windows[shown] = (_windows[shown] if _windows.has(shown) else 0) + 1
	await physics_frames(ceili(NOTE_LOCK_SEC / TICK) + 1)
	for _press in SHUT_PRESSES:
		await press_key(KEY_E if shown == &"note" else KEY_ESCAPE)
		await physics_frames(SHUT_FRAMES)
		if not tree.paused:
			return true
	_problem("%s t=%.1f: the %s stays open after %d presses" % [room_label(), clock.now, shown, SHUT_PRESSES])
	return true


## Which window stands over the room (RunOverlay's, or the pause menu); &"something" when none of them.
func _window_up() -> StringName:
	var open: Dictionary[StringName, bool] = {
		&"note": (overlay.note_reader as NOTE_READER).is_open(),
		&"resident's deals": overlay.event_choice.is_open(),
		&"rest's choice": overlay.rest_choice.is_open(),
		&"swap": overlay.swap_screen.is_open(),
		&"shop of the three": overlay.perk_shop.is_open(),
		&"pause menu": PauseOverlay.is_menu_open(tree),
	}
	for kind: StringName in SCREENS.TABLE:
		open[kind] = overlay.screen(kind).is_open()
	for window: StringName in open:
		if open[window]:
			return window
	return &"something"


func _press_randomly(rng: RandomNumberGenerator) -> void:
	for action: StringName in PRESS_CHANCE:
		if Input.is_action_pressed(action):
			if rng.randf() < 0.35:
				release(action)
		elif rng.randf() < PRESS_CHANCE[action]:
			hold(action)


## When the hero was last carried by a dash or a push (rules 2.13).
var _carried_at: float = -INF


func _check_invariants() -> void:
	var state := director.state
	var where := "%s t=%.1f" % [room_label(), clock.now]
	if state != RunDirector.State.FIGHT and state != RunDirector.State.CLEARED \
			and state != RunDirector.State.INSTALL and state != RunDirector.State.VICTORY:
		_problem("%s: the run is in state %s" % [where, RunDirector.State.find_key(state)])
	if tree.paused != (state == RunDirector.State.INSTALL):
		_problem("%s: the tree is %s in state %s" % [where, "paused" if tree.paused else "running", RunDirector.State.find_key(state)])
	# The run director sets the drum's flag once a tick, before the drum reads its
	# keys: an enemy killed later in the tick leaves it stale to the end of the tick.
	# That is no fault (test_qa_joints shows F does not fire on it); two ticks are.
	var fighting := state == RunDirector.State.FIGHT and waves.alive_count() > 0
	if drum.combat_active != fighting and state != RunDirector.State.INSTALL:
		_drum_wrong_ticks += 1
		if _drum_wrong_ticks >= 2:
			_problem("%s: the drum is %s with %d enemies in state %s for two ticks running" % [where, "live" if drum.combat_active else "asleep", waves.alive_count(), RunDirector.State.find_key(state)])
	else:
		_drum_wrong_ticks = 0
	# Bodies stay in the room, nobody alive stands in the shaft.
	var bounds := arena.get_bounds().grow(0.6)
	var at := player.global_position
	if not at.is_finite() or not bounds.has_point(Vector2(at.x, at.z)):
		_problem("%s: the hero is out of the room at %s" % [where, at])
	# Rules 2.13: a dash or a push may carry him over a pit (he falls and is put back if it ends there);
	# walking, he never is. Q-14 (fixed): two ticks after the carrying ends at most.
	var carried := player.is_dashing() or flat(player.velocity).length() > RULES[&"player/speed"] + 0.5
	if carried:
		_carried_at = clock.now
	if arena.shaft_at(at) and not carried and clock.now - _carried_at > 2.0 * TICK + 0.001:
		_problem("%s: the hero stands over the shaft" % where)
	for node in waves.get_enemies():
		var enemy := node as Enemy
		if enemy == null or not is_instance_valid(enemy) or enemy.health.is_dead():
			continue
		var p := enemy.global_position
		if not p.is_finite() or not bounds.has_point(Vector2(p.x, p.z)):
			_problem("%s: a %s is out of the room at %s" % [where, enemy.role, p])
		if arena.shaft_at(p) and enemy.knockback_velocity().length() < 0.5:
			_problem("%s: a live %s stands over the shaft" % [where, enemy.role])
	# Numbers that have a range.
	if player.health.hp < 0.0 or player.health.hp > player.health.max_hp + 0.001:
		_problem("%s: the hero has %.1f health" % [where, player.health.hp])
	var psychosis := drum.psychosis_total()
	if psychosis < -0.001 or psychosis > 100.001:
		_problem("%s: psychosis is %.1f" % [where, psychosis])
	if drum.psychosis_accumulated() > 100.0 - drum.psychosis_base() + 0.001:
		_problem("%s: accumulated psychosis %.1f is over 100 - base" % [where, drum.psychosis_accumulated()])
	if drum.cooldown_left() < 0.0 or drum.cooldown_left() > RULES[&"drum/cooldown"] + 0.001:
		_problem("%s: the drum cooldown is %.2f" % [where, drum.cooldown_left()])
	if Engine.time_scale < 0.999:
		_slow_ticks += 1
		if _slow_ticks > 60:
			_problem("%s: time has been slowed for a second of frames" % where)
	else:
		_slow_ticks = 0


func _report(label: String, summary: Dictionary, with_drum: bool = true) -> void:
	print("chaos %s: %d ticks, %.0f s, rooms %d, punches %d, shots %d, installs %d, kills %d" % [
		label, summary["ticks"], summary["game_seconds"], summary["rooms"], summary["swings"],
		summary["shots"], summary["installs"], summary["kills"],
	])
	if not (summary["windows"] as Dictionary).is_empty():
		print("chaos %s: windows shut %s" % [label, summary["windows"]])
	for problem: String in summary["problems"]:
		failures.append("chaos %s: %s" % [label, problem])
	check(summary["problems"].is_empty(), "chaos %s: no state that must never happen" % label)
	check(summary["game_seconds"] >= GAME_SECONDS - 1.0 or summary["ticks"] >= TICK_LIMIT, "chaos %s: the minute was played" % label)
	check(summary["swings"] > 20, "chaos %s: the keys reached the game" % label)
	check((summary["shots"] > 0) == with_drum, "chaos %s: the drum fired %s" % [label, "now and then" if with_drum else "never (switched off)"])


func test_chaos_loop() -> bool:
	_report("seed 21 the loop", await _chaos(21, {&"loot/module_chance": 1.0}))
	return true


func test_chaos_high_psychosis() -> bool:
	var knobs := {&"psychosis/start_accumulated": 70.0, &"loot/module_chance": 1.0}
	_report("seed 23 psychosis 70", await _chaos(23, knobs))
	return true


func test_chaos_without_the_drum() -> bool:
	_report("seed 24 no drum", await _chaos(24, {&"drum/enabled": 0.0}), false)
	return true
