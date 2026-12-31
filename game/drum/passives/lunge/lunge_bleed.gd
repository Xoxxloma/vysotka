## «Стриж» cuts (rules §8яяг): who his flight struck - the lane, the landing, the way back - bleeds
## `lunge_bleed/per_sec` a second for `lunge_bleed/sec`, a boss too; struck again its time begins anew.
extends PassiveEffect

const WOUNDS := preload("res://drum/wounds.gd")
const TUNING: Dictionary[StringName, float] = {
	&"lunge_bleed/per_sec": 7.0,
	&"lunge_bleed/per_sec_l2": 9.0,
	&"lunge_bleed/per_sec_l3": 11.0,
	&"lunge_bleed/sec": 4.0,
}


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	WOUNDS.warm(port.stage)


func shot_hit(shot: Shot, enemy: Actor, _amount: float, killed: bool) -> void:
	if not killed:
		WOUNDS.lay(enemy, id, shot, tune(&"lunge_bleed/per_sec"), tune(&"lunge_bleed/sec"), WOUNDS.LOOK.Kind.TORN)
