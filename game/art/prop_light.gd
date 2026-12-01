## Task 5, the lead after 52a780d: from above the things were small and dark,
## the rooms read empty. A prop's materials are lifted (its albedo times
## LIFT), so the things stand apart from the floor; their size stays real. One
## lifted copy per material, shared by every prop that wears it.
class_name PropLight
extends RefCounted

## Their tops lighter than the tiles the camera sees round them (the critic).
const LIFT := 1.8

static var _lifted: Dictionary = {}


## Lifts every material under `root` (a prop's model).
static func lift(root: Node) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			if material == null:
				continue
			mesh.set_surface_override_material(surface, _lifted_of(material))


static func _lifted_of(material: StandardMaterial3D) -> StandardMaterial3D:
	var key := material.get_instance_id()
	if not _lifted.has(key):
		var copy := material.duplicate() as StandardMaterial3D
		var colour := material.albedo_color
		copy.albedo_color = Color(colour.r * LIFT, colour.g * LIFT, colour.b * LIFT, colour.a)
		_lifted[key] = copy
	return _lifted[key]
