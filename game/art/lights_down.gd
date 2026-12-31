## Lights brought down for a while and given back as they were: a room's dark (the night's, the last of the
## Conductor's fight). No class_name: preload("res://art/lights_down.gd").
extends RefCounted

## A property brought down: whose, as it was, what it goes down to.
class Kept:
	var object: Object
	var property: StringName
	var was: Variant
	var down: Variant

var _kept: Array[Kept] = []


func add(object: Object, property: StringName, down: Variant) -> void:
	var kept := Kept.new()
	kept.object = object
	kept.property = property
	kept.was = object.get(property)
	kept.down = down
	_kept.append(kept)


## Every light of `group` at `share` of its energy when down.
func add_group(tree: SceneTree, group: StringName, share: float) -> void:
	for light in tree.get_nodes_in_group(group):
		if light is Light3D:
			add(light, &"light_energy", (light as Light3D).light_energy * share)


## How far down they are: 0 as they were, 1 down; between them the energies alone.
func show(share: float) -> void:
	for kept in _kept:
		# The room's lamps may be gone with its geometry already.
		if not is_instance_valid(kept.object):
			continue
		var value: Variant = kept.down if share > 0.0 else kept.was
		if kept.was is float:
			var was: float = kept.was
			var down: float = kept.down
			value = lerpf(was, down, share)
		kept.object.set(kept.property, value)


func restore() -> void:
	show(0.0)
	_kept.clear()
