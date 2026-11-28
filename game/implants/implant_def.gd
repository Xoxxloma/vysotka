## One implant (run upgrade). Pure data: what it is called and which Tuning
## values it changes. Behaviour lives in the systems that read those keys.
class_name ImplantDef
extends RefCounted

var id: StringName
var title: String
var text: String
## &"gun", &"melee", &"dash" or &"body": which half of the fight the implant feeds.
var tag: StringName
## Each entry: {"key": StringName, "op": Tuning.Op, "value": float}.
var modifiers: Array[Dictionary] = []


## The id under which this implant's modifiers are registered in Tuning.
func source() -> StringName:
	return StringName("implant:" + String(id))


func apply() -> void:
	for modifier in modifiers:
		Tuning.add_modifier(source(), modifier["key"], modifier["op"], modifier["value"])


func remove() -> void:
	Tuning.remove_modifiers(source())
