## The grey test room of stage 1: the player, three respawning dummies and the
## debug HUD. No waves, no run. This is where the core combat is tuned.
##   godot --path game res://playground.tscn      (or tools\play.ps1 -Playground)
extends Node3D

const PLAYER_SCENE := preload("res://player/player.tscn")
const CAMERA_SCENE := preload("res://camera/camera_rig.tscn")
const LOADOUT_SCENE := preload("res://weapons/loadout.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")

var arena: Arena
var player: Player
var camera_rig: CameraRig
var loadout: Loadout
var hud: DebugHud


func _ready() -> void:
	Stage.add_lighting(self)

	# The HUD goes first: it must hear the gun announce its ammo in _ready().
	hud = DebugHud.new()
	hud.name = "DebugHud"
	add_child(hud)
	var pause := PauseOverlay.new()
	pause.name = "PauseOverlay"
	add_child(pause)
	pause.restart_requested.connect(get_tree().reload_current_scene)
	pause.new_run_requested.connect(get_tree().reload_current_scene)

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
	camera_rig.set_bounds(Stage.camera_bounds(arena.get_bounds()))
	camera_rig.snap_to_target()

	var feel := FeelDirector.new()
	feel.name = "FeelDirector"
	add_child(feel)

	var audio := AudioDirector.new()
	audio.name = "AudioDirector"
	add_child(audio)

	for spawn in arena.get_enemy_spawns():
		var dummy: Dummy = DUMMY_SCENE.instantiate()
		dummy.position = spawn
		add_child(dummy)


func _process(_delta: float) -> void:
	# Clicks on the debug panel must not attack; a dead player does not attack either.
	loadout.enabled = not player.health.is_dead() and not hud.is_pointer_over()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"restart"):
		# Tuning is an autoload, so tuned values survive the reload.
		get_tree().reload_current_scene()
