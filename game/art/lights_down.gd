## Lights brought down for a while and given back as they were: a room's dark (the night's, the last of the
## Conductor's fight). No class_name: preload("res://art/lights_down.gd").
extends RefCounted

## [object, property, as it was, brought down].
var _kept: Array[Array] = []


func add(object: Object, property: StringName, down: Variant) -> void:
	_kept.append([object, property, object.get(property), down])


## Every light of `group` at `share` of its energy when down.
func add_group(tree: SceneTree, group: StringName, share: float) -> void:
	for light in tree.get_nodes_in_group(group):
		if light is Light3D:
			add(light, &"light_energy", (light as Light3D).light_energy * share)


## How far down they are: 0 as they were, 1 down; between them the energies alone.
func show(share: float) -> void:
	for kept in _kept:
		# The room's lamps may be gone with its geometry already.
		if not is_instance_valid(kept[0]):
			continue
		var value: Variant = kept[3] if share > 0.0 else kept[2]
		if kept[2] is float:
			value = lerpf(kept[2], kept[3], share)
		(kept[0] as Object).set(kept[1], value)


func restore() -> void:
	show(0.0)
	_kept.clear()
