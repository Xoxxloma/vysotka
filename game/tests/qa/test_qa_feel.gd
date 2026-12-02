## Acceptance, rules section 11: the hit-stop. A punch, the third punch, a hit by
## a thrown enemy, a drum shot, a glitch and an enemy's death slow time for a
## moment; how long is the `feel/*_stop` number of the Numbers table. Look and
## sound are for a human.
##
## Time here is measured in frames of the engine: the gate runs it at a fixed 60
## frames a second, so a frame is 1/60 s of real time while game time (the sum
## of physics steps) slows down during a hit-stop.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 2.0)
const FRAME := 1.0 / 60.0
## A hit-stop is measured to within two frames.
const FRAME_SLACK := 2.0 * FRAME

var feel: FeelDirector
var watch: SlowWatch
## The longest hit-stop the game asked for at any feel event since the last reset.
var asked: float = 0.0


## Counts the frames in which time is slowed, and how slow it gets. Runs before
## everything else in a frame and through a pause.
class SlowWatch:
	extends Node

	var frames_slowed: int = 0
	var lowest_scale: float = 1.0
	## Game time (physics steps) that passed while time was slowed.
	var game_slowed: float = 0.0

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		process_priority = -1000

	func reset() -> void:
		frames_slowed = 0
		lowest_scale = 1.0
		game_slowed = 0.0

	func _process(_delta: float) -> void:
		if Engine.time_scale < 0.999:
			frames_slowed += 1
			lowest_scale = minf(lowest_scale, Engine.time_scale)

	func _physics_process(delta: float) -> void:
		if Engine.time_scale < 0.999:
			game_slowed += delta


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, knobs)
	await stage()
	feel = main.get_node(^"FeelDirector") as FeelDirector
	watch = SlowWatch.new()
	add_node(watch)
	# The game's own handlers were connected first: by the time these run, the
	# hit-stop of the event has been asked for.
	for sig: Signal in [Events.enemy_hit, Events.enemy_died, Events.throw_hit, Events.drum_fired, Events.player_hit]:
		sig.connect(_on_feel_event)
	place_player(HERO)
	aim(Vector3.RIGHT)
	await frames(3)


func _teardown() -> void:
	for sig: Signal in [Events.enemy_hit, Events.enemy_died, Events.throw_hit, Events.drum_fired, Events.player_hit]:
		if sig.is_connected(_on_feel_event):
			sig.disconnect(_on_feel_event)
	await finish()


func _on_feel_event(_a: Variant = null, _b: Variant = null) -> void:
	asked = maxf(asked, feel.hit_stop_left())


## Runs `job`, then lets the frames go until time runs normally again. Returns
## {asked, seconds, lowest, game}: the hit-stop asked for, how long time was
## slowed in real seconds, the lowest time scale, and the game time that passed
## while it was slowed.
func _measure(job: Callable) -> Dictionary:
	await frames(2)
	asked = 0.0
	watch.reset()
	await job.call()
	var quiet := 0
	var guard := 0
	while quiet < 3 and guard < 120:
		await frames(1)
		guard += 1
		quiet = quiet + 1 if Engine.time_scale >= 0.999 else 0
	return {
		"asked": asked, "seconds": watch.frames_slowed * FRAME,
		"lowest": watch.lowest_scale, "game": watch.game_slowed,
	}


## The hit-stop of `what` lasts `seconds` (a key of the Numbers table) and slows time.
func _check_stop(stop: Dictionary, key: StringName, what: String) -> void:
	# Rules 8g.15 changed the punch's and the finisher's: rule() holds the old one
	# while the game's default is still it.
	var wanted: float = rule(key)
	check_near(stop["asked"], wanted, "§11 %s asks for a hit-stop of %s = %s s" % [what, key, wanted], 0.001)
	check_near(stop["seconds"], wanted, "§11 %s: time is slowed for %s s (%.3f s measured)" % [what, wanted, stop["seconds"]], FRAME_SLACK)
	check(stop["lowest"] < 0.5, "§11 %s: time really slows down (time scale %.2f)" % [what, stop["lowest"]])


func _punch() -> void:
	await tap(&"punch")
	await physics_frames(4)


func test_punches_throws_and_deaths_stop_time_for_their_numbers() -> bool:
	await _setup(2501, {&"creep/hp": 500.0})
	var bag := spawn(&"creep", HERO + Vector3(1.5, 0.0, 0.0))
	await frames(2)
	var first := await _measure(_punch)
	check_eq(hits_on(bag).size(), 1, "control: the first punch landed")
	_check_stop(first, &"feel/punch_stop", "a punch")
	check(first["game"] <= first["seconds"] * 0.5, "§11 a punch: game time almost stands while time is slowed (%.3f s of game time in %.3f s)" % [first["game"], first["seconds"]])
	await game_seconds(0.3)
	await _punch()
	await game_seconds(0.3)
	var third := await _measure(_punch)
	check_eq(hits_on(bag).size(), 3, "control: three punches landed")
	_check_stop(third, &"feel/finisher_stop", "the third punch")
	check(third["seconds"] > first["seconds"], "§11 the third punch stops time longer than the first: %.3f > %.3f s" % [third["seconds"], first["seconds"]])
	await _teardown()
	# A thrown enemy flies into another one.
	await _setup(2502, {&"creep/hp": 500.0})
	var thrown := spawn(&"creep", HERO + Vector3(1.5, 0.0, 0.0))
	var victim := spawn(&"creep", HERO + Vector3(4.0, 0.0, 0.0))
	await frames(2)
	await tap(&"grab")
	await physics_frames(1)
	check(thrown.is_held(), "control: grabbed")
	var throw := await _measure(func() -> void:
		await tap(&"grab")
		while thrown.is_thrown():
			await frames(1))
	check(throw_hits.has(victim), "control: the thrown creep flew into the other")
	_check_stop(throw, &"feel/throw_hit_stop", "a hit by a thrown enemy")
	await _teardown()
	# An enemy dies.
	await _setup(2503)
	var weak := spawn(&"creep", HERO + Vector3(1.5, 0.0, 0.0))
	spawn(&"creep", Vector3(10.0, 0.0, 5.0))
	await frames(2)
	weak.health.apply_hit(HitInfo.make(25.0, HitInfo.KIND_AREA))
	var death := await _measure(_punch)
	check(not is_instance_valid(weak) or weak.health.is_dead(), "control: the punch killed")
	_check_stop(death, &"feel/kill_stop", "an enemy's death")
	await _teardown()
	return true


func _strike() -> void:
	await tap(&"grab")
	await game_seconds(0.4)


## Rules 8g.15 (task 12, 78ea5df): a strong blow stops time for 100 ms
## (`feel/finisher_stop`) - the third punch (above), the strong strike (RMB) and the
## strike out of a dash. Till the game's default holds the number of 8g, PENDING.
func test_the_strong_strike_and_the_dash_strike_stop_time_for_100_ms() -> bool:
	await _setup(2505, {&"creep/hp": 500.0, &"grab/enabled": 0.0})
	if not holds_8g(&"feel/finisher_stop"):
		pending("rules 8g.15: the strong blows' hit-stop 0.10 (the old numbers still in the code)")
		await _teardown()
		return true
	# The strong strike: RMB with the grab off (rules 8c, R-47: outside preset 7 the
	# full strike, without the drum).
	var bag := spawn(&"creep", HERO + Vector3(1.5, 0.0, 0.0))
	await frames(2)
	var strike := await _measure(_strike)
	check_eq(hits_on(bag).size(), 1, "control: the strong strike landed")
	_check_stop(strike, &"feel/finisher_stop", "§8g.15 the strong strike")
	await _teardown()
	# The strike out of a dash: the standing dash (3.5 m) with LMB in it, the creep
	# 1.5 m past the dash's end. No psychosis bonus: the strike is 15 exactly.
	await _setup(2506, {&"creep/hp": 500.0, &"psychosis/bonus_max": 0.0})
	place_player(HERO - Vector3(3.5, 0.0, 0.0))
	var target := spawn(&"creep", HERO + Vector3(1.5, 0.0, 0.0))
	await frames(2)
	var dash_strike := await _measure(func() -> void:
		Input.action_press(&"dash")
		await physics_frames(2)
		Input.action_release(&"dash")
		await tap(&"punch")
		var until := clock.now + 1.0
		while clock.now < until and hits_on(target).is_empty():
			await physics_frames(1))
	var hits := hits_on(target)
	check(hits.size() == 1 and is_equal_approx(hits[0]["amount"], 15.0), "control: the strike out of the dash landed (15)")
	_check_stop(dash_strike, &"feel/finisher_stop", "§8g.15 the strike out of a dash")
	await _teardown()
	return true


func test_drum_shots_glitches_and_blows_on_the_hero_stop_time() -> bool:
	await _setup(2504, {&"drum/mode": 1.0})
	spawn(&"creep", Vector3(10.0, 0.0, 5.0))
	await frames(2)
	# The stimulator at full health: a module goes off and hurts nobody.
	drum.drum.hammer = 4
	var shot := await _measure(func() -> void: await tap(&"drum_fire"))
	check(not fired.is_empty() and fired[fired.size() - 1]["module"] == &"stim", "control: the stimulator went off")
	_check_stop(shot, &"feel/drum_stop", "a drum shot")
	# A glitch: rules 11 name it among the hit-stops; the table gives no number of its own.
	drum.advance(drum.cooldown_left() + 0.001)
	drum.drum.load_glitch()
	drum.drum.hammer = Drum.BLACK
	var glitch := await _measure(func() -> void: await tap(&"drum_fire"))
	check_eq(fired[fired.size() - 1]["outcome"], Drum.OUT_GLITCH, "control: the glitch went off")
	check(glitch["seconds"] > 0.0 and glitch["lowest"] < 0.5, "§11 a glitch stops time too (%.3f s)" % glitch["seconds"])
	# A misfire is only heard: the hit-stop is for a module that went off.
	drum.advance(drum.cooldown_left() + 0.001)
	drum.drum.hammer = 1
	var misfire := await _measure(func() -> void: await tap(&"drum_fire"))
	check_eq(fired[fired.size() - 1]["outcome"], Drum.OUT_MISFIRE, "control: an empty chamber misfired")
	check_near(misfire["seconds"], 0.0, "§11 a misfire does not stop time")
	# A blow on the hero (Numbers: feel/player_hit_stop).
	await game_seconds(1.0)
	var blow := await _measure(func() -> void: player.hurtbox.take_hit(HitInfo.make(8.0, HitInfo.KIND_CONTACT)))
	_check_stop(blow, &"feel/player_hit_stop", "a blow on the hero")
	await _teardown()
	return true
