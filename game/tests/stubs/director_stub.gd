## A RunDirector for the interface's tests (the pause, «Прокачка»): no run
## of its own (_ready, tick and exit do nothing), its answers to the screens are fields. A test puts
## it in the group itself. No class_name: preload("res://tests/stubs/director_stub.gd").
extends RunDirector

## is_mid_run()'s answer.
var mid: bool = false
## How many times quit_run() was asked.
var quits: int = 0
## Upgrades taken past the run's (a test with no RunState: `run = null`).
var taken: Dictionary[StringName, int] = {}


## The director's own _init lays its parts as its children (they go with it when it is freed).
func _init() -> void:
	super()
	run = RunState.new()


func _ready() -> void:
	pass


func _physics_process(_delta: float) -> void:
	pass


func _exit_tree() -> void:
	pass


func is_mid_run() -> bool:
	return mid


func quit_run() -> bool:
	quits += 1
	return true


func decree_id() -> StringName:
	return &""


## What the run has taken: its RunState's upgrades and `taken`.
func taken_upgrades() -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	if run != null:
		out.merge(run.upgrades)
	out.merge(taken)
	return out

