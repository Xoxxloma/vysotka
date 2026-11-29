## Minimal lift, weak slab and implant case for tests of the systems around them:
## the contract ExitDirector and RunDirector rely on and nothing else.
## No class_name on purpose (see stub_enemy.gd). Use preload().
extends Node3D

## An implant case: the player picked it up.
signal taken

# --- lift -------------------------------------------------------------------
var is_door_open: bool = false
var waits_started: int = 0
var last_wait: float = -1.0
var times_opened: int = 0
var times_closed: int = 0
var cargo_shown: int = -1
# --- weak slab ---------------------------------------------------------------
var slab_broken: bool = false


func start_wait(duration_sec: float) -> void:
	waits_started += 1
	last_wait = duration_sec


func open() -> void:
	is_door_open = true
	times_opened += 1


func close() -> void:
	is_door_open = false
	times_closed += 1


func is_open() -> bool:
	return is_door_open


func set_cargo(count: int) -> void:
	cargo_shown = count


func is_broken() -> bool:
	return slab_broken


## The player touches the case.
func take() -> void:
	taken.emit()
	queue_free()


## A scene that instantiates one stub.
static func make_scene() -> PackedScene:
	var node: Node3D = new()
	var packed := PackedScene.new()
	packed.pack(node)
	node.free()
	return packed
