## §13.11: the game's music, game/audio/music/<id> (MusicVariants.FILES) on the Music bus, not positional - the menu's theme, a fight's
## track by tier, boss and room (MusicVariants' set of the level's TierDef.music, its boss's BossDef.track,
## MusicEntry), the shelter's calm, a comic's own track on its clock; each at its kind's loudness, dipped under the
## hero's hurt and in pause. One node for the whole run (ensure()).
class_name MusicDirector
extends Node

const LEAD_HOLD := preload("res://audio/lead_hold.gd")
const SWELLS := preload("res://audio/music_swells.gd")
const MENU := &"menu_theme"
const SHELTER := &"shelter_calm"
## The chief's (the procession; his room is no boss's).
const CHIEF := &"chief_boss"
const INTRO := &"intro_theme"
## Its own tracks; the tiers' fights are MusicVariants' sets, the bosses' their BossDef.track (all_tracks()).
const TRACKS: Array[StringName] = [MENU, SHELTER, CHIEF, INTRO]
## A comic's id -> the track cut to its panels (another comic plays under the place's music).
const COMIC_TRACKS: Dictionary[StringName, StringName] = {&"intro_d": INTRO}
const MENU_OUT_SEC := 1.5
const COMIC_OUT_SEC := 1.5
## A comic's track this far off its clock is played from the clock again.
const SYNC_SEC := 0.1
## The dip under hurt: down over DUCK_IN_SEC (hurt is loudest in its first 0.1 s), back over DUCK_OUT_SEC, DUCK_SEC
## in all; the next no sooner than DUCK_EVERY_SEC after it began, so no series of blows holds the music down.
const DUCK_IN_SEC := 0.03
const DUCK_OUT_SEC := 0.2
const DUCK_SEC := 0.4
const DUCK_EVERY_SEC := 1.6
const TUNING: Dictionary[StringName, float] = {
	&"music/fade_in": 1.5,
	&"music/fade_out": 3.0,
	&"music/pause_db": -12.0,
	## The tracks' loudness (integrated LUFS) by kind; the shelter's calm under the rest.
	&"music/fight_lufs": -15.0,
	&"music/shelter_lufs": -27.0,
	&"music/menu_lufs": -18.0,
	## The prologue's track as loud as the menu's theme.
	&"music/intro_lufs": -18.0,
	## The music this much lower as the hero's hurt begins.
	&"music/hurt_duck_db": -6.0,
}
## A fade at zero: the player's level.
const SILENT_DB := -60.0

## The tracks sounding: id -> {player, fade (0..1), on (wanted), from (the second it
## began at), at (its place now, s)}.
var _tracks: Dictionary[StringName, Dictionary] = {}
var _fight: bool = false
## The world's pace this frame's delta was made at, till it is read; below 0 - no tick of the world yet in the frame.
var _frame_scale: float = -1.0
## The run's room now (Events.tier_room_started's info: its level, type, layout); before the first, _no_room().
var _room: RoomInfo = _no_room()
## The hold on the track of a fight that leads it (the room's MusicLead).
var _hold := LEAD_HOLD.new()
var _silent: bool = false
## Every track that may sound (all_tracks()).
var _ids: Array[StringName] = all_tracks()
## The seconds since the last dip under hurt began.
var _duck_age: float = INF
## The menu, the room, the comics, the pause menu (their groups kept for the tick's reads: engineering §11.2).
var _menus: GroupList
var _arenas: GroupList
var _comics: GroupList
var _pauses: GroupList
static var _one: MusicDirector


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## TRACKS, the tiers' fight tracks (MusicVariants.all()) and the bosses' own (TierDef.BOSSES' BossDef.track).
static func all_tracks() -> Array[StringName]:
	var out: Array[StringName] = TRACKS.duplicate()
	out.append_array(MusicVariants.all())
	for id: StringName in TierDef.BOSSES:
		var track := TierDef.boss_def(id).track
		if track != &"" and not out.has(track):
			out.append(track)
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
	_silent = AudioServer.get_driver_name() == AudioBuses.SILENT_DRIVER
	_menus = GroupList.new(get_tree(), MainMenu.GROUP)
	_arenas = GroupList.new(get_tree(), Groups.ARENA)
	_comics = GroupList.new(get_tree(), ComicPlayer.GROUP)
	_pauses = GroupList.new(get_tree(), PauseOverlay.GROUP)
	get_tree().physics_frame.connect(_keep_scale)
	AudioBuses.ensure()
	Events.wave_started.connect(_set_fight.bind(true).unbind(2))
	Events.room_cleared.connect(_set_fight.bind(false))
	Events.player_died.connect(_set_fight.bind(false).unbind(1))
	Events.tier_room_started.connect(_on_room)
	Events.roof_core_fell.connect(_set_fight.bind(false).unbind(1))


func _process(delta: float) -> void:
	var real := _real(delta)
	var wanted := wanted_track()
	for id in _ids:
		_want(id, id == wanted)
	_duck_age += real
	_hold.step(real, _room.lead if _fight else null)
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
		player.volume_db = dip + (_hold.gain_db if id == _room.boss_track else 0.0) + level_db(id) + SWELLS.back_db(id, place_of(id)) + (linear_to_db(fade) if fade > 0.001 else SILENT_DB)
		_move(id, track, real)
		player.pitch_scale = _hold.pace if id == _room.boss_track else 1.0
		if not on and fade <= 0.0:
			player.stop()
			player.queue_free()
			_tracks.erase(id)
	if _room.lead != null:
		_tell_lead(real - delta)
	_follow(comic_playing())


## A blow of this frame's tick holds the world (Engine.time_scale) after the frame's delta was made.
func _keep_scale() -> void:
	if _frame_scale < 0.0:
		_frame_scale = Engine.time_scale


## The frame's seconds as they go by for the hero's ears, whatever the world's pace.
func _real(delta: float) -> float:
	var scale := _frame_scale if _frame_scale >= 0.0 else Engine.time_scale
	_frame_scale = -1.0
	return delta / maxf(scale, 0.0001)


## The music dips under the hero's hurt; a hurt sooner than DUCK_EVERY_SEC after the last dip began dips nothing.
func duck() -> void:
	if _duck_age >= DUCK_EVERY_SEC:
		_duck_age = 0.0


## The dip under hurt now (dB, 0 none).
func duck_db() -> float:
	return tuned(&"music/hurt_duck_db") * clampf(minf(_duck_age / DUCK_IN_SEC, (DUCK_SEC - _duck_age) / DUCK_OUT_SEC), 0.0, 1.0)


## The fight told where its track is and how quick; `stopped` seconds of the last frame the world was held.
func _tell_lead(stopped: float) -> void:
	_room.lead.place = place_of(_room.boss_track) if _fight else -1.0
	_room.lead.pace_heard = _hold.pace
	_room.lead.held += maxf(stopped, 0.0) * _hold.pace


## The room's fight moves its track to the second `at`.
func _on_sought(at: float) -> void:
	var id := _room.boss_track
	if not _fight or not _tracks.has(id):
		return
	_tracks[id]["at"] = at
	var player := player_of(id)
	if player.playing:
		player.seek(at)


func _on_stumbled() -> void:
	if _fight:
		_hold.stumble()


## The room's fight breaks its track off: silence, no fade.
func _on_cut() -> void:
	_fight = false
	if _tracks.has(_room.boss_track):
		_tracks[_room.boss_track]["fade"] = 0.0


## How long `id` takes to come in (`on`) or go out.
func _fade_sec(id: StringName, on: bool) -> float:
	if on:
		return tuned(&"music/fade_in")
	if id == MENU:
		return MENU_OUT_SEC
	return COMIC_OUT_SEC if COMIC_TRACKS.values().has(id) else tuned(&"music/fade_out")


## The track that should sound now (track_for() of the tree as it stands).
func wanted_track() -> StringName:
	var in_menu := _menus.first() != null
	if in_menu:
		_fight = false
	var arena := _arenas.first() as Arena
	var comic := comic_playing()
	return track_for(in_menu, _fight, arena.layout if arena != null else null, _room, COMIC_TRACKS[comic.book.id] if comic != null else &"")


## The comic playing now with its own track there (COMIC_TRACKS) - past
## its first panel's start, not skipped; null none.
func comic_playing() -> ComicPlayer:
	for node in _comics.nodes():
		var comic := node as ComicPlayer
		if comic == null or not comic.is_running() or comic.skipped or comic.clock() < 0.0 or comic.book == null:
			continue
		if COMIC_TRACKS.has(comic.book.id) and is_there(COMIC_TRACKS[comic.book.id]):
			return comic
	return null


## A comic's own track (`comic`, &"" none) over all; else the main menu's (its settings' too) the theme; the
## basement the shelter's; a run's fight its own (the boss's, the chief's, else its tier's - the variant `info`
## names); a neighbour's room the shelter's; &"" none. `info`: the room's (Events.tier_room_started).
static func track_for(in_menu: bool, fight: bool, room: RoomLayout, info: RoomInfo, comic: StringName = &"") -> StringName:
	if comic != &"":
		return comic
	if in_menu:
		return MENU
	if room != null and room.id == Basement.ID:
		return SHELTER
	if not fight:
		return SHELTER if info.type == Tiers.EVENT else &""
	var tier := MusicVariants.set_of(info.level).first()
	if not is_there(tier):
		tier = MusicVariants.FALLBACK
	if info.type == Tiers.BOSS:
		# Its boss's own as its room tells it (RoomInfo.boss_track: the Triple-Faced's, the Brigade's, the
		# Kadrovik's); a stand-in and the roof the tier's first track.
		return info.boss_track if info.boss_track != &"" and is_there(info.boss_track) else tier
	if info.chief:
		return CHIEF if is_there(CHIEF) else tier
	return MusicVariants.track(info, tier)


## The room before the run's first: a fight of tier 1's, nothing marked on it.
static func _no_room() -> RoomInfo:
	var room := RoomInfo.new()
	room.level = 1
	return room


## `id`'s level (dB) - its kind's loudness over its own (0 when unmeasured).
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


## `id`'s file is there (MusicVariants.is_there: the run's pick of a track asks it too).
static func is_there(id: StringName) -> bool:
	return MusicVariants.is_there(id)


## The second a track turns back at: its import's whole bars (`beat_count` at `bpm`), its dying tail left out; else
## the file's length. It goes on from turn_of(), its quiet beginning played once.
static func round_of(stream: AudioStream) -> float:
	if stream == null:
		return 0.0
	var beats := 0
	var bpm := 0.0
	if stream is AudioStreamMP3:
		beats = (stream as AudioStreamMP3).beat_count
		bpm = (stream as AudioStreamMP3).bpm
	elif stream is AudioStreamOggVorbis:
		beats = (stream as AudioStreamOggVorbis).beat_count
		bpm = (stream as AudioStreamOggVorbis).bpm
	return beats * 60.0 / bpm if beats > 0 and bpm > 0.0 else stream.get_length()


## The second a track goes on from at each turn: its import's `loop_offset` (0 - from its start).
static func turn_of(stream: AudioStream) -> float:
	if stream is AudioStreamMP3:
		return (stream as AudioStreamMP3).loop_offset
	return (stream as AudioStreamOggVorbis).loop_offset if stream is AudioStreamOggVorbis else 0.0


## `id`'s place `real` seconds on - the player's own when it sounds, else
## counted (no sound device); a tier's fight track's kept for its next room (MusicEntry).
func _move(id: StringName, track: Dictionary, real: float) -> void:
	var player := track["player"] as AudioStreamPlayer
	var length := round_of(player.stream)
	var at := float(track["at"]) + real * player.pitch_scale
	if not _silent and player.playing:
		at = player.get_playback_position() + AudioServer.get_time_since_last_mix() * player.pitch_scale
	var turn := turn_of(player.stream)
	track["at"] = turn + fposmod(at - turn, length - turn) if at >= length and length > turn else at
	if MusicEntry.follows(id):
		MusicEntry.keep(id, track["at"], Vector2(turn, length), real)


## The second `id` begins at now - the room's (`music_at`) for the track the
## room names, a fight of its tier; else the start (a boss's, the roof's, the rest).
func entry_of(id: StringName) -> float:
	return _room.music_at if _room.music_at > 0.0 and _room.music == id else 0.0


## The second `id` began at (-1 when it does not sound) and its place now.
func began_at(id: StringName) -> float:
	return float(_tracks[id]["from"]) if _tracks.has(id) else -1.0


func place_of(id: StringName) -> float:
	return float(_tracks[id]["at"]) if _tracks.has(id) else -1.0


## The pause menu stands open.
func is_paused() -> bool:
	var pause := _pauses.first() as PauseOverlay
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


func _set_fight(on: bool) -> void:
	_fight = on


func _on_room(info: RoomInfo) -> void:
	_hear_lead(false)
	_room = info
	_fight = false
	_hear_lead(true)


func _hear_lead(on: bool) -> void:
	if _room.lead == null:
		return
	if on:
		_room.lead.sought.connect(_on_sought)
		_room.lead.stumbled.connect(_on_stumbled)
		_room.lead.cut.connect(_on_cut)
	elif _room.lead.cut.is_connected(_on_cut):
		_room.lead.sought.disconnect(_on_sought)
		_room.lead.stumbled.disconnect(_on_stumbled)
		_room.lead.cut.disconnect(_on_cut)


## `id` wanted or not: a wanted one with no player starts from silence (its file
## there); an unwanted one fades out.
func _want(id: StringName, on: bool) -> void:
	if _tracks.has(id):
		_tracks[id]["on"] = on
		return
	if not on or not is_there(id):
		return
	var stream := load(MusicVariants.path_of(id)) as AudioStream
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


## `comic`'s track kept on its clock - played from it again once they part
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
