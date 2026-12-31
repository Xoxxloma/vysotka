## The stand-in module's effect of the extension probe «a new drum module» (test_extension_module.gd): a line along
## the aim, `probe_module/reach` m long (a Knob.REACH: «Дальнобой» and an overclock lengthen it), `probe_module/width`
## wide - the first enemy on it takes `probe_module/damage`. Its aim the strip of that line.
extends ModuleEffect

const TUNING: Dictionary[StringName, float] = {
	&"probe_module/reach": 9.0,
	&"probe_module/width": 1.0,
	&"probe_module/damage": 17.0,
}
const KNOB_TRAITS: Dictionary[StringName, StringName] = {&"probe_module/reach": Knob.REACH}


func _init() -> void:
	tuning = TUNING
	knob_traits = KNOB_TRAITS


func cast(shot: Shot) -> void:
	var from := shot.from()
	var aim := shot.aim()
	var reach := shot.tune(&"probe_module/reach", TUNING[&"probe_module/reach"])
	var width := shot.tune(&"probe_module/width", TUNING[&"probe_module/width"])
	var first: Actor = null
	for enemy in shot.targets():
		var along := Shot.flat(enemy.global_position - from).dot(aim)
		if Shot.off_line(from, aim, reach, enemy) <= width * 0.5 and (first == null or along < Shot.flat(first.global_position - from).dot(aim)):
			first = enemy
	if first != null:
		shot.strike(first, Tuning.f(&"probe_module/damage", TUNING[&"probe_module/damage"]), aim, 0.0)


func aim_form(shot: Shot) -> Form:
	return Form.strip(shot.aim(), shot.tune(&"probe_module/reach", TUNING[&"probe_module/reach"]),
		shot.tune(&"probe_module/width", TUNING[&"probe_module/width"]))
