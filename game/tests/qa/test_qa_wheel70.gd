## Acceptance, task 70.3 (rules design.md §8яу.50-51 as replaced 17.12; `[АВТОР]` 17.12: «условие прокрутки барабана не
## более 3-х срабатываний за раз»; «нельзя иметь менее 2-х а лучше 3-х активных камор»), in a real room of
## res://main.tscn with the real keys (F - drum_fire), the wheel on (`drum/wheel` 1):
##   - three firing chambers: F fires the current at most `drum/wheel_shots_per_stand` 3 times a stand; the 3rd
##     shot clicks the drum on at once - an ordinary click (its ratchet sound), to the next firing chamber;
##   - fewer than `drum/wheel_min_active` 3 firing chambers: the wheel stops on every chamber in turn, the empty and
##     the passive too; F on such a stand fires nothing - a dry click, «ОСЕЧКА», F's charge spent, the hammer stays;
##     it is not counted among the three.
## The wait between the wheel's own clicks is not the subject here (test_qa_wheel66): `drum/wheel_min`/`_max` 1.5 s.
extends "res://tests/qa/qa_base.gd"

const LOOP := {
	&"drum/preset": 7.0, &"run/rewards": 1.0, &"run/structure": 1.0, &"grab/enabled": 0.0, &"drum/wheel": 1.0,
	&"psychosis/bonus_max": 0.0, &"drum/cooldown": 0.4,
	&"creep/damage": 0.0, &"creep/hp": 100000.0, &"env/count_max": 0.0, &"player/max_hp": 100000.0,
	&"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0,
}
## 70.3: 3 shots a stand; 3 firing chambers at least, else every chamber a stand.
const SHOTS := 3
const MIN_ACTIVE := 3
const SHORT_WAIT := 1.5
## The loop's rewards' drum: the wave in chamber 0 (§8b.2).
const FIRING_1 := &"chain"
const FIRING_2 := &"arson"
const PASSIVE := &"kinetic"

var _clicks: Array[Dictionary] = []


func _on_click(click: Dictionary) -> void:
	if not click.get("settled", false):
		var row := click.duplicate()
		row["t"] = clock.now
		_clicks.append(row)


func _setup(run_seed: int, ids: Dictionary, wait: float) -> void:
	_clicks.clear()
	await start_main(run_seed, LOOP.merged({&"drum/wheel_min": wait, &"drum/wheel_max": wait}, true))
	no_hit_stop()
	await stage()
	var spot := arena.to_global(Vector3.ZERO)
	for x in range(0, 8):
		var at := arena.to_global(Vector3(float(x) * 0.5, 0.0, 0.0))
		if not player.body_blocked_at(at):
			spot = at
			break
	place_player(spot)
	aim(Vector3.RIGHT)
	for way: Vector3 in [Vector3.LEFT, Vector3.BACK]:
		spawn(&"creep", spot + way * 7.0)
	for chamber: int in ids:
		drum.install(chamber, ids[chamber])
	drum.wheel_clicked.connect(_on_click)
	await physics_frames(3)


func _done() -> void:
	if drum != null and is_instance_valid(drum) and drum.wheel_clicked.is_connected(_on_click):
		drum.wheel_clicked.disconnect(_on_click)
	release_all()
	await finish()


func _skips() -> int:
	var audio := main.get_node_or_null(^"AudioDirector")
	return int(audio.call(&"play_count", &"drum_skip")) if audio != null else -1


func _until_ready(most: float = 2.0) -> void:
	var until := clock.now + most
	while not drum.is_ready() and clock.now < until:
		await physics_frames(1)


func _firing_count() -> int:
	var count := 0
	for chamber in drum.drum.chamber_count():
		var id := drum.drum.module_at(chamber)
		count += 1 if id != ModuleDb.NONE and id != &"" and not ModuleDb.is_passive(id) else 0
	return count


func test_three_shots_a_stand_then_the_click() -> bool:
	# Long waits (30 s): no click of the wheel's own while F fires.
	await _setup(70301, {1: FIRING_1, 3: FIRING_2}, 30.0)
	check_eq(_firing_count(), MIN_ACTIVE, "control: three firing chambers (the wave, «%s», «%s»)" % [FIRING_1, FIRING_2])
	check(drum.wheel_holds(), "control: the wheel holds")
	await _until_ready()
	var at: int = drum.drum.hammer
	var skips := _skips()
	var clicks := _clicks.size()
	var shots_from := fired.size()
	for shot in SHOTS:
		await _until_ready()
		check_eq(_clicks.size(), clicks, "70.3 no click before the 3rd shot (shot %d)" % (shot + 1))
		check_eq(int(drum.drum.hammer), at, "70.3 the hammer stays through the shots (shot %d)" % (shot + 1))
		await tap(&"drum_fire")
		await physics_frames(2)
	var shots := fired.slice(shots_from)
	var modules := 0
	for entry: Dictionary in shots:
		modules += 1 if entry.get("module", &"") == drum.drum.module_at(at) else 0
	check_eq(modules, SHOTS, "control: F fired the current chamber 3 times: %s" % [shots])
	check_eq(_clicks.size(), clicks + 1, "70.3 the 3rd shot clicks the drum on at once")
	if _clicks.size() > clicks:
		var click := _clicks[clicks]
		check_eq(int(click.get("from", -1)), at, "70.3 the click from the current chamber")
		var to := int(click.get("to", -1))
		check(to != at and to >= 0 and not ModuleDb.is_passive(drum.drum.module_at(to)) and drum.drum.module_at(to) != ModuleDb.NONE,
			"70.3 three firing: the click to the next firing chamber (%d -> %d «%s»)" % [at, to, drum.drum.module_at(to)])
		check(_skips() > skips, "70.3 an ordinary click: the ratchet's sound")
	# The next stand: three more.
	var next_at: int = drum.drum.hammer
	clicks = _clicks.size()
	for shot in SHOTS - 1:
		await _until_ready()
		await tap(&"drum_fire")
		await physics_frames(2)
	check_eq(_clicks.size(), clicks, "70.3 a new stand counts anew: 2 shots, no click")
	check_eq(int(drum.drum.hammer), next_at, "70.3 the hammer on the new stand")
	await _done()
	return true


func test_under_three_firing_every_chamber_is_a_stand() -> bool:
	# The wave (0) and «Цепь» (1) fire, «Кинетик» (2) passive, the rest empty: two firing.
	await _setup(70302, {1: FIRING_1, 2: PASSIVE}, SHORT_WAIT)
	check_eq(_firing_count(), 2, "control: two firing chambers")
	var count: int = drum.drum.chamber_count()
	# Its own clicks for a full turn of the drum and more.
	var until := clock.now + SHORT_WAIT * (count + 2) + 3.0
	while _clicks.size() < count + 1 and clock.now < until:
		await physics_frames(1)
	var stands: Array[int] = []
	for click in _clicks:
		stands.append(int(click.get("to", -1)))
	check(_clicks.size() >= count, "control: %d clicks of its own" % _clicks.size())
	for index in range(1, stands.size()):
		check_eq(stands[index], (stands[index - 1] + 1) % count, "70.3 under 3 firing: every chamber in turn %s" % [stands])
	# F on an empty or a passive stand: a dry click, nothing fired, F's charge spent, the hammer stays.
	var empty_seen := false
	until = clock.now + SHORT_WAIT * (count + 2) + 3.0
	while not empty_seen and clock.now < until:
		await physics_frames(1)
		var id := drum.drum.module_at(drum.drum.hammer)
		if (id == ModuleDb.NONE or id == &"" or ModuleDb.is_passive(id)) and drum.is_ready() and drum.wheel.left > 0.5:
			empty_seen = true
			var at: int = drum.drum.hammer
			var from := fired.size()
			var caption_from := captions.size()
			await tap(&"drum_fire")
			await physics_frames(2)
			check_eq(int(drum.drum.hammer), at, "70.3 an empty stand: the hammer stays")
			check(not drum.is_ready(), "70.3 an empty stand: F's charge spent")
			check(has_caption("ОСЕЧКА", &"", caption_from), "70.3 an empty stand: a dry click «ОСЕЧКА» %s" % [captions.slice(caption_from)])
			var fired_module := false
			for entry: Dictionary in fired.slice(from):
				fired_module = fired_module or entry.get("outcome", &"") == Drum.OUT_MODULE
			check(not fired_module, "70.3 an empty stand: no module fired %s" % [fired.slice(from)])
	check(empty_seen, "control: an empty stand with F ready")
	await _done()
	return true
