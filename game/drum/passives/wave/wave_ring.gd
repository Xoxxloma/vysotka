## «Импульс» has an echo (rules §8яяг): `wave_ring/after` s after it goes off a second wave goes from the same spot
## `wave_ring/past` m past the first one's reach - `wave_ring/share` of its damage, no push, one a shot. The echo is
## no blow of the shot: nothing doubles it, it gives nothing back.
extends PassiveEffect

const WAVE := preload("res://drum/effects/wave.gd")
const DUST := preload("res://drum/fx/wave_dust_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"wave_ring/after": 0.6,
	&"wave_ring/past": 2.0,
	&"wave_ring/share": 0.55,
	&"wave_ring/share_l2": 0.7,
	&"wave_ring/share_l3": 0.85,
}
const SOUND := WAVE.SECOND_SOUND

## The shots whose echo is due -> the seconds left to it.
var _due: Dictionary[Shot, float] = {}


func _init() -> void:
	tuning = TUNING


func shot_started(shot: Shot) -> void:
	_due[shot] = tune(&"wave_ring/after")
	DUST.tremble(shot.stage, shot.origin, _due[shot])


func advance(delta: float) -> void:
	for shot: Shot in _due.keys():
		_due[shot] -= delta
		if _due[shot] <= 0.0:
			_due.erase(shot)
			_echo(shot)


func room_started() -> void:
	_due.clear()


func stop() -> void:
	_due.clear()


func _echo(shot: Shot) -> void:
	if not shot.is_live():
		return
	var radius := WAVE.reach(shot) + tune(&"wave_ring/past")
	var damage := Tuning.f(&"module/wave/damage", ModuleDb.PRESET_TUNING[&"module/wave/damage"]) * tune(&"wave_ring/share")
	for enemy in WAVE.reached(shot, shot.origin, radius):
		strike(enemy, damage * (1.0 + WAVE.firm_more(enemy)), Vector3.ZERO, 0.0, shot)
	DUST.echo(shot.stage, shot.origin, radius)
	Events.sfx.emit(SOUND, Vector3.INF)
