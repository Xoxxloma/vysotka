## Rules §8яц.1 (task 59, in place of task 33.3's long break; the author: «от 2 до 5
## атак потом перегрев»; on the critic's options «2 / 3 / 4 по фазе, в „досрочно“
## +1»): the Brigade's overheat t2boss/overheat_sec 2.5 s after N formations - N 2 /
## 3 / 4 by the phase, +1 while «досрочно» runs; a torn formation counts; the phase
## changed in the count - the new N, the formations done kept; after it the count
## from nought. In it: the chain slack, no billet at a far hero, no Stakhanovites,
## t2boss/overheat_takes ×1.25 taken; the breaks between the others the phase's own;
## the long break and its draw gone. Seen: the steam and the sag, the wake.
## Task 78.6 (the author on task-77: «у бригады перегрев после каждой атаки»; 78.4 «делай везде какой то ренж
## например 3-4-5 минимум но n*2 макс»): N a range by the seed - 3-6 / 4-7 / 5-8 by the phase (+1 in «досрочно»),
## drawn again as the phase changes; the overheat 4 s, ×1.5 taken (was N 2 / 3 / 4, 2.5 s, ×1.25).
extends TestCase

const SOURCE := &"test_brigade_long_break33"
const OVERHEAT := 4.0
const TAKES := 1.5
## Each phase's N: its least and its most (task 78.6).
const RANGES: Array[Vector2i] = [Vector2i(3, 6), Vector2i(4, 7), Vector2i(5, 8)]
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


## The counter alone (the Brigade held): N by the phase out of its range (another seed - another N), +1 in
## «досрочно», drawn again as the phase changes (the done kept), the count from nought after it.
func test_the_count_by_phase_and_rush() -> bool:
	var brigade := _brigade(Vector3(6.0, 0.0, 2.0))
	brigade.held = true
	var heat: Node = brigade.overheat
	check(heat != null, "§8яц.1 the Brigade's overheat counter")
	if heat == null:
		return true
	check(Tuning.has_key(&"t2boss/overheat_sec") and is_equal_approx(Tuning.default_of(&"t2boss/overheat_sec"), OVERHEAT), "78.6 t2boss/overheat_sec 4, known from its coming in")
	for phase: int in [1, 2, 3]:
		brigade.phase = phase
		var seen: Dictionary = {}
		for value in 16:
			brigade.seed_rng(3300 + value)
			heat.set(&"drawn", 0)
			heat.set(&"done", 0)
			var n := int(heat.call(&"need"))
			seen[n] = true
			check(n >= RANGES[phase - 1].x and n <= RANGES[phase - 1].y, "78.6 phase %d: N %d in %s" % [phase, n, RANGES[phase - 1]])
			check_eq(int(heat.call(&"least")), RANGES[phase - 1].x, "78.6 the marks: the phase's least")
			for index in n - 1:
				check_near(float(heat.call(&"after", 0.3)), 0.3, "phase %d formation %d of %d: the gather's break" % [phase, index + 1, n])
			check_near(float(heat.call(&"after", 0.3)), OVERHEAT, "78.6 phase %d: after the %d-th the overheat 4 s" % [phase, n])
			check(bool(heat.get(&"active")), "its overheat on")
			check_eq(int(heat.get(&"done")), 0, "§8яц.1 after it the count from nought")
			heat.set(&"active", false)
		check(seen.size() >= 3, "78.4 phase %d: no count to read off - N of 16 seeds: %s" % [phase, seen.keys()])
	# «Досрочно»: one more.
	brigade.phase = 1
	brigade.seed_rng(33)
	heat.set(&"drawn", 0)
	var plain := int(heat.call(&"need"))
	brigade.hurry = Brigade.RUSH
	check_eq(int(heat.call(&"need")), plain + 1, "§8яц.1 in «досрочно» +1")
	for index in plain:
		heat.call(&"after", 0.3)
	check(not bool(heat.get(&"active")), "N formations in «досрочно»: no overheat yet")
	# «Досрочно» over with N done: the overheat after the formation now.
	brigade.hurry = 1.0
	heat.set(&"done", plain - 1)
	check_near(float(heat.call(&"after", 0.3)), OVERHEAT, "§8яц.1 done not fewer than N: the overheat after the formation now")
	heat.set(&"active", false)
	# The phase changed in the count: N drawn again by the new phase's range, the done kept.
	brigade.phase = 1
	heat.call(&"after", 0.3)
	brigade.phase = 3
	brigade.phase_changed.emit(3)
	check_eq(int(heat.get(&"done")), 1, "the done kept as the phase changes")
	var n3 := int(heat.call(&"need"))
	check(n3 >= RANGES[2].x and n3 <= RANGES[2].y, "78.6 the phase changed: phase 3's range: %d" % n3)
	for index in n3 - 2:
		check_near(float(heat.call(&"after", 0.15)), 0.15, "phase 3 now: formation %d of %d" % [index + 2, n3])
	check_near(float(heat.call(&"after", 0.15)), OVERHEAT, "§8яц.1 the phase changed: phase 3's N with the one done before")
	brigade.queue_free()
	return true


## A live fight in phase 2: N formations (its drawn), the overheat 4 s - the chain slack,
## no billet at the far hero, no Stakhanovites (the ordinary breaks call them),
## ×1.5 taken, the five sagging in steam till the wake; then the count again.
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
	var drawn := int(brigade.overheat.call(&"need"))
	check(await _until(func() -> bool: return not began.is_empty(), 60.0), "§8яц.1 an overheat in phase 2")
	if began.is_empty():
		brigade.queue_free()
		return true
	check_eq(int(formations[0]), drawn, "78.6 phase 2: after its N formations (%d)" % drawn)
	check(drawn >= RANGES[1].x and drawn <= RANGES[1].y, "78.6 phase 2's N in its range: %d" % drawn)
	check_near(began[0], OVERHEAT, "§8яц.1 its seconds t2boss/overheat_sec")
	check(called.size() >= 1, "control: an ordinary break of phase 2 called Stakhanovites: %d" % called.size())
	var called_before := called.size()
	check_near(brigade.takes(brigade.workers[0]), TAKES, "78.6 ×1.5 taken in it")
	check_near(brigade.takes(brigade.foreman()), TAKES, "the foreman too")
	_hero.global_position = Vector3(-10.0, 0.0, -7.0)
	thrown.clear()
	var frames := 0
	var biting := false
	var sagged := false
	var steamed := false
	var woke := true
	var look := brigade.workers[0].visual.get_node_or_null(^"Look") as BrigadeLook if brigade.workers[0].visual != null else null
	while brigade.form == Brigade.Form.BREAK and frames < 360:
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
	check_near(float(frames) * TICK, OVERHEAT, "78.6 it lasts 4 s", 3.0 * TICK)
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


## A formation torn by two stunned counts as done; task 78.6: its window t2boss/torn_sec, then the series on.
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
	if not bool(brigade.overheat.get(&"active")):
		check_near(brigade.time_left(), Tuning.f(&"t2boss/torn_sec", 0.0), "78.6 its short window t2boss/torn_sec", 3.0 * TICK)
	brigade.queue_free()
	return true
