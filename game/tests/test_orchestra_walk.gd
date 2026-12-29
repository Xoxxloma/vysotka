## The orchestra against a hero who stands by one group and beats it (docs/tasks/122_orchestra_fight.md), stepping the
## shortest way out of each red: every group, with the others and the last of them, drives him off its stand at least
## once in six seconds and a half; no attack comes the hero has no way out of; whoever sees the reds and goes is not struck, whatever comes over what; with groups broken the
## stage strikes no rarer.
extends TestCase

const STAGE := preload("res://tests/stubs/conductor_stage.gd")
const WALKER := preload("res://tests/stubs/stage_walker.gd")
const WAY := preload("res://tests/stubs/stage_way.gd")
const PHRASES := preload("res://enemies/conductor_phrases.gd")
const BLOWS := preload("res://enemies/conductor_blows.gd")
const CLOCK := preload("res://enemies/conductor_clock.gd")
const SOURCE := &"test_orchestra_walk"
const PLAYS_SEC := 36.0
## He is driven off a stand no rarer than once in so long (s); all that time he steps along it out of one red after
## another.
const STANDS_SEC := 5.5
## A red is looked at so long after it shows (s): the hero sees it then.
const REACTION := 0.3
## His own way is not the best one: he may be late out of a red so many times.
const MISSES := 2
## He may spend his dash of his own will as the new red comes, and be left without: so many times in all the fights.
const TRAPS := 3
## The traps are counted over the fights of all of these: one of them tells little.
const SEEDS: Array[int] = [7, 8, 9]
## One fight sways by a blow. Nine a cell, whole / one / two broken: 21.0 / 20.6 / 21.1 before the volleys, 22.2 / 20.7 / 22.2 with them.
const FEWER := 1

var _stage: STAGE
var _all_traps: int = 0


## Knobs a test needs at a value of its own, each with its reason.
func pinned() -> Dictionary[StringName, float]:
	return {
		&"conductor/intro_sec": 0.2,  # the entrance's length is no rule of the fight's
		&"conductor/hp": 200000.0,  # his blows are to break nobody by the way
	}


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if _stage != null:
		_stage.close()
		_stage = null
	super()


func _until(state: Conductor.State) -> void:
	for _tick in 600:
		if _stage.him.state == state:
			return
		await physics_frames(1)
	check(false, "he never comes to %d" % state)


## One fight at a time: the last one's stage goes.
func _leave() -> void:
	_stage.close()
	_stage.hero.queue_free()
	_stage.arena.queue_free()
	_stage = null
	await physics_frames(2)


## Hard enough to end it though it is one blow over several of them (conductor/shared_rest of it).
func _strike(body: Enemy) -> void:
	body.hurtbox.take_hit(HitInfo.make(body.health.max_hp * 2.0, HitInfo.KIND_AREA, _stage.hero))


## The fight's stage `phase` with the groups `out` of it broken, up to its first phrase: the parts have come in.
func _fight(phase: int, out: Array[StringName], seed_of: int = SEEDS[0]) -> void:
	for key: StringName in pinned():
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, pinned()[key])
	_stage = STAGE.new(self)
	_stage.seat()
	_stage.him.seed_with(seed_of)
	await physics_frames(2)
	if phase > 1:
		for section: OrchestraSection in _stage.sections.values():
			_strike(section)
		_strike(_stage.him)
		await _until(Conductor.State.PLAY)
		_strike(_stage.him)
		await _until(Conductor.State.TURN)
		await _until(Conductor.State.PLAY)
		check_eq(_stage.him.phase, phase, "control: the stage")
	else:
		await _until(Conductor.State.PLAY)
		for _tick in 1200:
			if not _stage.him.parts.is_opening():
				break
			await physics_frames(1)
		check(not _stage.him.parts.is_opening(), "control: they have all come in")
	for group in out:
		_strike(_stage.sections[group])
	await physics_frames(2)


## `long` seconds of the fight by `group`: the walker as he ends.
func _walk(group: StringName, long: float) -> WALKER:
	var walker := WALKER.new(_stage)
	walker.take(group)
	_stage.taken.clear()
	for _tick in ceili(long * Engine.physics_ticks_per_second):
		walker.tick(1.0 / Engine.physics_ticks_per_second)
		await physics_frames(1)
	return walker


## The walker by each group in the stage `phase`, `alone` - the rest of them broken: he is driven off its stand, he is
## not struck.
func _check_groups(phase: int, alone: bool) -> bool:
	for group in PHRASES.GROUPS:
		var out: Array[StringName] = []
		if alone:
			out = _others(group)
		await _fight(phase, out)
		var walker := await _walk(group, PLAYS_SEC)
		print("NOTE stage %d, %s, alone %s: by the stand %.1f s, the longest %.1f s, %d dashes, struck %s" % [phase, group, alone, walker.by_stand_sec, walker.longest_stay, walker.dashes, _stage.taken])
		check(walker.longest_stay <= STANDS_SEC, "he stands by the %s for %.1f s" % [group, walker.longest_stay])
		check(_stage.taken.size() <= MISSES, "%s: whoever goes in time is not struck: %s" % [group, _stage.taken])
		await _leave()
	return true


func _others(group: StringName) -> Array[StringName]:
	return PHRASES.GROUPS.filter(func(other: StringName) -> bool: return other != group)


func test_each_group_drives_him_off() -> bool:
	return await _check_groups(1, false)


func test_the_last_group_drives_him_off() -> bool:
	return await _check_groups(1, true)


func test_the_pairs_drive_him_off() -> bool:
	return await _check_groups(2, false)


func test_the_last_group_of_the_second_stage() -> bool:
	return await _check_groups(2, true)


## A group's volley alone, the waltz at its quickest: whoever sees it from any place by the stand and walks is not struck,
## and keeps his dash.
func test_a_volley_is_walked_out_of() -> bool:
	await _fight(1, [])
	_stage.hold()
	var him := _stage.him
	him.orchestra.drop()
	him.music.pace = 1.0 + him.tune(&"conductor/tempo_most")
	var step := 1.0 / Engine.physics_ticks_per_second
	for group in PHRASES.GROUPS:
		var walker := WALKER.new(_stage)
		var section := _stage.sections[group]
		var spots := walker.grid.spots(0.75).filter(func(at: Vector3) -> bool: return section.reach_to(at) <= WALKER.FIST)
		check(spots.size() >= 20, "all round it: %d places" % spots.size())
		for at: Vector3 in spots:
			walker.take(group, at)
			_stage.taken.clear()
			var count := him.clock.count
			while him.clock.count == count:
				him.clock.tick(step)
			check(him.orchestra.begin(PHRASES.VOLLEY, group) > 0, "%s: laid" % group)
			while not him.blows.under_way().is_empty():
				walker.tick(step)
				await physics_frames(1)
				him.clock.tick(step)
				him.blows.tick()
			check(_stage.taken.is_empty(), "the %s, from %s: struck" % [group, section.to_local(at)])
		check_eq(walker.dashes, 0, "the %s: on foot" % group)
	return true


## Each new red the walker sees, over all he was getting out of: he can get out of them all, from where he is and with
## his dash as it is. At the hottest: the last group, his own attacks over it.
func test_no_attack_is_without_a_way_out() -> bool:
	for phase: int in [1, 2]:
		for group in PHRASES.GROUPS:
			for seed_of in SEEDS:
				await _fight(phase, _others(group), seed_of)
				var walker := WALKER.new(_stage)
				walker.take(group)
				var traps := await _traps(walker, PLAYS_SEC)
				print("NOTE stage %d, the last %s, seed %d: no way out of %s" % [phase, group, seed_of, traps])
				_all_traps += traps.size()
				await _leave()
	check(_all_traps <= TRAPS, "attacks without a way out: %d" % _all_traps)
	return true


## The attacks he had no way out of in `long` seconds, he had one before each.
func _traps(walker: WALKER, long: float) -> Array[StringName]:
	var way := WAY.new(walker.grid, _stage.him.clock)
	var out: Array[StringName] = []
	var late: Array[BLOWS.Blow] = []
	var seen: Dictionary[BLOWS.Blow, float] = {}
	for _tick in ceili(long * Engine.physics_ticks_per_second):
		walker.tick(1.0 / Engine.physics_ticks_per_second)
		await physics_frames(1)
		var known: Array[BLOWS.Blow] = []
		var new: Array[BLOWS.Blow] = []
		for blow in _stage.him.blows.under_way():
			if blow.red == null:
				continue
			var before: float = seen.get(blow, 0.0)
			seen[blow] = before + 1.0 / Engine.physics_ticks_per_second
			if before >= REACTION:
				known.append(blow)
			elif seen[blow] >= REACTION:
				new.append(blow)
		# In a dash he goes on from its end.
		late.append_array(new)
		if late.is_empty() or _stage.hero.is_dashing():
			continue
		var hero := _stage.hero
		var rest := 0.0 if hero.get_dash_charges() > 0 else (1.0 - hero.dash_recharge_share()) * Tuning.f(&"player/dash_cooldown", 0.6)
		late = late.filter(func(blow: BLOWS.Blow) -> bool: return blow.red != null)
		known = known.filter(func(blow: BLOWS.Blow) -> bool: return not late.has(blow))
		if not way.is_open(hero.global_position, rest, known + late) and way.is_open(hero.global_position, rest, known):
			out.append(late[0].tag)
		late.clear()
	return out


## With each group broken the stage strikes no rarer than whole; the second one by FEWER at the most.
func test_the_fewer_play_the_denser_it_is() -> bool:
	for phase: int in [1, 2]:
		var whole := 0
		for out: Array in [[], [PHRASES.DRUMS], [PHRASES.DRUMS, PHRASES.STRINGS]]:
			await _fight(phase, Array(out, TYPE_STRING_NAME, &"", null))
			var beats: Dictionary[Vector2i, bool] = {}
			var from := _stage.him.clock.count
			_stage.him.blows.landed.connect(func(blow: BLOWS.Blow) -> void: beats[Vector2i(blow.tag.hash(), blow.strikes)] = true)
			await _walk(PHRASES.BRASS, PLAYS_SEC)
			var blows := roundi(beats.size() * 24.0 / (_stage.him.clock.count - from))
			print("NOTE stage %d, %d broken: %d blows in eight bars" % [phase, out.size(), blows])
			check(blows >= whole - (FEWER if phase == 2 else 0), "stage %d, %d broken: %d blows in eight bars, %d of the whole one" % [phase, out.size(), blows, whole])
			whole = blows if out.is_empty() else whole
			await _leave()
	return true
