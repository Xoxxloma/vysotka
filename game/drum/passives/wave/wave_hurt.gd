## A blow at the hero, taken or stopped, answered by a wave (rules §8яяг): «Импульс» goes off by itself at
## `wave_hurt/share` of its damage, the drum unspent, no oftener than once in `wave_hurt/every` s.
extends PassiveEffect

const TUNING: Dictionary[StringName, float] = {
	&"wave_hurt/share": 0.7,
	&"wave_hurt/share_l2": 0.85,
	&"wave_hurt/share_l3": 1.0,
	&"wave_hurt/every": 8.0,
	&"wave_hurt/every_l2": 7.0,
	&"wave_hurt/every_l3": 6.0,
}
const SOUND := &"kinetic_wave"

## Struck: the wave goes a step later, the striker's blow over.
var _due: bool = false
var _rest: float = 0.0


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.HURT, _on_hurt)


func room_started() -> void:
	_due = false


func advance(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)
	if not _due:
		return
	_due = false
	_rest = tune(&"wave_hurt/every")
	let_off(tune(&"wave_hurt/share"))
	Events.sfx.emit(SOUND, Vector3.INF)


func _on_hurt(_hit: HitInfo, _blocked: bool) -> void:
	if _rest <= 0.0:
		_due = true
