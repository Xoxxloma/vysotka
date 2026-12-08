## A model's meshes drawn once more in a material of their own: a phantom's
## violet rim (§8в.12), the steel sheen of the brute's armour (§8г.8). Each copy
## stands beside its mesh, skinned to the same skeleton, so it moves with the
## model and needs nothing of CharacterVisual (its overlay is the hit's flash).
## The copies are marked: a second pass, and the copies of another kind, skip them.
class_name SkinShell
extends RefCounted

## On every copy: no mesh of the model's own.
const META := &"skin_shell"


## Copies of `model`'s meshes in `material`, each marked `meta` too and named
## by `suffix`; the copies already there are skipped, and the see-through ones
## (SeeThrough.is_copy, task 30.2: a shell over one drew the model twice).
static func over(model: Node, material: Material, meta: StringName, suffix: String) -> Array[MeshInstance3D]:
	var shells: Array[MeshInstance3D] = []
	if model == null:
		return shells
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var source := node as MeshInstance3D
		if source.mesh == null or is_shell(source) or SeeThrough.is_copy(source) or source.get_parent() == null:
			continue
		var shell := MeshInstance3D.new()
		shell.name = "%s%s" % [source.name, suffix]
		shell.set_meta(META, true)
		shell.set_meta(meta, true)
		shell.mesh = source.mesh
		shell.skin = source.skin
		shell.layers = source.layers
		shell.custom_aabb = source.custom_aabb
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shell.material_override = material
		source.get_parent().add_child(shell)
		shell.transform = source.transform
		var bones := source.get_node_or_null(source.skeleton)
		shell.skeleton = shell.get_path_to(bones) if bones != null else NodePath()
		shells.append(shell)
	return shells


static func is_shell(mesh: Node) -> bool:
	return mesh.has_meta(META)


## The look (CharacterVisual) under `body`, null without one.
static func look_of(body: Node) -> CharacterVisual:
	if body == null:
		return null
	for node in body.find_children("*", "Node3D", true, false):
		if node is CharacterVisual:
			return node as CharacterVisual
	return null
