## The edge of a hole in the floor of the ways behind the walls (LiftLook's rim alone: no lift runs there, no fence -
## §8г.20): a steel sill flush with the floor and a lit lip round the dark, so the fall reads at first sight. Each tier
## brings its light. No class_name: preload it.
extends "res://art/parade_lift.gd"

const PARTS := preload("res://art/service_parts.gd")

var _steel: StandardMaterial3D
var _lit: StandardMaterial3D
var _light: Color


## `steel` the sill's paint, `light` the lip's colour, `power` how bright it is.
func _init(steel: StandardMaterial3D, p_light: Color, power: float) -> void:
	_steel = steel
	_light = p_light
	_lit = PARTS.lit(p_light, power)


func _sill() -> Material:
	return _steel


func _metal() -> Material:
	return _lit


func light() -> Color:
	return _light
