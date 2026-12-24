## Extension probe «a boss leads its own music» (docs/engineering.md §14 П4, П8, П11): a stand-in boss's room dulls its
## track, moves it and breaks it off through BossRoom.music alone. Green means, with no file of the game edited:
## 1. its tone comes to the Music bus and to its track's loudness while its fight goes, the bus's other effects as
##    they were;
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
const DULL := 400.0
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
	AudioBuses.lead_muffle(INF)
	var game := tree.root.get_node_or_null(^"MusicDirector") as MusicDirector
	if game != null:
		game.set_process(true)
	super()


func test_its_tone_reaches_its_track() -> bool:
	var lead := await _fight()
	var others := AudioBuses.psychosis_effects()
	var loud := _music.player_of(TRACK).volume_db
	check(is_inf(_cut_at()), "nothing asked: nothing taken away")
	_dull(lead)
	check_near(_cut_at(), DULL, "the cut asked for", 1.0)
	check_near(_music.player_of(TRACK).volume_db, loud + QUIET, "its loudness", 0.05)
	check_eq(AudioBuses.psychosis_effects(), others, "psychosis' effects as they were")
	_ask(lead, MusicLead.OPEN_HZ, 0.0)
	_step(3.0)
	check(is_inf(_cut_at()), "opened: the effect off")
	check_near(_music.player_of(TRACK).volume_db, loud, "as loud as before", 0.05)
	return true


func test_a_seek_and_a_stop() -> bool:
	var lead := await _fight()
	lead.seek(66.0)
	check_near(_music.place_of(TRACK), 66.0, "its track there", 0.01)
	_step(0.5)
	check_near(lead.place, _music.place_of(TRACK), "told where its track is", 0.01)
	check(lead.place > 66.0, "and it goes on")
	_dull(lead)
	lead.stop()
	_step(0.02)
	check(lead.place < 0.0, "no track - no place")
	check(_music.player_of(TRACK) == null and _music.playing() == &"", "broken off with no fade: silence")
	_step(3.0)
	check(is_inf(_cut_at()), "and let go")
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
		_dull(lead)
		check_near(_cut_at(), DULL, "control, before %s" % end, 1.0)
		var ending: Callable = ends[end]
		ending.call()
		_step(3.0)
		check(is_inf(_cut_at()), "%s: the filter off" % end)
		_ask(lead, DULL * 0.5, QUIET)
		_step(1.0)
		check(is_inf(_cut_at()), "%s: the fight past asks for nothing more" % end)
	return true


func _ask(lead: MusicLead, hz: float, db: float) -> void:
	lead.hz = hz
	lead.gain_db = db


## The fight's cut on the Music bus now (Hz); INF none.
func _cut_at() -> float:
	var bus := AudioServer.get_bus_index(AudioBuses.MUSIC)
	for index in AudioServer.get_bus_effect_count(bus):
		var lowpass := AudioServer.get_bus_effect(bus, index) as AudioEffectLowPassFilter
		if lowpass != null and lowpass.resource_name == AudioBuses.LEAD_FX and AudioServer.is_bus_effect_enabled(bus, index):
			return lowpass.cutoff_hz
	return INF


func _dull(lead: MusicLead) -> void:
	_ask(lead, DULL, QUIET)
	_step(3.0)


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
