## What the class reaches of the run (docs/engineering.md §14 П1): the live run, its scene, the room's info, the
## door's dark and the drum's state. The run's assembly (services.gd) fills it.
## No class_name: preload("res://run/director/lessons_port.gd").
extends RefCounted

const LIVE := preload("res://run/run_live.gd")
const SCENE := preload("res://run/director/scene_port.gd")

var live: LIVE
var scene: SCENE
## The label of a door to the next room (a strings key).
var next_label: StringName
var on_set_info: Callable
var on_through_dark: Callable
var on_update_drum: Callable


func set_info(info: RoomInfo) -> void:
	on_set_info.call(info)


func through_dark(then: Callable) -> void:
	on_through_dark.call(then)


func update_drum() -> void:
	on_update_drum.call()
