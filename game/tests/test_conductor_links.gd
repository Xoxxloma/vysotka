## The Conductor's links (docs/tasks/121_conductor_rework.md): each goes in its order, every attack warns before it
## strikes, a group broken takes its attacks out of the link, a series ends in the forte, the stage's own times between
## two attacks kept.
extends TestCase

const STAGE := preload("res://tests/stubs/conductor_stage.gd")
const PRIMA := preload("res://enemies/prima.tscn")
const LINKS := preload("res://enemies/conductor_links.gd")
const SOURCE := &"test_conductor_links"
## The plan's own words for each link (the document's tables), not the code's.
const PLAN: Dictionary[StringName, Array] = {
	&"o1": [&"legato", &"legato", &"glissando"],
	&"o2": [&"tush", &"fanfare", &"tush"],
	&"o3": [&"timpani", &"cymbals", &"timpani"],
	&"o4": [&"glissando", &"timpani", &"legato"],
	&"o5": [&"legato", &"fanfare", &"legato"],
	&"o6": [&"cymbals", &"tush"],
	&"o7": [&"prima", &"timpani", &"prima"],
	&"d1": [&"upbeat", &"sweep", &"lunge", &"forte"],
	&"d2": [&"lunge", &"cadence", &"forte"],
	&"c1": [&"upbeat", &"cadence", &"timpani", &"lunge", &"lunge", &"lunge"],
	&"c2": [&"legato", &"lunge", &"sweep", &"sweep", &"forte"],
	&"chandelier": [&"chandelier"],
	&"c3": [&"fanfare", &"upbeat", &"cymbals", &"lunge", &"lunge", &"forte"],
}
## A series of stage 2 by who plays to it.
const PLAYED_TO: Dictionary[StringName, Dictionary] = {
	&"d3": {
		&"": [&"upbeat", &"sweep", &"sweep", &"lunge", &"lunge", &"forte"],
		&"strings": [&"upbeat", &"sweep", &"sweep", &"lunge", &"legato", &"lunge", &"forte"],
		&"brass": [&"upbeat", &"sweep", &"sweep", &"lunge", &"lunge", &"fanfare", &"forte"],
	},
	&"d4": {
		&"": [&"lunge", &"lunge", &"cadence", &"forte"],
		&"strings": [&"lunge", &"legato", &"lunge", &"cadence", &"forte"],
		&"brass": [&"lunge", &"lunge", &"cadence", &"fanfare", &"forte"],
		&"drums": [&"lunge", &"lunge", &"cadence", &"timpani", &"forte"],
	},
}

var _stage: STAGE


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if _stage != null:
		_stage.close()
		_stage = null
	super()


func _set_stage(hero_at: Vector3 = Vector3(0.0, 0.0, 3.0)) -> void:
	_stage = STAGE.new(self, hero_at)
	_stage.seat()
	_stage.hold()
	_stage.him.orchestra.call_prima = func(at: Vector3) -> Prima: return _stage.enemy(PRIMA, at) as Prima


static func _words(attacks: Array[StringName]) -> Array:
	return attacks.map(func(attack: StringName) -> StringName: return LINKS.look_word(attack))


func test_each_link_goes_in_its_order() -> bool:
	_set_stage()
	await physics_frames(2)
	for id: StringName in PLAN:
		_stage.him.orchestra.solo = LINKS.SOLO.has(id)
		check(await _stage.play_link(id, LINKS.GROUPS), "%s ends" % id)
		check_eq(_words(_stage.order()), PLAN[id], "%s: its order" % id)
	return true


func test_a_series_of_stage_2_is_played_to_by_one_group() -> bool:
	_set_stage()
	await physics_frames(2)
	for id: StringName in PLAYED_TO:
		for group: StringName in PLAYED_TO[id]:
			var groups: Array[StringName] = []
			if group != &"":
				groups.append(group)
			check(await _stage.play_link(id, groups), "%s with `%s` ends" % [id, group])
			check_eq(_words(_stage.order()), PLAYED_TO[id][group], "%s with `%s`" % [id, group])
	return true


## Whatever is played at once, no more than two attacks lie on the floor: there is a place to go.
func test_no_more_than_two_attacks_at_once() -> bool:
	_set_stage()
	await physics_frames(2)
	var him := _stage.him
	var stays := _stage.hero.global_position
	for id: StringName in LINKS.LINKS:
		him.orchestra.solo = LINKS.SOLO.has(id)
		var by_groups: Array[Array] = [LINKS.GROUPS]
		if LINKS.SERIES[2].has(id):
			by_groups = [[LINKS.STRINGS] as Array[StringName], [LINKS.BRASS] as Array[StringName], [LINKS.DRUMS] as Array[StringName]]
		for groups: Array[StringName] in by_groups:
			var most: Array[int] = [0]
			await _stage.play_link(id, groups, func(_second: float) -> Vector3:
				most[0] = maxi(most[0], him.blows.shown().size())
				return stays)
			check(most[0] <= 2, "%s %s: %d attacks at once" % [id, groups, most[0]])
	return true


## His coda has no pauses, but each step still waits for the one before it: never a heap of reds.
func test_the_coda_plays_step_by_step() -> bool:
	_set_stage()
	await physics_frames(2)
	var him := _stage.him
	him.orchestra.solo = true
	var stays := _stage.hero.global_position
	for id: StringName in LINKS.SOLO:
		var most: Array[int] = [0]
		var count := func(_second: float) -> Vector3:
			most[0] = maxi(most[0], him.blows.shown().size())
			return stays
		check(await _stage.play_link(id, LINKS.GROUPS, count, 0.0), "%s ends" % id)
		check_eq(_words(_stage.order()), PLAN[id], "%s: its order" % id)
		check(most[0] <= 2, "%s: %d attacks at once" % [id, most[0]])
	return true


## The cymbals' passage beside the brass's stand: its far end is past the wall, it strikes who stays in it all the same.
func test_the_passage_strikes_by_the_wall() -> bool:
	_set_stage(Vector3(8.0, 0.0, -3.0))
	await physics_frames(2)
	_stage.him.orchestra.begin(LINKS.CYMBALS, LINKS.LANE)
	for _step in 120:
		await _stage.play(1.0 / 60.0)
	check_eq(_stage.taken, [LINKS.CYMBALS] as Array[StringName], "struck once")
	return true


## The first blow to reach a hero who stands comes no sooner than its attack's warning.
func test_no_attack_strikes_before_its_warning() -> bool:
	_set_stage()
	await physics_frames(2)
	var him := _stage.him
	for id: StringName in [&"o1", &"o2", &"o3", &"o6", &"d1", &"d2"]:
		await _stage.play_link(id, LINKS.GROUPS)
		check(not _stage.taken.is_empty(), "%s: who stands still is struck" % id)
		for index in _stage.taken.size():
			var last := -INF
			for row in _stage.begun:
				if row[0] == _stage.taken[index] and row[1] <= _stage.taken_at[index]:
					last = row[1]
			var warn := him.tune(StringName("conductor/%s_warn" % LINKS.look_word(_stage.taken[index])))
			# Two of one attack may overlap: then the blow is the first one's.
			var first: float = _stage.begun.filter(func(row: Array) -> bool: return row[0] == _stage.taken[index])[0][1]
			check(_stage.taken_at[index] - first >= warn - 0.04, "%s: %s at %.2f, begun at %.2f" % [id, _stage.taken[index], _stage.taken_at[index], last])
	return true


## Legato: the other half's red comes so long after the first one's; the half it is not over is free till then.
func test_the_two_waves_leave_a_half_free() -> bool:
	_set_stage(Vector3(0.0, 0.0, 3.0))
	await physics_frames(2)
	var him := _stage.him
	var next := him.tune(&"conductor/legato_next")
	var reach := 24.0 / him.tune(&"conductor/legato_speed")
	# Over the line in the first warning, back over it once the first wave has gone by the middle.
	var back_at := him.tune(&"conductor/legato_warn") + reach * 0.5 + 0.2
	await _stage.play_link(&"o1", [LINKS.STRINGS], func(second: float) -> Vector3:
		return Vector3(0.0, 0.0, -2.0 if second > 0.5 and second < back_at else 2.0))
	var first: float = _stage.begun[0][1]
	var second_at: float = _stage.begun[1][1]
	check(absf(second_at - first - next) < 0.05, "the other half after %.2f" % next)
	check(not _stage.taken.has(LINKS.LEGATO), "stepped over and back: %s" % [_stage.taken])
	return true


## A step into a strip that has burst is out of the glissando; one stands in it and is struck once.
func test_the_glissando_is_stepped_behind() -> bool:
	_set_stage(Vector3(0.0, 0.0, 4.0))
	await physics_frames(2)
	var him := _stage.him
	var deep := PalaceRooms.BOSS_STAGE_SIZE.y / 8.0
	var links: Array[StringName] = [LINKS.STRINGS]
	await _stage.play_link(&"o4", links, func(_second: float) -> Vector3: return Vector3(0.0, 0.0, 2.0))
	check_eq(_stage.taken.count(LINKS.GLISSANDO), 1, "standing: once")
	var row := 5
	var burst := him.tune(&"conductor/glissando_warn") + him.tune(&"conductor/glissando_gap") * (row - 1)
	await _stage.play_link(&"o4", links, func(second: float) -> Vector3:
		return Vector3(0.0, 0.0, -9.0 + deep * (row + 0.5 if second < burst + 0.06 else row - 0.5)))
	check(not _stage.taken.has(LINKS.GLISSANDO), "a step behind it: %s" % [_stage.taken])
	return true


## The fanfare blows a hero who stands in it off about five metres.
func test_the_fanfare_blows_the_hero_off() -> bool:
	_set_stage(Vector3(0.0, 0.0, 0.0))
	await physics_frames(2)
	var him := _stage.him
	him.orchestra.begin(LINKS.FANFARE, LINKS.HERO)
	var from := _stage.hero.global_position
	for _step in 120:
		him.blows.tick(1.0 / 60.0)
		await physics_frames(1)
	var gone := Flat.distance(_stage.hero.global_position, from)
	check(gone > 4.0 and gone < 6.5, "blown off %.1f m" % gone)
	return true


## A group broken in a link: what it has begun goes, what it had to come drops out, the link goes on to its end.
func test_a_group_forgotten_drops_out() -> bool:
	_set_stage()
	await physics_frames(2)
	_stage.him.score.play(&"o5", LINKS.GROUPS, 0.4)
	_stage.him.score.tick(0.016)
	_stage.him.score.forget(LINKS.STRINGS)
	_stage.taken.clear()
	for _step in 600:
		if _stage.him.score.is_over():
			break
		await _stage.play(1.0 / 60.0)
	check(_stage.him.score.is_over(), "to its end")
	check_eq(_words(_stage.him.score.played), [&"legato", &"fanfare"], "the brass alone")
	check(not _stage.taken.has(LINKS.LEGATO), "the wave begun has gone")
	return true


## A lunge into the fallen chandelier holds him for conductor/stuck_sec; past it he hops away as ever.
func test_a_lunge_into_the_chandelier_holds_him() -> bool:
	_set_stage(Vector3(0.0, 0.0, 6.0))
	await physics_frames(2)
	var him := _stage.him
	him.global_position = Vector3(0.0, 0.0, 0.0)
	him.orchestra.chandelier.lay(Vector3(0.0, 0.0, 3.2), him.tune(&"conductor/chandelier_body"))
	him.duel.begin(LINKS.LUNGE, LINKS.ANY)
	var held := 0.0
	for _step in 600:
		if not him.duel.is_busy():
			break
		await _stage.play(1.0 / 60.0)
		if him.duel.step == Conductor.DUEL.Step.STUCK:
			held += 1.0 / 60.0
	check(absf(held - him.tune(&"conductor/stuck_sec")) < 0.1, "held %.2f s" % held)
	return true


## Nobody stands under what fell, and it is in everybody's way till the next one.
func test_the_chandelier_lies_in_the_way() -> bool:
	_set_stage(Vector3(2.0, 0.0, 3.0))
	await physics_frames(2)
	await _stage.play_link(&"chandelier", LINKS.GROUPS)
	check_eq(_stage.taken, [LINKS.CHANDELIER] as Array[StringName], "who stands under it is struck")
	var lies := _stage.him.orchestra.chandelier.lies
	var at := Vector2(_stage.hero.global_position.x, _stage.hero.global_position.z)
	check(lies.has_area() and not lies.has_point(at), "it lies, the hero out from under it")
	check_eq(_stage.arena.layout.blocks.count(lies), 1, "in the way of all")
	await _stage.play_link(&"chandelier", LINKS.GROUPS)
	check_eq(_stage.arena.layout.blocks.size(), 1, "the last one alone lies")
	return true


## The Prima runs the whole stage through; from a wall or a stand she falls and says so.
func test_the_prima_runs_the_stage_through() -> bool:
	_set_stage(Vector3(4.0, 0.0, 5.0))
	await physics_frames(2)
	var her := _stage.enemy(PRIMA, Vector3(-10.0, 0.0, 5.0)) as Prima
	var crashes: Array[Vector3] = []
	her.crashed.connect(func(at: Vector3) -> void: crashes.append(at))
	her.order(Vector3.RIGHT, 30.0)
	var warned := 0
	for _step in 600:
		if not crashes.is_empty():
			break
		warned += int(her.is_pirouetting() and her.global_position.x < -9.0)
		await physics_frames(1)
	check(warned > 20, "she warns before she runs: %d ticks" % warned)
	check(not crashes.is_empty() and crashes[0].x > 9.0, "to the far wall: %s" % [crashes])
	check(not her.is_dancing(), "her dance is over")
	check_eq(_stage.taken.size(), 1, "who stands in her way is struck once: %s" % [_stage.taken])
	for _step in 600:
		if not is_instance_valid(her):
			break
		await physics_frames(1)
	check(not is_instance_valid(her), "she runs off")
	return true


## Called out behind the drums' stand she comes from its side, at the hero all the same.
func test_the_prima_runs_at_the_hero_round_a_stand() -> bool:
	_set_stage(Vector3(2.0, 0.0, 5.0))
	await physics_frames(2)
	var called: Array[Prima] = []
	_stage.him.orchestra.call_prima = func(at: Vector3) -> Prima:
		called.append(_stage.enemy(PRIMA, at) as Prima)
		return called[0]
	_stage.him.orchestra.begin(LINKS.PRIMA, LINKS.ACROSS)
	check_eq(called.size(), 1, "control: she is called")
	var way := Flat.of(_stage.hero.global_position - called[0].global_position).normalized()
	check(called[0].facing.dot(way) > 0.99, "at the hero: %s, he is %s" % [called[0].facing, way])
	return true
