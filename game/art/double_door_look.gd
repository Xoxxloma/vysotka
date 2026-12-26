## A double door in its casing over the doorway cut through the wall (a tier's own: TierDress.dress_exit_door): the
## casing stays, the leaves turn into the wall as the door opens, the tier's own passage beyond (door_beyond.gd). The
## door's own frame and panel hidden. No class_name: preload it.
extends DoorLook

## The leaves in the door's model, a node each at its hinge; how far each turns, degrees.
const LEAVES: Dictionary[String, float] = {"LeafLeft": 96.0, "LeafRight": -96.0}


## `model`'s door, its casing `size`, on `on_door`; the look's meta its model. False, nothing added, without the model.
static func hang_on(on_door: Door, model: String, size: Vector3, passage: BEYOND.Passage) -> bool:
	if PropModels.scene_of(model) == null:
		return false
	var look := new(on_door, model, size, passage)
	on_door.add_child(look)
	return true


func _init(on_door: Door, model: String, size: Vector3, passage: BEYOND.Passage) -> void:
	name = NAME
	door = on_door
	_passage = passage
	set_meta(LOOK_META, model)
	set_meta(SIZE_META, Vector2(size.x, size.y))
	_fit_edge(door, Vector2(size.x, size.y))
	_leaves = Node3D.new()
	_leaves.name = "Leaves"
	add_child(_leaves)
	var box := PropModels.bounds_of(model)
	var fit := size / box.size.max(Vector3.ONE * 0.001)
	var casing := PropModels.scene_of(model).instantiate() as Node3D
	casing.name = "Casing"
	casing.scale = fit
	casing.position = Vector3(-box.get_center().x, -box.position.y, -box.position.z) * fit
	PropLight.lift(casing)
	add_child(casing)
	for leaf_name: String in LEAVES:
		_hang_leaf(casing, casing.find_child(leaf_name) as Node3D, fit, LEAVES[leaf_name])
	_bare(door)


## `leaf` out of `casing` on a hinge of its own size: turned under the casing's uneven scale it would skew.
func _hang_leaf(casing: Node3D, leaf: Node3D, fit: Vector3, turn: float) -> void:
	var hinge := Node3D.new()
	hinge.name = "%sHinge" % leaf.name
	hinge.position = casing.transform * leaf.position
	leaf.owner = null
	leaf.get_parent().remove_child(leaf)
	leaf.transform = Transform3D(Basis.from_scale(fit), Vector3.ZERO)
	hinge.add_child(leaf)
	_leaves.add_child(hinge)
	_hinges[hinge] = turn
