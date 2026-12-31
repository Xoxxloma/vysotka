## The passenger lift of tier 3's places, the Institution (docs/levels/tier3.md): a grey stone sill, a dull brass lip,
## a wrought grille of upright bars, a cabin and doors of dark wood, an even warm light. No class_name: preload it.
extends "res://art/parade_lift.gd"

const COLOR_STONE := Color(0.5, 0.5, 0.51)
const COLOR_VEIN := Color(0.62, 0.62, 0.62)
## Dull brass: under the three's ochre and the elites' gold by its saturation and its light.
const COLOR_BRASS := Color(0.44, 0.37, 0.25)
const COLOR_IRON := Color(0.1, 0.1, 0.11)
const COLOR_LIGHT := Color(0.72, 0.68, 0.6)
const BAR_STEP := 0.16
const LOZENGE := 0.075

var _stone_made: StandardMaterial3D
var _brass_made: StandardMaterial3D
var _iron_made: StandardMaterial3D


func _sill() -> Material:
	if _stone_made == null:
		_stone_made = ClassicHall.stone(COLOR_STONE, COLOR_VEIN, 0.4, 1.4)
	return _stone_made


func _metal() -> Material:
	if _brass_made == null:
		_brass_made = _paint(COLOR_BRASS, 0.5, 0.45)
	return _brass_made


func _post() -> Material:
	if _iron_made == null:
		_iron_made = _paint(COLOR_IRON, 0.4, 0.6)
	return _iron_made


## Upright bars under a second rail, a brass lozenge on every third.
func _panel(parts: ScaffoldLook.Parts, frame: Transform3D, width: float) -> void:
	var foot := 0.1
	var belt := FENCE_HIGH * 0.72
	_bar(parts, frame, Vector3(width, BAR, BAR), Vector3(0.0, belt, 0.0), _post())
	var bars := maxi(roundi(width / BAR_STEP), 2)
	for i in range(1, bars):
		var x := lerpf(-width * 0.5, width * 0.5, float(i) / bars)
		_bar(parts, frame, Vector3(BAR, FENCE_HIGH - foot - RAIL, BAR), Vector3(x, (FENCE_HIGH + foot - RAIL) * 0.5, 0.0), _post())
		if i % 2 == 0:
			_bar(parts, frame, Vector3(LOZENGE, LOZENGE, BAR * 1.4), Vector3(x, (belt + FENCE_HIGH - RAIL) * 0.5, 0.0), _metal(), PI * 0.25)


func _cabin_prop() -> String:
	return "office_lift_cabin"


func _floor_share() -> float:
	return 0.06


func _portal_prop() -> String:
	return "office_lift_portal"


func _portal_high() -> float:
	return 2.5


func _dial_at() -> Vector2:
	return Vector2(2.2, 0.27)


func light() -> Color:
	return COLOR_LIGHT


static func _paint(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = color
	made.metallic = metallic
	made.roughness = roughness
	return made
