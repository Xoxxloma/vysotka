## Entry scene: the run. Owned by the architect.
## Only composes the room, the player, the camera, the wave and run directors,
## the drum and the interface; the rules live in those systems, not here.
## One exception until the run director takes it over: _physics_process tells
## the drum whether there is a fight to use it in.
##
## Command line (after `--`): seed=123456 starts that run.
extends Node3D

const PLAYER_SCENE := preload("res://player/player.tscn")
const CAMERA_SCENE := preload("res://camera/camera_rig.tscn")
const ENEMY_SCENES: Dictionary[StringName, PackedScene] = {
	RunDirector.CREEP: preload("res://enemies/creep.tscn"),
	RunDirector.BRUTE: preload("res://enemies/brute.tscn"),
}

## Stream of RunState.rng() the drum takes its randomness from: one generator for
## the whole run, apart from the room and spawn streams.
const STREAM_DRUM := 10

## Seed for the next scene load; 0 means "pick a random one". Static, so it
## survives reload_current_scene().
static var pending_seed: int = 0

var arena: Arena
var player: Player
var camera_rig: CameraRig
var waves: WaveDirector
var director: RunDirector
var hud: DebugHud
var overlay: RunOverlay
var drum: DrumController
var effects: ModuleEffects
var glitches: Glitches


func _ready() -> void:
	Stage.add_lighting(self)

	hud = DebugHud.new()
	hud.name = "DebugHud"
	add_child(hud)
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

	director = RunDirector.new()
	director.name = "RunDirector"
	add_child(director)
	director.setup(arena, player, waves, ENEMY_SCENES)

	drum = DrumController.new()
	drum.name = "DrumController"
	add_child(drum)
	effects = ModuleEffects.new()
	effects.name = "ModuleEffects"
	add_child(effects)
	effects.setup(drum, player)
	glitches = Glitches.new()
	glitches.name = "Glitches"
	add_child(glitches)
	glitches.setup(drum, player)

	director.room_started.connect(_on_room_started)
	director.restart_requested.connect(restart)
	overlay.bind(director)
	overlay.bind_drum(drum)
	# The tree stands still under the pause screen: it asks for the restart itself.
	pause.restart_requested.connect(director.request_restart.bind(false))
	pause.new_run_requested.connect(director.request_restart.bind(true))

	var audio := AudioDirector.new()
	audio.name = "AudioDirector"
	add_child(audio)

	var run_seed := _take_seed()
	# In the log on purpose: a bug report with this line can be replayed.
	print("run started: seed=%d" % run_seed)
	director.begin(run_seed)
	drum.setup(director.run.rng(STREAM_DRUM))
	_update_drum()


func _physics_process(_delta: float) -> void:
	_update_drum()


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
static func _user_argument(argument_name: String, fallback: int) -> int:
	var prefix := argument_name + "="
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with(prefix):
			return int(argument.trim_prefix(prefix))
	return fallback


## The drum works while there is somebody to use it on (rules, section 3.2) and
## its keys are read while the player fights. Runs before the drum's own step.
func _update_drum() -> void:
	var fighting := director.state == RunDirector.State.FIGHT
	drum.combat_active = fighting and waves.alive_count() > 0
	drum.input_enabled = (
		fighting and player.control_enabled and not player.is_stunned()
		and not player.health.is_dead()
	)


func _on_room_started(_info: Dictionary) -> void:
	# A rewind never leads out of the room, and its fire does not follow the player.
	effects.reset_history()
	effects.clear_zones()
	camera_rig.set_bounds(Stage.camera_bounds(arena.get_bounds()))
	camera_rig.snap_to_target()
