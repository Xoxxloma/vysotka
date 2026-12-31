## Extension probe «a new boss» (docs/tasks/112_target_plan.md §1.2; docs/engineering.md §14 П4, П8, П11): a stand-in
## boss takes a tier's boss room through the extension point alone and is fought to its fall. Green means, with no file
## of the game edited:
## 1. its description is a BossDef (from_row: its body's scene, its room's rules, its arena, its entrance, no track
##    of its own, its board and sign, one trophy), its body an Actor with Traits.BOSS_BODY, its room's rules a script
##    from BossRoom (waves(), on_spawned(), trophy_spot(), after_fall()), its entrance a script from BossEntrance
##    (play(cue)) - all under tests/extension/;
## 2. a tier's row is given that BossDef at run time through the tiers' own entry (TierDef.give_boss) and taken back
##    after;
## 3. the run goes into that tier's boss room on the game's defaults: the director builds the arena and the waves from
##    the BossRoom's hooks, the boss stands, the hero beats it down, its trophy lies at trophy_spot(), the run goes on
##    past the fall - the director, the endings, the log, the music and the show name no boss (no enum Hall, no `boss
##    ==`, no `is` class check of it);
## 4. its room's call for its entrance (StageCue.entrance with its BossDef) is played by the stage (StageShows) as the
##    script of its BossDef's `intro`: the hero still while it plays, over by itself, the fight on after it;
## 5. its fight is remembered (rules §8ц.9): its row's sets of lines (BossDef.lines) and its room's mark and voice are
##    enough - over the hero it felled it says its word, the next run's entrance is called with its line of the last
##    fight; a run left for the menu and a run with no progress of its own change nothing;
## 6. the house remembers it (rules §8ц.1-2): its row's `house_*` and its room's attack_of() are enough - the attack
##    that hurt the hero most is the next run's answer and its room's remembered(), its death a condition of the
##    shelter's talks (ShelterTalks.levels).
## Owner: step 3 (BossDef in TierDef, BossRoom), step 5 (the entrance by BossDef.intro).
extends TestCase

const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const PROBE_ROOM := preload("res://tests/extension/probe_boss_room.gd")
const PROBE_INTRO := preload("res://tests/extension/probe_boss_intro.gd")
const PROBE_TALKER := preload("res://tests/extension/probe_boss_talker_room.gd")
const STAGE_SHOWS := preload("res://story/stage_shows.gd")
const BOSS := &"probe_boss"
const TIER := 2
const ROW := {
	"id": BOSS, "name_key": &"", "role": BOSS, "scene": "res://tests/extension/probe_boss.tscn",
	"room": "res://tests/extension/probe_boss_room.gd", "arena": &"t2_pillar_hall",
	"intro": "res://tests/extension/probe_boss_intro.gd", "track": &"",
	"board": &"BOSS2", "sign_key": &"ROUTE_T2_BOSS", "trophies": [&"coupling"], "house_key": "", "house_field": "",
	"house_line": &"",
}
## The same boss with something to say of its last fight: its row's sets and its room's voice.
const TALKER := {
	"room": "res://tests/extension/probe_boss_talker_room.gd",
	"lines": {
		BossDef.AFTER_LOSS: "PROBE_LOSS_%d", BossDef.AFTER_WIN: "PROBE_WIN_{mark}_%d", BossDef.KILL: "PROBE_KILL_{mark}_%d",
	},
}
const WORDS: Dictionary[StringName, String] = {
	&"PROBE_LOSS_1": "loss one", &"PROBE_LOSS_2": "loss two", &"PROBE_WIN_LEFT_1": "win", &"PROBE_KILL_LEFT_1": "kill",
}


## The run's start straight at tier 2's boss with tier 3 after it (its trophy is laid only when the run goes on), the
## rewards' drum; no basement, story or shop in the way - modifiers of SOURCE, taken off after.
const KNOBS: Dictionary[StringName, float] = {
	&"run/basement": 0.0, &"story/intro": 0.0, &"story/comics": 0.0, &"run/tiers": 3.0, &"run/start_tier": 2.0,
	&"run/start_at_boss": 1.0, &"wave/spawn_telegraph": 0.0, &"wave/clear_beat": 0.0,
	&"room/fade": 0.0, &"lift/on": 0.0, &"trophy/drop": 1.0,
}
const SOURCE := &"test_extension_boss"

## The trophies the director laid (trophy_dropped).
var _trophies: Array[Node3D] = []
## The stage beside the director (its calls for shows).
var _shows: STAGE_SHOWS
var _table: Translation


func cleanup() -> void:
	if _table != null:
		TranslationServer.remove_translation(_table)
		_table = null
	TierDef.take_boss(TIER)
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	super()


func test_a_new_boss_takes_its_room_by_its_def_and_falls() -> bool:
	check(BossDef.row_errors(ROW).is_empty(), "its row a BossDef's: %s" % [BossDef.row_errors(ROW)])
	var boss := BossDef.from_row(ROW)
	check(boss != null, "its BossDef")
	if boss == null:
		return true
	for key: StringName in KNOBS:
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, KNOBS[key])
	var before := Tiers.def(TIER).boss.id
	TierDef.give_boss(TIER, boss)
	check_eq(Tiers.def(TIER).boss, boss, "the tier given it by the tiers' own entry")
	var director := await _run_at_boss()
	var arena := director.ctx.arena
	var hero := director.ctx.hero
	check_eq(director.room_type(), Tiers.BOSS, "control: tier 2's boss room")
	check_eq(arena.layout.id if arena.layout != null else &"", boss.arena, "its arena: the BossDef's")
	var room := director.services.bosses.room() as PROBE_ROOM
	check(room != null and room.def == boss, "its room made by its BossDef's script")
	if room == null:
		return true
	var called := room.called
	check_eq(called.slice(0, 2), [&"on_entered", &"waves"] as Array[StringName], "the director: the room entered, then its waves")
	check(called.has(&"on_begun"), "its fight begun told")
	var body := room.body
	check(body != null and body.has_trait(Traits.BOSS_BODY), "its boss stands: an Actor, a boss's body")
	check(called.has(&"on_spawned"), "its room told as it came in")
	if body == null:
		return true
	var intro := _shows.entrance() as PROBE_INTRO
	check(intro != null, "its entrance plays: its BossDef's intro script on the stage (%s)" % [_shows.entrance()])
	if intro != null:
		check(intro.cue.boss == boss and intro.cue.actor == body, "the call carries its BossDef and its body")
		check(not hero.control_enabled, "the hero still while it plays")
	await seconds(PROBE_INTRO.SECONDS + 0.2)
	check(_shows.entrance() == null and called.has(&"entrance_over"), "its entrance over by itself, told to its room")
	check(hero.control_enabled, "the hero's again after it")
	var spot: Vector3 = body.global_position + Vector3(0.0, 0.0, 1.5)
	for _step: int in 30:
		if not is_instance_valid(body) or body.health.is_dead():
			break
		body.health.apply_hit(HitInfo.make(15.0, HitInfo.KIND_MELEE, hero))
		await physics_frames(2)
	await physics_frames(5)
	check(called.has(&"fell"), "the hero beat it down")
	check_eq(director.state, RunDirector.State.CLEARED, "the run goes on past its fall (its tier won, the doors open)")
	check(called.has(&"trophy_spot"), "its trophy's place asked of its room")
	check_eq(_trophies.size(), 1, "its trophy laid")
	if not _trophies.is_empty():
		var at := _trophies[0].global_position
		check(Vector2(at.x - spot.x, at.z - spot.z).length() < 2.0, "by trophy_spot() (%s, asked %s)" % [at, spot])
	TierDef.take_boss(TIER)
	check_eq(Tiers.def(TIER).boss.id, before, "taken back: the tier's own boss again")
	return true


func test_a_new_boss_is_told_how_its_last_fight_ended() -> bool:
	_table = Translation.new()
	_table.locale = TranslationServer.get_locale()
	for key: StringName in WORDS:
		_table.add_message(key, WORDS[key])
	TranslationServer.add_translation(_table)
	for key: StringName in KNOBS:
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, KNOBS[key])
	Tuning.add_modifier(SOURCE, &"bosses/memory_share", Tuning.Op.SET, 1.0)
	TierDef.give_boss(TIER, BossDef.from_row(ROW.merged(TALKER, true)))
	var ends: Array[RunSummary] = []
	# Its first fight: nothing to remember; it fells the hero and says its word over him.
	var director := await _run_at_boss()
	check(director.run.writes_progress, "control: the run counts")
	check_eq(_called().line, &"", "no fight yet: its entrance has no line of one")
	director.run_ended.connect(func(end: RunSummary) -> void: ends.append(end))
	Events.player_died.emit(HitInfo.make(1.0, HitInfo.KIND_MELEE))
	var room := director.services.bosses.room() as PROBE_TALKER
	check_eq(room.said, "kill", "its word over the hero, by its mark")
	var pause := Tuning.f(&"bosses/last_word_sec", 0.0)
	check(pause > 0.0 and ends.size() == 1 and is_equal_approx(ends[0].last_word_sec, pause), "the static told to wait for it")
	check(room.said_for > pause, "and it stays on past the wait")
	check(is_instance_valid(room.speaker) and not room.speaker.is_queued_for_deletion(), "the one speaking stays by him")
	check(director.ctx.waves.get_enemies().is_empty(), "the waves are over")
	# The hero lost: twice the same outcome, never the same line twice running; the menu changes nothing.
	director = await _next_run(director)
	var first := _called().line
	check(String(first).begins_with("PROBE_LOSS_"), "the hero lost: its line of a fight it won (%s)" % first)
	check_eq(_called().remembered, PROBE_TALKER.MARK, "with its mark")
	check(director.quit_run(), "control: left for the menu")
	director = await _next_run(director)
	check(String(_called().line).begins_with("PROBE_LOSS_") and _called().line != first, "left for the menu: still that fight, the other line (%s)" % _called().line)
	# A run with no progress of its own beats it: nothing kept.
	director.run.writes_progress = false
	director.services.bosses.win_tier()
	director = await _next_run(director)
	check(String(_called().line).begins_with("PROBE_LOSS_"), "a run that writes no progress leaves no trace")
	director.services.bosses.win_tier()
	director = await _next_run(director)
	check_eq(_called().line, &"PROBE_WIN_LEFT_1", "the hero won: its line of a fight it lost, by its mark")
	Tuning.add_modifier(SOURCE, &"bosses/memory_share", Tuning.Op.SET, 0.0)
	director = await _next_run(director)
	check_eq(_called().line, &"", "past the share of the entrances that remember: its usual greeting")
	return true


func test_the_house_remembers_a_new_boss() -> bool:
	for key: StringName in KNOBS:
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, KNOBS[key])
	HouseMemory.wipe()
	var house := {"house_key": "probe_attack", "house_field": "attack", "house_line": &"PROBE_HOUSE"}
	TierDef.give_boss(TIER, BossDef.from_row(ROW.merged(TALKER, true).merged(house, true)))
	check(ShelterTalks.killers().has(String(BOSS)), "killed by it: a condition of the talks")
	var director := await _run_at_boss()
	check_eq(director.services.bosses.room().remembered(), &"", "its first fight: nothing remembered")
	for tag: StringName in [&"probe_kick", &"probe_spit", &"probe_spit"]:
		var amount := 10.0 if tag == &"probe_kick" else 8.0
		Events.player_hit.emit(HitInfo.make(amount, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, tag))
	Events.player_died.emit(HitInfo.make(1.0, HitInfo.KIND_AREA))
	director = await _next_run(director)
	check_eq(director.house_answers(), ["probe_boss:probe_spit"] as Array[String], "the next run's answer: the attack that hurt most")
	check_eq(director.services.bosses.room().remembered(), &"probe_spit", "its room begins with it")
	check(director.house_lines().is_empty(), "its line not in the table: silence")
	HouseMemory.wipe()
	return true


func test_a_new_boss_falls_by_itself_and_the_caption_waits_for_its_word() -> bool:
	for key: StringName in KNOBS:
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, KNOBS[key])
	TierDef.give_boss(TIER, BossDef.from_row(ROW.merged(TALKER, true)))
	var director := await _run_at_boss()
	var captions: Array[String] = []
	var told: Array[bool] = []
	var hear := func(text: String, _kind: StringName) -> void: captions.append(text)
	Events.caption_requested.connect(hear)
	director.services.bosses.tier_done_told.connect(func() -> void: told.append(true))
	var done := Strings.of(&"END_VICTORY")
	var room := director.services.bosses.room() as PROBE_TALKER
	var body := room.body
	room.last_word = true
	director.services.bosses.win_tier()
	check_eq(director.state, RunDirector.State.CLEARED, "the tier won at once: the doors and the trophy do not wait")
	check(is_instance_valid(body) and not body.is_queued_for_deletion(), "its fallen body is left to its fall")
	await seconds(0.3)
	check(not captions.has(done), "its word still stands: no caption over it")
	room.last_word = false
	await seconds(0.4)
	check(captions.has(done), "its word over: the tier's caption")
	check(told.is_empty(), "the next caption's turn not yet")
	await seconds(Events.CAPTION_SEC)
	check_eq(told.size(), 1, "the caption stood its time: told once")
	director.ctx.waves.stop()
	check(body.is_queued_for_deletion(), "the room goes, its body with it")
	Events.caption_requested.disconnect(hear)
	return true


## The call its room made for its entrance.
func _called() -> PROBE_INTRO.STAGE_CUE:
	var intro := _shows.entrance() as PROBE_INTRO
	return intro.cue if intro != null else PROBE_INTRO.STAGE_CUE.entrance(null)


## `over`'s nodes gone, the next run at the same boss.
func _next_run(over: RunDirector) -> RunDirector:
	for node: Node in [over, over.ctx.waves, over.ctx.arena, over.ctx.hero, over.ctx.drum, _shows]:
		node.queue_free()
	await physics_frames(2)
	return await _run_at_boss()


## A run of the director with stand-in enemies and the rewards' drum, begun - straight at tier 2's boss (KNOBS).
func _run_at_boss() -> RunDirector:
	MetaPerks.open_tier(TIER)
	var arena := Arena.new()
	add_node(arena)
	var hero := HeroStub.new()
	add_node(hero)
	var waves := WaveDirector.new()
	add_node(waves)
	var director := RunDirector.new()
	add_node(director)
	_shows = STAGE_SHOWS.new()
	add_node(_shows)
	_shows.setup(director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [Roles.CREEP, Roles.BRUTE, Roles.SHOCK, Roles.LOADER]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	director.setup(arena, hero, waves, scenes)
	var drum := DrumController.new()
	add_node(drum)
	director.bind_drum(drum)
	_trophies.clear()
	director.trophy_dropped.connect(func(pickup: Node3D) -> void: _trophies.append(pickup))
	director.begin(1120)
	await physics_frames(5)
	return director
