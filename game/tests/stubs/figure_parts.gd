## What the tests read of a figure as it is drawn: its meshes by name, its bones with its modifiers' work in them.
## preload("res://tests/stubs/figure_parts.gd").
extends RefCounted


static func meshes(look: Node, part: String) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for node in look.find_children(part, "MeshInstance3D", true, false):
		out.append(node as MeshInstance3D)
	return out


## `bone` as it is drawn, his modifiers' work in it (a modifier's pose is not in Skeleton3D's own after it).
static func worn(look: CharacterVisual, bone: String) -> Node3D:
	var mark := BoneAttachment3D.new()
	look.skeleton.add_child(mark)
	mark.bone_name = MixamoClip.BONE_PREFIX + bone
	return mark
