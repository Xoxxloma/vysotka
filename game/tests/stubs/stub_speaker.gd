## Minimal loudspeaker for tests of the hunt: the contract HuntDirector relies on
## and nothing else. shoot() and run_out() stand for the two ways a call ends.
## No class_name on purpose (see stub_enemy.gd). Use preload().
extends Node3D

signal call_interrupted
signal call_finished

var calling: bool = false
var last_duration: float = -1.0
var calls_started: int = 0
var calls_cancelled: int = 0


func start_call(duration_sec: float) -> void:
	calling = true
	last_duration = duration_sec
	calls_started += 1


func cancel_call() -> void:
	if calling:
		calls_cancelled += 1
	calling = false


func is_calling() -> bool:
	return calling


func call_progress() -> float:
	return 0.0


## A bullet hits the loudspeaker.
func shoot() -> void:
	if not calling:
		return
	calling = false
	call_interrupted.emit()


## The countdown reaches its end.
func run_out() -> void:
	if not calling:
		return
	calling = false
	call_finished.emit()


## A scene that instantiates one stub loudspeaker.
static func make_scene() -> PackedScene:
	var node: Node3D = new()
	var packed := PackedScene.new()
	packed.pack(node)
	node.free()
	return packed
