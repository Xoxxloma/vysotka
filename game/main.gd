## Entry scene: the run. Owned by the architect.
## Only composes the room, the player, the camera, the wave and run directors,
## the drum, the interface and the run log; the rules live in those systems,
## not here. The install screen and the session keys of the playtest host
## (F2-F4) live in RunOverlay, the settings file in Tuning.
##
## Command line (after `--`): seed=123456 starts that run; level=2 starts it on
## the second level (the knob `run/start_level`).
## F6 (`range_toggle`) leaves the run for the shooting range (range.tscn); F6
## there comes back to a new run. The build for people (Tuning.public_build)
## has neither the F1 panel nor the host's keys.
extends Node3D

const RANGE_SCENE := "res://range.tscn"
const RANGE_ACTION := &"range_toggle"

const PLAYER_SCENE := preload("res://player/player.tscn")
const CAMERA_SCENE := preload("res://camera/camera_rig.tscn")

## Seed for the next scene load; 0 means "pick a random one". Static, so it
## survives reload_current_scene().
static var pending_seed: int = 0

var arena: Arena
var player: Player
var camera_rig: CameraRig
var waves: WaveDirector
var director: RunDirector
var drum: DrumController
var effects: ModuleEffects
var glitches: Glitches
var hud: DebugHud
var overlay: RunOverlay
var run_log: RunLog


func _ready() -> void:
	# Once per launch: the label of the player the host typed last time.
	RunLog.restore_player_label()
	Stage.add_lighting(self)

	hud = _add_host_panel()
	overlay = RunOverlay.new()
	overlay.name = "RunOverlay"
	add_child(overlay)
	var pause := PauseOverlay.new()
	pause.name = "PauseOverlay"
	add_child(pause)

	arena = Arena.new()
	arena.name = "Arena"
	add_child(arena)

	player = PLAYER_SCENE.instantiate()
	player.position = arena.get_player_spawn()
	add_child(player)

	camera_rig = CAMERA_SCENE.instantiate()
	camera_rig.target = player
	add_child(camera_rig)

	var feel := FeelDirector.new()
	feel.name = "FeelDirector"
	add_child(feel)

	waves = WaveDirector.new()
	waves.name = "WaveDirector"
	add_child(waves)

	# Before the drum in the tree: the director tells it whether there is a fight
	# in the same tick the drum reads its keys.
	director = RunDirector.new()
	director.name = "RunDirector"
	add_child(director)
	director.setup(arena, player, waves)

	var rig := Stage.add_drum(self, player)
	drum = rig.drum
	effects = rig.effects
	glitches = rig.glitches
	director.bind_drum(drum)

	director.room_started.connect(_on_room_started)
	director.state_changed.connect(_on_director_state_changed)
	director.restart_requested.connect(restart)
	overlay.bind(director)
	overlay.bind_drum(drum)
	# The author's plan 26, А9: the first meeting's hints.
	var hints := FirstHints.new().setup(director, drum)
	add_child(hints)

	var audio := AudioDirector.new()
	audio.name = "AudioDirector"
	add_child(audio)

	# Before begin(): the log takes the run from its first room. Headless it
	# writes no file unless a folder is given.
	run_log = RunLog.new()
	run_log.name = "RunLog"
	add_child(run_log)
	run_log.setup(director, drum, player, waves, effects)
	# Rules §8яж (A6): the end screens' results are the log's sum.
	director.stats_source = run_log.end_stats
	# A session switch ends the run as "session", before the knobs change.
	overlay.session_switching.connect(run_log.end_for_session)

	var start_level := _user_argument("level", 0)
	if start_level > 0:
		Tuning.set_value(&"run/start_level", float(start_level))
	var run_seed := _take_seed()
	# In the log on purpose: a bug report with this line can be replayed.
	print("run started: seed=%d" % run_seed)
	director.begin(run_seed)


## The host's F1 panel; none in the build for people (task 49.P5): null.
func _add_host_panel() -> DebugHud:
	if Tuning.public_build:
		return null
	var panel := DebugHud.new()
	panel.name = "DebugHud"
	add_child(panel)
	return panel


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(RANGE_ACTION):
		get_viewport().set_input_as_handled()
		# The run ends as a session switch would end it: the log keeps what was played.
		run_log.end_for_session()
		get_tree().change_scene_to_file(RANGE_SCENE)


## Reloads the scene and starts a run with `run_seed` (0 = a random seed).
## Tuning is an autoload, so values tuned in the debug HUD survive.
func restart(run_seed: int) -> void:
	pending_seed = run_seed
	get_tree().reload_current_scene()


func _take_seed() -> int:
	var run_seed := pending_seed
	pending_seed = 0
	if run_seed == 0:
		run_seed = _user_argument("seed", 0)
	if run_seed == 0:
		run_seed = RunState.random_seed()
	return run_seed


## Integer value of `name=123` given after `--` on the command line, or `fallback`.
## Rules §8з (the lead, task 15): in the basement, no fight - the camera nearer
## (CameraRig.close), its bounds the basement's, on the hero at once.
func _on_director_state_changed(state: RunDirector.State) -> void:
	# Rules §8н.7 (task 19): the hall as the shelter - near, on its own bounds.
	if state != RunDirector.State.BASEMENT and state != RunDirector.State.HALL or state == RunDirector.State.BASEMENT and camera_rig.close:
		return
	camera_rig.close = true
	camera_rig.set_bounds(Stage.camera_bounds(arena.get_view_bounds()))
	camera_rig.snap_to_target()


static func _user_argument(argument_name: String, fallback: int) -> int:
	var prefix := argument_name + "="
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with(prefix):
			return int(argument.trim_prefix(prefix))
	return fallback


func _on_room_started(_info: Dictionary) -> void:
	# Out of the basement: the camera at the fight's distance again (rules §8з);
	# §8яп.2: the event's small room nearer (EventRoom.camera_share).
	camera_rig.close = false
	camera_rig.near = EventRoom.camera_share(arena.layout)
	# A rewind never leads out of the room, and its fire does not follow the player.
	effects.reset_history()
	effects.clear_zones()
	camera_rig.set_bounds(Stage.camera_bounds(arena.get_view_bounds()))
	camera_rig.snap_to_target()
