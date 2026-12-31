## A room of the class (rules §8яяв): what it teaches. An heir names its room, puts its things in begin(), says the line
## on the screen by tell() and passes the hero on by pass_on() when the thing is done. The class (run/director/
## lessons.gd) builds the room, opens its doors and takes the lesson down with everything under it.
## No class_name: preload("res://run/lessons/lesson.gd").
extends Node

## The line on the screen now: a strings key, &"" none.
signal told(hint: StringName)
## Done: the way on opens.
signal passed

const PORT := preload("res://run/lessons/lesson_port.gd")

var port: PORT
var is_passed: bool = false
var hint: StringName = &""


## The room's layout (ClassRooms).
func room() -> StringName:
	return &""


## Its name on the room's line (a strings key).
func place() -> StringName:
	return &""


## The set of its LED board (LED_<SET>_1, 2...: LedBoard.use_set).
func board() -> StringName:
	return &""


## True while the drum works here and shows.
func has_drum() -> bool:
	return false


## The room is built and the hero stands in it.
func begin() -> void:
	pass


func tell(key: StringName) -> void:
	if key == hint:
		return
	hint = key
	told.emit(key)


func pass_on() -> void:
	if is_passed:
		return
	is_passed = true
	tell(&"")
	passed.emit()


## The hero's place, flat.
func hero_at() -> Vector3:
	return Flat.of(port.hero.global_position)
