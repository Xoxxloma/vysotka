## «Стриж» goes for the weakened (rules §8яяг): his flight is `lunge_prey/all` (a share) harder, on one weakened before it
## `lunge_prey/weak` harder in its place. A white flash on each such.
extends PassiveEffect

const TUNING: Dictionary[StringName, float] = {
	&"lunge_prey/all": 0.25,
	&"lunge_prey/weak": 0.4,
	&"lunge_prey/weak_l2": 0.55,
	&"lunge_prey/weak_l3": 0.7,
}
const FLASH_ENERGY := 3.0
const FLASH_SEC := 0.15
const FLASH_REACH := 2.5


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.WEAK, _on_weak)


func shot_started(shot: Shot) -> void:
	shot.might.raise(tune(&"lunge_prey/all"))


func _on_weak(shot: Shot, enemy: Actor) -> void:
	shot.might.raise(tune(&"lunge_prey/weak") - tune(&"lunge_prey/all"), enemy)
	ChamberFx.flash(port.stage, enemy.global_position, ChamberFx.FLASH_WHITE, FLASH_ENERGY, FLASH_SEC, FLASH_REACH)
