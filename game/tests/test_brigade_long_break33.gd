## Rules §8яц.1 (task 59, in place of task 33.3's long break; the author: «от 2 до 5
## атак потом перегрев»; on the critic's options «2 / 3 / 4 по фазе, в „досрочно“
## +1»): the Brigade's overheat t2boss/overheat_sec 2.5 s after N formations - N 2 /
## 3 / 4 by the phase, +1 while «досрочно» runs; a torn formation counts; the phase
## changed in the count - the new N, the formations done kept; after it the count
## from nought. In it: the chain slack, no billet at a far hero, no Stakhanovites,
## t2boss/overheat_takes ×1.25 taken; the breaks between the others the phase's own;
## the long break and its draw gone. Seen: the steam and the sag, the wake.
extends TestCase

const SOURCE := &"test_brigade_long_break33"
const OVERHEAT := 2.5
const TICK := 1.0 / 60.0

var _hero: Node3D


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A Brigade alone (the 22 x 16 arena round it), the hero a point at `at`; its
## formations quick (the line one pass, the pace ×2) - its breaks are watched.
func _brigade(at: Vector3) -> Brigade:
	_knob(&"t2boss/line_passes", 1.0)
	_knob(&"t2boss/speed", 6.0)
	_hero = Node3D.new()
	add_node(_hero)
	_hero.position = at
	var brigade := (load(Brigade.SCENE) as PackedScene).instantiate() as Brigade
	brigade.target = _hero
	add_node(brigade)
	brigade.seed_rng(33)
	return brigade


func _until(what: Callable, most: float) -> bool:
	var left := most
	while left > 0.0:
		if what.call():
			return true
		await physics_frames(1)
		left -= TICK
	return what.call()


## The counter alone (the Brigade held): N by the phase, +1 in «досрочно», the
## phase changed in the count, the count from nought after it. Red on f9a63fd2:
## a long break 1.5 s after a drawn 2-3, the same in every phase.
func test_the_count_by_phase_and_rush() -> bool:
	var brigade := _brigade(Vector3(6.0, 0.0, 2.0))
	brigade.held = true
	var heat: Node = brigade.overheat
	check(heat != null, "§8яц.1 the Brigade's overheat counter")
	if heat == null:
		return true
	check(Tuning.has_key(&"t2boss/overheat_sec") and is_equal_approx(Tuning.default_of(&"t2boss/overheat_sec"), OVERHEAT), "§8яц.1 t2boss/overheat_sec 2.5, known from its coming in")
	for phase: int in [1, 2, 3]:
		brigade.phase = phase
		var n := phase + 1
		check_eq(int(heat.call(&"need")), n, "§8яц.1 phase %d: %d formations" % [phase, n])
		for index in n - 1:
			check_near(float(heat.call(&"after", 0.7)), 0.7, "phase %d formation %d: the phase's break" % [phase, index + 1])
		check_near(float(heat.call(&"after", 0.7)), OVERHEAT, "§8яц.1 phase %d: after the %d-th the overheat 2.5 s" % [phase, n])
		check(bool(heat.get(&"active")), "its overheat on")
		check_eq(int(heat.get(&"done")), 0, "§8яц.1 after it the count from nought")
		heat.set(&"active", false)
	# «Досрочно»: one more.
	brigade.phase = 1
	brigade.hurry = Brigade.RUSH
	check_eq(int(heat.call(&"need")), 3, "§8яц.1 in «досрочно» +1: phase 1 three")
	heat.call(&"after", 0.7)
	heat.call(&"after", 0.7)
	check(not bool(heat.get(&"active")), "two formations in «досрочно»: no overheat yet")
	# «Досрочно» over with two done: N 2 now - the overheat after this one.
	brigade.hurry = 1.0
	check_near(float(heat.call(&"after", 0.7)), OVERHEAT, "§8яц.1 done not fewer than N: the overheat after the formation now")
	heat.set(&"active", false)
	# The phase changed in the count: the new N, the done kept.
	brigade.phase = 1
	heat.call(&"after", 0.7)
	brigade.phase = 3
	check_eq(int(heat.get(&"done")), 1, "the done kept as the phase changes")
	for index in 2:
		check_near(float(heat.call(&"after", 0.5)), 0.5, "phase 3 now: formation %d of 4" % (index + 2))
	check_near(float(heat.call(&"after", 0.5)), OVERHEAT, "§8яц.1 the phase changed: phase 3's 4 with the one done before")
	brigade.queue_free()
	return true


## A live fight in phase 2: three formations, the overheat 2.5 s - the chain slack,
## no billet at the far hero, no Stakhanovites (the ordinary breaks call them),
## ×1.25 taken, the five sagging in steam till the wake; then the count again.
func test_the_overheat_in_a_fight() -> bool:
	var brigade := _brigade(Vector3(6.0, 0.0, 2.0))
	brigade.health.apply_hit(HitInfo.make(brigade.health.max_hp * 0.4, HitInfo.KIND_MELEE))
	check_eq(brigade.phase, 2, "control: phase 2")
	brigade.next_override = Brigade.Form.LINE
	var called: Array[int] = []
	brigade.call_in = func(count: int) -> void: called.append(count)
	var formations := [0]
	brigade.formation_started.connect(func(_form: int) -> void: formations[0] += 1)
	var began: Array[float] = []
	brigade.overheat_started.connect(func(seconds: float) -> void: began.append(seconds))
	var thrown: Array[int] = []
	brigade.threw.connect(func(_billet: BrigadeBillet) -> void: thrown.append(Engine.get_physics_frames()))
	check(await _until(func() -> bool: return not began.is_empty(), 40.0), "§8яц.1 an overheat in phase 2")
	if began.is_empty():
		brigade.queue_free()
		return true
	check_eq(int(formations[0]), 3, "§8яц.1 phase 2: after three formations")
	check_near(began[0], OVERHEAT, "§8яц.1 its seconds t2boss/overheat_sec")
	check(called.size() >= 1, "control: an ordinary break of phase 2 called Stakhanovites: %d" % called.size())
	var called_before := called.size()
	check_near(brigade.takes(brigade.workers[0]), 1.25, "§8яц.1 ×1.25 taken in it")
	check_near(brigade.takes(brigade.foreman()), 1.25, "the foreman too")
	_hero.global_position = Vector3(-10.0, 0.0, -7.0)
	thrown.clear()
	var frames := 0
	var biting := false
	var sagged := false
	var steamed := false
	var woke := true
	var look := brigade.workers[0].visual.get_node_or_null(^"Look") as BrigadeLook if brigade.workers[0].visual != null else null
	while brigade.form == Brigade.Form.BREAK and frames < 240:
		for chain in brigade.chains:
			biting = biting or chain.is_biting() or chain.moving
		if look != null and look.has_model():
			if not bool(brigade.overheat.call(&"waking")):
				sagged = sagged or look.is_sagging()
				steamed = steamed or look.heat() >= 0.99
			elif brigade.time_left() < 0.4:
				woke = woke and not look.is_sagging() and look.heat() <= 0.0
		await physics_frames(1)
		frames += 1
	check_near(float(frames) * TICK, OVERHEAT, "§8яц.1 it lasts 2.5 s", 3.0 * TICK)
	check(not biting, "§8яц.1 the chain slack all through it")
	check(thrown.is_empty(), "§8яц.1 no billet in it: %d" % thrown.size())
	check_eq(called.size(), called_before, "§8яц.1 no Stakhanovites in it")
	if look != null and look.has_model():
		check(sagged and steamed, "§8яц.1 in it they sag in dense steam: sagged %s, steam %s" % [sagged, steamed])
		check(woke, "§8яц.1 its last t2boss/overheat_wake 0.5 s: the steam cut, upright")
	check(not bool(brigade.overheat.get(&"active")), "it ended with the next formation")
	check_eq(int(brigade.overheat.get(&"done")), 0, "§8яц.1 the count from nought")
	check(await _until(func() -> bool: return int(brigade.overheat.get(&"done")) == 1, 15.0), "control: the next formation counted")
	if look != null and look.has_model():
		check(look.heat() > 0.0 and look.heat() < 1.0 and not look.is_sagging(), "§8яц.1 one done: some steam, upright: %.2f" % look.heat())
	var record: Dictionary = brigade.overheat.call(&"record")
	check_eq(int(record.get("count", 0)), 1, "§8яц.1 its record: one overheat")
	brigade.queue_free()
	return true


## A formation torn by two stunned counts as done.
func test_a_torn_formation_counts() -> bool:
	var brigade := _brigade(Vector3(6.0, 0.0, 2.0))
	brigade.next_override = Brigade.Form.LINE
	check(await _until(func() -> bool: return brigade.form == Brigade.Form.LINE, 10.0), "control: a line")
	await physics_frames(3)
	var before := int(brigade.overheat.get(&"done"))
	var torn := brigade.torn
	brigade.workers[0].take_stun()
	brigade.workers[1].take_stun()
	await physics_frames(2)
	check_eq(brigade.torn, torn + 1, "control: torn by two stunned")
	check_eq(int(brigade.overheat.get(&"done")), before + 1, "§8яц.1 a torn formation counts as done")
	brigade.queue_free()
	return true
