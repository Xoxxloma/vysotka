## Rules §13.11 (task 47.8, the author: «тема и бой звучат хорошо»): the game's music,
## game/audio/music/<id>.mp3 (imported looped) on the Music bus, not positional.
## - The main menu and its settings (Boot's MainMenu in the tree): menu_theme;
##   leaving it for the game it fades out over MENU_OUT_SEC.
## - A run: a fight - tier1_fight (tier 2's and the bosses' too till their own),
##   coming in over `music/fade_in` as its waves start, going out over
##   `music/fade_out` once the room is cleared (the hero's death, the next room and
##   the roof's core falling the same); out of a fight no music - the place's
##   ambience (§13.4); the basement none.
## - The pause menu: `music/pause_db` under. The drum's shot never dips it
##   (SfxPlayer's duck is its own voices'). Psychosis spoils it by the buses'
##   effects (AudioBuses.PSYCHOSIS_BUSES); its level is the «Музыка» slider (the bus's).
## One node for the game's whole run, under the tree's root (ensure()): the menu's
## theme fades on as the scene changes. A track with no file is silent.
class_name MusicDirector
extends Node

const DIR := "res://audio/music/%s.mp3"
const MENU := &"menu_theme"
const FIGHT := &"tier1_fight"
const TRACKS: Array[StringName] = [MENU, FIGHT]
const MENU_OUT_SEC := 1.5
const TUNING: Dictionary[StringName, float] = {
	&"music/fade_in": 1.5,
	&"music/fade_out": 3.0,
	&"music/pause_db": -12.0,
}
## A fade at zero: the player's level.
const SILENT_DB := -60.0

## The tracks sounding: id -> {player, fade (0..1), on (wanted)}.
var _tracks: Dictionary[StringName, Dictionary] = {}
var _fight: bool = false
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
	Events.tier_room_started.connect(_set_fight.bind(false).unbind(1))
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
		player.volume_db = dip + (linear_to_db(fade) if fade > 0.001 else SILENT_DB)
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
	return track_for(in_menu, _fight, arena.layout if arena != null else null)


## The main menu's (its settings' too) the theme; a run's fight the fight's, none
## in the basement; &"" none.
static func track_for(in_menu: bool, fight: bool, room: RoomLayout) -> StringName:
	if in_menu:
		return MENU
	if not fight or (room != null and room.id == Basement.ID):
		return &""
	return FIGHT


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


## `id` wanted or not: a wanted one with no player starts from silence (its file
## there); an unwanted one fades out.
func _want(id: StringName, on: bool) -> void:
	if _tracks.has(id):
		_tracks[id]["on"] = on
		return
	var path := DIR % id
	if not on or not ResourceLoader.exists(path):
		return
	var stream := load(path) as AudioStream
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
