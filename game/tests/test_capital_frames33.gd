## Task 33.11 (the author on build task-31d-t1, seed 691527, room 7 - «Капремонт»
## on a horde in capital_entrance, 43 enemies, 4 sections down in 53 s: «резкая
## просадка фпс»): its floor with falls left but no line that keeps it joined to
## the doors was searched whole every frame, each line's test walking the floor's
## grid anew. Now the next fall is sought SEEK_PER_FRAME lines a frame on the
## fall state's open cells laid once and, none left, not sought till another
## falls: the decree's frame within the lead's 33 ms; the same line found as the
## whole search finds it, a few frames later at most.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const SOURCE := &"test_capital_frames33"
const SEED := 691527
## The lead's bound of a frame (33 ms) for the decree's own share of it.
const FRAME_MOST_MS := 33.0
## 2 s of a stalled floor (120 frames): what the decree takes of them in all.
const STALL_FRAMES := 120
const STALL_MOST_MS := 250.0

var _scene: Node
var _director: RunDirector


func cleanup() -> void:
	_close()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _close() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	_director = null


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The real scene on `tier` at the author's seed, «Капремонт» forced; into the
## tier's first fighting room: its decree.
func _capital(tier: int) -> Decree:
	_knob(&"decree/force", 1.0)
	_knob(&"run/tiers", float(tier))
	_knob(&"run/start_tier", float(tier))
	_knob(&"wave/spawn_telegraph", 0.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", SEED)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	await RunSteps.out_of_basement(_director)
	for index in _director.plan().size():
		if Decree.fits(_director.plan().type_of(index + 1)):
			_director.run.room = index + 1
			_director.start_room()
			await physics_frames(3)
			return _director.decree()
	return null


## `frames` of the decree's tick alone, timed: [the worst ms, all of them ms].
func _ticks(decree: Decree, frames: int, until: Callable = Callable()) -> Array[float]:
	var worst := 0.0
	var total := 0.0
	for _frame in frames:
		var from := Time.get_ticks_usec()
		decree.call(&"tick", 1.0 / 60.0)
		var ms := float(Time.get_ticks_usec() - from) / 1000.0
		worst = maxf(worst, ms)
		total += ms
		if until.is_valid() and until.call():
			break
	return [worst, total]


func test_a_floor_with_no_line_left_costs_no_frame() -> bool:
	for tier in [1, 2]:
		var decree := await _capital(tier)
		check(decree != null and decree.id == Decree.CAPITAL, "control: «Капремонт» on tier %d" % tier)
		if decree == null or decree.id != Decree.CAPITAL:
			_close()
			continue
		var place := String(decree.layout.id)
		# Falls left (as the author's room: 7 of ~12 down when they stopped), its
		# sections down by its own lines till none keeps the floor joined.
		var sections: Array = decree.get(&"sections")
		decree.set(&"falls_due", sections.size())
		var downs := 0
		while downs < sections.size():
			var line: Array[int] = decree.call(&"next_group")
			if line.is_empty():
				break
			decree.call(&"fall_group", line)
			downs += 1
		var fallen: Array = decree.get(&"fallen")
		check(fallen.count(true) < sections.size(), "control: %s - %d of %d down, no line left" % [place, fallen.count(true), sections.size()])
		decree.set(&"_since_fall", 100.0)
		var took := _ticks(decree, STALL_FRAMES)
		check((decree.get(&"cracked") as Array).is_empty(), "control: %s - no line cracked" % place)
		check(took[0] <= FRAME_MOST_MS, "33.11 %s, no line left: the decree's worst frame %.1f ms (at most %.0f)" % [place, took[0], FRAME_MOST_MS])
		check(took[1] <= STALL_MOST_MS, "33.11 %s, no line left: %.0f ms of %d frames (at most %.0f) - not sought every frame" % [place, took[1], STALL_FRAMES, STALL_MOST_MS])
		print("NOTE 33.11 %s stalled: worst %.2f ms, %d frames %.1f ms" % [place, took[0], STALL_FRAMES, took[1]])
		_close()
	return true


func test_the_next_fall_the_same_line_within_the_frame() -> bool:
	for tier in [1, 2]:
		var decree := await _capital(tier)
		check(decree != null and decree.id == Decree.CAPITAL, "control: «Капремонт» on tier %d" % tier)
		if decree == null or decree.id != Decree.CAPITAL:
			_close()
			continue
		var place := String(decree.layout.id)
		var falls := 0
		# Each fall of the room: the line the whole search names, cracked by the
		# decree's own ticks; its frames timed.
		while falls < 8:
			var want: Array[int] = decree.call(&"next_group")
			if want.is_empty():
				break
			decree.set(&"_since_fall", 100.0)
			var took := _ticks(decree, 60, func() -> bool: return not (decree.get(&"cracked") as Array).is_empty())
			var got: Array = decree.get(&"cracked")
			check_eq(got, want, "33.11 %s fall %d: the line the whole search finds" % [place, falls + 1])
			check(took[0] <= FRAME_MOST_MS, "33.11 %s fall %d: the decree's worst frame %.1f ms (at most %.0f)" % [place, falls + 1, took[0], FRAME_MOST_MS])
			print("NOTE 33.11 %s fall %d: worst %.2f ms, %.1f ms to find" % [place, falls + 1, took[0], took[1]])
			if got.is_empty():
				break
			decree.call(&"fall_group", (got as Array).duplicate())
			falls += 1
		check(falls >= 2, "control: %s - %d falls watched" % [place, falls])
		_close()
	return true



## Task 33.11d (the author on build task-34, seed 990099, room 3: «дичайшие просадки»):
## «Капремонт» whose every joined line waits for a way in use (its keeps_ways always
## no, counted) - 33.11b's pass walked all of them, each with its ways' reckoning,
## every frame; now SEEK_LOOKS lines a frame at most.
class WaitingCapital:
	extends "res://run/decrees/capital.gd"

	var ways_asked: int = 0

	func keeps_ways(_group: Array[int]) -> bool:
		ways_asked += 1
		return false


const SEEK_LOOKS := 12


func test_lines_waiting_for_ways_looked_at_a_few_a_frame() -> bool:
	Decree.scripts[Decree.CAPITAL] = WaitingCapital
	for tier in [1, 2]:
		var decree := await _capital(tier)
		check(decree != null and decree.id == Decree.CAPITAL and decree.get(&"ways_asked") != null, "control: the waiting «Капремонт» on tier %d" % tier)
		if decree == null or decree.get(&"ways_asked") == null:
			_close()
			continue
		var place := String(decree.layout.id)
		var joined := 0
		var waiting := decree as WaitingCapital
		for group: Array in waiting.group_lines():
			if waiting.keeps_group_joined(group as Array[int]):
				joined += 1
		check(joined > SEEK_LOOKS, "control: %s - %d joined lines waiting (more than %d)" % [place, joined, SEEK_LOOKS])
		decree.set(&"_since_fall", 100.0)
		var most := 0
		var worst := 0.0
		for frame in 60:
			var before: int = decree.get(&"ways_asked")
			var from := Time.get_ticks_usec()
			decree.call(&"tick", 1.0 / 60.0)
			worst = maxf(worst, float(Time.get_ticks_usec() - from) / 1000.0)
			most = maxi(most, int(decree.get(&"ways_asked")) - before)
		check((decree.get(&"cracked") as Array).is_empty(), "control: %s - every line waits, none cracked" % place)
		check(most <= SEEK_LOOKS, "33.11d %s: lines waiting for ways looked at %d a frame at most (%d of %d)" % [place, SEEK_LOOKS, most, joined])
		check(worst <= FRAME_MOST_MS, "33.11d %s: the decree's worst frame %.1f ms (at most %.0f)" % [place, worst, FRAME_MOST_MS])
		print("NOTE 33.11d %s: %d joined lines waiting, %d looked at a frame at most, worst %.2f ms" % [place, joined, most, worst])
		_close()
	Decree.scripts.clear()
	return true


## 33.11e (the author's room 3, build task-34, seed 990099: «дичайшие
## просадки»): a line's cracks' material kept past its fall, the dust's one for
## all - a StandardMaterial3D's shader goes with the last material of its kind and
## was compiled anew at the next line's cracks: 16-35 ms of a frame in a window,
## each line. The next line warned within a frame of 60 fps - in a window (run
## this file windowed); headless no shader compiles, the materials' keeping the check.
const WARN_MOST_MS := 16.7


func test_cracks_keep_their_shaders_past_a_fall() -> bool:
	_knob(&"decree/capital_first", -1.0)
	_knob(&"decree/capital_period", 1000.0)
	var decree := await _capital(1)
	check(decree != null and decree.id == Decree.CAPITAL, "control: «Капремонт» on tier 1")
	if decree == null:
		return true
	var place := String(decree.layout.id)
	var first: Array[int] = decree.call(&"next_group")
	check(first.size() >= 2, "control: %s - a line to crack (%d)" % [place, first.size()])
	if first.is_empty():
		return true
	decree.call(&"warn_group", first)
	var crack_material: Material = ((decree.get(&"_cracks") as Array)[0] as MeshInstance3D).material_override
	var dust_material: Material = ((decree.get(&"_dusts") as Array)[0] as CPUParticles3D).mesh.surface_get_material(0)
	var kept: WeakRef = weakref(crack_material)
	crack_material = null
	await physics_frames(2)
	decree.call(&"fall_group", first)
	await physics_frames(4)
	var second: Array[int] = decree.call(&"next_group")
	check(second.size() >= 2, "control: %s - a next line (%d)" % [place, second.size()])
	if second.is_empty():
		return true
	var from := Time.get_ticks_usec()
	decree.call(&"warn_group", second)
	var ms := float(Time.get_ticks_usec() - from) / 1000.0
	print("NOTE 33.11e %s: the next line (%d sections) warned in %.2f ms (%s)" % [place, second.size(), ms, DisplayServer.get_name()])
	check(kept.get_ref() != null, "33.11e %s: a line's cracks' material kept past its fall (its shader not compiled anew at the next line)" % place)
	var dust_next: Material = ((decree.get(&"_dusts") as Array)[0] as CPUParticles3D).mesh.surface_get_material(0)
	check(dust_next == dust_material, "33.11e %s: the cracks' dust one material for all" % place)
	check(ms <= WARN_MOST_MS, "33.11e %s: the next line warned within a frame (%.1f ms, at most %.1f)" % [place, ms, WARN_MOST_MS])
	return true
