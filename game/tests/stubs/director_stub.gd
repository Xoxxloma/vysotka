## The run's director as the interface's tests need it (the pause, its «Прокачка», the shop
## before the climb): a RunDirector with no run of its own - its _ready, tick and exit do
## nothing - whose answers to the screens are fields. A test puts it in the group itself.
## No class_name: preload("res://tests/stubs/director_stub.gd").
extends RunDirector

## is_mid_run()'s answer.
var mid: bool = false
## How many times quit_run() was asked.
var quits: int = 0
## Upgrades taken past the run's (a test with no RunState: `run = null`).
var taken: Dictionary[StringName, int] = {}
## The shop's answers asked, in order: &"buy_module", &"buy_hp", &"skip_shop".
var asked: Array[StringName] = []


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


func climb_bought_items() -> Array[StringName]:
	return []


func buy_module() -> bool:
	asked.append(&"buy_module")
	return true


func buy_hp() -> bool:
	asked.append(&"buy_hp")
	return true


func skip_shop() -> bool:
	asked.append(&"skip_shop")
	return true
