## The Conductor, tier 4's boss (docs/tasks/121_conductor_rework.md): his entrance, his bar by stages, his finale in
## place of a sudden death; the round of a stage - a phrase from the podium, a group broken cuts it and opens him, a duel
## of two series, a forte caught; no stage ends before its round; the stages by his health, the orchestra back in the
## second and down in the last; the whole fight to its end; the waltz by the groups that play; his lines.
extends TestCase

const STAGE := preload("res://tests/stubs/conductor_stage.gd")
const LINKS := preload("res://enemies/conductor_links.gd")
const SOURCE := &"test_conductor"
## A step's limit in the tests (s): past it the fight stands still.
const LIMIT := 60.0

var _stage: STAGE
var _titles: Array[String] = []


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


func _hear_bar(title: String, _share: float, _glass: bool, _marks: PackedFloat32Array) -> void:
	_titles.append(title)


## Him on his stage with his orchestra, the hero at `hero`.
func _fight(hero: Vector3 = Vector3(0.0, 0.0, 5.0)) -> Conductor:
	for key: StringName in pinned():
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, pinned()[key])
	_titles.clear()
	if not Events.boss_bar_changed.is_connected(_hear_bar):
		Events.boss_bar_changed.connect(_hear_bar)
	_stage = STAGE.new(self, hero)
	_stage.seat()
	return _stage.him


## Till `done` says so; false past `limit` seconds.
func _until(done: Callable, limit: float = LIMIT) -> bool:
	for _step in ceili(limit * Engine.physics_ticks_per_second):
		if done.call():
			return true
		await physics_frames(1)
	return false


func _in(body: Conductor, state: Conductor.State, limit: float = LIMIT) -> bool:
	return await _until(func() -> bool: return body.state == state, limit)


func _hit(body: Enemy, amount: float, kind: StringName = HitInfo.KIND_MELEE) -> void:
	body.hurtbox.take_hit(HitInfo.make(amount, kind, _stage.hero))


func _break(kind: StringName) -> void:
	var section := _stage.sections[kind]
	_hit(section, section.health.max_hp * 2.0, HitInfo.KIND_DRUM)
	await physics_frames(2)


## His round of the stage gone: a phrase cut by a broken group, his window, the duel's two series; then `share` of his
## health is left.
func _through_round(body: Conductor, share: float) -> void:
	await _in(body, Conductor.State.PHRASE)
	await _break(LINKS.STRINGS)
	_hit(body, body.health.max_hp, HitInfo.KIND_DRUM)
	var stage := body.phase
	await _until(func() -> bool: return body.phase != stage or body.state == Conductor.State.TURN, 120.0)
	if share < 1.0 and body.phase == stage:
		_hit(body, body.health.hp - body.health.max_hp * share, HitInfo.KIND_DRUM)


# --- his bar, his end -----------------------------------------------------------------------

func test_his_bar_names_his_stage() -> bool:
	var body := _fight()
	await physics_frames(2)
	check_eq(str(_titles.back()), "%s · %s" % [Strings.of(&"CONDUCTOR_BAR"), Strings.of(&"CONDUCTOR_PHASE_1")], "his name, his stage")
	check(await _in(body, Conductor.State.PHRASE), "his entrance ends in his first phrase")
	check(_stage.heard.has(&"conductor_tap"), "he taps for silence")
	return true


func test_nothing_moves_him() -> bool:
	var body := _fight()
	await physics_frames(2)
	var was := body.global_position
	body.apply_knockback(Vector3(20.0, 0.0, 0.0))
	body.strike_push(Vector3(20.0, 0.0, 0.0), _stage.hero)
	body.stun(5.0)
	body.make_elite()
	await physics_frames(5)
	check(Flat.distance(was, body.global_position) < 0.05, "he stands")
	check(not body.is_stunned() and not body.is_elite, "neither stunned nor an elite")
	return true


# --- the round -------------------------------------------------------------------------------

## The first phrase goes through its links in the plan's order without a pause longer than the plan's.
func test_the_first_phrase_is_played_without_a_gap() -> bool:
	var body := _fight()
	var links: Array[StringName] = []
	var quiet: Array[float] = [0.0, 0.0]
	check(await _in(body, Conductor.State.PHRASE), "he conducts")
	while body.state == Conductor.State.PHRASE:
		if links.is_empty() or links.back() != body.score.link:
			links.append(body.score.link)
		quiet[0] = 0.0 if not body.blows.shown().is_empty() else quiet[0] + 1.0 / Engine.physics_ticks_per_second
		quiet[1] = maxf(quiet[1], quiet[0])
		await physics_frames(1)
	check_eq(links, [&"o1", &"o2", &"o3"] as Array[StringName], "the plan's order")
	var most := body.tune(&"conductor/gap_sec") + body.tune(&"conductor/link_gap_sec") + 0.2
	check(quiet[1] <= most, "no longer than %.1f s with nothing on the floor: %.2f" % [most, quiet[1]])
	check_eq(body.state, Conductor.State.DUEL, "played to its end he goes down to the hero at once")
	check(_stage.heard.has(&"conductor_applause"), "the hall claps the phrase")
	return true


func test_a_group_broken_cuts_the_phrase_and_opens_him() -> bool:
	var body := _fight(Vector3(6.0, 0.0, 5.0))
	await _in(body, Conductor.State.PHRASE)
	await _break(LINKS.BRASS)
	check_eq(body.state, Conductor.State.OPEN, "he falls, open")
	check(body.score.is_over() and body.blows.shown().is_empty(), "nothing on the floor any more")
	await physics_frames(floori(body.tune(&"conductor/window_sec") * Engine.physics_ticks_per_second) - 6)
	check_eq(body.state, Conductor.State.OPEN, "the whole window")
	check(Flat.distance(body.global_position, body.steps.podium) > 1.5, "off his podium")
	check(await _in(body, Conductor.State.DUEL, 3.0), "then the duel")
	return true


## Two series, each to its forte; the stage's health not down - back to the podium, the broken group silent in it.
func test_a_duel_is_two_series_then_the_podium() -> bool:
	var body := _fight()
	await _in(body, Conductor.State.PHRASE)
	await _break(LINKS.STRINGS)
	await _in(body, Conductor.State.DUEL)
	var series: Array[StringName] = []
	var fortes := 0
	body.duel.warned.connect(func(attack: StringName) -> void:
		if series.is_empty() or attack == LINKS.FORTE:
			series.append(body.score.link))
	while body.state == Conductor.State.DUEL:
		await physics_frames(1)
	fortes = _stage.heard.count(&"conductor_forte_hit")
	check_eq(fortes, 2, "two series, each to its forte")
	check(await _in(body, Conductor.State.PHRASE, 5.0), "back on his podium")
	var strings := [LINKS.LEGATO, LINKS.GLISSANDO]
	body.score.begun.connect(func(attack: StringName) -> void: check(not strings.has(attack), "a broken group plays nothing: %s" % attack))
	await _until(func() -> bool: return body.state != Conductor.State.PHRASE)
	return true


## On the podium the groups that play cover him; on the floor a blow counts whole.
func test_the_orchestra_covers_him_on_the_podium() -> bool:
	var body := _fight()
	await _in(body, Conductor.State.PHRASE)
	var was := body.health.hp
	_hit(body, 100.0)
	var on_podium := was - body.health.hp
	check(on_podium > 1.0 and on_podium < 50.0, "covered by three: %.0f of 100" % on_podium)
	await _break(LINKS.DRUMS)
	was = body.health.hp
	_hit(body, 100.0)
	check(was - body.health.hp > 95.0, "open: the whole blow")
	return true


# --- the forte caught --------------------------------------------------------------------------

func _to_forte(body: Conductor) -> bool:
	await _in(body, Conductor.State.PHRASE)
	await _break(LINKS.STRINGS)
	return await _until(func() -> bool: return body.duel.blow == LINKS.FORTE and body.duel.step == Conductor.DUEL.Step.WARN)


func test_a_punch_catches_the_forte() -> bool:
	var body := _fight()
	check(await _to_forte(body), "warned")
	_stage.taken.clear()
	await physics_frames(20)
	_hit(body, 10.0, HitInfo.KIND_DRUM)
	check_eq(body.state, Conductor.State.DUEL, "the drum hurts, it catches nothing")
	_hit(body, 10.0)
	check_eq(body.state, Conductor.State.OPEN, "a punch: he is open")
	await physics_frames(floori(body.tune(&"conductor/window_sec") * Engine.physics_ticks_per_second) - 5)
	check_eq(body.state, Conductor.State.OPEN, "the whole window")
	check(_stage.taken.is_empty(), "and no blow of his: %s" % [_stage.taken])
	check(await _until(func() -> bool: return body.state != Conductor.State.OPEN and body.state != Conductor.State.RISE), "he goes on")
	return true


func test_a_late_punch_catches_nothing() -> bool:
	var body := _fight()
	check(await _to_forte(body), "warned")
	_stage.taken.clear()
	await physics_frames(ceili(body.tune(&"conductor/forte_catch") * Engine.physics_ticks_per_second) + 3)
	_hit(body, 10.0)
	check_eq(body.state, Conductor.State.DUEL, "all its batons burn: too late")
	await _until(func() -> bool: return not _stage.taken.is_empty(), 2.0)
	check_eq(_stage.taken, [LINKS.FORTE] as Array[StringName], "it strikes")
	return true


# --- the stages ----------------------------------------------------------------------------------

## However hard he is hit, no stage ends before its round is played: a phrase or its cut, the duel's two series.
func test_a_stage_is_not_skipped() -> bool:
	var body := _fight()
	var stages: Array[int] = []
	body.phase_changed.connect(func(stage: int) -> void: stages.append(stage))
	await _in(body, Conductor.State.PHRASE)
	_hit(body, body.health.max_hp * 5.0, HitInfo.KIND_DRUM)
	check(absf(body.health.hp / body.health.max_hp - body.tune(&"conductor/phase_2")) < 0.01, "his health holds at the threshold")
	check(stages.is_empty() and body.state == Conductor.State.PHRASE, "he conducts on")
	check(await _until(func() -> bool: return not stages.is_empty(), 90.0), "the round played: stage 2")
	check_eq(stages, [2] as Array[int], "2 alone, no skip to 3")
	return true


## The round gone he is hit to the next stage's threshold at most: his solo is played whatever the blow.
func test_one_blow_after_a_round_skips_no_stage() -> bool:
	var body := _fight()
	var stages: Array[int] = []
	body.phase_changed.connect(func(stage: int) -> void: stages.append(stage))
	await _in(body, Conductor.State.PHRASE)
	await _break(LINKS.STRINGS)
	await _in(body, Conductor.State.DUEL)
	await _in(body, Conductor.State.PHRASE)
	check(body.phase == 1 and body.health.hp >= body.health.max_hp, "control: stage 1's round gone, not a scratch on him")
	for _blow in 3:
		_hit(body, body.health.max_hp * 5.0, HitInfo.KIND_DRUM)
	check(not body.is_final(), "no finale before the last stage")
	check(await _until(func() -> bool: return stages.size() == 2, 180.0), "stage 2, then his solo: %s" % [stages])
	return true


## One rule from his entrance on: a group broken while he is up on his podium drops him.
func test_a_group_broken_in_his_entrance_drops_him() -> bool:
	var body := _fight()
	await physics_frames(2)
	check_eq(body.state, Conductor.State.INTRO, "control: he taps for silence")
	await _break(LINKS.BRASS)
	check_eq(body.state, Conductor.State.OPEN, "he falls, open")
	check(await _in(body, Conductor.State.DUEL, 6.0), "then the duel")
	check(Flat.distance(body.global_position, body.steps.podium) > 1.5, "off his podium")
	return true


## A new stage that begins on the podium too: its phrase is not there yet, the groups are.
func test_a_group_broken_as_a_stage_begins_drops_him() -> bool:
	var body := _fight()
	await _in(body, Conductor.State.PHRASE)
	await _break(LINKS.STRINGS)
	await _in(body, Conductor.State.DUEL)
	await _in(body, Conductor.State.PHRASE)
	_hit(body, body.health.max_hp * 5.0, HitInfo.KIND_DRUM)
	check(await _in(body, Conductor.State.TURN), "control: stage 2 begins")
	check(Flat.distance(body.global_position, body.steps.podium) < 0.5, "control: on his podium")
	await _break(LINKS.BRASS)
	check_eq(body.state, Conductor.State.OPEN, "he falls, open")
	return true


## Every group broken before the stage's first phrase: its round is his duel alone, his threshold lets go after it.
func test_an_orchestra_broken_before_the_phrase_holds_nothing() -> bool:
	var body := _fight()
	await physics_frames(2)
	for stage: int in [1, 2]:
		check_eq(body.phase, stage, "control: stage %d" % stage)
		check(body.state == Conductor.State.INTRO or body.state == Conductor.State.TURN, "control: no phrase yet")
		for kind: StringName in LINKS.GROUPS:
			await _break(kind)
		var phrases := [0]
		var count := func(_attack: StringName) -> void: phrases[0] += int(body.state == Conductor.State.PHRASE)
		body.score.begun.connect(count)
		_hit(body, body.health.max_hp, HitInfo.KIND_DRUM)
		check(await _until(func() -> bool: return body.phase > stage, 90.0), "stage %d ends" % stage)
		body.score.begun.disconnect(count)
		check_eq(phrases[0], 0, "nobody to conduct")
	return true


## The last group broken as he leaps: he comes down to nobody and goes on with his duel, no phrase of silence clapped.
func test_nobody_left_as_he_lands_is_no_phrase() -> bool:
	var body := _fight()
	await _in(body, Conductor.State.PHRASE)
	await _break(LINKS.STRINGS)
	await _in(body, Conductor.State.LEAP)
	for kind: StringName in [LINKS.BRASS, LINKS.DRUMS]:
		await _break(kind)
	check_eq(body.state, Conductor.State.LEAP, "control: in the air")
	_stage.heard.clear()
	check(await _until(func() -> bool: return body.state != Conductor.State.LEAP, 3.0), "he lands")
	check_eq(body.state, Conductor.State.DUEL, "his duel at once")
	check(not _stage.heard.has(&"conductor_applause"), "nobody claps")
	return true


func test_stage_2_brings_the_orchestra_back_and_calls_the_corps() -> bool:
	var body := _fight()
	var called: Array[int] = []
	body.call_corps = func() -> void: called.append(body.phase)
	await _through_round(body, 1.0)
	check_eq(body.phase, 2, "control: stage 2")
	check_eq(body.orchestra.live().size(), 3, "every group plays again")
	check(str(_titles.back()).contains(Strings.of(&"CONDUCTOR_PHASE_2")), "his bar says so")
	check(await _in(body, Conductor.State.PHRASE), "a new phrase")
	check_eq(called, [2] as Array[int], "the corps de ballet is called out with it")
	check((LINKS.PHRASE[2] as Array).has(body.score.link), "a link of stage 2's: %s" % body.score.link)
	return true


## The last stage: the musicians down for good, his own links round and round in one order, the end not before a round.
func test_the_last_stage_is_his_alone() -> bool:
	var body := _fight()
	await _through_round(body, 1.0)
	await _through_round(body, 1.0)
	check_eq(body.phase, 3, "control: the last stage")
	check(_stage.sections.values().all(func(section: OrchestraSection) -> bool: return section.is_broken() and not section.is_in_group(Groups.ENEMIES)), "the orchestra is down")
	var links: Array[StringName] = []
	await _in(body, Conductor.State.SOLO)
	_hit(body, body.health.max_hp, HitInfo.KIND_DRUM)
	check_eq(body.state, Conductor.State.SOLO, "no end before the rounds")
	var round_of: Array[StringName] = [&"c1", &"c2", &"chandelier", &"c3"]
	await _until(func() -> bool:
		if body.score.link != &"" and (links.is_empty() or links.back() != body.score.link):
			links.append(body.score.link)
		return links.size() == 9, 120.0)
	check_eq(links, round_of + round_of + [&"c1"] as Array[StringName], "in one order, two rounds and on")
	_hit(body, body.health.max_hp, HitInfo.KIND_DRUM)
	check_eq(body.state, Conductor.State.FINAL, "now his finale")
	return true


## Punched as he stands open or by the hero, a group broken in each phrase: the fight comes to its end by itself.
func test_the_whole_fight_comes_to_its_end() -> bool:
	var body := _fight()
	var ended: Array[bool] = [false]
	body.health.died.connect(func(_hit_last: HitInfo) -> void: ended[0] = true)
	var seen: Dictionary[int, bool] = {}
	for step in 400 * Engine.physics_ticks_per_second:
		if ended[0]:
			break
		seen[body.phase] = true
		if step % 60 == 0 and body.state != Conductor.State.PHRASE:
			_hit(body, body.health.max_hp * 0.01)
		if step % 600 == 599 and body.state == Conductor.State.PHRASE and not body.orchestra.live().is_empty():
			await _break(body.orchestra.live()[0])
		await physics_frames(1)
	check(ended[0], "to the end")
	check_eq(seen.keys(), [1, 2, 3], "through each stage")
	return true


func test_his_last_blow_begins_the_finale() -> bool:
	var body := _fight()
	for _i in 1000:
		_stage.heard.clear()
		_hit(body, body.health.max_hp * 2.0)
		if body.is_final():
			break
		await physics_frames(30)
	check(not body.health.is_dead(), "no sudden death")
	check_eq(body.state, Conductor.State.FINAL, "his finale")
	_hit(body, 100.0)
	check(not body.health.is_dead(), "no blow cuts it")
	var words := _set_of(Conductor.LINES.FALL)
	while is_instance_valid(body) and body.state == Conductor.State.FINAL and not words.has(body.lines.text()):
		await physics_frames(1)
	check(_stage.heard.has(&"conductor_false_note") and not _stage.heard.has(&"conductor_applause"), "his last words after the false note, before the claps")
	check(await _until(func() -> bool: return _titles.back() == ""), "his bar goes")
	await physics_frames(ceili(Tuning.f(&"conductor/vanish_sec", Conductor.TUNING[&"conductor/vanish_sec"]) * Engine.physics_ticks_per_second) + 3)
	check(not is_instance_valid(body), "then he is gone")
	check(_stage.heard.has(&"conductor_applause"), "the hall claps")
	return true


# --- his lines -----------------------------------------------------------------------------

## The texts of a moment's set.
func _set_of(moment: StringName) -> Array[String]:
	var out: Array[String] = []
	for key: StringName in LedBoard.numbered(moment):
		out.append(Strings.of(key))
	return out


func test_he_greets_by_the_line_given_else_by_his_own() -> bool:
	var body := _fight()
	await physics_frames(3)
	check(_set_of(Conductor.LINES.MEET).has(body.lines.text()), "none given: his own «%s»" % body.lines.text())
	_stage.close()
	body = _fight()
	body.greeting = &"CONDUCTOR_MEET_LOST_1"
	await physics_frames(3)
	check_eq(body.lines.text(), Strings.of(&"CONDUCTOR_MEET_LOST_1"), "his line about the last fight")
	return true


func test_a_moment_with_no_line_is_silent_and_a_set_never_repeats() -> bool:
	var body := _fight()
	body.set_physics_process(false)
	body.lines.say(&"NO_SUCH_LINE_%d", 1.0)
	check_eq(body.lines.text(), "", "no line - silent")
	var last := ""
	for _i: int in 10:
		body.lines.say(Conductor.LINES.OUT[2], 1.0)
		check(body.lines.text() != last, "never the same twice running: «%s»" % last)
		last = body.lines.text()
	return true


# --- the waltz -----------------------------------------------------------------------------

## Each group broken takes some of the waltz away, his window most of it; whole again with the orchestra.
func test_the_waltz_goes_with_his_orchestra() -> bool:
	var body := _fight()
	await _in(body, Conductor.State.PHRASE)
	check_eq(body.music.hz, MusicLead.OPEN_HZ, "three play - whole")
	await _break(LINKS.STRINGS)
	var shut := body.music.hz
	await _in(body, Conductor.State.PHRASE, 90.0)
	var one := body.music.hz
	await _break(LINKS.BRASS)
	await _in(body, Conductor.State.PHRASE, 90.0)
	var two := body.music.hz
	check(one < MusicLead.OPEN_HZ and two < one, "duller by each group: %s" % [[one, two]])
	check(shut < two, "his window - its dullest")
	return true


## The last stage jumps to the waltz's second part, under a crash of the cymbals; stage 2 does not.
func test_the_waltz_jumps_at_the_last_stage() -> bool:
	var body := _fight()
	var sought: Array[float] = []
	body.music.sought.connect(func(at: float) -> void: sought.append(at))
	await _through_round(body, 1.0)
	check(sought.is_empty(), "no jump at stage 2")
	await _through_round(body, 1.0)
	check_eq(sought, [body.tune(&"conductor/music_finale_at")] as Array[float], "to the second part")
	check(_stage.heard.has(&"conductor_crash"), "under a crash")
	return true
