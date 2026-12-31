## «Стриж» there and back (rules §8яяг): for `lunge_ticket/sec` s after he lands F flies him back to where he took off,
## the lane striking again at `lunge_ticket/share` of itself (effects/lunge.gd: BACK). His shape stands there while the way back is open.
extends PassiveEffect

const LUNGE := preload("res://drum/effects/lunge.gd")
const LOOK := preload("res://drum/passives/lunge/lunge_ticket_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"lunge_ticket/sec": 0.5,
	&"lunge_ticket/share": 1.0,
	&"lunge_ticket/share_l2": 1.15,
	&"lunge_ticket/share_l3": 1.3,
}

var _look: LOOK


func _init() -> void:
	tuning = TUNING


## His shape is made as the drum takes the passive, not in the first fight.
func listen() -> void:
	_look = LOOK.make(port.hero, port.stage)


func stop() -> void:
	if is_instance_valid(_look):
		_look.queue_free()


func room_started() -> void:
	_hide()


func shape(shot: Shot) -> void:
	shot.shape(LUNGE.BACK, tune(&"lunge_ticket/sec"))
	shot.shape(LUNGE.BACK_SHARE, tune(&"lunge_ticket/share"))


func shot_started(shot: Shot) -> void:
	if is_instance_valid(_look):
		_look.stand_at(shot.origin, -shot.aim())


func shot_ended(_shot: Shot, _at: Vector3) -> void:
	if is_instance_valid(_look):
		_look.fade(tune(&"lunge_ticket/sec"))


func shot_told(_shot: Shot, word: StringName, _at: Vector3, _enemy: Actor) -> void:
	if word == LUNGE.WENT_BACK:
		_hide()


func _hide() -> void:
	if is_instance_valid(_look):
		_look.visible = false
