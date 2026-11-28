## Calls `on_tick` from _physics_process, in tree order, the way an enemy that
## sits after the player in the tree would act.
extends Node

var on_tick: Callable


func _physics_process(_delta: float) -> void:
	if on_tick.is_valid():
		on_tick.call()
