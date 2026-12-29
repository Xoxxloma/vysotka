## Acceptance of the Orchestra in the run (docs/tasks/122_orchestra_fight.md; rules §8ц, §8яж.6, §8н.8): the whole fight
## by the hero's own blows up to the roof, and the hero killed by its blow - the results, the house's memory, the
## shelter, the next fight.
extends "res://tests/qa/qa_base.gd"

const MEMORY := preload("res://run/bosses/boss_memory.gd")
const BLOWS := preload("res://enemies/conductor_blows.gd")
const RUN_SEED := 12207
const AT_BOSS: Dictionary[StringName, float] = {&"run/start_tier": 4.0, &"run/start_at_boss": 1.0, &"story/intro": 0.0}
const TITLE := "Дирижёр"
## «Здоровье»: a stage is three groups and the Conductor, a quarter each; two stages.
const PARTS_IN_ALL := 8.0
## While a group plays he takes a quarter of a blow; his window (5 s) gives a quarter of what he has left.
const COVERED := 0.25
const WINDOW_SHARE := 0.25
const BLOW := 40.0
## «Правки после боя автора»: no warning is shorter than a bar of the waltz; the parts come in one by one over eight bars -
## the piano, the strings, the brass, the Conductor.
const BAR := 1.03
## What a beat waits for the track's own, and the steps the red and the blow are seen at, s.
const BAR_SLACK := 0.12
const COME_IN: Array[StringName] = [&"conductor_chord", &"conductor_lines", &"conductor_fan", &"conductor_sweep"]
const VOLLEY := &"conductor_volley"
## «Гамма» and «Глиссандо» run on by the beat: the bar is before the first step.
const STEPPED: Array[StringName] = [&"conductor_scale", &"conductor_slide"]
## «Музыка»: the second stage's waltz begins 4 % faster.
const STAGE_2_TEMPO := 1.04
## The slow of the test and how long it is watched, s.
const SLOWED_TO := 0.7
const WATCHED := 25.0

## The attacks as they strike and the shortest seconds each one's red was on the floor before.
var _struck: Array[StringName] = []
var _shortest: Dictionary[StringName, float] = {}


func _conductor() -> Conductor:
	for _i: int in 300:
		for enemy in waves.get_enemies():
			if enemy is Conductor:
				return enemy as Conductor
		await physics_frames(1)
	return null


func _groups() -> Array[OrchestraSection]:
	var out: Array[OrchestraSection] = []
	for enemy: Node in tree.get_nodes_in_group(Groups.ENEMIES):
		if enemy is OrchestraSection:
			out.append(enemy as OrchestraSection)
	return out


func _met() -> Conductor:
	await start_main(RUN_SEED, AT_BOSS)
	await past_the_entrance()
	var him := await _conductor()
	check(him != null, "control: the Conductor")
	return him


func _until(what: Callable, sec: float) -> bool:
	var from := clock.now
	while clock.now - from < sec:
		if what.call():
			return true
		await physics_frames(1)
	return what.call()


func _strike(enemy: Enemy, amount: float = BLOW) -> void:
	enemy.hurtbox.take_hit(HitInfo.make(amount, HitInfo.KIND_MELEE, player))


## Every group beaten till it breaks: the bar loses an eighth for each, he takes a quarter of a blow meanwhile.
func _break_the_groups(him: Conductor, part: String) -> void:
	var whole := him.health.max_hp
	var had := him.health.hp
	_strike(him)
	await physics_frames(2)
	check_near(had - him.health.hp, BLOW * COVERED, "%s: covered, he takes a quarter" % part, 0.1)
	var groups := _groups()
	check_eq(groups.size(), 3, "%s: three groups play" % part)
	for section in groups:
		had = him.health.hp
		for _blow: int in 100:
			if section.is_broken():
				break
			_strike(section)
			await physics_frames(2)
		check(section.is_broken(), "%s: %s broken" % [part, section.kind])
		check_near(had - him.health.hp, whole / PARTS_IN_ALL, "%s: %s: an eighth of the bar" % [part, section.kind], 1.0)


## His window, then alone: his share out by blows.
func _beat_him(him: Conductor, part: String) -> void:
	check_eq(him.state, Conductor.State.OPEN, "%s: all silent, he is open" % part)
	var left := him.health.hp - him.health.max_hp * (0.5 if him.phase == 1 else 0.0)
	var had := him.health.hp
	for _blow: int in 60:
		if him.state != Conductor.State.OPEN:
			break
		_strike(him)
		await physics_frames(2)
	check_near(had - him.health.hp, left * WINDOW_SHARE, "%s: his window gives a quarter of what he has" % part, 1.0)
	check(await _until(func() -> bool: return him.state == Conductor.State.PLAY, 3.0), "%s: up, he plays alone" % part)
	var phase := him.phase
	for _blow: int in 200:
		if him.phase != phase or him.is_final():
			break
		_strike(him)
		await physics_frames(2)


func test_the_whole_fight_by_blows_then_the_roof() -> bool:
	var him := await _met()
	if him == null:
		await finish()
		return true
	no_hit_stop()
	player.health.invulnerable = true
	check(await _until(func() -> bool: return him.state == Conductor.State.PLAY, 8.0), "it begins")
	await _break_the_groups(him, "stage 1")
	await _beat_him(him, "stage 1")
	check_eq(him.phase, 2, "his share out: the second stage")
	check_near(him.health.hp / him.health.max_hp, 0.5, "half of the bar is left", 0.01)
	check(await _until(func() -> bool: return him.state == Conductor.State.PLAY, 6.0), "the second stage plays")
	await _break_the_groups(him, "stage 2")
	await _beat_him(him, "stage 2")
	check(him.is_final(), "his share out: the finale")
	check(await _until(func() -> bool: return director.state == RunDirector.State.CLEARED, 15.0), "won")
	await game_seconds(3.0)
	var fight := MEMORY.last(TierDef.CONDUCTOR)
	check(fight != null and fight.won, "§8ц.9 a fight won kept")
	check(next_door() != &"", "the way on open")
	check(await walk_through(next_door()), "up from his stage")
	if director.on_stairs():
		await physics_frames(5)
		RunSteps.answer_finds(director)
		place_player(director.basement_exit().exit_from())
		await physics_frames(5)
		hold(&"interact")
		await physics_frames(4)
		release(&"interact")
		await room_built()
	await past_the_entrance()
	await game_seconds(3.0)
	check(director.on_roof(), "the roof")
	await finish()
	return true


## `sec` of the fight watched: how long the red of each blow that showed meanwhile was on the floor before it struck; a
## group beaten a little, so that it answers.
func _watch(him: Conductor, sec: float) -> void:
	_struck.clear()
	_shortest.clear()
	var since: Dictionary[BLOWS.Blow, float] = {}
	var stepped: Dictionary[BLOWS.Series, bool] = {}
	var on_landed := func(blow: BLOWS.Blow) -> void:
		_struck.append(blow.tag)
		if since.get(blow, -1.0) < 0.0 or stepped.has(blow.series):
			return
		if STEPPED.has(blow.tag):
			stepped[blow.series] = true
		var before: float = _shortest.get(blow.tag, INF)
		_shortest[blow.tag] = minf(before, clock.now - since[blow])
	for blow in him.blows.under_way():
		since[blow] = -1.0
	him.blows.landed.connect(on_landed)
	var from := clock.now
	var tick := 0
	while clock.now - from < sec and is_instance_valid(him):
		await physics_frames(1)
		tick += 1
		if tick % 20 == 0:
			_strike(_groups()[0], 1.0)
		for blow in him.blows.under_way():
			if him.clock.count >= blow.shows and not since.has(blow):
				since[blow] = clock.now
	him.blows.landed.disconnect(on_landed)


func _check_warnings(part: String, bar: float) -> void:
	check(_shortest.size() >= 3, "control: %s: he plays: %s" % [part, _shortest])
	for tag: StringName in _shortest:
		check(_shortest[tag] >= bar - BAR_SLACK, "%s: %s warns a bar (%.2f s): %.2f s" % [part, tag, bar, _shortest[tag]])


## The author's edits of 29 December («Правки после боя автора»): the first eight bars one part at a time and no answer to a beaten group; every
## warning a bar on both stages, and a bar of the slower waltz while he is slowed.
func test_the_parts_come_in_and_every_warning_is_a_bar() -> bool:
	var him := await _met()
	if him == null:
		await finish()
		return true
	no_hit_stop()
	player.health.invulnerable = true
	check(await _until(func() -> bool: return him.state == Conductor.State.PLAY, 8.0), "it begins")
	await _watch(him, BAR * 9.0)
	var order: Array[StringName] = []
	for tag in _struck:
		if order.is_empty() or order[-1] != tag:
			order.append(tag)
	check_eq(order.slice(0, COME_IN.size()), COME_IN, "the piano, the strings, the brass, the Conductor")
	check(not order.slice(0, COME_IN.size()).has(VOLLEY), "no volley while they come in")
	_check_warnings("the opening", BAR)
	await _watch(him, WATCHED)
	_check_warnings("stage 1", BAR)
	_groups()[0].slow(WATCHED + 5.0, SLOWED_TO)
	await physics_frames(5)
	await _watch(him, WATCHED)
	_check_warnings("stage 1 slowed", BAR / SLOWED_TO)
	him.daze.clear()
	for section in _groups():
		for _blow: int in 200:
			if section.is_broken():
				break
			_strike(section)
			await physics_frames(2)
	await _beat_him(him, "stage 1")
	check(await _until(func() -> bool: return him.state == Conductor.State.PLAY, 6.0), "the second stage plays")
	await _watch(him, WATCHED)
	_check_warnings("stage 2", BAR / STAGE_2_TEMPO)
	await finish()
	return true


## He stands where he came in till the orchestra kills him: who and what killed him is told, the house keeps the
## attack, the shelter opens with the results, the next fight begins.
func test_killed_by_its_blow() -> bool:
	HouseMemory.wipe()
	var him := await _met()
	if him == null:
		await finish()
		return true
	var ended: Array[RunSummary] = []
	director.run_ended.connect(func(summary: RunSummary) -> void: ended.append(summary))
	check(await _until(func() -> bool: return director.state == RunDirector.State.DEAD, 90.0), "who stands still is killed")
	check(await _until(func() -> bool: return not ended.is_empty(), 10.0), "the run ended")
	if ended.is_empty() or player_hits.is_empty():
		await finish()
		return true
	var last := player_hits[-1].tag
	check(String(last).begins_with("conductor_"), "control: by the orchestra's blow: %s" % last)
	var blow: Dictionary = ended[0].stats.get("last_blow", {})
	check_eq(blow.get("name", ""), TITLE, "§8яж.6 «Добил» names him: %s" % [blow])
	var text := RunStatsView.blow_text(blow)
	check(text.begins_with(TITLE) and not text.contains("conductor"), "in words: «%s»" % text)
	var fight := MEMORY.last(TierDef.CONDUCTOR)
	check(fight != null and not fight.won, "§8ц.9 a loss kept")
	await seconds(3.0)
	await reload(RUN_SEED + 1, {&"run/start_tier": 1.0, &"run/start_at_boss": 0.0})
	await past_the_intro()
	check(director.in_basement(), "§8н.8 the shelter")
	var told := StoryDirector.of(tree).plate.stats_text().replace("\n", " | ")
	check(told.contains(TITLE), "§8яж.6 its plate names him: %s" % told)
	check(not told.contains("conductor"), "in words: %s" % told)
	await finish()
	him = await _met()
	if him != null:
		check(await _until(func() -> bool: return him.state == Conductor.State.PLAY, 8.0), "the next fight begins")
		await game_seconds(6.0)
		check(is_instance_valid(him) and him.state == Conductor.State.PLAY, "and goes on")
	await finish()
	HouseMemory.wipe()
	return true
