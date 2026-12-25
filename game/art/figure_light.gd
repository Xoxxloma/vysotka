## A figure's own light, a rig a row: where its key falls from (the toon's, no lamp) and the lamps by it - so a neighbour
## of a dark room is modelled by light and shadow and stays read. All of them neutral or barely cold: red is the
## enemies', teal the hero's, and a light is never an even line round him. The room's own lamp is its row's «dim».
## No class_name: preload("res://art/figure_light.gd").
extends Node3D

## A rig: "toon" - the toon's own parameters (key_direction in the world: +x the screen's right, +z the camera; band_mid
## the half tone's share); "lamps" - a row a lamp: [its place from his feet, the point it looks at (Vector3.INF: a bulb,
## all ways), colour, energy, reach, cone (degrees), its shadow].
const RIGS: Dictionary[StringName, Dictionary] = {
	# A cold lamp aside at his chest's height, the other side of him in deep shadow, its edge kept off the dark by a weak
	# fill (what glows on that side of him: the deputy's arm).
	&"side": {
		"toon": {&"key_direction": Vector3(-0.85, 0.7, 0.8), &"key_color": Color(0.42, 0.427, 0.435), &"band_low": 0.1, &"band_mid": 0.36, &"band_high": 0.44, &"band_soft": 0.05},
		"lamps": [
			[Vector3(-1.5, 2.2, 1.5), Vector3(0.0, 1.0, 0.0), Color(0.95, 0.97, 1.0), 2.6, 4.0, 34.0, true],
			[Vector3(0.6, 1.45, 0.3), Vector3.INF, Color(0.95, 0.97, 1.0), 0.3, 1.3, 0.0, false],
		],
	},
	# A white lamp behind and over him: his head and shoulders cut off the dark, his front in the half light.
	&"back": {
		"toon": {&"key_direction": Vector3(-0.3, 0.6, 1.0), &"key_color": Color(0.42, 0.44, 0.46), &"band_low": 0.1, &"band_mid": 0.36, &"band_high": 0.44, &"band_soft": 0.05},
		"lamps": [
			[Vector3(0.7, 2.5, -1.0), Vector3(0.0, 1.2, 0.0), Color(0.95, 0.97, 1.0), 9.0, 4.0, 34.0, true],
		],
	},
	# The same lamp weaker and a fill before him: his face read behind his glass.
	&"booth": {
		"toon": {&"key_direction": Vector3(-0.3, 0.6, 1.0), &"key_color": Color(0.42, 0.44, 0.46), &"band_low": 0.1, &"band_mid": 0.36, &"band_high": 0.44, &"band_soft": 0.05},
		"lamps": [
			[Vector3(0.7, 2.5, -1.0), Vector3(0.0, 1.2, 0.0), Color(0.95, 0.97, 1.0), 7.0, 4.0, 34.0, true],
			[Vector3(-0.7, 1.3, 0.8), Vector3.INF, Color(0.95, 0.97, 1.0), 0.45, 1.8, 0.0, false],
		],
	},
	# His implants' lights alone, and a weak fill.
	&"implants": {
		"toon": {&"key_direction": Vector3(-0.4, 0.8, 0.8), &"key_color": Color(0.34, 0.35, 0.37), &"band_mid": 0.4, &"band_soft": 0.05},
		"lamps": [
			[Vector3(0.5, 1.5, 0.35), Vector3.INF, Color(0.95, 0.97, 1.0), 0.9, 2.2, 0.0, false],
			[Vector3(-0.7, 1.0, 0.7), Vector3.INF, Color(0.95, 0.97, 1.0), 0.25, 1.8, 0.0, false],
		],
	},
	# A screen over her head: her brow, nose and shoulders lit from above, the hollows of her face in shadow; a weak fill.
	&"overhead": {
		"toon": {&"key_direction": Vector3(-0.25, 0.8, 0.9), &"key_color": Color(0.36, 0.367, 0.375), &"band_mid": 0.42, &"band_soft": 0.05},
		"lamps": [
			[Vector3(0.0, 2.35, 0.75), Vector3(0.0, 1.1, 0.05), Color(0.95, 0.97, 1.0), 0.8, 3.0, 36.0, true],
			[Vector3(-0.5, 1.3, 0.9), Vector3.INF, Color(0.95, 0.97, 1.0), 0.35, 1.8, 0.0, false],
		],
	},
	# The warm white of his spotlight's circle back off the floor before him: his chin and chest lit from under, his brow
	# dark; a weak lamp aside keeps his shoulders off the dark.
	&"beam": {
		"toon": {&"key_direction": Vector3(0.25, -0.2, 0.95), &"key_color": Color(0.435, 0.428, 0.412), &"band_low": 0.1, &"band_mid": 0.36, &"band_high": 0.44, &"band_soft": 0.05},
		"lamps": [
			[Vector3(0.25, 0.95, 0.75), Vector3(0.0, 1.62, 0.0), Color(1.0, 0.97, 0.92), 2.2, 1.6, 26.0, false],
			[Vector3(0.6, 0.7, 1.0), Vector3.INF, Color(1.0, 0.97, 0.92), 0.7, 1.8, 0.0, false],
			[Vector3(1.0, 1.9, 0.35), Vector3(0.0, 1.1, 0.0), Color(1.0, 0.97, 0.92), 1.6, 2.2, 36.0, false],
		],
	},
}


## `rig`'s toon over the figure's own `params`.
static func set_toon(params: Dictionary[StringName, Variant], rig: StringName) -> void:
	params.merge(RIGS[rig]["toon"] as Dictionary, true)


## `rig`'s lamps, to be a figure's child.
static func make(rig: StringName) -> Node3D:
	var light := new()
	light.name = "FigureLight"
	for row: Array in RIGS[rig]["lamps"]:
		light.add_child(_lamp(row))
	return light


static func _lamp(row: Array) -> Light3D:
	var at: Vector3 = row[0]
	var aim: Vector3 = row[1]
	var lamp: Light3D
	if aim.is_finite():
		var spot := SpotLight3D.new()
		spot.spot_range = row[4]
		spot.spot_angle = row[5]
		spot.spot_angle_attenuation = 1.2
		spot.look_at_from_position(at, aim)
		lamp = spot
	else:
		var bulb := OmniLight3D.new()
		bulb.omni_range = row[4]
		bulb.position = at
		lamp = bulb
	lamp.light_color = row[2]
	lamp.light_energy = row[3]
	lamp.light_specular = 0.0
	lamp.shadow_enabled = row[6]
	return lamp


## The room's axes whichever way he turns: the light is the camera's picture of him.
func _process(_delta: float) -> void:
	global_basis = Basis.IDENTITY
