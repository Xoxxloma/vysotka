## Entry scene. Owned by the architect: composes the room, the player, the
## camera, the weapons, the targets and the debug HUD.
extends Node3D

const PLAYER_SCENE := preload("res://player/player.tscn")
const CAMERA_SCENE := preload("res://camera/camera_rig.tscn")
const LOADOUT_SCENE := preload("res://weapons/loadout.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")

## Metres of floor the default lens shows around the focus (pitch 55, distance 24, fov 38).
const CAMERA_MARGIN_X := 9.0
const CAMERA_MARGIN_NORTH := 6.5
const CAMERA_MARGIN_SOUTH := 7.0

const COLOR_BACKGROUND := Color(0.02, 0.02, 0.04)
const COLOR_AMBIENT := Color(0.35, 0.4, 0.6)

var arena: Arena
var player: Player
var camera_rig: CameraRig
var loadout: Loadout
var hud: DebugHud


func _ready() -> void:
	_setup_environment()

	# The HUD goes first: it must hear the gun announce its ammo in _ready().
	hud = DebugHud.new()
	hud.name = "DebugHud"
	add_child(hud)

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
	camera_rig.set_bounds(camera_bounds(arena.get_bounds()))
	camera_rig.snap_to_target()

	for spawn in arena.get_enemy_spawns():
		var dummy: Dummy = DUMMY_SCENE.instantiate()
		dummy.position = spawn
		add_child(dummy)


## Where the camera focus may travel so the view never shows the void outside the
## room: the room shrunk by what the lens already sees around the focus. A room
## smaller than the view pins the camera to one point.
static func camera_bounds(room: Rect2) -> Rect2:
	var left := room.position.x + CAMERA_MARGIN_X
	var right := room.end.x - CAMERA_MARGIN_X
	var top := room.position.y + CAMERA_MARGIN_NORTH
	var bottom := room.end.y - CAMERA_MARGIN_SOUTH
	if left > right:
		left = (left + right) * 0.5
		right = left
	if top > bottom:
		top = (top + bottom) * 0.5
		bottom = top
	return Rect2(left, top, right - left, bottom - top)


func _process(_delta: float) -> void:
	# Clicks on the debug panel must not attack; a dead player does not attack either.
	loadout.enabled = not player.health.is_dead() and not hud.is_pointer_over()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"restart"):
		# Tuning is an autoload, so tuned values survive the reload.
		get_tree().reload_current_scene()


func _setup_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = COLOR_BACKGROUND
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = COLOR_AMBIENT
	environment.ambient_light_energy = 0.7
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.6
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.1, 0.12, 0.2)
	environment.fog_density = 0.008

	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.name = "KeyLight"
	sun.rotation_degrees = Vector3(-58.0, 35.0, 0.0)
	sun.light_energy = 0.9
	sun.light_color = Color(0.85, 0.9, 1.0)
	sun.shadow_enabled = true
	add_child(sun)
