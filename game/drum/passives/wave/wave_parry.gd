## «Импульс» catches a blow half made (rules §8яяг): one in the windup of his as the wave comes takes it `wave_parry/more`
## (a share) harder and his blow is off - stunned for `wave_parry/stun` s; a boss only takes the harder one. A white flash
## on each.
extends PassiveEffect

const TUNING: Dictionary[StringName, float] = {
	&"wave_parry/more": 1.2,
	&"wave_parry/more_l2": 1.5,
	&"wave_parry/more_l3": 1.8,
	&"wave_parry/stun": 0.5,
}
const FLASH_ENERGY := 4.0
const FLASH_SEC := 0.18
const FLASH_REACH := 3.0


func _init() -> void:
	tuning = TUNING


func shot_meets(shot: Shot, enemy: Actor) -> void:
	if not Augments.winding(enemy):
		return
	shot.might.raise(tune(&"wave_parry/more"), enemy)
	if not enemy.has_trait(Traits.BOSS_BODY):
		port.stun(enemy, tune(&"wave_parry/stun"))
	ChamberFx.flash(port.stage, enemy.global_position, ChamberFx.FLASH_WHITE, FLASH_ENERGY, FLASH_SEC, FLASH_REACH)
