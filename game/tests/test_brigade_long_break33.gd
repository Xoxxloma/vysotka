## Task 33.3 (the author on build task-31d: «босс ультра круто! Может давать после
## 2–3 комбинаций секунду-полторы пространство для атаки, а так ничего не менять»):
## the Brigade's long break t2boss/long_break 1.5 s after every 2-3 formations
## (drawn anew each time), the same in every phase; a break as any other - ×1.25
## taken, the chain slack, no billet at a far hero; the breaks between the others
## the phase's own as before.
extends TestCase

const SOURCE := &"test_brigade_long_break33"
const KNOB := &"t2boss/long_break"
const LONG := 1.5
const TICK := 1.0 / 60.0
## The cadence watched on these seeds (each its own draw), this many formations each.
const SEEDS: Array[int] = [33, 3303, 409562, 920475]
const FORMATIONS := 10

var _hero: Node3D


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A Brigade alone (the 22 x 16 arena round it) on `seed_value`, the hero a point
## at `at`; its formations quick (the line one pass, the pace ×2) - its breaks are
## what is watched, their seconds no pace's.
func _brigade(seed_value: int, at: Vector3) -> Brigade:
	_knob(&"t2boss/line_passes", 1.0)
	_knob(&"t2boss/speed", 6.0)
	_hero = Node3D.new()
	add_node(_hero)
	_hero.position = at
	var brigade := (load(Brigade.SCENE) as PackedScene).instantiate() as Brigade
	brigade.target = _hero
	add_node(brigade)
	brigade.seed_rng(seed_value)
	return brigade


func _until(what: Callable, most: float) -> bool:
	var left := most
	while left > 0.0:
		if what.call():
			return true
		await physics_frames(1)
		left -= TICK
	return what.call()


## Each break after a formation till `formations` of them ended (and the last one
## through): [its seconds as told, the seconds to the next formation, the phase].
func _watch(brigade: Brigade, formations: int, most: float) -> Array[Array]:
	var rows: Array[Array] = []
	var began := [-1]
	var on_break := func(seconds: float) -> void:
		rows.append([seconds, -1.0, brigade.phase])
		began[0] = Engine.get_physics_frames()
	var on_form := func(_form: int) -> void:
		if int(began[0]) >= 0 and not rows.is_empty():
			rows[-1][1] = float(Engine.get_physics_frames() - int(began[0])) * TICK
		began[0] = -1
	brigade.break_started.connect(on_break)
	brigade.formation_started.connect(on_form)
	var left := most
	while left > 0.0 and (rows.size() < formations or float(rows[-1][1]) < 0.0):
		await physics_frames(1)
		left -= TICK
	brigade.break_started.disconnect(on_break)
	brigade.formation_started.disconnect(on_form)
	return rows


func test_a_long_break_after_every_two_or_three_formations() -> bool:
	var counts: Dictionary = {}
	for seed_value in SEEDS:
		var brigade := _brigade(seed_value, Vector3(6.0, 0.0, 2.0))
		if seed_value == SEEDS[0]:
			check(Tuning.has_key(KNOB) and is_equal_approx(Tuning.default_of(KNOB), LONG), "33.3 %s 1.5 s, known (F1) from its coming in" % KNOB)
		var rows := await _watch(brigade, FORMATIONS, 90.0)
		check(rows.size() >= FORMATIONS, "control: seed %d, %d formations ended (%d)" % [seed_value, FORMATIONS, rows.size()])
		var since := 0
		var longs := 0
		for row in rows:
			since += 1
			var told := float(row[0])
			var lasted := float(row[1])
			if absf(told - LONG) < 0.01:
				longs += 1
				check(since == 2 or since == 3, "33.3 seed %d: the long break after %d formations (2-3)" % [seed_value, since])
				counts[since] = true
				since = 0
				check(lasted < 0.0 or absf(lasted - LONG) <= 2.0 * TICK + 0.001, "33.3 seed %d: it lasts 1.5 s: %.3f s" % [seed_value, lasted])
			else:
				var short := Brigade.tuned(&"t2boss/break_sec") * Brigade.BREAK_SHARE[int(row[2]) - 1]
				check_near(told, short, "33.3 seed %d: the others' break the phase's own" % seed_value, 0.001)
				check(since < 3, "33.3 seed %d: never three formations without a long break after them" % seed_value)
		check(longs >= 3, "33.3 seed %d: %d long breaks in %d formations" % [seed_value, longs, rows.size()])
		brigade.queue_free()
		_hero.queue_free()
		await physics_frames(2)
	check(counts.has(2) and counts.has(3), "33.3 the count drawn: after 2 and after 3 both seen (%s)" % [counts.keys()])
	return true


## The arena's corner (1 m in) farthest from every worker.
func _far_corner(brigade: Brigade) -> Vector3:
	var room := brigade.arena().grow(-1.0)
	var best := Vector3.ZERO
	var best_off := -1.0
	for corner: Vector2 in [room.position, room.position + Vector2(room.size.x, 0.0), room.position + Vector2(0.0, room.size.y), room.end]:
		var off := INF
		for worker in brigade.workers:
			off = minf(off, Vector2(worker.global_position.x, worker.global_position.z).distance_to(corner))
		if off > best_off:
			best_off = off
			best = Vector3(corner.x, 0.0, corner.y)
	return best


func test_the_long_break_in_phase_3_a_break_of_its_own() -> bool:
	var brigade := _brigade(SEEDS[0], Vector3(6.0, 0.0, 2.0))
	brigade.health.apply_hit(HitInfo.make(brigade.health.max_hp * 0.7, HitInfo.KIND_MELEE))
	check_eq(brigade.phase, 3, "control: phase 3")
	brigade.next_override = Brigade.Form.LINE
	var thrown: Array[int] = []
	brigade.threw.connect(func(_billet: BrigadeBillet) -> void: thrown.append(Engine.get_physics_frames()))
	var told := [-1.0]
	brigade.break_started.connect(func(seconds: float) -> void: told[0] = seconds)
	var long_now := func() -> bool: return absf(float(told[0]) - LONG) < 0.01
	check(await _until(long_now, 30.0), "33.3 phase 3: the long break 1.5 s (not the phase's 0.5) within three formations: %.2f" % float(told[0]))
	if not long_now.call():
		brigade.queue_free()
		return true
	check_near(brigade.time_left(), LONG, "33.3 its seconds 1.5", 2.0 * TICK)
	check_near(brigade.takes(brigade.workers[0]), 1.25, "33.3 ×1.25 taken in it")
	# The hero at the corner farthest from them: still no billet in it.
	_hero.global_position = _far_corner(brigade)
	check(brigade.nearest_to_hero() > Brigade.tuned(&"t2boss/throw_from"), "control: the hero farther than t2boss/throw_from from every worker")
	thrown.clear()
	var frames := 0
	var biting := false
	while brigade.form == Brigade.Form.BREAK and frames < 150:
		for chain in brigade.chains:
			biting = biting or chain.is_biting() or chain.moving
		await physics_frames(1)
		frames += 1
	check_near(float(frames) * TICK, LONG, "33.3 it lasts 1.5 s", 3.0 * TICK)
	check(not biting, "33.3 the chain slack all through it")
	check(thrown.is_empty(), "33.3 no billet in it: %d" % thrown.size())
	# Control: the same hero out of it draws one at once.
	check(await _until(func() -> bool: return not thrown.is_empty(), 1.0), "control: out of the long break the far hero draws a billet")
	brigade.queue_free()
	return true
