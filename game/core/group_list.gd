## A group's members for one that walks them every frame (engineering §11.2: no search of the tree in a tick).
## The group is read from the tree once and again only after it changed. Each read checks the list against the
## tree without a search: every member still alive, in the tree and in the group, and the group's count the list's
## (the tree's own number). Both hold only for the same set: a member gone (freed, out of the tree or the group)
## fails the first, one come in (in its _ready or later, as another goes in the same frame) the second. A node
## entering the tree in the group marks the list too (one come back under another parent: the tree's new order).
## So the same nodes in the same order (the tree's) as SceneTree.get_nodes_in_group at that moment, never a freed
## one. Not seen: a member moved among its siblings (move_child) - the old order till the next re-read.
class_name GroupList
extends RefCounted

var _tree: SceneTree
var _group: StringName
var _nodes: Array[Node] = []
var _stale: bool = true


func _init(tree: SceneTree, group: StringName) -> void:
	_tree = tree
	_group = group
	tree.node_added.connect(_on_added)


## The members now, in the tree's order (the list itself: read, not changed).
func nodes() -> Array[Node]:
	if not _stale and _tree.get_node_count_in_group(_group) != _nodes.size():
		_stale = true
	if not _stale:
		# Untyped: a freed member read into a Node is itself an error.
		for member: Variant in _nodes:
			if not _still_in(member):
				_stale = true
				break
	if _stale:
		_stale = false
		_nodes = _tree.get_nodes_in_group(_group)
	return _nodes


## The first member in the tree's order (null: none).
func first() -> Node:
	var members := nodes()
	return members[0] if not members.is_empty() else null


func _still_in(member: Variant) -> bool:
	if not is_instance_valid(member):
		return false
	var node := member as Node
	return node.is_inside_tree() and node.is_in_group(_group)


func _on_added(node: Node) -> void:
	if node.is_in_group(_group):
		_stale = true
