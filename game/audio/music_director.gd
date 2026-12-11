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
##   brought to its kind's loudness - a fight's `music/fight_lufs` (under the blows'
##   -19, the lead: «не душим её»), the shelter's `music/shelter_lufs`, the menu's
##   `music/menu_lufs` - from its own (SfxPlayer.LEVEL_TABLE.MUSIC_LUFS, measured by
##   tools/audio/levels.py); the «Музыка» slider over that.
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
const TRIO := &"trio_boss"
const BRIGADE := &"brigade_boss"
const TRACKS: Array[StringName] = [MENU, SHELTER, FIGHT, FIGHT_2, TRIO, BRIGADE]
const MENU_OUT_SEC := 1.5
const TUNING: Dictionary[StringName, float] = {
	&"music/fade_in": 1.5,
	&"music/fade_out": 3.0,
	&"music/pause_db": -12.0,
	## The shelter's calm under the rest (the lead: «тихо»).
	## Task 48.2 (the lead): the tracks' loudness (integrated LUFS) by kind.
	&"music/fight_lufs": -23.0,
	&"music/shelter_lufs": -27.0,
	&"music/menu_lufs": -18.0,
}
## A fade at zero: the player's level.
const SILENT_DB := -60.0

## The tracks sounding: id -> {player, fade (0..1), on (wanted)}.
var _tracks: Dictionary[StringName, Dictionary] = {}
var _fight: bool = false
## The run's room now (Events.tier_room_started's info: its level, type, layout).
var _room: Dictionary = {}
var _silent: bool = false
static var _one: MusicDirector


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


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
	for id in TRACKS:
		_want(id, id == wanted)
	var dip := tuned(&"music/pause_db") if is_paused() else 0.0
	for id: StringName in _tracks.keys():
		var track: Dictionary = _tracks[id]
		var on: bool = track["on"]
		var seconds := tuned(&"music/fade_in") if on else (MENU_OUT_SEC if id == MENU else tuned(&"music/fade_out"))
		var step := real / maxf(seconds, 0.01)
		var fade := clampf(float(track["fade"]) + (step if on else -step), 0.0, 1.0)
		track["fade"] = fade
		var player := track["player"] as AudioStreamPlayer
		player.volume_db = dip + level_db(id) + (linear_to_db(fade) if fade > 0.001 else SILENT_DB)
		if not on and fade <= 0.0:
			player.stop()
			player.queue_free()
			_tracks.erase(id)


## The track that should sound now (track_for() of the tree as it stands).
func wanted_track() -> StringName:
	var in_menu := get_tree().get_first_node_in_group(MainMenu.GROUP) != null
	if in_menu:
		_fight = false
	var arena := get_tree().get_first_node_in_group(Arena.GROUP) as Arena
	return track_for(in_menu, _fight, arena.layout if arena != null else null, _room)


## The main menu's (its settings' too) the theme; the basement the shelter's; a
## run's fight its own (the boss's, else its tier's); a neighbour's room the
## shelter's; &"" none. `info`: the room's (Events.tier_room_started).
static func track_for(in_menu: bool, fight: bool, room: RoomLayout, info: Dictionary) -> StringName:
	if in_menu:
		return MENU
	if room != null and room.id == Basement.ID:
		return SHELTER
	if not fight:
		return SHELTER if info.get("type", &"") == TierPlan.EVENT else &""
	var tier := FIGHT if int(info.get("level", 1)) <= 1 else FIGHT_2
	if info.get("layout", &"") == AssemblyHall.ID:
		return BRIGADE if is_there(BRIGADE) else tier
	if info.get("type", &"") == TierPlan.BOSS and int(info.get("level", 1)) <= 1:
		return TRIO if is_there(TRIO) else tier
	return tier


## Task 48.2: `id`'s level (dB) - its kind's loudness over its own (0 when unmeasured).
static func level_db(id: StringName) -> float:
	var kind := &"music/menu_lufs" if id == MENU else (&"music/shelter_lufs" if id == SHELTER else &"music/fight_lufs")
	var own: Dictionary = SfxPlayer.LEVEL_TABLE.MUSIC_LUFS
	return tuned(kind) - float(own[id]) if own.has(id) else 0.0


## `id`'s file is there.
static func is_there(id: StringName) -> bool:
	return ResourceLoader.exists(DIR % id)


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
	if not _silent:
		player.play()
	_tracks[id] = {"player": player, "fade": 0.0, "on": true}
