## Task 105.3: tier 4's hazards in one test hall, with the game's camera, light
## and hero - till the tier's rooms come (105.4, 105.11): the four shared ones in
## the palace's look (a gilt panel on the west wall, a cooling grille on the east
## one, the dumbwaiter's hatch on the north one, a crate of fireworks on the
## floor), three chandeliers (two over open floor, one by the east wall that
## only lights), the footlights at the north-east with their two live sections,
## a fly batten across the middle, two traps of the stage and a lift. A few
## creeps stand in their way. Not a part of the game: nothing leads here, the
## export leaves art_test/* out.
##
## Keys: Space pause, 1-6 the camera on a hazard (and its turn now: 1 the
## chandeliers fall, 2 the footlights, 3 the batten falls, 4 the traps open, 5
## the shared four, 6 the whole hall), Esc quit. Command line (after `--`):
## shots=<folder> saves a frame of each hazard in each of its states into the
## folder and quits (run with --audio-driver Dummy).
extends Node3D

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const CAMERA_SCENE := preload("res://camera/camera_rig.tscn")
const CHANDELIER := preload("res://rooms/palace/chandelier.gd")
const FOOTLIGHTS := preload("res://rooms/palace/footlights.gd")
const BATTEN := preload("res://rooms/palace/fly_batten.gd")
const TRAP := preload("res://rooms/palace/stage_trap.gd")
const SOURCE := &"palace_hazards_view"
const HOLD := 100000.0
## The camera's places: the chandeliers, the footlights, the batten, the traps,
## the shared four (west), the whole hall.
const FOCUS: Array[Vector3] = [
	Vector3(0.0, 0.0, -2.5), Vector3(6.0, 0.0, -5.0), Vector3(0.0, 0.0, 3.0),
	Vector3(-6.0, 0.0, -1.0), Vector3(-8.0, 0.0, -1.0), Vector3(0.0, 0.0, 0.0),
]

var _arena: Arena
var _player: Player
var _rig: CameraRig
var _focus: Node3D
var _chandeliers: Array[Node3D] = []
var _batten: Node3D
var _traps: Array[Node3D] = []
var _caption: Label
var _shots_dir: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("shots="):
			_shots_dir = argument.trim_prefix("shots=")
	# Nothing moves on its own timer here but by the keys and the shots.
	for key: StringName in [&"t4/chandelier_first", &"t4/batten_period", &"t4/trap_shut"]:
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, HOLD)
	Stage.add_lighting(self)
	_build_hall()
	_focus = Node3D.new()
	_focus.name = "Focus"
	add_child(_focus)
	_rig = CAMERA_SCENE.instantiate() as CameraRig
	_rig.target = _focus
	add_child(_rig)
	_rig.set_bounds(Stage.camera_bounds(_arena.get_view_bounds()))
	_caption = Label.new()
	_caption.position = Vector2(16.0, 12.0)
	_caption.add_theme_font_size_override(&"font_size", 22)
	var layer := CanvasLayer.new()
	layer.add_child(_caption)
	add_child(layer)
	_look_at(5)
	if _shots_dir != "":
		_shoot.call_deferred()


func _exit_tree() -> void:
	Tuning.remove_modifiers(SOURCE)


func _build_hall() -> void:
	var layout := RoomLayout.new()
	layout.id = &"t4_hazards_view"
	layout.size = Vector2(28.0, 20.0)
	layout.player_spawn = Vector2(0.0, 7.5)
	layout.panels = PackedVector2Array([Vector2(-14.0, -4.0)])
	layout.pipes = PackedVector2Array([Vector2(14.0, 5.0)])
	layout.hatches = [Rect2(-7.75, -10.0, 1.5, 1.5)] as Array[Rect2]
	layout.barrels = PackedVector2Array([Vector2(-9.0, 6.0)])
	_arena = Arena.new()
	_arena.layout = layout
	_arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_arena)
	for at: Vector2 in [Vector2(-4.0, -3.0), Vector2(4.0, -2.5), Vector2(11.5, -5.0)]:
		var chandelier := CHANDELIER.new().setup(at) as Node3D
		_arena.add_child(chandelier)
		_chandeliers.append(chandelier)
	_arena.add_child(FOOTLIGHTS.new().setup(Vector2(2.0, -8.0), Vector2(12.0, -8.0), Vector2(0.0, 1.0)))
	_batten = BATTEN.new().setup(Vector2(0.0, 3.0), Vector2.RIGHT) as Node3D
	_arena.add_child(_batten)
	for spec: Array in [[Rect2(-11.0, -2.0, 2.0, 2.0), false], [Rect2(-7.0, -2.0, 2.0, 2.0), false], [Rect2(8.0, 1.0, 3.0, 2.0), true]]:
		var trap := TRAP.new().setup(spec[0], spec[1]) as Node3D
		_arena.add_child(trap)
		_traps.append(trap)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3(0.0, 0.0, 7.5)
	_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_player)
	for at: Vector3 in [Vector3(-4.6, 0.0, -2.6), Vector3(4.4, 0.0, -1.8), Vector3(2.0, 0.0, 3.1), Vector3(-3.0, 0.0, 5.0), Vector3(6.0, 0.0, -6.5)]:
		var creep := CREEP_SCENE.instantiate() as Enemy
		creep.setup(null, null)
		creep.position = at
		creep.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(creep)


func _look_at(index: int) -> void:
	_focus.position = FOCUS[index]
	_rig.snap_to_target()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_ESCAPE:
			get_tree().quit()
		KEY_SPACE:
			get_tree().paused = not get_tree().paused
		KEY_1:
			_look_at(0)
			_chandelier_turn()
		KEY_2:
			_look_at(1)
		KEY_3:
			_look_at(2)
			_batten.set(&"clock", BATTEN.period() - BATTEN.warn_sec())
		KEY_4:
			_look_at(3)
			for trap in _traps:
				trap.set(&"clock", TRAP.shut_sec())
		KEY_5:
			_look_at(4)
		KEY_6:
			_look_at(5)


## The next chandelier that may fall starts to (the room's clock at its due time).
func _chandelier_turn() -> void:
	for chandelier in _chandeliers:
		chandelier.call(&"begin")
		chandelier.set(&"clock", HOLD + 1.0)


## shots=: each hazard in each of its states, with the game's camera.
func _shoot() -> void:
	await _wait(0.6)
	await _shot(5, "00_hall")
	await _shot(4, "01_shared_west")
	_focus.position = Vector3(9.0, 0.0, 3.0)
	_rig.snap_to_target()
	await _wait(0.2)
	await _save("02_shared_east")
	await _shot(0, "03_chandelier_hanging")
	_chandelier_turn()
	await _wait(CHANDELIER.warn_sec() * 0.5)
	await _save("04_chandelier_warning")
	await _wait(CHANDELIER.warn_sec() * 0.5 - 0.12)
	await _save("05_chandelier_falling")
	await _wait(0.9)
	await _save("06_chandelier_fallen")
	for chandelier in _chandeliers:
		chandelier.set(&"clock", HOLD * 2.0)
	await _wait(CHANDELIER.warn_sec() + 1.0)
	await _save("07_chandeliers_two_fallen")
	await _shot(1, "08_footlights")
	_look_at(2)
	_batten.set(&"clock", BATTEN.period() - BATTEN.warn_sec() + 0.3)
	await _wait(0.1)
	await _save("09_batten_warning")
	await _wait(BATTEN.warn_sec())
	await _save("10_batten_down")
	await _wait(BATTEN.down_sec() + 0.3)
	await _save("11_batten_rising")
	_look_at(3)
	for trap in _traps:
		trap.set(&"clock", TRAP.shut_sec())
	await _wait(TRAP.warn_sec() * 0.5)
	await _save("12_traps_warning")
	await _wait(TRAP.warn_sec() * 0.5 + 0.4)
	await _save("13_traps_open")
	_focus.position = Vector3(8.0, 0.0, 1.0)
	_rig.snap_to_target()
	await _wait(0.1)
	await _save("14_lift_open")
	get_tree().quit()


func _shot(index: int, file: String) -> void:
	_look_at(index)
	await _wait(0.25)
	await _save(file)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _save(file: String) -> void:
	_caption.text = file
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(_shots_dir)
	get_viewport().get_texture().get_image().save_png(_shots_dir.path_join(file + ".png"))
