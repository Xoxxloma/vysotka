## «Стриж» lends his lane to a dash (rules §8яяг): the hero's own next dash after a landing - no flight of a chamber, no
## way back - cuts whom it passes for `lunge_after/share` of the lane's damage, the lane as wide as the flight's. One
## charge: it waits till that dash or the room's end. White sparks at his feet while it waits.
extends PassiveEffect

const LUNGE := preload("res://drum/effects/lunge.gd")
const LANE := preload("res://drum/lane.gd")
const LOOK := preload("res://drum/passives/feet_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"lunge_after/share": 0.5,
	&"lunge_after/share_l2": 0.65,
	&"lunge_after/share_l3": 0.8,
}
const SOUND := &"lunge_lane"

## The flight that left the charge: the lane is cut with its scales.
var _shot: Shot
## The lane behind the dash under way; null - none.
var _lane: LANE
var _look: LOOK


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	# The player's own dash alone: the word DASH would promise a pair with the chamber's flight.
	follow(port.facts.dashed, _on_dash)
	follow(port.facts.dash_over, _on_dash_over)
	_look = LOOK.under(port.hero)


func stop() -> void:
	_drop()
	if is_instance_valid(_look):
		_look.queue_free()


func room_started() -> void:
	_drop()
	_look.charged(false)


func shot_ended(shot: Shot, _at: Vector3) -> void:
	_shot = shot
	charge()
	_look.charged(true)


func advance(_delta: float) -> void:
	if _lane != null:
		_cut()


func _on_dash(flight: bool) -> void:
	if flight or not spend():
		return
	_look.charged(false)
	_lane = LANE.new(_shot, _shot.from(), _shot.aim(), LUNGE.width(_shot))
	Events.sfx.emit(SOUND, Vector3.INF)


func _on_dash_over(_flight: bool) -> void:
	if _lane == null:
		return
	_cut()
	_lane.fade()
	_lane = null


func _cut() -> void:
	if not _shot.is_live():
		_drop()
		return
	var damage := _shot.tune(&"module/lunge/lane_damage", ModuleDb.PRESET_TUNING[&"module/lunge/lane_damage"]) * tune(&"lunge_after/share")
	for enemy in _lane.pass_to(_shot.from()):
		strike(enemy, damage, Vector3.ZERO, 0.0, _shot)


func _drop() -> void:
	if _lane != null:
		_lane.drop()
	_lane = null
