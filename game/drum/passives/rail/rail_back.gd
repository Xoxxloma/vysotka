## The player's own dash charges «Гиперболоид»'s next beam (rules §8яяг): it strikes backward too, `rail_back/damage` to each
## there; with nobody behind it strikes `rail_back/ahead` harder. One charge; white sparks on the drum while it waits.
extends PassiveEffect

const RAIL := preload("res://drum/effects/rail.gd")
const CHARGE_LOOK := preload("res://drum/passives/charge_look.gd")
const FISTS_LOOK := preload("res://drum/passives/fists_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"rail_back/damage": 40.0,
	&"rail_back/damage_l2": 50.0,
	&"rail_back/damage_l3": 60.0,
	&"rail_back/ahead": 0.3,
}

var _look: FISTS_LOOK


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.DASH, _on_dash)
	_look = FISTS_LOOK.drum(port.hero, port.stage)


func stop() -> void:
	if is_instance_valid(_look):
		_look.queue_free()


func room_started() -> void:
	_look.thin(0)


func _on_dash(flight: bool) -> void:
	if flight or is_charged():
		return
	charge()
	CHARGE_LOOK.flash(port.hero)
	_look.show_for(INF)


func shot_started(shot: Shot) -> void:
	if not spend():
		return
	_look.thin(0)
	if RAIL.any_on(shot, shot.from(), -shot.toward_aim_point()):
		shot.shape(RAIL.BACK, tune(&"rail_back/damage"))
	else:
		shot.might.raise(tune(&"rail_back/ahead"))
