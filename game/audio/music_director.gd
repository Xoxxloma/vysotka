## Rules §13.11 (task 47.8, the author: «тема и бой звучат хорошо»): the game's music,
## game/audio/music/<id>.mp3 (imported looped) on the Music bus, not positional.
## - The main menu and its settings (Boot's MainMenu in the tree): menu_theme;
##   leaving it for the game it fades out over MENU_OUT_SEC.
## - A run: a fight - its tier's (tier1_fight; tier2_fight on tier 2 and the roof),
##   the Triple-Faced's trio_boss, the Brigade's brigade_boss (each its tier's till
##   its file comes), coming in over `music/fade_in` as its waves start, going out
##   over `music/fade_out` once the room is cleared (the hero's death, the next room
##   and the roof's core falling the same); out of a fight no music - the place's
##   ambience (§13.4).
## - The shelter (the basement) and the neighbours' rooms (a tier's event room):
##   shelter_calm, quiet.
## - Task 48.2 (the author: «настроить баланс звука музыки и эффектов»): each track
##   brought to its kind's loudness - a fight's `music/fight_lufs` (49.P1: -18, the
##   fight's sounds `audio/fight_db` under theirs), the shelter's `music/shelter_lufs`, the menu's
##   `music/menu_lufs` - from its own (SfxPlayer.LEVEL_TABLE.MUSIC_LUFS, measured by
##   tools/audio/levels.py); the «Музыка» slider over that.
## - Task 49 (the author chose it): a comic's own track (COMIC_TRACKS), cut to its
##   panels - intro_theme to the prologue's intro_d (the dark take, a27170e9): its
##   first big hit in panel 6, its final hit with panel 12. Not looped, over all the rest (the menu's
##   «Вступление» too: the theme fades over MENU_OUT_SEC as it comes); on at full
##   from the comic's first panel by the comic's clock (ComicPlayer.clock(), played
##   from it again once they part by SYNC_SEC); a skip takes it out over
##   COMIC_OUT_SEC; after it the place's own (the basement's shelter_calm). Its
##   loudness `music/intro_lufs`, the menu's.
## - Task 49.P1 (the author: he never heard the blows on the hero): under the hero's
##   hurt (SfxPlayer.kept_played) the music `music/hurt_duck_db` lower while it sounds -
##   down over DUCK_IN_SEC (its loudest is in its first 0.1 s), back over DUCK_OUT_SEC
##   after it (no pumping); hurt ~7 dB over the fight's loud tenth.
## - Task 52 (the author: «хочу разнообразить музыку»): a tier's fight - one of its
##   three tracks (MusicVariants: the tier's first, `_industrial`, `_synth`), the one
##   the room's info names (`music`); a boss's, the roof's and the stand-in's as they were.
##   Point 2 (the author: «чтобы музыка не становилась 30 секундным однотонным куском в
##   каждой комнате»): it goes on from where its track stopped in the fight before -
##   the second the room's info names (`music_at`, MusicEntry), coming in as before.
## - Task 76 (the author: «три музыкальные темы на этот уровень / более подходящий
##   бумагам»): tier 3's fights its own (tier3_fight and its variant); tier 2's while
##   there is no file.
## - Task 76.2 (the author on the Kadrovik's two sketches: «кадровик обе прикольные,
##   танго лучше но первую тему можно оставить и утащить например на мини-босса»): the
##   Kadrovik's hall (tier 3's boss) plays his tango, kadrovik_boss; «Начальник
##   отдела»'s room (the mark `chief`, ChiefRoom) the procession, chief_boss - each
##   from its start, as the bosses' (tier3_fight while its file is not there). Tier 3's
##   crowded rooms the industrial one (MusicVariants, the mark `crowd`).
## - Task 76.5 (the author: «может быть версия картотеки б все таки лучше чем ничего и
##   ее можно воткнуть третьей темой на уровень»): tier 3's other rooms one track for
##   the whole tier, tier3_fight or tier3_fight_clockwork by the run's seed (the room's
##   info names it, `music`; MusicVariants.plain_of()); each from where it stopped.
## - The pause menu: `music/pause_db` under. The drum's shot never dips it
##   (SfxPlayer's duck is its own voices'). Psychosis spoils it by the buses'
##   effects (AudioBuses.PSYCHOSIS_BUSES); its level is the «Музыка» slider (the bus's).
## One node for the game's whole run, under the tree's root (ensure()): the menu's
## theme fades on as the scene changes. A track with no file is silent.
class_name MusicDirector
extends Node

const DIR := "res://audio/music/%s.mp3"
const MENU := &"menu_theme"
const SHELTER := &"shelter_calm"
const FIGHT := &"tier1_fight"
const FIGHT_2 := &"tier2_fight"
const FIGHT_3 := &"tier3_fight"
const TRIO := &"trio_boss"
const BRIGADE := &"brigade_boss"
## Task 76.2: the Kadrovik's (the tango) and the chief's (the procession; its file may
## be swapped for a take with no menu theme's tune - the file and its level only).
const KADROVIK := &"kadrovik_boss"
const CHIEF := &"chief_boss"
const INTRO := &"intro_theme"
const TRACKS: Array[StringName] = [MENU, SHELTER, FIGHT, FIGHT_2, FIGHT_3, TRIO, BRIGADE, KADROVIK, CHIEF, INTRO]
## A comic's id -> the track cut to its panels (another comic plays under the
## place's music, as before).
const COMIC_TRACKS: Dictionary[StringName, StringName] = {&"intro_d": INTRO}
const MENU_OUT_SEC := 1.5
const COMIC_OUT_SEC := 1.5
## A comic's track this far off its clock is played from the clock again.
const SYNC_SEC := 0.1
## Task 49.P1: the dip under hurt comes in and goes out over these.
const DUCK_IN_SEC := 0.03
const DUCK_OUT_SEC := 0.5
const TUNING: Dictionary[StringName, float] = {
	&"music/fade_in": 1.5,
	&"music/fade_out": 3.0,
	&"music/pause_db": -12.0,
	## The shelter's calm under the rest (the lead: «тихо»).
	## Task 48.2 (the lead): the tracks' loudness (integrated LUFS) by kind.
	## Task 49.P1 (the author: «музыку нужно чуть громче… она задаёт ритм боя»): -18,
	## the menu's (-23 before).
	&"music/fight_lufs": -18.0,
	&"music/shelter_lufs": -27.0,
	&"music/menu_lufs": -18.0,
	## Task 49 (the lead): the prologue's track as loud as the menu's theme.
	&"music/intro_lufs": -18.0,
	## Task 49.P1 (the lead): the music this much lower while the hero's hurt sounds.
	&"music/hurt_duck_db": -6.0,
}
## A fade at zero: the player's level.
const SILENT_DB := -60.0

## The tracks sounding: id -> {player, fade (0..1), on (wanted), from (the second it
## began at), at (its place now, s)}.
var _tracks: Dictionary[StringName, Dictionary] = {}
var _fight: bool = false
## The run's room now (Events.tier_room_started's info: its level, type, layout).
var _room: Dictionary = {}
var _silent: bool = false
## Every track that may sound: TRACKS and the tiers' fight variants (task 52).
var _ids: Array[StringName] = all_tracks()
## The dip under hurt: seconds it still holds, how far in it is (0..1).
var _duck_hold: float = 0.0
var _duck: float = 0.0
static var _one: MusicDirector
## Tracks taken as having no file though it is there (a test's: «the file not there»,
## task 76.5); the game never fills it.
static var missing: Array[StringName] = []


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## TRACKS and the tiers' fight variants (MusicVariants.added()).
static func all_tracks() -> Array[StringName]:
	var out: Array[StringName] = TRACKS.duplicate()
	out.append_array(MusicVariants.added())
	return out


## The one music director, put under `tree`'s root at the first call.
static func ensure(tree: SceneTree) -> MusicDirector:
	if is_instance_valid(_one) and not _one.is_queued_for_deletion():
		return _one
	_one = MusicDirector.new()
	_one.name = "MusicDirector"
	tree.root.add_child.call_deferred(_one)
	return _one


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_silent = AudioServer.get_driver_name() == AudioDirector.SILENT_DRIVER
	AudioBuses.ensure()
	Events.wave_started.connect(_set_fight.bind(true).unbind(2))
	Events.room_cleared.connect(_set_fight.bind(false))
	Events.player_died.connect(_set_fight.bind(false).unbind(1))
	Events.tier_room_started.connect(_on_room)
	Events.roof_core_fell.connect(_set_fight.bind(false).unbind(1))


func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.0001)
	var wanted := wanted_track()
	for id in _ids:
		_want(id, id == wanted)
	_step_duck(real)
	var dip := (tuned(&"music/pause_db") if is_paused() else 0.0) + duck_db()
	for id: StringName in _tracks.keys():
		var track: Dictionary = _tracks[id]
		var on: bool = track["on"]
		var step := real / maxf(_fade_sec(id, on), 0.01)
		var fade := clampf(float(track["fade"]) + (step if on else -step), 0.0, 1.0)
		if on and COMIC_TRACKS.values().has(id):
			fade = 1.0
		track["fade"] = fade
		var player := track["player"] as AudioStreamPlayer
		player.volume_db = dip + level_db(id) + (linear_to_db(fade) if fade > 0.001 else SILENT_DB)
		_move(id, track, real)
		if not on and fade <= 0.0:
			player.stop()
			player.queue_free()
			_tracks.erase(id)
	_follow(comic_playing())


## Task 49.P1: the music dips under a cue `seconds` long (the hero's hurt) - held
## so long, a cue during it holds it longer.
func duck(seconds: float) -> void:
	_duck_hold = maxf(_duck_hold, seconds)


## The dip under hurt now (dB, 0 none).
func duck_db() -> float:
	return tuned(&"music/hurt_duck_db") * _duck


## The dip `real` seconds on: in while it holds, out with the time past that.
func _step_duck(real: float) -> void:
	var held := minf(real, _duck_hold)
	if held > 0.0:
		_duck = minf(_duck + held / DUCK_IN_SEC, 1.0)
		_duck_hold -= held
	if real > held:
		_duck = maxf(_duck - (real - held) / DUCK_OUT_SEC, 0.0)


## How long `id` takes to come in (`on`) or go out.
func _fade_sec(id: StringName, on: bool) -> float:
	if on:
		return tuned(&"music/fade_in")
	if id == MENU:
		return MENU_OUT_SEC
	return COMIC_OUT_SEC if COMIC_TRACKS.values().has(id) else tuned(&"music/fade_out")


## The track that should sound now (track_for() of the tree as it stands).
func wanted_track() -> StringName:
	var in_menu := get_tree().get_first_node_in_group(MainMenu.GROUP) != null
	if in_menu:
		_fight = false
	var arena := get_tree().get_first_node_in_group(Groups.ARENA) as Arena
	var comic := comic_playing()
	return track_for(in_menu, _fight, arena.layout if arena != null else null, _room, COMIC_TRACKS[comic.book.id] if comic != null else &"")


## Task 49: the comic playing now with its own track there (COMIC_TRACKS) - past
## its first panel's start, not skipped; null none.
func comic_playing() -> ComicPlayer:
	for node in get_tree().get_nodes_in_group(ComicPlayer.GROUP):
		var comic := node as ComicPlayer
		if comic == null or not comic.is_running() or comic.skipped or comic.clock() < 0.0 or comic.book == null:
			continue
		if COMIC_TRACKS.has(comic.book.id) and is_there(COMIC_TRACKS[comic.book.id]):
			return comic
	return null


## A comic's own track (`comic`, &"" none) over all; else the main menu's (its
## settings' too) the theme; the basement the shelter's; a run's fight its own (the
## boss's, the chief's, else its tier's - the variant `info` names, task 52; tier 3's
## by the room, task 76.2, its plain rooms' by the seed, 76.5); a neighbour's room the
## shelter's; &"" none. `info`: the room's (Events.tier_room_started).
static func track_for(in_menu: bool, fight: bool, room: RoomLayout, info: Dictionary, comic: StringName = &"") -> StringName:
	if comic != &"":
		return comic
	if in_menu:
		return MENU
	if room != null and room.id == Basement.ID:
		return SHELTER
	if not fight:
		return SHELTER if info.get("type", &"") == TierPlan.EVENT else &""
	var tier: StringName = MusicVariants.of_tier(int(info.get("level", 1)))[MusicVariants.BASE]
	if not is_there(tier):
		tier = FIGHT_2
	if info.get("layout", &"") == AssemblyHall.ID:
		return BRIGADE if is_there(BRIGADE) else tier
	var level := int(info.get("level", 1))
	if info.get("type", &"") == TierPlan.BOSS:
		# Tier 2's stand-in and the roof: the tier's first track, as before task 52;
		# the Kadrovik (tier 3's boss): his own (task 76.2).
		if level <= 1:
			return TRIO if is_there(TRIO) else tier
		return KADROVIK if level == 3 and MusicVariants.tier_of(level) == MusicVariants.BY_ROOM and is_there(KADROVIK) else tier
	if bool(info.get("chief", false)):
		return CHIEF if is_there(CHIEF) else tier
	return MusicVariants.track(info, tier)


## Task 48.2: `id`'s level (dB) - its kind's loudness over its own (0 when unmeasured).
static func level_db(id: StringName) -> float:
	var kind := &"music/fight_lufs"
	if id == MENU:
		kind = &"music/menu_lufs"
	elif id == SHELTER:
		kind = &"music/shelter_lufs"
	elif id == INTRO:
		kind = &"music/intro_lufs"
	var own: Dictionary = SfxPlayer.LEVEL_TABLE.MUSIC_LUFS
	return tuned(kind) - float(own[id]) if own.has(id) else 0.0


## `id`'s file is there (and `id` not among `missing`).
static func is_there(id: StringName) -> bool:
	return not missing.has(id) and ResourceLoader.exists(DIR % id)


## Task 52: `id`'s place `real` seconds on - the player's own when it sounds, else
## counted (no sound device); a tier's fight track's kept for its next room (MusicEntry).
func _move(id: StringName, track: Dictionary, real: float) -> void:
	var player := track["player"] as AudioStreamPlayer
	var length := player.stream.get_length() if player.stream != null else 0.0
	var at := float(track["at"]) + real
	if not _silent and player.playing:
		at = player.get_playback_position() + AudioServer.get_time_since_last_mix()
	track["at"] = fposmod(at, length) if length > 0.0 else at
	if MusicEntry.follows(id):
		MusicEntry.keep(id, track["at"], length, real)


## Task 52: the second `id` begins at now - the room's (`music_at`) for the track the
## room names, a fight of its tier; else the start (a boss's, the roof's, the rest).
func entry_of(id: StringName) -> float:
	var at := float(_room.get("music_at", -1.0))
	return at if at > 0.0 and _room.get("music", &"") == id else 0.0


## The second `id` began at (-1 when it does not sound) and its place now.
func began_at(id: StringName) -> float:
	return float(_tracks[id]["from"]) if _tracks.has(id) else -1.0


func place_of(id: StringName) -> float:
	return float(_tracks[id]["at"]) if _tracks.has(id) else -1.0


## The pause menu stands open.
func is_paused() -> bool:
	var pause := get_tree().get_first_node_in_group(PauseOverlay.GROUP) as PauseOverlay
	return pause != null and pause.is_paused()


## The track on now (coming in or full); &"" none.
func playing() -> StringName:
	for id: StringName in _tracks:
		if _tracks[id]["on"]:
			return id
	return &""


## `id`'s fade now, 0..1 (0 when it does not sound).
func fade_of(id: StringName) -> float:
	return float(_tracks[id]["fade"]) if _tracks.has(id) else 0.0


## `id`'s player (null when it does not sound).
func player_of(id: StringName) -> AudioStreamPlayer:
	return _tracks[id]["player"] as AudioStreamPlayer if _tracks.has(id) else null


## Task 83.4: a mark of the room under way set after its start (the Night shift's
## `crowd`: tier 3's industrial); nothing with no music director.
static func mark_room(key: StringName, value: Variant) -> void:
	if is_instance_valid(_one):
		_one._room[String(key)] = value


func _set_fight(on: bool) -> void:
	_fight = on


func _on_room(info: Dictionary) -> void:
	_room = info
	_fight = false


## `id` wanted or not: a wanted one with no player starts from silence (its file
## there); an unwanted one fades out.
func _want(id: StringName, on: bool) -> void:
	if _tracks.has(id):
		_tracks[id]["on"] = on
		return
	if not on or not is_there(id):
		return
	var stream := load(DIR % id) as AudioStream
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.name = "Music_%s" % id
	player.bus = AudioBuses.MUSIC
	player.stream = stream
	player.volume_db = SILENT_DB
	add_child(player)
	# A comic's own at full from its clock (no come-in: cut to the panels).
	var comic: ComicPlayer = comic_playing() if COMIC_TRACKS.values().has(id) else null
	var from := maxf(comic.clock(), 0.0) if comic != null else entry_of(id)
	if not _silent:
		player.play(from)
	_tracks[id] = {"player": player, "fade": 1.0 if comic != null else 0.0, "on": true, "from": from, "at": from}


## Task 49: `comic`'s track kept on its clock - played from it again once they part
## (resync()).
func _follow(comic: ComicPlayer) -> void:
	if comic == null or _silent:
		return
	var player := player_of(COMIC_TRACKS[comic.book.id])
	if player == null or player.stream == null:
		return
	var at := player.get_playback_position() + AudioServer.get_time_since_last_mix() if player.playing else -1.0
	var from := resync(at, comic.clock(), player.stream.get_length())
	if from >= 0.0:
		player.play(from)


## Where a comic's track at `at` (s; -1 stopped) plays from with its comic at `place`
## (its clock): the clock once they part by more than SYNC_SEC (a long frame, the
## mix stalled); -1 (as it is) within that, or past the track's `length`.
static func resync(at: float, place: float, length: float) -> float:
	if place >= length or absf(at - place) <= SYNC_SEC:
		return -1.0
	return place
