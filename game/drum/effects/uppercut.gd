## «Апперкот» (rules §4): everyone in the arc before the aim within `mod/uppercut_range` is struck, not pushed, and
## left helpless (`mod/uppercut_stun` s). Its mark: a teal arc on the floor.
extends ModuleEffect

const TUNING: Dictionary[StringName, float] = {
	&"mod/uppercut_arc_deg": 120.0,
	&"mod/uppercut_range": 3.0,
	&"mod/uppercut_damage": 15.0,
	&"mod/uppercut_stun": 1.0,
}
## Its metres «Дальнобой» and an overclock lengthen (docs/engineering.md §14 П9).
const KNOB_TRAITS: Dictionary[StringName, StringName] = {&"mod/uppercut_range": Knob.REACH}


func _init() -> void:
	tuning = TUNING
	knob_traits = KNOB_TRAITS


func cast(shot: Shot) -> void:
	var centre := shot.from()
	var aim := shot.aim()
	var reach := _tune(shot, &"mod/uppercut_range")
	var half_arc := deg_to_rad(_tune(shot, &"mod/uppercut_arc_deg")) * 0.5
	for enemy in shot.targets():
		var offset := Shot.flat(enemy.global_position) - centre
		var distance := offset.length()
		if distance > reach:
			continue
		var towards := aim
		if distance >= Shot.POINT_BLANK:
			towards = offset / distance
			if aim.angle_to(towards) > half_arc:
				continue
		shot.strike(enemy, _tune(shot, &"mod/uppercut_damage"), towards, 0.0)
		shot.stun(enemy, _tune(shot, &"mod/uppercut_stun"))
	shot.traces.sector(centre, aim, reach, half_arc, Palette.HERO)


func _tune(shot: Shot, key: StringName) -> float:
	return shot.tune(key, TUNING[key])
