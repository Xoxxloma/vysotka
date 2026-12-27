## «Гиперболоид» throws those on its line off it to the sides at `rail_push/speed` m/s with its last blow (rules §8яяг),
## once a shot; dust flies along the line.
extends PassiveEffect

const RAIL := preload("res://drum/effects/rail.gd")
const LOOK := preload("res://drum/passives/rail/rail_push_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"rail_push/speed": 14.0,
}


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	LOOK.warm(port.stage)


func shape(shot: Shot) -> void:
	shot.shape(RAIL.PUSH, tune(&"rail_push/speed"))


func shot_told(shot: Shot, word: StringName, at: Vector3, _enemy: Actor) -> void:
	if word == RAIL.SPENT:
		LOOK.along(port.room(), shot.from(), at)
