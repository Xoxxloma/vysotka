## A blow at the hero, taken or stopped, answered by a wave (rules §8яяг): «Импульс» goes off by itself at
## `wave_hurt/share` of its damage, the drum unspent, no oftener than once in `wave_hurt/every` s. The blow it goes off by
## is itself weaker by `wave_hurt/less`, his armour spared as his health; the others land whole.
extends PassiveEffect

const WAVE := preload("res://drum/effects/wave.gd")
const TUNING: Dictionary[StringName, float] = {
	&"wave_hurt/less": 0.2,
	&"wave_hurt/less_l2": 0.3,
	&"wave_hurt/less_l3": 0.4,
	&"wave_hurt/share": 0.7,
	&"wave_hurt/share_l2": 0.85,
	&"wave_hurt/share_l3": 1.0,
	&"wave_hurt/every": 8.0,
	&"wave_hurt/every_l2": 7.0,
	&"wave_hurt/every_l3": 6.0,
}
const SOUND := WAVE.SECOND_SOUND

## Struck: the wave goes a step later, the striker's blow over.
var _due: bool = false
var _rest: float = 0.0


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	cover(_on_blow)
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


## The next blow at him is the one it answers.
func _ready_for_blow() -> bool:
	return _rest <= 0.0 and not _due


## Asked before the blow lands: it spends nothing here. One that never lands nor is stopped is told by no word (_on_hurt).
func _on_blow(hit: HitInfo) -> bool:
	# True damage goes past every defence (Health.add_hit_interceptor).
	if _ready_for_blow() and not hit.true_damage:
		hit.amount *= 1.0 - tune(&"wave_hurt/less")
	return true


func _on_hurt(_hit: HitInfo, _blocked: bool) -> void:
	if _ready_for_blow():
		_due = true
