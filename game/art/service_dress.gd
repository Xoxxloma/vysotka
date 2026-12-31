## What the dresses of the ways behind the walls share (postal_look.gd, backstage_look.gd): the halls' hazards and
## neighbours of their tier, no lift but the lit edge of its shaft, no door and no hatch of the halls', no bulb hung
## over the floor. No class_name: preload it.
extends TierDress

const RIM := preload("res://art/service_rim.gd")

## The dress of the tier's halls: its hazards' models and what is seen past the walls are the same here.
var _halls: TierDress
var _rim: LiftLook
var _lamp: Color


## `halls` the tier's own dress; `steel`, `lip`, `power` its holes' edge (service_rim.gd); `lamp` the centre lamps' light.
func _init(halls: TierDress, steel: StandardMaterial3D, lip: Color, power: float, lamp: Color) -> void:
	_halls = halls
	_rim = RIM.new(steel, lip, power)
	_lamp = lamp


func lift_look() -> LiftLook:
	return _rim


func cut_theme() -> StringName:
	return _halls.cut_theme()


func cut_kits() -> Array:
	return _halls.cut_kits()


func cut_floor() -> String:
	return _halls.cut_floor()


func cut_lamp(own: Color) -> Color:
	return _halls.cut_lamp(own)


func hazard_model(kind: StringName) -> String:
	return _halls.hazard_model(kind)


func hazard_look(model: String) -> Array:
	return _halls.hazard_look(model)


func hazard_stand_in(model: String, size: Vector3) -> Node3D:
	return _halls.hazard_stand_in(model, size)


func dress_hazard(hazard: Node3D) -> void:
	_halls.dress_hazard(hazard)


func takes_hatches() -> bool:
	return false


func takes_chutes() -> bool:
	return false


func clean_drops() -> bool:
	return true


## The centre lamps in the tier's light; no bare bulb over the floor (from above it reads as a shot).
func light(look: Node3D, _geometry: Node3D, _layout: RoomLayout) -> void:
	for node in look.get_children():
		if node.name.begins_with("CentreBulb"):
			look.remove_child(node)
			node.queue_free()
		elif node.name.begins_with("CentreLamp"):
			(node as Light3D).light_color = _lamp
