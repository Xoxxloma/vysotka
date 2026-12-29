## The player's own dash carries the current on (rules §8яяг): the first one closer than `chain_touch/near` m to an enemy
## after a shot of «Разрядник» lets a bolt off through him, `chain_touch/jumps` bodies with him, `chain_touch/share` of its
## damage, no stun. One charge: a dash by nobody leaves it. White sparks at his feet while it waits.
extends PassiveEffect

const LOOK := preload("res://drum/passives/feet_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"chain_touch/jumps": 2.0,
	&"chain_touch/jumps_l2": 3.0,
	&"chain_touch/jumps_l3": 4.0,
	&"chain_touch/share": 0.5,
	&"chain_touch/near": 1.5,
}

## The player's own dash under way.
var _dashing: bool = false
var _look: LOOK


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.DASH, _on_dash)
	follow(port.facts.dash_over, _on_dash_over)
	_look = LOOK.under(port.hero)


func stop() -> void:
	if is_instance_valid(_look):
		_look.queue_free()


func room_started() -> void:
	_dashing = false
	_look.charged(false)


func shot_ended(_shot: Shot, _at: Vector3) -> void:
	charge()
	_look.charged(true)


func advance(_delta: float) -> void:
	if _dashing and is_charged():
		_touch()


func _on_dash(flight: bool) -> void:
	_dashing = not flight


func _on_dash_over(_flight: bool) -> void:
	_dashing = false


func _touch() -> void:
	var from := Shot.flat(port.hero.global_position)
	var reach := port.shot_of(chamber).lengthened(tune(&"chain_touch/near"))
	# One the house has grounded passes no current on.
	var carries := func(enemy: Actor) -> bool:
		return Shot.flat(enemy.global_position).distance_to(from) <= reach and not HouseGuard.against(enemy, chamber)
	if not port.targets().any(carries):
		return
	spend()
	_look.charged(false)
	Events.sfx.emit(ModuleDb.get_def(chamber).sound, Vector3.INF)
	# The bolt grows its own metres.
	let_off(tune(&"chain_touch/share"), {
		&"module/chain/targets": tune(&"chain_touch/jumps"), &"module/chain/first_range": tune(&"chain_touch/near"), &"module/chain/stun": 0.0,
	})
