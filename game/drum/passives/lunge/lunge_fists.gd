## «Стриж» lends his fists his speed (rules §8яяг): after the flight the next `lunge_fists/blows` blows that hit - a swing
## of the fists or the strong strike - within `lunge_fists/sec` s are `lunge_fists/more` (a share) harder. A miss spends
## none. A spark on each fist for every blow left.
extends PassiveEffect

const FISTS_LOOK := preload("res://drum/passives/fists_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"lunge_fists/blows": 3.0,
	&"lunge_fists/sec": 3.0,
	&"lunge_fists/more": 0.5,
	&"lunge_fists/more_l2": 0.65,
	&"lunge_fists/more_l3": 0.8,
}
## The fists' damage, the strong strike's too.
const DAMAGE := &"fists/damage_scale"
const SOURCE := &"lunge_fists"

var _blows: int = 0
var _left: float = 0.0
var _look: FISTS_LOOK


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	if port.fists != null:
		follow(port.fists.swing_resolved, _on_blow)
	if port.strike != null:
		follow(port.strike.struck, _on_blow)


func stop() -> void:
	_end()
	if is_instance_valid(_look):
		_look.queue_free()


func room_started() -> void:
	_end()


func shot_ended(_shot: Shot, _at: Vector3) -> void:
	_blows = roundi(tune(&"lunge_fists/blows"))
	_left = tune(&"lunge_fists/sec")
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, DAMAGE, Tuning.Op.MUL, 1.0 + tune(&"lunge_fists/more"))
	if not is_instance_valid(_look):
		_look = FISTS_LOOK.sparks(port.hero, port.stage)
	_look.thin(_blows)
	_look.show_for(_left)


func advance(delta: float) -> void:
	if _blows <= 0:
		return
	_left -= delta
	if _left <= 0.0:
		_end()


## A blow resolved: its damage was taken already.
func _on_blow(hits: int, _kills: int) -> void:
	if _blows <= 0 or hits <= 0:
		return
	_blows -= 1
	if _blows <= 0:
		_end()
	elif is_instance_valid(_look):
		_look.thin(_blows)


func _end() -> void:
	_blows = 0
	_left = 0.0
	Tuning.remove_modifiers(SOURCE)
	if is_instance_valid(_look):
		_look.thin(0)
