## The player's own dash charges «Гиперболоид»'s next beam (rules §8яяг): it strikes backward too, `rail_back/damage` to each
## there; with nobody behind it strikes `rail_back/ahead` harder. One charge.
extends PassiveEffect

const RAIL := preload("res://drum/effects/rail.gd")
const CHARGE_LOOK := preload("res://drum/passives/charge_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"rail_back/damage": 40.0,
	&"rail_back/damage_l2": 50.0,
	&"rail_back/damage_l3": 60.0,
	&"rail_back/ahead": 0.3,
}


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.DASH, _on_dash)


func _on_dash(flight: bool) -> void:
	if flight or is_charged():
		return
	charge()
	CHARGE_LOOK.flash(port.hero)


func shot_started(shot: Shot) -> void:
	if not spend():
		return
	if RAIL.any_on(shot, shot.from(), -shot.toward_aim_point()):
		shot.shape(RAIL.BACK, tune(&"rail_back/damage"))
	else:
		shot.might.raise(tune(&"rail_back/ahead"))
