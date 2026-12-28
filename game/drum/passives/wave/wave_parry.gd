## «Импульс» catches a blow half made (rules §8яяг): one in the windup of his as the wave comes takes it `wave_parry/more`
## (a share) harder and his blow is off - stunned for `wave_parry/stun` s, each wave anew; a boss only takes the harder one. A white
## cross on each.
extends PassiveEffect

const CROSS_LOOK := preload("res://drum/passives/cross_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"wave_parry/more": 1.2,
	&"wave_parry/more_l2": 1.5,
	&"wave_parry/more_l3": 1.8,
	&"wave_parry/stun": 0.5,
}
## A shade greater than the wave's own flash on the body.
const CROSS := 1.3


func _init() -> void:
	tuning = TUNING


func shot_meets(shot: Shot, enemy: Actor) -> void:
	if not Augments.winding(enemy):
		return
	shot.might.raise(tune(&"wave_parry/more"), enemy)
	if not enemy.has_trait(Traits.BOSS_BODY):
		port.break_windup(enemy, tune(&"wave_parry/stun"))
	CROSS_LOOK.on(port.room(), enemy.global_position, shot.aim(), CROSS)
