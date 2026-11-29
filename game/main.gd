## Entry scene: the run. Owned by the architect.
## Composes the room, the player, the camera, the weapons, the wave, run, exit and
## hunt directors and the UI; the rules live in those systems, not here.
##
## Command line (after `--`): seed=123456 starts that run; floor=49 starts it on
## that floor (debug: later floors without playing through); levels=0 plays the
## planned run from 50 to the boss on 41 instead of the assembled levels (or
## levels=1 the other way round, whatever run/levels says).
extends Node3D

const PLAYER_SCENE := preload("res://player/player.tscn")
const CAMERA_SCENE := preload("res://camera/camera_rig.tscn")
const LOADOUT_SCENE := preload("res://weapons/loadout.tscn")
const SPEAKER_SCENE := preload("res://enemies/loudspeaker.tscn")
const LIFT_SCENE := preload("res://exits/lift.tscn")
const SLAB_SCENE := preload("res://exits/weak_slab.tscn")
const CASE_SCENE := preload("res://pickups/implant_case.tscn")
## Rounds in the gun when a run of levels begins: the first swing has a chamber to fill.
const START_AMMO_KEY := &"run/start_ammo"
const START_AMMO_DEFAULT := 2.0
const ENEMY_SCENES: Dictionary[StringName, PackedScene] = {
	RunPlanner.RAIDER: preload("res://enemies/raider.tscn"),
	RunPlanner.SHOOTER: preload("res://enemies/shooter.tscn"),
	RunPlanner.HEAVY: preload("res://enemies/heavy.tscn"),
	RunPlanner.MINIBOSS: preload("res://enemies/miniboss.tscn"),
	RunPlanner.SNITCH: preload("res://enemies/snitch.tscn"),
}

## Seed for the next scene load; 0 means "pick a random one". Static, so it
## survives reload_current_scene().
static var pending_seed: int = 0

var arena: Arena
var player: Player
var camera_rig: CameraRig
var loadout: Loadout
var waves: WaveDirector
var director: RunDirector
var exits: ExitDirector
var hunt: HuntDirector
var hud: DebugHud
var overlay: RunOverlay


func _ready() -> void:
	Stage.add_lighting(self)

	# UI goes first: it must hear the gun announce its ammo in _ready().
	hud = DebugHud.new()
	hud.name = "DebugHud"
	add_child(hud)
	overlay = RunOverlay.new()
	overlay.name = "RunOverlay"
	add_child(overlay)
	var pause := PauseOverlay.new()
	pause.name = "PauseOverlay"
	add_child(pause)
	# This scene gets no input while the tree is paused, so the pause screen forwards R and N.
	pause.restart_requested.connect(func() -> void: restart(director.run.run_seed))
	pause.new_run_requested.connect(func() -> void: restart(0))

	arena = Arena.new()
	arena.name = "Arena"
	add_child(arena)

	player = PLAYER_SCENE.instantiate()
	player.position = arena.get_player_spawn()
	add_child(player)

	loadout = LOADOUT_SCENE.instantiate()
	player.weapon_mount.add_child(loadout)

	camera_rig = CAMERA_SCENE.instantiate()
	camera_rig.target = player
	add_child(camera_rig)

	var feel := FeelDirector.new()
	feel.name = "FeelDirector"
	add_child(feel)

	waves = WaveDirector.new()
	waves.name = "WaveDirector"
	add_child(waves)
	feel.bind_waves(waves)

	director = RunDirector.new()
	director.name = "RunDirector"
	add_child(director)
	director.setup(arena, player, waves, ENEMY_SCENES)
	director.floor_started.connect(_on_floor_started)
	director.state_changed.connect(_on_state_changed)
	overlay.bind(director)
	overlay.bind_waves(waves)

	exits = ExitDirector.new()
	exits.name = "ExitDirector"
	add_child(exits)
	exits.setup(arena, waves, player, LIFT_SCENE, SLAB_SCENE, ENEMY_SCENES)
	exits.bind(director)
	director.bind_exits(exits, CASE_SCENE)
	if overlay.has_method(&"bind_exits"):
		overlay.call(&"bind_exits", exits)

	# After the wave director in the tree: a kill is counted before the hunt looks at the floor.
	hunt = HuntDirector.new()
	hunt.name = "HuntDirector"
	add_child(hunt)
	hunt.setup(arena, waves, SPEAKER_SCENE, ENEMY_SCENES)
	hunt.bind(director)
	hunt.bind_exits(exits)

	var audio := AudioDirector.new()
	audio.name = "AudioDirector"
	add_child(audio)
	audio.bind(director)
	audio.bind_waves(waves)

	var run_seed := _take_seed()
	var start_floor := _user_argument("floor", RunPlanner.FIRST_FLOOR)
	var levels := _user_argument("levels", -1)
	if levels >= 0:
		Tuning.f(RunState.LEVELS_KEY, RunState.LEVELS_DEFAULT)
		Tuning.set_value(RunState.LEVELS_KEY, float(levels))
	# In the log on purpose: a bug report with this line can be replayed.
	print("run started: seed=%d" % run_seed)
	director.begin(run_seed, start_floor)
	if director.run.is_levels:
		loadout.set_ammo(roundi(Tuning.f(START_AMMO_KEY, START_AMMO_DEFAULT)))


func _process(_delta: float) -> void:
	# Weapons work only in a fight, for a living player, and not through the debug panel.
	loadout.enabled = (
		director.state == RunDirector.State.FIGHT
		and not player.health.is_dead()
		and not hud.is_pointer_over()
	)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"restart"):
		restart(director.run.run_seed)
	elif event.is_action_pressed(&"new_run"):
		restart(0)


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


func _on_floor_started(plan: FloorPlan) -> void:
	print("floor ", plan.describe())
	camera_rig.set_bounds(Stage.camera_bounds(arena.get_bounds()))
	camera_rig.snap_to_target()


func _on_state_changed(state: RunDirector.State) -> void:
	# The player stands still while choosing an implant; death disables control by itself.
	if not player.health.is_dead():
		player.control_enabled = state == RunDirector.State.FIGHT
