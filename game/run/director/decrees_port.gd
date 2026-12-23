## What the decrees reach of the run (docs/engineering.md §14 П1): the live run, its scene and the director's answers
## - the room's type, its info and waves, the waves again. The director fills it as it makes the
## service; the service names no director and no neighbour. No class_name: preload("res://run/director/decrees_port.gd").
extends RefCounted

const LIVE := preload("res://run/run_live.gd")
const SCENE := preload("res://run/director/scene_port.gd")

## The live run (its state and RunState); a decree is set up with it.
var live: LIVE
var scene: SCENE
## The director's answers to the calls below (each the call of the same name).
var on_room_type: Callable
var on_info: Callable
var on_room_waves: Callable
## «Сверхурочные» (§8яэ.3): the cleared room's waves again - a decree's waves_asked.
var on_restart_waves: Callable


## The type of the room in progress (TierPlan.*); empty with no run.
func room_type() -> StringName:
	return on_room_type.call()


## The room in progress's own info (not a copy: the decree's id marked on it); null before the first.
func info() -> RoomInfo:
	return on_info.call()


## The room's waves as the tier's plan made them (each a list of {role, elite}).
func room_waves() -> Array:
	return on_room_waves.call()

