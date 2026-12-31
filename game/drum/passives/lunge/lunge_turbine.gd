## «Стриж» lends his fists his pace (rules §8яяг): after the flight the next `lunge_turbine/swings` swings of the fists, the
## strike out of a dash too, hit or not, are `lunge_turbine/more` (a share) faster, the pause after the third with them; the
## strong strike keeps its time and spends none. Another flight begins them anew, a new room takes them. A flat ring of
## sparks round each fist, a line for every series left: a line a swing was a tangle nobody saw thin.
extends PassiveEffect

const FISTS_LOOK := preload("res://drum/passives/fists_look.gd")
const TUNING: Dictionary[StringName, float] = {
	## Whole series: the speed never ends in the middle of one.
	&"lunge_turbine/swings": 6.0,
	&"lunge_turbine/swings_l2": 9.0,
	&"lunge_turbine/swings_l3": 12.0,
	&"lunge_turbine/more": 0.5,
}
const SOURCE := &"lunge_turbine"

var _swings: int = 0
var _fast: bool = false
var _look: FISTS_LOOK


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	_look = FISTS_LOOK.ring(port.hero, port.stage)
	if port.fists != null:
		follow(port.fists.swing_started, _on_swing)


func stop() -> void:
	_slow_down()
	if is_instance_valid(_look):
		_look.queue_free()


func room_started() -> void:
	_slow_down()
	_look.thin(0)


func shot_ended(_shot: Shot, _at: Vector3) -> void:
	_slow_down()
	_swings = roundi(tune(&"lunge_turbine/swings"))
	_fast = true
	AttackSpeed.lay(func(key: StringName, op: Tuning.Op, value: float) -> void: Tuning.add_modifier(SOURCE, key, op, value),
		1.0 + tune(&"lunge_turbine/more"), [Fists])
	_thin()
	_look.show_for(INF)


## The last swing's own clip reads the pace as it starts: the pace goes a step after it.
func advance(_delta: float) -> void:
	if _fast and _swings <= 0:
		_slow_down()


## A swing began, its pause counted already.
func _on_swing() -> void:
	if _swings > 0:
		_swings -= 1
		_thin()


func _thin() -> void:
	_look.thin(ceili(float(_swings) / Fists.SERIES))


func _slow_down() -> void:
	_swings = 0
	_fast = false
	Tuning.remove_modifiers(SOURCE)
