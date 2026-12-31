## Extension probe «a boss leads its own music» (docs/engineering.md §14 П4, П8, П11): a stand-in boss's room sets its
## track's loudness and pace, trips it, moves it and breaks it off through BossRoom.music alone. Green means, with no
## file of the game edited:
## 1. its loudness and its pace come to its track while its fight goes, the bus's effects as they were; the fight is
##    told its pace, its place goes at it; a stumble is short and leaves the track whole, a little late;
##    a slow on the fight takes its track down with it and lets it go;
## 2. a seek moves its track, the fight is told where it is now; a stop breaks it off with no fade;
## 3. every end of the fight lets the music go with no call of the room's: the hero down, the room cleared, the next
##    room, the main menu.
extends TestCase

const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const BOSS := &"probe_music_boss"
const TIER := 2
const SOURCE := &"test_extension_music_lead"
const TRACK := &"brigade_boss"
const QUICK := 1.12
const QUIET := -3.0
const ROW := {
	"id": BOSS, "name_key": &"", "role": BOSS, "scene": "res://tests/extension/probe_boss.tscn",
	"room": "res://tests/extension/probe_music_room.gd", "arena": &"t2_pillar_hall", "intro": "", "track": TRACK,
	"board": &"BOSS2", "sign_key": &"ROUTE_T2_BOSS", "trophies": [], "house_key": "", "house_field": "",
	"house_line": &"",
}
## Straight to tier 2's boss.
const KNOBS: Dictionary[StringName, float] = {
	&"run/basement": 0.0, &"story/intro": 0.0, &"story/comics": 0.0, &"run/tiers": 3.0, &"run/start_tier": 2.0,
	&"run/start_at_boss": 1.0, &"wave/spawn_telegraph": 0.0, &"wave/clear_beat": 0.0, &"room/fade": 0.0, &"lift/on": 0.0,
}

var _music: MusicDirector
var _menu: Node


func cleanup() -> void:
	TierDef.take_boss(TIER)
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	var game := tree.root.get_node_or_null(^"MusicDirector") as MusicDirector
	if game != null:
		game.set_process(true)
	super()


func test_its_tone_reaches_its_track() -> bool:
	var lead := await _fight()
	var others := AudioBuses.psychosis_effects()
	var loud := _music.player_of(TRACK).volume_db
	check_near(_pitch(), 1.0, "nothing asked: as it was recorded")
	_lead_it(lead)
	check_near(_pitch(), QUICK, "the pace asked for", 0.001)
	check_near(_music.player_of(TRACK).volume_db, loud + QUIET, "its loudness", 0.05)
	check_eq(AudioBuses.psychosis_effects(), others, "the bus's effects as they were")
	check_near(lead.pace_now(), QUICK, "the fight is told how quick it is", 0.001)
	var was := lead.place
	_step(2.0)
	check_near(lead.place - was, 2.0 * QUICK, "its place goes at its pace", 0.03)
	_ask(lead, 1.0, 0.0)
	_step(3.0)
	check_near(_pitch(), 1.0, "back at its own pace", 0.001)
	check_near(_music.player_of(TRACK).volume_db, loud, "as loud as before", 0.05)
	return true


## Slowed with its fight, its share is over the pace asked for, and gone with the slow; as loud all the while.
func test_a_slow_on_the_fight_drags_its_track() -> bool:
	var lead := await _fight()
	_lead_it(lead)
	var loud := _music.player_of(TRACK).volume_db
	lead.drag = 0.7
	_step(1.0)
	check_near(_pitch(), QUICK * 0.7, "slower by its share", 0.001)
	check_near(lead.pace_now(), QUICK * 0.7, "the fight is told so", 0.001)
	check_near(_music.player_of(TRACK).volume_db, loud, "as loud", 0.05)
	lead.drag = 1.0
	_step(1.0)
	check_near(_pitch(), QUICK, "let go: the pace asked for", 0.001)
	return true


## It trips: quieter and slower for a moment, whole in less than half a second; the fight's place stays the track's.
func test_a_stumble() -> bool:
	var lead := await _fight()
	_lead_it(lead)
	var loud := _music.player_of(TRACK).volume_db
	var was := lead.place
	lead.stumble()
	var least := INF
	var quietest := INF
	for _frame in 24:
		_step(1.0 / 60.0)
		least = minf(least, _pitch())
		quietest = minf(quietest, _music.player_of(TRACK).volume_db)
		check_near(lead.pace_now(), _pitch(), "the fight hears it trip", 0.001)
		check_near(lead.place, _music.place_of(TRACK), "and where it is", 0.001)
	check(least < QUICK * 0.8 and quietest < loud - 2.0, "it trips: x%.2f, %.1f dB" % [least, quietest - loud])
	check_near(_pitch(), QUICK, "whole again: its pace", 0.01)
	check_near(_music.player_of(TRACK).volume_db, loud, "its loudness", 0.1)
	var late := 24.0 / 60.0 * QUICK - (lead.place - was)
	check(late > 0.0 and late < 0.3, "a little late: %.2f s" % late)
	return true


## A blow holds the world: the track goes on, the fight is told how long it did.
func test_the_held_world_is_told() -> bool:
	var lead := await _fight()
	var place := lead.place
	var held := lead.held
	await physics_frames(2)
	# The frame of the blow itself: its delta was made before the world was held.
	Engine.time_scale = 0.05
	_step(1.0 / 60.0)
	check_near(lead.place - place, 1.0 / 60.0, "a frame is a frame", 0.001)
	check_near(lead.held - held, 0.0, "nothing held in it", 0.001)
	place = lead.place
	for _frame in 6:
		_music._process(1.0 / 60.0 * Engine.time_scale)
	Engine.time_scale = 1.0
	check_near(lead.place - place, 0.1, "the track has gone on", 0.01)
	check_near(lead.held - held, 0.1 * 0.95, "so much of it the world was held", 0.01)
	_step(0.5)
	check_near(lead.held - held, 0.1 * 0.95, "no more", 0.01)
	return true


func test_a_seek_and_a_stop() -> bool:
	var lead := await _fight()
	lead.seek(66.0)
	check_near(_music.place_of(TRACK), 66.0, "its track there", 0.01)
	_step(0.5)
	check_near(lead.place, _music.place_of(TRACK), "told where its track is", 0.01)
	check(lead.place > 66.0, "and it goes on")
	_lead_it(lead)
	lead.stop()
	_step(0.02)
	check(lead.place < 0.0, "no track - no place")
	check(_music.player_of(TRACK) == null and _music.playing() == &"", "broken off with no fade: silence")
	return true


func test_every_end_lets_the_music_go() -> bool:
	var ends: Dictionary[String, Callable] = {
		"the hero down": func() -> void: Events.player_died.emit(HitInfo.make(1.0, HitInfo.KIND_MELEE, null)),
		"the room cleared": func() -> void: Events.room_cleared.emit(),
		"the next room": func() -> void: Events.tier_room_started.emit(RoomInfo.new()),
		"the main menu": func() -> void: _menu.add_to_group(MainMenu.GROUP),
	}
	var lead := await _fight()
	var info := RoomInfo.new()
	info.type = Tiers.BOSS
	info.level = TIER
	info.boss_track = TRACK
	info.lead = lead
	_menu = add_node(Node.new())
	for end: String in ends:
		Events.tier_room_started.emit(info.copy())
		Events.wave_started.emit(0, 1)
		_lead_it(lead)
		check_near(_pitch(), QUICK, "control, before %s" % end, 0.001)
		var ending: Callable = ends[end]
		ending.call()
		_step(2.0)
		check_near(_pitch(), 1.0, "%s: its own pace" % end, 0.001)
		_ask(lead, 2.0, QUIET)
		lead.stumble()
		_step(0.2)
		check_near(_pitch(), 1.0, "%s: the fight past asks for nothing more" % end, 0.001)
	return true


func _ask(lead: MusicLead, pace: float, db: float) -> void:
	lead.pace = pace
	lead.gain_db = db


## Its track's pitch now: as recorded once it is gone.
func _pitch() -> float:
	var player := _music.player_of(TRACK)
	return player.pitch_scale if player != null else 1.0


func _lead_it(lead: MusicLead) -> void:
	_ask(lead, QUICK, QUIET)
	_step(2.0)


## The test's own music `sec` seconds on, by frames.
func _step(sec: float) -> void:
	for _frame in ceili(sec * 60.0):
		_music._process(1.0 / 60.0)


## A run straight at the stand-in boss, its track up: its room's hold on the music.
func _fight() -> MusicLead:
	check(BossDef.row_errors(ROW).is_empty(), "its row a BossDef's: %s" % [BossDef.row_errors(ROW)])
	for key: StringName in KNOBS:
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, KNOBS[key])
	TierDef.give_boss(TIER, BossDef.from_row(ROW))
	var game := tree.root.get_node_or_null(^"MusicDirector") as MusicDirector
	if game != null:
		game.set_process(false)
	_music = add_node(MusicDirector.new()) as MusicDirector
	_music.set_process(false)
	MetaPerks.open_tier(TIER)
	var arena := add_node(Arena.new()) as Arena
	var hero := add_node(HeroStub.new()) as Node3D
	var waves := add_node(WaveDirector.new()) as WaveDirector
	var director := add_node(RunDirector.new()) as RunDirector
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [Roles.CREEP, Roles.BRUTE, Roles.SHOCK, Roles.LOADER]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	director.setup(arena, hero, waves, scenes)
	director.begin(1150)
	await physics_frames(5)
	_step(3.0)
	check_eq(_music.playing(), TRACK, "control: its fight plays its track")
	return director.services.bosses.room().music
