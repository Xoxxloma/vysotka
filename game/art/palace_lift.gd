## The grand lift of tier 4's places, the Palace (docs/levels/tier4.md §1.0): a dark marble sill, a muted gilt lip, a
## gilt grille of rising suns as on its doors, a cabin with mirrors and a sofa, the palace's cold white light.
## No class_name: preload it.
extends "res://art/parade_lift.gd"

const STAND_INS := preload("res://rooms/palace/palace_stand_ins.gd")
const COLOR_MARBLE := Color(0.2, 0.2, 0.21)
const COLOR_VEIN := Color(0.5, 0.5, 0.5)
## The strength of the palace's cold white in the shaft: under it the cabin's marble burnt out.
const LIGHT := 0.7
## A sun's rays: from its middle at the panel's foot, these far apart (rad).
const RAYS := 9
const RAY_FROM := 0.12

var _gilt: Material
var _marble: Material


## Its gilt is the tier's own (PalaceLook.gilt), given by the dress that makes it.
func _init(gilt: Material) -> void:
	_gilt = gilt


func _sill() -> Material:
	if _marble == null:
		_marble = ClassicHall.stone(COLOR_MARBLE, COLOR_VEIN, 0.3, 1.1)
	return _marble


func _metal() -> Material:
	return _gilt


func _post() -> Material:
	return _sill()


## A sun rising from the panel's foot: a half hub and rays to the rails and the posts.
func _panel(parts: ScaffoldLook.Parts, frame: Transform3D, width: float) -> void:
	var high := FENCE_HIGH - RAIL * 1.5 - RAY_FROM
	for i in RAYS:
		var lean := lerpf(-1.4, 1.4, float(i) / (RAYS - 1))
		var reach := minf(high / maxf(cos(lean), 0.001), width * 0.5 / maxf(absf(sin(lean)), 0.001))
		var middle := Vector3(-sin(lean), cos(lean), 0.0) * reach * 0.5 + Vector3(0.0, RAY_FROM, 0.0)
		_bar(parts, frame, Vector3(BAR, reach, BAR), middle, _gilt, lean)
	for turn: float in [0.0, PI * 0.25]:
		_bar(parts, frame, Vector3(0.2, 0.2, BAR * 1.6), Vector3(0.0, RAY_FROM, 0.0), _gilt, turn)


func _cabin_prop() -> String:
	return "palace_lift_cabin"


func _floor_share() -> float:
	return 0.03


func _portal_prop() -> String:
	return "palace_lift_portal"


func _portal_high() -> float:
	return 2.58


func _dial_at() -> Vector2:
	return Vector2(2.09, 0.34)


func light() -> Color:
	return STAND_INS.COLOR_COLD * LIGHT
