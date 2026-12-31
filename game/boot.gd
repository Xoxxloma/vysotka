## The project's main scene (§8н.1): flash warning at the first start -> main menu (over the live key
## art, MenuBackdrop) -> main.tscn. Tests, bot and smokes load main.tscn straight; headless this scene
## goes into the game at once (the build's smoke waits for main's «run started»), unless a test asks.
class_name Boot
extends Node3D

const GAME_SCENE := "res://main.tscn"
## The camera of the 3D the art is the background of: how far, its field.
const CAMERA_DISTANCE := 3.0
const CAMERA_FOV := 40.0
const BACKGROUND := Color(0.008, 0.008, 0.012)
## The key art's layer, under the 3D (the environment's BG_CANVAS draws
## the layers up to it as the background); the settings' dim over it lighter.
const Backdrop := preload("res://ui/menu_backdrop.gd")
const BACKDROP_LAYER := -1
const SETTINGS_DIM := 0.6

## Headless the screens too (a test of the menu); false: straight into the game.
static var menu_in_headless: bool = false
## False: the menu's choices only send their signals (tests).
static var leaves: bool = true

var warning: FlashWarning
var menu: MainMenu
var settings: SettingsScreen
var camera: Camera3D
var backdrop: Backdrop
## §8: the way into the game from the menu (made at the first press).
var loading: LoadingScreen
## Rules §8ы.5: the launch's check of a run cut short done (once a launch).
static var _launch_checked: bool = false
## The world's slow of this scene (WorldClock, П2): WorldTime's while the scene is in the tree.
var _clock := WorldClock.new()


func _enter_tree() -> void:
	_clock.enter()


func _exit_tree() -> void:
	_clock.leave()


func _ready() -> void:
	check_launch()
	if DisplayServer.get_name() == "headless" and not menu_in_headless:
		get_tree().change_scene_to_file.call_deferred(GAME_SCENE)
		return
	# The window as the settings say (the first start full screen).
	Settings.apply_screen()
	# §8: the props' models and pictures asked of the loader's threads
	# while the menu stands (PropPreload; the game's start finds them in memory).
	PropPreload.start()
	_build_world()
	menu = MainMenu.new()
	add_child(menu)
	MusicDirector.ensure(get_tree())  # Rules §13.11: the menu's theme.
	FightCursor.ensure(get_tree())  # §8яд.5г: the game's own cursor, kept into the game.
	settings = SettingsScreen.new()
	add_child(settings)
	settings.set_dim(SETTINGS_DIM)
	menu.play_requested.connect(_on_play)
	menu.settings_requested.connect(_on_settings)
	menu.quit_requested.connect(_on_quit)
	settings.closed.connect(_on_settings_closed)
	if not Settings.flash_seen():
		warning = FlashWarning.new()
		add_child(warning)
		warning.continued.connect(_on_warning_continue)
		warning.access_requested.connect(_on_warning_access)
		menu.hide_menu()
		warning.open()


## Rules §8ы.5: once a launch, before the menu - a run the game was shut in the
## middle of counted as left for the menu (RunDirector.recover_crashed_run). True
## when one was.
static func check_launch() -> bool:
	if _launch_checked:
		return false
	_launch_checked = true
	return RunDirector.recover_crashed_run()


## The warning is up (the first start).
func is_warning_shown() -> bool:
	return warning != null and warning.is_open()


func _on_warning_continue() -> void:
	Settings.set_flash_seen(true)
	warning.close()
	menu.show_menu()


## «Настройки → Доступность»: that section; closing it opens the menu.
func _on_warning_access() -> void:
	Settings.set_flash_seen(true)
	warning.close()
	settings.open(SettingsScreen.ACCESS)


func _on_settings() -> void:
	menu.hide_menu()
	settings.open()


func _on_settings_closed() -> void:
	menu.show_menu()


func _on_play() -> void:
	if not leaves:
		return
	# §8: through the loading screen (not headless, not with the knob off).
	if DisplayServer.get_name() == "headless" or Tuning.f(&"room/start_cover", 1.0) < 0.5:
		get_tree().change_scene_to_file(GAME_SCENE)
		return
	if loading != null and loading.is_open():
		return
	menu.hide_menu()
	if loading == null:
		loading = LoadingScreen.new()
		loading.name = "LoadingScreen"
		add_child(loading)
		loading.done.connect(_on_loaded)
	loading.open(func() -> bool: return PropPreload.is_done(), func() -> float: return _loads_share())


## The props' loads done, as a share (1 with none asked).
static func _loads_share() -> float:
	return float(PropPreload.held()) / float(PropPreload.asked()) if PropPreload.asked() > 0 else 1.0


func _on_loaded() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)


func _on_quit() -> void:
	if leaves:
		get_tree().quit()


func _build_world() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CANVAS
	environment.background_canvas_max_layer = BACKDROP_LAYER
	environment.background_color = BACKGROUND
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color.BLACK
	environment.ambient_light_energy = 0.0
	var world := WorldEnvironment.new()
	world.name = "World"
	world.environment = environment
	add_child(world)
	var layer := CanvasLayer.new()
	layer.name = "Backdrop"
	layer.layer = BACKDROP_LAYER
	add_child(layer)
	backdrop = Backdrop.new()
	layer.add_child(backdrop)
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.fov = CAMERA_FOV
	camera.position = Vector3(0.0, 0.0, CAMERA_DISTANCE)
	add_child(camera)
	camera.make_current()
