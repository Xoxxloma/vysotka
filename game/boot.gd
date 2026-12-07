## The project's main scene (rules §8н.1, task 19): the flash warning at the
## first start -> the main menu -> main.tscn. main.tscn stays the game and starts
## as before: the tests, the bot, the gate's smoke and the build's smoke load it
## straight. Headless this scene goes into the game at once (the exported game's
## smoke waits for main's «run started»), unless a test asks for the screens.
##
## Behind the menu: a dark screen and the Housekeeper's LED board (LedBoard,
## §8е) under the game's name, its lines from the strings table. The window is put
## as the settings say here (Settings.apply_screen(): the first start full screen).
class_name Boot
extends Node3D

const SCENE := "res://boot.tscn"
const GAME_SCENE := "res://main.tscn"
## The menu board's lines (the strings table): §8р.1 (task 21) the set MENU,
## LED_MENU_1... (LedBoard.set_keys).
const BOARD_SET := LedBoard.MENU
## The camera before the board: how far, its field (the board under the name).
const CAMERA_DISTANCE := 3.0
const CAMERA_FOV := 40.0
const BOARD_HEIGHT := 0.27
const BOARD_LENGTH := 2.6
const BACKGROUND := Color(0.008, 0.008, 0.012)

## Headless the screens too (a test of the menu); false: straight into the game.
static var menu_in_headless: bool = false
## False: the menu's choices only send their signals (tests).
static var leaves: bool = true

var warning: FlashWarning
var menu: MainMenu
var settings: SettingsScreen
var board: LedBoard
var camera: Camera3D
## Task 27, §8: the way into the game from the menu (made at the first press).
var loading: LoadingScreen
## Rules §8ы.5 (task 21): the launch's check of a run cut short done (once a launch).
static var _launch_checked: bool = false


func _ready() -> void:
	check_launch()
	if DisplayServer.get_name() == "headless" and not menu_in_headless:
		get_tree().change_scene_to_file.call_deferred(GAME_SCENE)
		return
	Settings.apply_screen()
	# Task 27, §8: the props' models and pictures asked of the loader's threads
	# while the menu stands (PropPreload; the game's start finds them in memory).
	PropPreload.start()
	_build_world()
	menu = MainMenu.new()
	add_child(menu)
	settings = SettingsScreen.new()
	add_child(settings)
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
	# Task 27, §8: through the loading screen (not headless, not with the knob off).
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
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = BACKGROUND
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color.BLACK
	environment.ambient_light_energy = 0.0
	# The board's lit dots bloom a little, as in the rooms.
	environment.glow_enabled = true
	environment.glow_intensity = 0.6
	environment.glow_bloom = 0.05
	var world := WorldEnvironment.new()
	world.name = "World"
	world.environment = environment
	add_child(world)
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.fov = CAMERA_FOV
	camera.position = Vector3(0.0, 0.0, CAMERA_DISTANCE)
	add_child(camera)
	camera.make_current()
	board = LedBoard.new()
	board.name = "LedBoard"
	board.length = BOARD_LENGTH
	board.seed = 47
	board.position = Vector3(0.0, BOARD_HEIGHT, 0.0)
	board.notices = LedBoard.set_text(BOARD_SET)
	board.notice_set = BOARD_SET
	add_child(board)
