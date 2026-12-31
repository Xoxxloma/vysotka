## From above the things were small and dark and the rooms read empty: a prop's materials are
## lifted (albedo times LIFT) to stand apart from the floor, their size real. One lifted copy per
## material, shared by every prop that wears it.
class_name PropLight
extends RefCounted

## Their tops lighter than the tiles the camera sees round them.
const LIFT := 1.8

## The furniture of the flats next door (FlatsLook) is dark: its own albedo
## times DIM, whatever it was lifted to.
const DIM := 0.55

static var _lifted: Dictionary = {}
static var _dimmed: Dictionary = {}


## Darkens every material under `root` (a kit in the flats next door).
static func dim(root: Node) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			if material == null:
				continue
			var key: Variant = _key(mesh, surface, material)
			if not _dimmed.has(key):
				var copy := material.duplicate() as StandardMaterial3D
				var colour := material.albedo_color
				var scale := DIM / LIFT if _lifted.values().has(material) else DIM
				copy.albedo_color = Color(colour.r * scale, colour.g * scale, colour.b * scale, colour.a)
				_dimmed[key] = copy
			mesh.set_surface_override_material(surface, _dimmed[key])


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
			mesh.set_surface_override_material(surface, _lifted_of(material, _key(mesh, surface, material)))


## A copy is kept under its material's slot - the model's file, the mesh's path in it, the
## surface - while the surface wears its model's own material (by the instance's id a model read
## again made a new copy each time, the old kept with its pictures for the run); a material put on
## at run time (another's copy, a tint) by its id: never one copy for two.
static func _key(mesh: MeshInstance3D, surface: int, material: Material) -> Variant:
	var owner := mesh.owner
	if owner != null and not owner.scene_file_path.is_empty() and mesh.mesh != null and mesh.material_override == null \
			and mesh.mesh.surface_get_material(surface) == material:
		return "%s:%s#%d" % [owner.scene_file_path, owner.get_path_to(mesh), surface]
	return material.get_instance_id()


## The copies of the materials of the model at `path` held no more (their pictures with them).
static func let_go(path: String) -> void:
	for copies: Dictionary in [_lifted, _dimmed]:
		for key: Variant in copies.keys():
			if key is String and (key as String).begins_with(path + ":"):
				copies.erase(key)


static func _lifted_of(material: StandardMaterial3D, key: Variant = null) -> StandardMaterial3D:
	if key == null:
		key = material.get_instance_id()
	if not _lifted.has(key):
		var copy := material.duplicate() as StandardMaterial3D
		var colour := material.albedo_color
		copy.albedo_color = Color(colour.r * LIFT, colour.g * LIFT, colour.b * LIFT, colour.a)
		_lifted[key] = copy
	return _lifted[key]
