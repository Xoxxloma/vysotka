## «Импульс» strikes those by the hero harder (rules §8яяг): within `wave_core/radius` m as it strikes - by
## `wave_core/more` (a share). A white flash at the hero, a jag of light down each it struck so.
extends PassiveEffect

const WAVE := preload("res://drum/effects/wave.gd")
const LOOK := preload("res://drum/passives/wave/wave_core_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"wave_core/radius": 2.5,
	&"wave_core/more": 1.0,
	&"wave_core/more_l2": 1.2,
	&"wave_core/more_l3": 1.4,
}


func _init() -> void:
	tuning = TUNING


func shape(shot: Shot) -> void:
	shot.shape(WAVE.CORE, tune(&"wave_core/radius"))
	shot.shape(WAVE.CORE_MORE, tune(&"wave_core/more"))


func shot_told(_shot: Shot, word: StringName, _at: Vector3, enemy: Actor) -> void:
	if word == WAVE.CORED:
		LOOK.crack(enemy)


func shot_ended(shot: Shot, at: Vector3) -> void:
	LOOK.flash(port.room(), at, shot.lengthened(tune(&"wave_core/radius")))
