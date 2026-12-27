## Rules §8яэ.4: the Kadrovik's wave - singles and doubles mixed, never two singles running, counts out of
## ranges by the run's seed, never two slots with lines running, the pad after its last slot; the paper's doubles
## heavier in the bag, the three new doubles; fewer stamps late; more health.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const KADR_SCENE := preload("res://enemies/kadrovik.tscn")
const WAVE := preload("res://enemies/kadr_wave.gd")
const STAMP := preload("res://enemies/kadr_stamp.gd")
const RESOLUTION := preload("res://enemies/kadr_resolution.gd")
const SOURCE := &"test_kadrovik78"
const FRAME := 1.0 / 60.0
## The rule's numbers: the ranges, the pad, the late volley, his health.
const DOUBLES := Vector2i(4, 7)
const SINGLES := Vector2i(1, 3)
const NEW_DOUBLES: Array[StringName] = [&"circular+resolution_cross", &"circular_double+resolution", &"resolution+stamp_gap"]

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	KadrSeal.clear()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _begin(hero_at: Vector3 = Vector3(0.0, 0.0, 5.0)) -> Kadrovik:
	var layout := RoomLayout.new()
	layout.id = &"kadr_test"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(hero_at.x, hero_at.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero_at
	add_node(_player)
	_player.control_enabled = false
	var kadr := KADR_SCENE.instantiate() as Kadrovik
	kadr.setup(_player, _arena.nav)
	kadr.position = Vector3.ZERO
	_arena.add_child(kadr)
	return kadr


## Him standing, not fighting (his intro long): his waves planned by hand.
func _still() -> Kadrovik:
	_knob(&"kadr/intro_sec", 1000.0)
	return _begin()


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += FRAME
	return condition.call()


func _plan(kadr: Kadrovik) -> Array[StringName]:
	return kadr.wave.plan()


# --- the rule's numbers ------------------------------------------------------------------

## His knobs: the ranges (n to about 2n), the pad, the late volley, his health.
func test_his_numbers() -> bool:
	check_near(Kadrovik.TUNING[&"kadr/wave_doubles_min"], float(DOUBLES.x), "78.5 doubles from 4")
	check_near(Kadrovik.TUNING[&"kadr/wave_doubles_max"], float(DOUBLES.y), "to 7 (about 2n)")
	check_near(Kadrovik.TUNING[&"kadr/wave_singles_min"], float(SINGLES.x), "singles from 1")
	check_near(Kadrovik.TUNING[&"kadr/wave_singles_max"], float(SINGLES.y), "to 3")
	check_near(Kadrovik.TUNING[&"kadr/pad_sec"], 5.0, "73.5 the pad 5 s, as before")
	check_near(Kadrovik.TUNING[&"kadr/stamp_volley_late"], 3.0, "78.5 the late volley 4 -> 3")
	check_near(Kadrovik.TUNING[&"kadr/stamp_volley"], 3.0, "the early volley as before")
	check_near(Kadrovik.TUNING[&"kadr/stamp_warn"], 0.6, "77.4 the stamp's red as before")
	check(Kadrovik.TUNING[&"kadr/hp"] > 4400.0, "78.5 more health (was 4400): %s" % Kadrovik.TUNING[&"kadr/hp"])
	check(Kadrovik.TUNING[&"kadr/paper_weight"] > 1.0, "78.5 the paper's doubles heavier")
	check(not Kadrovik.TUNING.has(&"kadr/combo_weight") and not Kadrovik.TUNING.has(&"kadr/wave_sec"), "75.4's combo weight and 73.5's wave clock gone")
	return true


# --- the wave ----------------------------------------------------------------------------

## The wave's counts out of their ranges, by the seed: another seed - another wave (no count to read off before the
## pad), the same seed - the same; never two singles running; singles and doubles both in it.
func test_the_wave_is_a_range_by_the_seed() -> bool:
	var kadr := _still()
	await physics_frames(2)
	var lengths: Dictionary = {}
	var shapes: Dictionary = {}
	kadr.seed_with(7800)
	kadr.section = 0
	var first := _plan(kadr)
	for value in 24:
		kadr.seed_with(7800 + value)
		for section in 4:
			kadr.section = section
			kadr.wave.reset()
			for n in 3:
				var slots := _plan(kadr)
				var kinds: Array = slots.map(func(s: StringName) -> StringName: return WAVE.kind_of(s))
				var doubles := kinds.count(WAVE.DOUBLE)
				var singles := kinds.count(WAVE.SINGLE)
				check(doubles >= DOUBLES.x and doubles <= DOUBLES.y, "seed %d: doubles %d in 4-7" % [value, doubles])
				check(singles >= SINGLES.x and singles <= SINGLES.y, "seed %d: singles %d in 1-3" % [value, singles])
				for i in range(1, kinds.size()):
					check(not (kinds[i] == WAVE.SINGLE and kinds[i - 1] == WAVE.SINGLE), "seed %d: no two singles running: %s" % [value, kinds])
				for slot in slots:
					check(Kadrovik.section_slots(section).has(slot), "section %d's own slot: %s" % [section, slot])
				lengths[slots.size()] = true
				shapes[str(kinds)] = true
	check(lengths.size() >= 4, "78.4 waves of many lengths: %s" % [lengths.keys()])
	check(shapes.size() >= 12, "78.4 singles and doubles mixed many ways: %d" % shapes.size())
	kadr.seed_with(7800)
	kadr.section = 0
	check_eq(_plan(kadr), first, "the same seed, the same wave")
	return true


static func _with_lines(slot: StringName) -> bool:
	return String(slot).contains("resolution")


## The author's run of 27.12: two attacks with «Резолюция» one after the other could not be read. In a wave no two
## neighbours both have it, single or double, in any section; each kind's slots come as often as their weights in the
## bag say (none is pushed out by the rule); the same seed - the same waves.
func test_no_two_attacks_with_lines_running() -> bool:
	var kadr := _still()
	await physics_frames(2)
	for section in 4:
		kadr.section = section
		var came: Dictionary[StringName, int] = {}
		var of_kind: Dictionary[StringName, int] = {WAVE.SINGLE: 0, WAVE.DOUBLE: 0}
		var running: Array = []
		for value in 60:
			kadr.seed_with(12300 + value)
			var waves: Array = []
			for n in 12:
				var slots := _plan(kadr)
				waves.append(slots)
				for i in slots.size():
					came[slots[i]] = came.get(slots[i], 0) + 1
					of_kind[WAVE.kind_of(slots[i])] += 1
					if i > 0 and _with_lines(slots[i]) and _with_lines(slots[i - 1]):
						running.append(slots)
			if value < 5:
				kadr.seed_with(12300 + value)
				check_eq(range(12).map(func(_n: int) -> Array: return _plan(kadr)), waves, "section %d, seed %d: the same waves" % [section, value])
		check(running.is_empty(), "section %d: lines after lines in %d waves of 720, as %s" % [section, running.size(), running.slice(0, 1)])
		var share := _shares(section)
		for id: StringName in share:
			var times: int = came.get(id, 0)
			check_near(float(times) / float(of_kind[WAVE.kind_of(id)]), share[id], "section %d: %s of its kind" % [section, id], share[id] * 0.25)
	return true


## Each slot's part of its kind by the weights: paper doubles kadr/paper_weight, the late single stamps their share
## of the bags, the others one.
func _shares(section: int) -> Dictionary[StringName, float]:
	var out: Dictionary[StringName, float] = {}
	for pool: Array in [WAVE.SINGLES[section], WAVE.DOUBLES[section]]:
		var whole := 0.0
		for id: StringName in pool:
			out[id] = Tuning.f(&"kadr/paper_weight", 0.0) if WAVE.PAPER.has(id) else 1.0
			if section >= WAVE.LATE_FROM and WAVE.STAMPS.has(id):
				out[id] = Tuning.f(&"kadr/stamp_late_share", 0.0)
			whole += out[id]
		for id: StringName in pool:
			out[id] /= whole
	return out


## Nothing to part them with (the one double left has lines): the wave is still whole, its counts in their ranges.
func test_lines_that_cannot_be_parted_still_come() -> bool:
	_knob(&"kadr/paper_weight", 0.0)
	var kadr := _still()
	await physics_frames(2)
	for section in 4:
		kadr.section = section
		for value in 10:
			kadr.seed_with(12400 + value)
			for n in 6:
				var doubles := _plan(kadr).filter(func(s: StringName) -> bool: return WAVE.kind_of(s) == WAVE.DOUBLE)
				check(doubles.size() >= DOUBLES.x and doubles.size() <= DOUBLES.y, "section %d: doubles %d in 4-7" % [section, doubles.size()])
				check(doubles.all(func(s: StringName) -> bool: return s == &"resolution+stamp_gap"), "section %d: the one double there is: %s" % [section, doubles])
	return true


## A live fight: the wave runs its planned slots (each kind as planned, no pause), then the pad - the slots of
## the first wave and no more before it; the next wave another plan of the same rule.
func test_the_wave_runs_its_slots_then_the_pad() -> bool:
	_knob(&"player/max_hp", 100000.0)
	_knob(&"kadr/intro_sec", 0.1)
	_knob(&"kadr/pad_sec", 0.5)
	var kadr := _begin()
	kadr.seed_with(781)
	check(await _until(func() -> bool: return kadr.windows.filter(func(w: Dictionary) -> bool: return w["kind"] == Kadrovik.PAD).size() >= 2, 60.0), "two pads came")
	var pads: Array = kadr.windows.filter(func(w: Dictionary) -> bool: return w["kind"] == Kadrovik.PAD)
	check(kadr.waves.size() >= 2, "two waves planned: %d" % kadr.waves.size())
	if pads.size() < 2 or kadr.waves.size() < 2:
		return true
	for n in 2:
		var ran: Array = kadr.steps.filter(func(row: Dictionary) -> bool: return int(row["wave"]) == n)
		var kinds: Array = ran.map(func(row: Dictionary) -> StringName: return row["kind"])
		check_eq(kinds, kadr.waves[n], "wave %d: its slots as planned" % n)
		var last := float(ran[-1]["t"]) if not ran.is_empty() else -1.0
		check(last <= float(pads[n]["t"]), "wave %d: the pad after its last slot" % n)
		check(kadr.steps.filter(func(row: Dictionary) -> bool: return float(row["t"]) > last and float(row["t"]) < float(pads[n]["t"])).is_empty(), "wave %d: nothing between its last and the pad" % n)
	return true


# --- the doubles -------------------------------------------------------------------------

## The bag of doubles: the paper's (a ring under stamps, a ring with the lines) kadr/paper_weight times, the others
## once; the three new doubles in it from «Характеристика» (the crossed lines from «Анкета»); never one twice running.
func test_the_doubles_bag() -> bool:
	var kadr := _still()
	await physics_frames(2)
	var weight := roundi(Tuning.f(&"kadr/paper_weight", 0.0))
	for section in 4:
		kadr.section = section
		kadr.seed_with(78 + section)
		var pool: Array = WAVE.DOUBLES[section]
		var size := 0
		for id: StringName in pool:
			size += weight if WAVE.PAPER.has(id) else 1
		var draws: Array[StringName] = []
		for i in size * 3:
			draws.append(kadr.wave.draw(WAVE.DOUBLE))
		var bag := draws.slice(0, size)
		for id: StringName in pool:
			check_eq(bag.count(id), weight if WAVE.PAPER.has(id) else 1, "section %d: %s in the bag" % [section, id])
		for i in range(1, draws.size()):
			check(draws[i] != draws[i - 1], "section %d: never twice running (%s at %d)" % [section, draws[i], i])
		for id in NEW_DOUBLES:
			if section >= 1 or id == &"circular+resolution_cross":
				check(pool.has(id), "78.5 section %d has the new double %s" % [section, id])
		var paper := pool.filter(func(id: StringName) -> bool: return WAVE.PAPER.has(id)).size()
		check(paper * weight * 2 > size, "78.5 section %d: the paper's doubles most of the bag (%d of %d)" % [section, paper * weight, size])
	return true


## «Резолюция + печать в просвет»: the line and a stamp at once, the stamp on the line's gap.
func test_a_line_and_a_stamp_in_its_gap() -> bool:
	var kadr := _still()
	await physics_frames(2)
	kadr.section = 1
	for group: StringName in [STAMP.GROUP, RESOLUTION.GROUP]:
		for node in tree.get_nodes_in_group(group):
			node.free()
	kadr.moves.run(&"resolution+stamp_gap")
	var lines := tree.get_nodes_in_group(RESOLUTION.GROUP)
	var stamps := tree.get_nodes_in_group(STAMP.GROUP)
	check_eq(lines.size(), 1, "the line")
	check_eq(stamps.size(), 1, "and the stamp at once")
	if lines.size() == 1 and stamps.size() == 1:
		var line := lines[0]
		var at := (stamps[0] as Node3D).global_position
		var across := at.x if bool(line.get(&"along_z")) else at.z
		check_near(across, float(line.get(&"gap_at")), "the stamp in the line's gap", 0.01)
	# A ring with the crossed lines: a ring and two lines at once.
	kadr.moves.run(&"circular+resolution_cross")
	check_eq(tree.get_nodes_in_group(RESOLUTION.GROUP).size(), 3, "two more lines with the ring")
	return true


# --- fewer stamps late -------------------------------------------------------------------

## From «Взыскания» the single stamps come in every second bag (kadr/stamp_late_share), the other singles in
## each; the volley 3 plates.
func test_fewer_stamps_late() -> bool:
	var kadr := _still()
	await physics_frames(2)
	for section in [2, 3]:
		kadr.section = section
		kadr.seed_with(7850 + section)
		var pool: Array = WAVE.SINGLES[section]
		var draws: Array[StringName] = []
		var others := pool.size() - WAVE.STAMPS.size()
		# Four bags: two without the stamps, two with them.
		for i in others * 2 + pool.size() * 2:
			draws.append(kadr.wave.draw(WAVE.SINGLE))
		for id: StringName in pool:
			var stamp := WAVE.STAMPS.has(id)
			check_eq(draws.count(id), 2 if stamp else 4, "section %d: %s %s" % [section, id, "in every second bag" if stamp else "in each bag"])
		check(not draws.slice(0, others).has(&"stamp"), "section %d: the first bag without the single stamps" % section)
	kadr.section = 1
	kadr.seed_with(7860)
	var early: Array[StringName] = []
	var pool1: Array = WAVE.SINGLES[1]
	for i in pool1.size():
		early.append(kadr.wave.draw(WAVE.SINGLE))
	check(early.has(&"stamp_run"), "«Характеристика»: its stamps in every bag")
	for node in tree.get_nodes_in_group(STAMP.GROUP):
		node.free()
	kadr.section = 2
	kadr.moves.run(&"stamp")
	check_eq(tree.get_nodes_in_group(STAMP.GROUP).size(), 3, "78.5 late: a volley of three (was four)")
	return true
