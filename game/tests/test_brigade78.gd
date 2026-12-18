## Task 78.6 (docs/tasks/78_difficulty_length.md; design.md §8у.16; the author on build task-77: «у бригады нужно
## будет вероятнее всего переработать следующее - не взяли в кольцо или игрок ускользнул - перестраиваемся / сейчас
## выскользнул из кольца и бьешь а потом еще перегрев и опять бьешь / ножницы один раз сделали - перегрев / у
## бригады перегрев после каждой атаки и опять таки не хватает комбинаций когда атаки в тебя летят по очереди а тебе
## нужно только защищаться»; 78.4: «делай везде какой то ренж»): the Brigade's series - its length a range by the
## seed, no overheat before its end, only the gather's break between formations (nothing more taken, the ends'
## billets in it), a regroup on the hero out of the ring, the combos in the series.
extends TestCase

const SOURCE := &"test_brigade78"
const TICK := 1.0 / 60.0

var _hero: Node3D
## What the Brigade did, by its signals: [frame, what, form or seconds].
var _seen: Array = []


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A Brigade alone (the 22 x 16 arena round it), the hero a point at `at`; `quick` - its formations quick (the
## line one pass, the pace ×2).
func _brigade(at: Vector3, quick: bool = true) -> Brigade:
	if quick:
		_knob(&"t2boss/line_passes", 1.0)
		_knob(&"t2boss/speed", 6.0)
	_hero = Node3D.new()
	add_node(_hero)
	_hero.position = at
	var brigade := (load(Brigade.SCENE) as PackedScene).instantiate() as Brigade
	brigade.target = _hero
	add_node(brigade)
	brigade.seed_rng(78)
	_seen = []
	brigade.formation_started.connect(func(form: int) -> void: _seen.append([Engine.get_physics_frames(), "form", form]))
	brigade.formation_run.connect(func(form: int) -> void: _seen.append([Engine.get_physics_frames(), "run", form]))
	brigade.break_started.connect(func(seconds: float) -> void: _seen.append([Engine.get_physics_frames(), "break", seconds]))
	brigade.overheat_started.connect(func(seconds: float) -> void: _seen.append([Engine.get_physics_frames(), "overheat", seconds]))
	brigade.threw.connect(func(billet: BrigadeBillet) -> void: _seen.append([Engine.get_physics_frames(), "threw", brigade.workers.find(billet.thrower), int(brigade.form)]))
	return brigade


func _until(what: Callable, most: float) -> bool:
	var left := most
	while left > 0.0:
		if what.call():
			return true
		await physics_frames(1)
		left -= TICK
	return what.call()


func _rows(what: String) -> Array:
	return _seen.filter(func(row: Array) -> bool: return row[1] == what)


# --- the numbers -------------------------------------------------------------------------

func test_its_numbers() -> bool:
	check_near(Brigade.TUNING[&"t2boss/break_sec"], 0.3, "78.6 between formations the gather's ~0.3 s (was 1)")
	check_near(Brigade.TUNING[&"t2boss/break_takes"], 1.0, "78.6 nothing more taken in it (was ×1.25)")
	var heat := preload("res://enemies/brigade_long_break.gd")
	check_near(heat.TUNING[&"t2boss/overheat_sec"], 4.0, "78.6 the overheat 4 s (was 2.5)")
	check_near(heat.TUNING[&"t2boss/overheat_takes"], 1.5, "78.6 ×1.5 in it (was ×1.25)")
	for phase in 3:
		var least: float = heat.TUNING[heat.AFTER[phase]]
		var most: float = heat.TUNING[heat.MOST[phase]]
		check_near(least, 3.0 + float(phase), "78.6 phase %d: a series from %d" % [phase + 1, 3 + phase])
		check(most > least and most <= least * 2.0, "78.4 phase %d: to about 2n at most: %s-%s" % [phase + 1, least, most])
	var series := preload("res://enemies/brigade_series.gd")
	check(series.TUNING[&"t2boss/regroup"] >= 1.0, "78.6 a regroup a series")
	check(series.TUNING[&"t2boss/torn_sec"] > 0.0 and series.TUNING[&"t2boss/torn_sec"] < 4.0, "78.6 a torn formation's window shorter than the overheat")
	return true


# --- the series ----------------------------------------------------------------------------

## Phase 1 live: its series' N formations, then the overheat - none before; between them only the gather's break
## t2boss/break_sec, nothing more taken in it; the next series another N of the range.
func test_no_overheat_before_the_series_ends() -> bool:
	var brigade := _brigade(Vector3(6.0, 0.0, 2.0))
	var takes_in_breaks: Array[float] = []
	brigade.break_started.connect(func(_s: float) -> void:
		if not bool(brigade.overheat.get(&"active")):
			takes_in_breaks.append(brigade.takes(brigade.workers[0])))
	check(await _until(func() -> bool: return _rows("overheat").size() >= 2, 90.0), "two overheats")
	var lengths: Array = brigade.overheat.call(&"record")["lengths"]
	check(lengths.size() >= 2, "two series recorded: %s" % [lengths])
	var regroups := int(brigade.series.get(&"regrouped"))
	check_eq(regroups, 0, "control: the hero standing in its rings - no regroup")
	var heats := _rows("overheat").map(func(row: Array) -> int: return int(row[0]))
	var forms := _rows("form").map(func(row: Array) -> int: return int(row[0]))
	var before_first := forms.filter(func(f: int) -> bool: return f < heats[0]).size()
	var between := forms.filter(func(f: int) -> bool: return f > heats[0] and f < heats[1]).size()
	if lengths.size() >= 2:
		check_eq(before_first, int(lengths[0]), "78.6 the overheat only after the series' N formations")
		check_eq(between, int(lengths[1]), "the next after its own N")
		for n: int in lengths:
			check(n >= 3 and n <= 6, "78.6 phase 1's series 3-6: %d" % n)
	# Every break not the overheat (nor the first, before any formation): the gather's.
	var gathers := _rows("break").filter(func(row: Array) -> bool: return not heats.has(int(row[0])))
	for row: Array in gathers.slice(1):
		check_near(float(row[2]), Brigade.tuned(&"t2boss/break_sec"), "78.6 between formations the gather's break", 0.001)
	for takes in takes_in_breaks:
		check_near(takes, 1.0, "78.6 nothing more taken between formations")
	brigade.queue_free()
	return true


## The gather's break after a formation: the chain's two ends throw at the hero (near him too), one each.
func test_the_ends_throw_in_the_gather() -> bool:
	var brigade := _brigade(Vector3(6.0, 0.0, 2.0))
	brigade.next_override = Brigade.Form.RING
	check(await _until(func() -> bool: return _rows("break").size() >= 3, 20.0), "control: breaks after formations")
	var heats := _rows("overheat").map(func(row: Array) -> int: return int(row[0]))
	var gathers := _rows("break").slice(1).filter(func(row: Array) -> bool: return not heats.has(int(row[0])))
	check(not gathers.is_empty(), "control: a gather's break")
	for row: Array in gathers:
		var thrown := _rows("threw").filter(func(t: Array) -> bool: return int(t[0]) == int(row[0]))
		var hands := thrown.map(func(t: Array) -> int: return int(t[2]))
		hands.sort()
		check_eq(hands, [0, Brigade.COUNT - 1], "78.6 in the gather the two ends throw: %s" % [hands])
	brigade.queue_free()
	return true


# --- regroup ---------------------------------------------------------------------------------

## The hero out of the running ring (slipped out): at once a new formation on him, no break, not counted in the
## series - the ring in phase 1, the scissors from phase 2; t2boss/regroup a series, then the ring runs out.
func test_a_regroup_on_the_hero_out_of_the_ring() -> bool:
	for phase: int in [1, 2]:
		var brigade := _brigade(Vector3(-4.0, 0.0, 0.0), false)
		if phase == 2:
			brigade.health.apply_hit(HitInfo.make(brigade.health.max_hp * 0.4, HitInfo.KIND_MELEE))
		check_eq(brigade.phase, phase, "control: phase %d" % phase)
		brigade.next_override = Brigade.Form.RING
		check(await _until(_closing.bind(brigade), 10.0), "control: the ring runs, closing on him")
		var done := int(brigade.overheat.get(&"done"))
		var from := _seen.size()
		# Slipped out: far past its chain.
		_slip(brigade)
		check(not bool(brigade.series.call(&"hero_in_ring")), "control: the hero out of it")
		await physics_frames(3)
		var after := _seen.slice(from)
		var again := after.filter(func(row: Array) -> bool: return row[1] == "form")
		var want := Brigade.Form.RING if phase == 1 else Brigade.Form.SCISSORS
		check(not again.is_empty() and int(again[0][2]) == want, "78.6 phase %d: a regroup at once - %s: %s" % [phase, "the ring" if phase == 1 else "the scissors", after])
		check(after.filter(func(row: Array) -> bool: return row[1] == "break").is_empty(), "78.6 no break before it")
		check_eq(int(brigade.overheat.get(&"done")), done, "78.6 not counted in the series")
		check_eq(int(brigade.series.get(&"regrouped")), 1, "one regroup")
		if phase == 1:
			# The second ring's run, the hero out again: the series' regroups spent - it runs out, a break after.
			check(await _until(_closing.bind(brigade), 10.0), "control: the ring runs again")
			_slip(brigade)
			check(await _until(func() -> bool: return brigade.form == Brigade.Form.BREAK, 6.0), "t2boss/regroup 1 a series: the ring runs out")
			check_eq(int(brigade.series.get(&"regrouped")), 1, "no second regroup this series")
		brigade.queue_free()
		await physics_frames(2)
	return true


## The ring runs, closed in to 3.5 m (its five round him near), not squeezed yet.
func _closing(brigade: Brigade) -> bool:
	return brigade.form == Brigade.Form.RING and brigade.running and brigade.radius() < 3.5 and brigade.squeeze_in() > 0.0


## The hero 3 m out past the ring's radius, along the hall's long way.
func _slip(brigade: Brigade) -> void:
	_hero.global_position = brigade.middle() + Vector3(brigade.radius() + 3.0, 0.0, 0.0)


# --- combos ----------------------------------------------------------------------------------

## The combos (t2boss/combo_share 1: each one that may): the pendulum, then the line at once; the star, then the
## ring at once (no break between, each counted); a drawn line - the foreman's billets as it runs.
func test_the_combos_in_the_series() -> bool:
	_knob(&"t2boss/combo_share", 1.0)
	var brigade := _brigade(Vector3(6.0, 0.0, 2.0))
	# Phase 1: the line drawn - the foreman throws as it runs.
	check(await _until(func() -> bool: return _rows("threw").any(func(row: Array) -> bool: return int(row[2]) == Brigade.FOREMAN_AT and int(row[3]) == Brigade.Form.LINE), 20.0), "78.6 «Шеренга + заготовки бригадира»: the foreman throws in the line")
	brigade.health.apply_hit(HitInfo.make(brigade.health.max_hp * 0.4, HitInfo.KIND_MELEE))
	check_eq(brigade.phase, 2, "control: phase 2")
	var from := _seen.size()
	await _until(func() -> bool: return _pairs(from, Brigade.Form.PENDULUM).size() >= 1 and _pairs(from, Brigade.Form.STAR).size() >= 1, 90.0)
	for first: int in [Brigade.Form.PENDULUM, Brigade.Form.STAR]:
		var pairs := _pairs(from, first)
		check(not pairs.is_empty(), "78.6 a %s's end seen" % ("pendulum" if first == Brigade.Form.PENDULUM else "star"))
		for pair: Array in pairs:
			# Its end: the overheat (the series' last) or its second at once.
			if pair[1] == "form":
				check_eq(int(pair[2]), Brigade.Form.LINE if first == Brigade.Form.PENDULUM else Brigade.Form.RING, "78.6 «%s»: the second at once" % ("Маятник → Шеренга" if first == Brigade.Form.PENDULUM else "Звезда → Кольцо"))
			else:
				check(pair[1] == "overheat" or (pair[1] == "break" and _rows("overheat").any(func(row: Array) -> bool: return int(row[0]) == int(pair[0]))), "78.6 after it no gather's break: %s" % [pair])
	brigade.queue_free()
	return true


## After each formation `first` begun since `from`: the next event of the Brigade's (a formation, a break, the
## overheat) - [frame, what, form or seconds].
func _pairs(from: int, first: int) -> Array:
	var out: Array = []
	var rows := _seen.slice(from).filter(func(row: Array) -> bool: return row[1] in ["form", "break", "overheat"])
	for index in rows.size() - 1:
		if rows[index][1] == "form" and int(rows[index][2]) == first:
			var next: Array = rows[index + 1]
			# The overheat comes with its break in one frame: the overheat's row first.
			if next[1] == "break" and index + 2 < rows.size() and rows[index + 2][1] == "overheat" and int(rows[index + 2][0]) == int(next[0]):
				next = rows[index + 2]
			out.append(next)
	return out
