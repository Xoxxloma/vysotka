## «Импульс» lends the strong strike a wave (rules §8яяг): the next one that lands after a shot lets off a small one round
## the hero - `wave_strike/share` of the chamber's damage within `wave_strike/radius` m, thrown at `wave_strike/push` m/s.
## One charge: it waits till that strike or the room's end. White sparks on his fists while it waits.
extends PassiveEffect

const FISTS_LOOK := preload("res://drum/passives/fists_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"wave_strike/share": 0.55,
	&"wave_strike/share_l2": 0.7,
	&"wave_strike/share_l3": 0.85,
	&"wave_strike/radius": 3.0,
	&"wave_strike/push": 8.0,
}
const SOUND := &"kinetic_wave"

## The strike landed: its wave goes a step later, all the strike's blows dealt.
var _due: bool = false
var _look: FISTS_LOOK


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.STRIKE, _on_strike)
	_look = FISTS_LOOK.sparks(port.hero, port.stage)


func stop() -> void:
	if is_instance_valid(_look):
		_look.queue_free()


func room_started() -> void:
	_due = false
	_look.thin(0)


func shot_ended(_shot: Shot, _at: Vector3) -> void:
	charge()
	_look.show_for(INF)


func advance(_delta: float) -> void:
	if not _due:
		return
	_due = false
	var push := tune(&"wave_strike/push")
	let_off(tune(&"wave_strike/share"), {
		&"module/wave/radius": tune(&"wave_strike/radius"), &"module/wave/knockback": push, &"module/wave/brute_knockback": push,
	})
	Events.sfx.emit(SOUND, Vector3.INF)


func _on_strike(_enemy: Actor, _hit: HitInfo) -> void:
	if spend():
		_due = true
		_look.thin(0)
