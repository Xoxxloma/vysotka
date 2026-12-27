## «Гиперболоид» (rules §8яу.32): a beam along the aim through every enemy and wall at once, `module/rail/damage`
## each, no push; a drum's hit, so armour and shield break. Overclocked (§8яу.3): its metres ×overclock/area. Its look:
## rail_look.gd; its aim: the strip of the beam.
extends ModuleEffect

const RAIL_LOOK := preload("res://drum/rail_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"module/rail/length": 18.0,
	&"module/rail/width": 1.2,
	&"module/rail/damage": 40.0,
}
## Its metres «Дальнобой» and an overclock lengthen (docs/engineering.md §14 П9).
const KNOB_TRAITS: Dictionary[StringName, StringName] = {
	&"module/rail/length": Knob.REACH,
	&"module/rail/width": Knob.REACH,
}


func _init() -> void:
	tuning = TUNING
	knob_traits = KNOB_TRAITS


func cast(shot: Shot) -> void:
	var from := shot.from()
	var aim := shot.toward_aim_point()
	var length := shot.tune(&"module/rail/length", TUNING[&"module/rail/length"])
	var width := shot.tune(&"module/rail/width", TUNING[&"module/rail/width"])
	var struck: Array[Actor] = []
	for enemy in shot.targets():
		if Shot.off_line(from, aim, length, enemy) <= width * 0.5:
			struck.append(enemy)
	RAIL_LOOK.spawn(shot.stage, shot.hero.global_position, shot.hero.global_position + aim * length, width)
	var damage := Tuning.f(&"module/rail/damage", TUNING[&"module/rail/damage"])
	for enemy in struck:
		RAIL_LOOK.pierce(shot.stage, enemy.global_position)
		shot.strike(enemy, damage, aim, 0.0)
	shot.finish(from + aim * length)


func aim_form(shot: Shot) -> Form:
	return Form.strip(shot.toward_aim_point(), shot.tune(&"module/rail/length", TUNING[&"module/rail/length"]),
		shot.tune(&"module/rail/width", TUNING[&"module/rail/width"]))
