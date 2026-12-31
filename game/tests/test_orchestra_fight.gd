## The orchestra's fight (docs/tasks/122_orchestra_fight.md): every blow on a beat of the waltz (all playing - on a
## bar's first) after the whole of its warning; one health for all; the Conductor covered and never dead while a group plays; a group broken takes its red with
## it and is silent; a quarter of his share at the most goes in his window, the stage ends as he plays alone; a group beaten
## for two seconds strikes back; each attack strikes whoever stands still. The waltz is as loud from the first beat to the
## finale; it trips as a group breaks and goes on quicker, the blows, his hands and the group's musicians with it.
extends TestCase

const STAGE := preload("res://tests/stubs/conductor_stage.gd")
const PHRASES := preload("res://enemies/conductor_phrases.gd")
const BLOWS := preload("res://enemies/conductor_blows.gd")
const CLOCK := preload("res://enemies/conductor_clock.gd")
const FIGURES := preload("res://art/conductor_figures.gd")
const SOURCE := &"test_orchestra_fight"
const LIMIT := 60.0
const BAR := CLOCK.BEAT * CLOCK.BEATS
## The fight played by hand goes a beat in so many steps.
const FINE := 12

var _stage: STAGE
var _title: String = ""
var _share: float = -1.0


## Knobs a test needs at a value of its own, each with its reason.
func pinned() -> Dictionary[StringName, float]:
	return {
		&"conductor/intro_sec": 0.2,  # the entrance's length is no rule of the fight's
		&"conductor/final_sec": 0.6,  # nor the finale's
	}


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if Events.boss_bar_changed.is_connected(_hear_bar):
		Events.boss_bar_changed.disconnect(_hear_bar)
	if _stage != null:
		_stage.close()
		_stage = null
	super()


func _hear_bar(title: String, share: float, _glass: bool, _marks: PackedFloat32Array) -> void:
	_title = title
	_share = share


func _fight(hero: Vector3 = Vector3(0.0, 0.0, 5.0)) -> Conductor:
	for key: StringName in pinned():
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, pinned()[key])
	if not Events.boss_bar_changed.is_connected(_hear_bar):
		Events.boss_bar_changed.connect(_hear_bar)
	_stage = STAGE.new(self, hero)
	_stage.seat()
	await physics_frames(2)
	return _stage.him


## One fight at a time: the last one's hero and stage go, or the next one is fought over them.
func _leave() -> void:
	_stage.close()
	_stage.hero.queue_free()
	_stage.arena.queue_free()
	_stage = null
	await physics_frames(2)


func _until(done: Callable, limit: float = LIMIT) -> bool:
	for _step in ceili(limit * Engine.physics_ticks_per_second):
		if done.call():
			return true
		await physics_frames(1)
	return false


func _playing(him: Conductor) -> bool:
	return await _until(func() -> bool: return him.state == Conductor.State.PLAY and not him.blows.shown().is_empty())


func _hit(body: Enemy, amount: float, kind: StringName = HitInfo.KIND_MELEE) -> float:
	var hit := HitInfo.make(amount, kind, _stage.hero)
	return hit.amount if body.hurtbox.take_hit(hit) else 0.0


## The bar's health of the stages to come.
func _later(him: Conductor) -> float:
	return him.health.max_hp * (1.0 - him.phase * 0.5)


func _break(kind: StringName) -> void:
	_hit(_stage.sections[kind], _stage.sections[kind].health.max_hp * 2.0)
	await physics_frames(2)


# --- the beat --------------------------------------------------------------------------------

## The waltz sounds, quicker with each group broken in the middle of a phrase, and the world slows by the way: from its
## red to its blow no blow is quicker than promised, and all but those that run beat by beat land on a bar's first beat.
func test_blows_land_on_the_waltz() -> bool:
	var him := await _fight()
	him.music.place = 20.0
	var broken_at: Dictionary[int, StringName] = {700: PHRASES.STRINGS, 1230: PHRASES.BRASS, 1710: PHRASES.DRUMS}
	var paces: Dictionary[float, int] = {}
	var own: Array[float] = [0.0]
	var seen: Dictionary[BLOWS.Blow, float] = {}
	var least: Array[float] = [INF]
	var off: Array[float] = [0.0]
	var landed: Array[int] = [0]
	var running: Array[StringName] = [PHRASES.SCALE, PHRASES.SLIDE, PHRASES.THREE, PHRASES.ROLL, PHRASES.SWEEP]
	him.blows.landed.connect(func(blow: BLOWS.Blow) -> void:
		landed[0] += 1
		paces[him.music.pace] = paces.get(him.music.pace, 0) + 1
		if seen.has(blow):
			least[0] = minf(least[0], own[0] - seen[blow] - (blow.strikes - blow.shows) * CLOCK.BEAT)
		if not running.has(blow.tag):
			# With a group broken they go on any beat, whole - on a bar's first.
			var every := BAR if him.orchestra.live().size() == PHRASES.GROUPS.size() else CLOCK.BEAT
			var past := fposmod(him.music.place - FIGURES.FIRST_BAR, every)
			off[0] = maxf(off[0], minf(past, every - past)))
	var step := 1.0 / Engine.physics_ticks_per_second
	for tick in 60 * 45:
		var slow := 0.25 if tick % 400 < 50 else 1.0
		WorldTime.set_own(him, slow)
		if broken_at.has(tick):
			_hit(_stage.sections[broken_at[tick]], INF)
		him.music.pace_heard = him.music.pace
		him.music.place += step * him.music.pace
		own[0] += step * slow * him.music.pace
		await physics_frames(1)
		for blow in him.blows.under_way():
			if blow.red != null and not seen.has(blow):
				seen[blow] = own[0]
	WorldTime.set_own(him, 1.0)
	check(landed[0] > 60, "the orchestra plays on: %d blows" % landed[0])
	check_eq(paces.size(), 4, "at every tempo: %s" % paces)
	for pace in paces:
		check(paces[pace] >= 4, "x%.2f: %d blows" % [pace, paces[pace]])
	check(least[0] >= -(CLOCK.SLACK + step * 1.5), "no warning is short: %.3f s" % least[0])
	check(off[0] <= step * 2.5, "on its beat of the waltz: %.3f s off" % off[0])
	return true


## One loudness for the whole fight; with each group broken the waltz trips once and goes on a step quicker, through his
## window and alone too; the next stage slows it down, a step quicker than the last one began.
func test_the_waltz_never_goes_quiet() -> bool:
	Tuning.add_modifier(SOURCE, &"conductor/stages", Tuning.Op.SET, 2.0)  # the next stage's tempo is asked for
	var him := await _fight()
	var trips: Array[int] = [0]
	him.music.stumbled.connect(func() -> void: trips[0] += 1)
	check(await _playing(him), "it begins")
	var loud := him.music.gain_db
	var step := him.tune(&"conductor/tempo_step")
	check(step > 0.0, "control: a broken group quickens it")
	check_near(him.music.pace, 1.0, "as it was recorded", 0.0001)
	for kind: StringName in _stage.sections.keys():
		await _break(kind)
		check_near(him.music.pace, 1.0 + step * trips[0], "%s broken: a step quicker" % kind, 0.0001)
		check_eq(him.music.gain_db, loud, "%s broken: as loud" % kind)
	check_eq(trips[0], 3, "a trip a group")
	check_eq(him.state, Conductor.State.OPEN, "control: his window")
	check(await _until(func() -> bool: return him.state == Conductor.State.PLAY, 9.0), "control: alone")
	check_near(him.music.pace, 1.0 + step * 3.0, "alone: as quick", 0.0001)
	check_eq(him.music.gain_db, loud, "alone: as loud")
	_hit(him, him.health.max_hp)
	await physics_frames(2)
	check_eq(him.phase, 2, "control: the next stage")
	check_near(him.music.pace, 1.0 + step, "its tempo: back, a step over the first one's", 0.0001)
	check_eq(him.music.gain_db, loud, "as loud")
	check_eq(trips[0], 3, "no trip for a stage")
	return true


## At the waltz's quickest: his pair shows the chord's place till the blow and no longer, the piano's light is all red
## by it and not before.
func test_hands_and_musicians_end_with_the_blow() -> bool:
	var him := await _fight()
	_stage.hold()
	him.steps.lay_if_bare()
	him.music.pace = 1.12
	var look := him.get_node(^"Visual/Look") as Conductor.LOOK
	look.hear(him.music, 1)
	var section := _stage.sections[PHRASES.DRUMS]
	var its_look := section.visual.get_node(^"Look") as OrchestraSection.LOOK
	var pair := PHRASES.GROUPS.find(PHRASES.DRUMS)
	var red := OrchestraSection.LOOK.COLOR_WARN
	var struck: Array[int] = [-1]
	him.blows.landed.connect(func(_blow: BLOWS.Blow) -> void: struck[0] = maxi(struck[0], 0))
	var shown := 0
	var late := 0
	var last_red := red
	var half_red := red
	var begun := false
	for _tick in 180:
		if him.clock.tick(1.0 / Engine.physics_ticks_per_second) and him.clock.is_downbeat() and not begun:
			begun = true
			him.orchestra.begin(PHRASES.CHORD, PHRASES.HERO)
		him.blows.tick()
		him.orchestra.tick()
		if struck[0] < 0:
			last_red = its_look.spot.light_color
			half_red = last_red if shown == 20 else half_red
		await physics_frames(1)
		if look.arms.points[pair] != Vector3.ZERO:
			shown += 1 if struck[0] < 0 else 0
			late += 0 if struck[0] < 0 else 1
	var warned := PHRASES.WARN[PHRASES.CHORD] * CLOCK.BEAT / him.music.pace * Engine.physics_ticks_per_second
	check(struck[0] == 0, "control: it struck")
	check(absf(shown - warned) <= 3.0 and late <= 3, "his hands: %d ticks of %.1f before it, %d after" % [shown, warned, late])
	check(_off_colour(last_red, red) < 0.05 and _off_colour(half_red, red) > 0.1, "its light: %.2f at the blow, %.2f half way" % [_off_colour(last_red, red), _off_colour(half_red, red)])
	return true


func _off_colour(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


## No empty bar: from the first phrase on something red is on its way, or comes sooner than in a bar.
func test_it_never_pauses() -> bool:
	var him := await _fight()
	check(await _playing(him), "it begins")
	var longest := 0
	var now := 0
	for _tick in 60 * 50:
		await physics_frames(1)
		now = 0 if not him.blows.shown().is_empty() else now + 1
		longest = maxi(longest, now)
	check(longest < floori(BAR * Engine.physics_ticks_per_second), "no pause: %d ticks" % longest)
	return true


func test_the_piano_begins_and_he_answers_each_group() -> bool:
	var him := await _fight()
	var tags: Array[StringName] = []
	him.blows.landed.connect(func(blow: BLOWS.Blow) -> void:
		if tags.is_empty() or tags.back() != blow.tag:
			tags.append(blow.tag))
	await _until(func() -> bool: return tags.count(PHRASES.QUARTERS) > 0)
	var his: Array[StringName] = [PHRASES.THREE, PHRASES.SWEEP]
	check_eq(tags.filter(func(tag: StringName) -> bool: return tag != PHRASES.STAND), [
		PHRASES.CHORD, PHRASES.LINES, PHRASES.FAN, his[1],
		PHRASES.CHORD, PHRASES.SCALE, his[0], his[1], PHRASES.LINES, PHRASES.SLIDE, his[0], his[1],
		PHRASES.FAN, PHRASES.BLAST, his[0], his[1], PHRASES.ROLL, PHRASES.SCATTER, PHRASES.QUARTERS,
	] as Array[StringName], "they come in one by one; the piano, the strings, the brass, the kettledrums, his batons between")
	return true


# --- one health ------------------------------------------------------------------------------

## Till the parts have come in, he among them there and back, one attack at a time is on the floor, beaten or not.
func test_the_parts_come_in_one_at_a_time() -> bool:
	var him := await _fight()
	check(await _playing(him), "it begins")
	var tags: Array[StringName] = []
	him.blows.landed.connect(func(blow: BLOWS.Blow) -> void: tags.append(blow.tag))
	var most := 0
	for _tick in roundi(LIMIT * Engine.physics_ticks_per_second):
		if tags.count(PHRASES.SWEEP) >= 2:
			break
		_hit(_stage.sections[PHRASES.DRUMS], 0.1)
		var kinds: Dictionary[StringName, bool] = {}
		for blow in him.blows.under_way():
			kinds[blow.tag] = true
		most = maxi(most, kinds.size())
		await physics_frames(1)
	check_eq(him.orchestra.live().size(), PHRASES.GROUPS.size(), "control: all play")
	check_eq(tags.count(PHRASES.SWEEP), 2, "control: he comes in last, there and back: %s" % [tags])
	check_eq(most, 1, "one attack at a time")
	return true


func test_the_bar_is_one_for_all() -> bool:
	var him := await _fight()
	check_eq(_title, Strings.of(&"ENEMY_ORCHESTRA"), "its name")
	var whole := him.health.hp
	for section: OrchestraSection in _stage.sections.values():
		var had := section.health.hp
		_hit(section, 70.0)
		check(section.health.hp < had, "%s is hurt" % section.kind)
		check_near(whole - him.health.hp, had - section.health.hp, "%s: the bar loses what it lost" % section.kind, 0.01)
		whole = him.health.hp
		# The next blow is another swing: of one over several bodies the others lose a share (test_orchestra_shared.gd).
		await physics_frames(2)
	var dealt := 40.0
	_hit(him, dealt)
	check_near(whole - him.health.hp, dealt * him.tune(&"conductor/covered_share"), "he is covered", 0.01)
	check_near(_share, him.health.hp / him.health.max_hp, "the bar on the screen shows it")
	return true


func test_he_never_dies_while_a_group_plays() -> bool:
	var him := await _fight()
	await _break(PHRASES.STRINGS)
	await _break(PHRASES.BRASS)
	for _blow in 20:
		_hit(him, him.health.max_hp)
		await physics_frames(1)
	check(not him.is_final() and him.health.hp > _stage.sections[PHRASES.DRUMS].health.hp, "the last group holds him up")
	await _break(PHRASES.DRUMS)
	check_eq(him.state, Conductor.State.OPEN, "all silent: he is open")
	check(him.health.hp - _later(him) <= 2.0 and not him.is_final(), "with his last point: %.2f" % (him.health.hp - _later(him)))
	return true


func test_a_broken_group_takes_its_red_with_it() -> bool:
	var him := await _fight()
	check(await _playing(him), "it begins")
	check(him.blows.shown().has(PHRASES.CHORD), "with the piano")
	await _break(PHRASES.DRUMS)
	check(not him.blows.shown().any(func(tag: StringName) -> bool: return PHRASES.GROUP_OF.get(tag, &"") == PHRASES.DRUMS), "its red goes at once")
	var tags: Dictionary[StringName, int] = {}
	him.blows.landed.connect(func(blow: BLOWS.Blow) -> void: tags[blow.tag] = tags.get(blow.tag, 0) + 1)
	check(await _until(func() -> bool: return him.blows.shown().has(PHRASES.LINES), BAR * 1.5), "the next part comes in from the next bar")
	await seconds(40.0)
	for tag: StringName in tags:
		var group: StringName = PHRASES.GROUP_OF.get(tag, &"")
		check(group != PHRASES.DRUMS, "%s is silent to the stage's end" % tag)
	check(tags.has(PHRASES.THREE), "he plays too")
	check(tags.has(PHRASES.LINES) and tags.has(PHRASES.FAN), "the rest play on")
	return true


func test_his_share_out_ends_the_stage() -> bool:
	var him := await _fight()
	for kind: StringName in _stage.sections.keys():
		await _break(kind)
	check_eq(him.state, Conductor.State.OPEN, "his window")
	check(him.blows.shown().is_empty(), "nothing strikes in it")
	var whole := him.health.hp
	_hit(him, 50.0)
	check_near(whole - him.health.hp, 50.0, "open: the whole blow", 0.01)
	_hit(him, him.health.max_hp)
	var left := _later(him) + (whole - _later(him)) * 0.75
	check_near(him.health.hp, left, "a quarter of his share at the most", 0.01)
	check_eq(him.state, Conductor.State.RISE, "and he gets up at once")
	_hit(him, 20.0)
	check_near(him.health.hp, left - 20.0, "getting up: the whole blow", 0.01)
	var alone: Dictionary[StringName, bool] = {}
	him.blows.landed.connect(func(blow: BLOWS.Blow) -> void: alone[blow.tag] = true)
	check(await _until(func() -> bool: return him.state == Conductor.State.PLAY, 2.0), "he plays alone")
	await seconds(12.0)
	for tag: StringName in [PHRASES.SWEEP, PHRASES.TAP, PHRASES.THREE]:
		check(alone.has(tag), "alone: %s" % tag)
	var had := him.health.hp
	_hit(him, 50.0)
	check_near(had - him.health.hp, 50.0, "alone: the whole blow still", 0.01)
	_hit(him, him.health.max_hp)
	for _blow in 3:
		_hit(him, him.health.max_hp)
	await physics_frames(2)
	check_eq(him.phase, 2, "his share out: the next stage, one on")
	return true


## The second stage: every group is back, two voices at once, never cold; for a broken voice he strikes; his share out in
## the last solo - the finale.
func test_the_second_stage() -> bool:
	var him := await _fight()
	await _through_a_stage(him)
	check_eq(him.phase, 2, "the second stage")
	check_near(him.health.hp, him.health.max_hp * 0.5, "half of the bar is left", 1.0)
	check_eq(him.orchestra.live().size(), 3, "every group is back")
	check_near(_stage.sections[PHRASES.BRASS].health.hp, _stage.sections[PHRASES.BRASS].health.max_hp, "whole", 0.01)
	var together: Dictionary[String, bool] = {}
	var tags: Dictionary[StringName, bool] = {}
	var off_bar: Array[int] = [0]
	var hear := func(blow: BLOWS.Blow) -> void:
		tags[blow.tag] = true
		off_bar[0] += 1 if blow.tag == PHRASES.FAN and blow.strikes % CLOCK.BEATS != 0 else 0
		for other in him.blows.shown():
			together["%s %s" % [blow.tag, other]] = true
	him.blows.landed.connect(hear)
	await seconds(40.0)
	for pair: Array in [[PHRASES.CHORD, PHRASES.SCATTER], [PHRASES.LINES, PHRASES.FAN], [PHRASES.QUARTERS, PHRASES.ROLL]]:
		check(together.has("%s %s" % pair) or together.has("%s %s" % [pair[1], pair[0]]), "at once: %s" % [pair])
	check(off_bar[0] > 0, "no cooler than with a group broken: the fan does not wait for a bar")
	await _break(PHRASES.STRINGS)
	tags.clear()
	await seconds(30.0)
	check(tags.has(PHRASES.FAN) and tags.has(PHRASES.TAP) and not tags.has(PHRASES.LINES), "the strings broken: he strikes for them: %s" % [tags.keys()])
	await _through_a_stage(him)
	check_eq(him.state, Conductor.State.FINAL, "his share out: the finale")
	check(await _until(func() -> bool: return not is_instance_valid(_stage.him), 8.0), "and he is gone")
	return true


## Every group broken, his window beaten out, his solo cut short: whatever comes next has begun.
func _through_a_stage(him: Conductor) -> void:
	for kind: StringName in _stage.sections.keys():
		await _break(kind)
	_hit(him, him.health.max_hp)
	check(await _until(func() -> bool: return him.state == Conductor.State.PLAY, 9.0), "he plays alone")
	_hit(him, him.health.max_hp)
	await physics_frames(2)
	await _until(func() -> bool: return him.state != Conductor.State.TURN, 9.0)


## Untouched, his window lasts its time.
func test_his_window_is_over_in_time() -> bool:
	var him := await _fight()
	for kind: StringName in _stage.sections.keys():
		await _break(kind)
	await seconds(him.tune(&"conductor/window_sec") * 0.9)
	check_eq(him.state, Conductor.State.OPEN, "his window")
	await seconds(him.tune(&"conductor/window_sec") * 0.2)
	check_eq(him.state, Conductor.State.RISE, "over")
	return true


## The hero beats one group on and on: past two seconds of it its volley comes, no sooner than two bars after the last.
func test_a_beaten_group_strikes_back() -> bool:
	for kind in PHRASES.GROUPS:
		var him := await _fight()
		check(await _playing(him), "it plays")
		var began := him.clock.count
		var volleys: Array[int] = []
		him.blows.landed.connect(func(blow: BLOWS.Blow) -> void:
			if blow.tag == PHRASES.VOLLEY:
				check_eq(blow.group, kind, "its own")
				check_near(blow.damage, him.tune(&"conductor/volley_damage"), "its blow")
				if not volleys.has(blow.strikes) and (volleys.is_empty() or blow.strikes > volleys.back() + 1):
					volleys.append(blow.strikes))
		var section := _stage.sections[kind]
		_stage.hero.global_position = section.mouth()
		for _punch in 40:
			_hit(section, 0.5)
			await seconds(0.5)
		check(volleys.size() >= 4, "%s: it answers again and again: %s" % [kind, volleys])
		var soonest := ceili(him.tune(&"conductor/volley_after") / CLOCK.BEAT)
		check(volleys.is_empty() or volleys[0] - PHRASES.WARN[PHRASES.VOLLEY] - began >= soonest, "%s: not before two seconds: %s from %d" % [kind, volleys, began])
		for index in range(1, volleys.size()):
			check(volleys[index] - volleys[index - 1] >= CLOCK.BEATS * 3, "%s: two bars, then its warning: %s" % [kind, volleys])
		await _leave()
	return true


## Whoever stands still within a fist of a stand, on any side of it and behind it, is struck by its volley, once.
func test_a_volley_strikes_whoever_keeps_to_the_stand() -> bool:
	await _held()
	for kind in PHRASES.GROUPS:
		var half := _stage.sections[kind].size * 0.5
		var middle := Flat.of(_stage.sections[kind].global_position)
		for off: float in [0.6, 1.2]:
			for spot: Vector2 in [
				Vector2(0.0, half.y + off), Vector2(0.0, -half.y - off), Vector2(half.x + off, 0.0), Vector2(-half.x - off, 0.0),
				Vector2(half.x * 0.9, half.y + off), Vector2(-half.x * 0.9, -half.y - off), Vector2(half.x + off, -half.y * 0.9),
			]:
				_stage.hero.global_position = middle + Vector3(spot.x, 0.0, spot.y)
				await physics_frames(2)
				_volley(kind, 10)
				check_eq(_stage.taken.count(PHRASES.VOLLEY), 1, "the %s, the hero %s off their middle" % [kind, spot])
	return true


## The strings' bows: narrow strips out of the stand in two strokes of three, a way between any two of one stroke past
## a fist's reach, the second over the ways of the first.
func test_the_strings_volley_is_a_fan_of_bows() -> bool:
	var him := await _held()
	var middle := Flat.of(_stage.sections[PHRASES.STRINGS].global_position)
	_stage.hero.global_position = middle + Vector3(2.2, 0.0, 0.0)
	him.orchestra.begin(PHRASES.VOLLEY, PHRASES.STRINGS)
	var strokes: Dictionary[int, Array] = {}
	var beats: Array[int] = []
	for blow in him.blows.under_way():
		if blow.area.shape == BlowArea.Shape.STRIP:
			if not strokes.has(blow.strikes):
				strokes[blow.strikes] = []
			strokes[blow.strikes].append(blow.area)
			check(blow.area.half * 2.0 <= 1.2, "a narrow one: %.2f m" % (blow.area.half * 2.0))
	check_eq(strokes.size(), 2, "two strokes")
	beats.assign(strokes.keys())
	check(beats[1] - beats[0] in [1, 2], "a beat or two between them: %s" % [beats])
	for beat: int in strokes:
		check_eq(strokes[beat].size(), 3, "every other bow")
	var both: Array[bool] = [false, false]
	for turn in range(-60, 61, 2):
		var at := middle + Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(turn)) * 4.5
		for stroke in 2:
			both[stroke] = both[stroke] or not strokes[beats[stroke]].any(func(area: BlowArea) -> bool: return area.has(at))
	check(both[0] and both[1], "one can stand between the bows of each stroke")
	return true


## The brass's bell goes at the hero: past its edges and past its end it is safe, he is thrown off the stand.
func test_the_brass_volley_is_a_bell_at_the_hero() -> bool:
	await _held()
	var section := _stage.sections[PHRASES.BRASS]
	var middle := Flat.of(section.global_position)
	for way: Vector3 in [Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var edge := (Vector3(section.size.x, 0.0, section.size.y) * 0.5 * way.abs()).length()
		for row: Array in [[way * (edge + 2.5), 1], [way * (edge + 5.0), 0], [way.rotated(Vector3.UP, deg_to_rad(65.0)) * (section.size.length() * 0.5 + 2.0), 0]]:
			_stage.hero.global_position = middle + way * (edge + 1.0)
			_stage.him.orchestra.begin(PHRASES.VOLLEY, PHRASES.BRASS)
			_stage.hero.global_position = middle + row[0]
			await physics_frames(2)
			_volley(&"", 10)
			check_eq(_stage.taken.count(PHRASES.VOLLEY), row[1], "the bell %s, the hero at %s" % [way, row[0]])
	_stage.hero.global_position = middle + Vector3.LEFT * 2.0
	_stage.hero.control_enabled = true
	_volley(PHRASES.BRASS, 10)
	await seconds(0.5)
	check(Flat.distance(_stage.hero.global_position, middle) > 3.5, "thrown off: %.2f m from its middle" % Flat.distance(_stage.hero.global_position, middle))
	return true


## The drums' wave goes out of the stand and dies away close to it: farther off it never comes; a dash at it as it comes
## takes him through to the stand unhurt.
func test_the_drums_volley_is_a_wave_that_dies_away() -> bool:
	var him := await _held()
	var section := _stage.sections[PHRASES.DRUMS]
	for metres: float in [0.6, 2.0, 3.2, 4.2]:
		# The last one's push is over.
		await seconds(0.5)
		_stage.hero.global_position = section.mouth() + Vector3.BACK * metres
		await physics_frames(2)
		_volley(PHRASES.DRUMS, 10)
		check_eq(_stage.taken.count(PHRASES.VOLLEY), 0 if metres > 4.0 else 1, "the hero %.1f m off" % metres)
	var hero := _stage.hero
	hero.global_position = section.mouth() + Vector3.BACK * 3.0
	hero.control_enabled = true
	await physics_frames(2)
	_stage.taken.clear()
	him.orchestra.begin(PHRASES.VOLLEY, PHRASES.DRUMS)
	var step := 1.0 / Engine.physics_ticks_per_second
	for _tick in ceili(CLOCK.BEAT * 8.0 / step):
		him.clock.tick(step)
		him.blows.tick()
		for blow in him.blows.under_way():
			if blow.is_rolling() and section.reach_to(hero.global_position) - blow.area.outer < 0.6 and hero.get_dash_charges() > 0:
				hero.dash_toward(Vector3.FORWARD)
		await physics_frames(1)
	check(_stage.taken.is_empty(), "through it unhurt: %s" % [_stage.taken])
	check(section.reach_to(hero.global_position) < 1.3, "by the stand again: %.2f m" % section.reach_to(hero.global_position))
	return true


## The fight that the test plays by hand, one volley after another in no time: the mercy between two blows is off.
func _held() -> Conductor:
	Tuning.add_modifier(SOURCE, &"conductor/mercy_sec", Tuning.Op.SET, 0.0)
	var him := await _fight()
	_stage.hold()
	him.steps.lay_if_bare()
	him.clock.tick(CLOCK.BEAT)
	return him


## The volley of `kind` (&"" - what is laid already) over `beats`, the hero where he stands.
func _volley(kind: StringName, beats: int) -> void:
	var him := _stage.him
	_stage.taken.clear()
	if kind != &"":
		check(him.orchestra.begin(PHRASES.VOLLEY, kind) > 0, "it is laid")
	for _step in beats * FINE:
		him.clock.tick(CLOCK.BEAT / FINE)
		him.blows.tick()
		him.orchestra.tick()
	him.orchestra.drop()


## Beaten now and then, with a second and more between the blows, it does not.
func test_a_group_touched_now_and_then_does_not() -> bool:
	var him := await _fight()
	check(await _playing(him), "it plays")
	var volleys: Array[int] = [0]
	him.blows.landed.connect(func(blow: BLOWS.Blow) -> void: volleys[0] += 1 if blow.tag == PHRASES.VOLLEY else 0)
	for _punch in 10:
		_hit(_stage.sections[PHRASES.BRASS], 0.5)
		await seconds(1.3)
	check_eq(volleys[0], 0, "no volley")
	return true


# --- whom they strike ------------------------------------------------------------------------

## Whoever stands still is struck by every attack, by the stands and behind them too, once by each. The mercy between two
## blows is off: it is every blow that is counted.
func test_each_attack_strikes_whoever_stands_still() -> bool:
	Tuning.add_modifier(SOURCE, &"conductor/mercy_sec", Tuning.Op.SET, 0.0)
	var him := await _fight()
	_stage.hold()
	him.steps.lay_if_bare()
	for at: Vector3 in [Vector3(0.5, 0.0, 6.0), Vector3(-10.5, 0.0, -7.5), Vector3(4.6, 0.0, -7.6), Vector3(10.8, 0.0, 6.9), Vector3(0.4, 0.0, -8.2)]:
		_stage.hero.global_position = at
		await physics_frames(2)
		for attack: StringName in PHRASES.GROUP_OF.keys() + [PHRASES.THREE, PHRASES.SWEEP, PHRASES.TAP]:
			_stage.taken.clear()
			him.orchestra.begin(attack, PHRASES.HERO)
			for _step in 18 * FINE:
				him.clock.tick(CLOCK.BEAT / FINE)
				him.blows.tick()
				him.orchestra.tick()
			var times: int = {PHRASES.THREE: 3, PHRASES.ROLL: 3, PHRASES.TAP: 3, PHRASES.SCATTER: 3}.get(attack, 1)
			var struck := _stage.taken.count(attack)
			# By a wall a count or a circle he would not get out of is left out.
			check(struck == times or (struck > 0 and struck < times and maxf(absf(at.x), absf(at.z)) > 7.0), "%s at %s: %d of %d" % [attack, at, struck, times])
			him.orchestra.drop()
	return true


## The blows of the orchestra under way, tick by tick; `each` (func(tick)) before each: the hits the hero took.
func _play_out(him: Conductor, sec: float, each: Callable) -> int:
	_stage.taken.clear()
	var step := 1.0 / Engine.physics_ticks_per_second
	for tick in ceili(sec / step):
		each.call(tick)
		him.clock.tick(step)
		him.blows.tick()
		him.orchestra.tick()
		await physics_frames(1)
	return _stage.taken.size()


## Up to the clock's next beat: an attack begins on one.
func _to_the_beat(him: Conductor) -> void:
	while not him.clock.tick(CLOCK.BEAT / FINE):
		pass


## A blow has struck him: the next ones do him no harm for a while - three circles under his feet and a sweep there and
## back are a blow each. After it they strike again; a blow he went through in a dash gives no such mercy.
func test_one_mistake_is_one_blow() -> bool:
	var him := await _fight(Vector3(5.0, 0.0, 4.0))
	_stage.hold()
	him.steps.lay_if_bare()
	var hero := _stage.hero
	hero.global_position = Vector3(5.0, 0.0, 4.0)
	him.clock.tick(CLOCK.BEAT)
	await physics_frames(2)
	him.orchestra.begin(PHRASES.ROLL, PHRASES.HERO)
	check_eq(await _play_out(him, 2.5, func(_tick: int) -> void: pass), 1, "three circles under his feet")
	_to_the_beat(him)
	him.orchestra.begin(PHRASES.SWEEP, PHRASES.HERO)
	var into_the_next := func(_tick: int) -> void:
		for blow in him.blows.under_way():
			if not _stage.taken.is_empty() and not blow.area.has(hero.global_position):
				hero.global_position = him.steps.podium + blow.area.way * 6.0
	check_eq(await _play_out(him, 2.5, into_the_next), 1, "a sweep there and back")
	him.orchestra.drop()
	hero.global_position = Vector3(5.0, 0.0, 4.0)
	_to_the_beat(him)
	check(him.orchestra.begin(PHRASES.ROLL, PHRASES.HERO) > 0, "control: it begins")
	var first_circle := (PHRASES.WARN[PHRASES.ROLL] + 0.3) * CLOCK.BEAT
	check_eq(await _play_out(him, first_circle, func(_tick: int) -> void: pass), 1, "the mercy over: struck again")
	him.orchestra.drop()
	await seconds(1.0)
	_to_the_beat(him)
	check(him.orchestra.begin(PHRASES.ROLL, PHRASES.HERO) > 0, "control: it begins again")
	var first := him.clock.count + PHRASES.WARN[PHRASES.ROLL]
	var through := func(_tick: int) -> void: hero.health.invulnerable = him.clock.position() < first + 0.5
	check_eq(await _play_out(him, 2.5, through), 1, "the first gone through: the next one strikes")
	return true


## A scatter: circles all over the stage at once, one of them under the hero, he walks out between any two; the next ones
## come as they strike, over the floor they left.
func test_a_scatter_fills_the_gaps_it_left() -> bool:
	var him := await _fight(Vector3(5.0, 0.0, 4.0))
	_stage.hold()
	him.steps.lay_if_bare()
	for at: Vector3 in [Vector3(5.0, 0.0, 4.0), Vector3(-10.5, 0.0, 7.5), Vector3(0.4, 0.0, -8.2)]:
		_stage.hero.global_position = at
		await physics_frames(1)
		him.orchestra.begin(PHRASES.SCATTER, PHRASES.HERO)
		var last: Array[BLOWS.Blow] = []
		var times := 0
		for _step in 8 * FINE:
			var now := him.blows.under_way()
			if not now.is_empty() and not last.has(now[0]):
				times += 1
				_check_scattered(now, last, at)
				last = now
			him.clock.tick(CLOCK.BEAT / FINE)
			him.blows.tick()
			him.orchestra.tick()
		check_eq(times, 3, "time after time at %s" % at)
		him.orchestra.drop()
	return true


## The circles `now`, those of the time before `last`, the hero at `at`.
func _check_scattered(now: Array[BLOWS.Blow], last: Array[BLOWS.Blow], at: Vector3) -> void:
	check(now.size() == 5 or now.size() == 6, "%d at once" % now.size())
	check(now.any(func(blow: BLOWS.Blow) -> bool: return Flat.distance(blow.area.centre, at) < 0.1), "one is under him")
	for blow in now:
		check(blow.area.shape == BlowArea.Shape.ROUND and blow.area.inner == 0.0, "a whole circle, no ring")
		var least := blow.area.outer * 2.0 + Hero.BODY_RADIUS * 2.0
		check(now.all(func(other: BLOWS.Blow) -> bool: return other == blow or Flat.distance(other.area.centre, blow.area.centre) >= least), "a way between them")
		var under_him := Flat.distance(blow.area.centre, at) < 0.1
		check(under_him or not last.any(func(before: BLOWS.Blow) -> bool: return before.area.has(blow.area.centre)), "over the floor the last ones left")
