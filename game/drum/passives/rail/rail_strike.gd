## «Гиперболоид» leaves its heat in the fist (rules §8яяг): the next strong strike that lands after the beam lets off a short
## one, `rail_strike/length` m, `rail_strike/share` of the chamber's damage. One charge; sparks on the fists till it is spent.
extends PassiveEffect

const FISTS_LOOK := preload("res://drum/passives/fists_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"rail_strike/share": 0.55,
	&"rail_strike/share_l2": 0.7,
	&"rail_strike/share_l3": 0.85,
	&"rail_strike/length": 6.0,
}
const SPARK_LINES := 2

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
	_show()


func shot_ended(_shot: Shot, _at: Vector3) -> void:
	charge()
	_show()


func _on_strike(_enemy: Actor, _hit: HitInfo) -> void:
	if not spend():
		return
	_show()
	Events.sfx.emit(ModuleDb.get_def(chamber).sound, Vector3.INF)
	let_off(tune(&"rail_strike/share"), {&"module/rail/length": tune(&"rail_strike/length")})


func _show() -> void:
	if not is_instance_valid(_look):
		return
	_look.thin(SPARK_LINES if is_charged() else 0)
	if is_charged():
		_look.show_for(INF)
