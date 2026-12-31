## «Ярость» (rules §4): the fists hit `mod/rage_scale` times as hard for `mod/rage_sec` s (a Tuning modifier on
## `fists/damage_scale`), `mod/rage_psychosis` added; a second cast starts the time over, not doubling again. It ends
## with its time, with the hero's death and with his effects. Its mark: his teal ring.
extends ModuleEffect

const TUNING: Dictionary[StringName, float] = {
	&"mod/rage_sec": 5.0,
	&"mod/rage_scale": 2.0,
	&"mod/rage_psychosis": 6.0,
}
## Source id of its modifier in Tuning, and the key it multiplies.
const SOURCE := &"rage"
const KEY := &"fists/damage_scale"

var _left: float = 0.0


func _init() -> void:
	tuning = TUNING


func cast(shot: Shot) -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, KEY, Tuning.Op.MUL, shot.tune(&"mod/rage_scale", TUNING[&"mod/rage_scale"]))
	_left = shot.tune(&"mod/rage_sec", TUNING[&"mod/rage_sec"])
	if _left <= 0.0:
		stop()
	shot.add_psychosis(shot.tune(&"mod/rage_psychosis", TUNING[&"mod/rage_psychosis"]))
	shot.traces.self_ring(shot.from())


func advance(delta: float) -> void:
	if _left > 0.0:
		_left = maxf(_left - delta, 0.0)
		if _left <= 0.0:
			stop()


func stop() -> void:
	_left = 0.0
	Tuning.remove_modifiers(SOURCE)


## The fists doubled now.
func is_on() -> bool:
	return _left > 0.0


## Seconds of it left.
func left() -> float:
	return _left
