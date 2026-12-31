## The descendants of one class under a holder for one that reads them every frame (engineering §11.2: no search
## of the tree in a tick) - GroupList's kin for a model's meshes or skeletons. Found once (find_children), then
## kept by the tree's node_added: a node comes under a holder standing in the tree only by coming into it. So
## nodes() is holder.find_children("*", <class>, true, false) at that moment: those alive and under the holder,
## in the tree's order, never a freed one (each read drops those gone). Not seen: a node put under the holder while
## the holder is out of the tree (seen once they come in), siblings put in another order by move_child (till the
## next one comes). Dropping the list ends it.
class_name DescendantList
extends RefCounted

var _holder: Node
## The class (an engine class or a script) of the descendants kept.
var _kind: Variant
## Untyped: a freed one stays till the next read drops it.
var _nodes: Array = []
var _unsorted: bool = false


func _init(holder: Node, kind: Variant) -> void:
	_holder = holder
	_kind = kind
	if holder != null:
		for node: Node in holder.find_children("*", "", true, false):
			if is_instance_of(node, kind):
				_nodes.append(node)
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.node_added.connect(_on_added)


## The descendants now, in the tree's order (a new array: the caller may change it).
func nodes() -> Array[Node]:
	var out: Array[Node] = []
	if not is_instance_valid(_holder):
		return out
	var kept: Array = []
	for node: Variant in _nodes:
		if is_instance_valid(node) and _holder.is_ancestor_of(node as Node):
			kept.append(node)
	_nodes = kept
	if _unsorted and _holder.is_inside_tree():
		_unsorted = false
		_nodes.sort_custom(func(a: Node, b: Node) -> bool: return b.is_greater_than(a))
	out.assign(_nodes)
	return out


## The first descendant in the tree's order (null: none).
func first() -> Node:
	var all := nodes()
	return all[0] if not all.is_empty() else null


# One already kept and come back (moved away and back before a read) may stand elsewhere now: sorted again too.
func _on_added(node: Node) -> void:
	if is_instance_of(node, _kind) and is_instance_valid(_holder) and _holder.is_ancestor_of(node):
		if not _nodes.has(node):
			_nodes.append(node)
		_unsorted = true
