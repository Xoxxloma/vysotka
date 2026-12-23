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
##    script of its BossDef's `intro`: the hero still while it plays, over by itself, the fight on after it.
## Owner: step 3 (BossDef in TierDef, BossRoom), step 5 (the entrance by BossDef.intro).
extends TestCase

const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const PROBE_ROOM := preload("res://tests/extension/probe_boss_room.gd")
const PROBE_INTRO := preload("res://tests/extension/probe_boss_intro.gd")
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


## The run's start straight at tier 2's boss with tier 3 after it (its trophy is laid only when the run goes on), the
## rewards' drum; no basement, story or shop in the way - modifiers of SOURCE, taken off after.
const KNOBS: Dictionary[StringName, float] = {
	&"run/basement": 0.0, &"story/intro": 0.0, &"story/comics": 0.0, &"run/tiers": 3.0, &"run/start_tier": 2.0,
	&"run/start_at_boss": 1.0, &"meta/shop": 0.0, &"wave/spawn_telegraph": 0.0, &"wave/clear_beat": 0.0,
	&"room/fade": 0.0, &"lift/on": 0.0, &"trophy/drop": 1.0,
}
const SOURCE := &"test_extension_boss"

## The trophies the director laid (trophy_dropped).
var _trophies: Array[Node3D] = []
## The stage beside the director (its calls for shows).
var _shows: STAGE_SHOWS


func cleanup() -> void:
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
