## «Гиперболоид» throws those on its line off it to the sides at `rail_push/speed` m/s with its last blow (rules §8яяг),
## once a shot; a wall or another it sends them into strikes them `rail_push/slam` harder, a boss takes `rail_push/boss`
## instead. Dust flies along the line.
extends PassiveEffect

const RAIL := preload("res://drum/effects/rail.gd")
const LOOK := preload("res://drum/passives/rail/rail_push_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"rail_push/speed": 14.0,
	&"rail_push/speed_l2": 16.0,
	&"rail_push/speed_l3": 18.0,
	&"rail_push/slam": 0.5,
	&"rail_push/slam_l2": 0.75,
	&"rail_push/slam_l3": 1.0,
	&"rail_push/boss": 12.0,
	&"rail_push/boss_l2": 17.0,
	&"rail_push/boss_l3": 22.0,
}


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	LOOK.warm(port.stage)


func shape(shot: Shot) -> void:
	shot.shape(RAIL.PUSH, tune(&"rail_push/speed"))


func shot_started(shot: Shot) -> void:
	shot.might.slam_harder(tune(&"rail_push/slam"))


func shot_ended(shot: Shot, _at: Vector3) -> void:
	for enemy in port.targets():
		if enemy.has_trait(Traits.BOSS_BODY) and shot.struck_ids.has(enemy.get_instance_id()):
			strike(enemy, tune(&"rail_push/boss"), Vector3.ZERO, 0.0, shot)


func shot_told(shot: Shot, word: StringName, at: Vector3, _enemy: Actor) -> void:
	if word == RAIL.SPENT:
		LOOK.along(port.room(), shot.from(), at)
