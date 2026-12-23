## A group's members for one that walks them every frame (engineering §11.2: no search of the tree in a tick).
## The group is read from the tree once and again only after it changed: a node entering the tree in the group, a
## member leaving the tree or the group, the group's count other than the list's (a node joining in the tree: in
## its _ready or later). So the same nodes in the same order (the tree's) as
## SceneTree.get_nodes_in_group at that moment. Not seen: a member moved among its siblings (move_child) - the
## old order till the next re-read.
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
	tree.node_removed.connect(_on_removed)


## The members now, in the tree's order (the list itself: read, not changed).
func nodes() -> Array[Node]:
	# The group's count is the tree's own number (no search): one joined in the tree changes it.
	if not _stale and _tree.get_node_count_in_group(_group) != _nodes.size():
		_stale = true
	if not _stale:
		for node: Node in _nodes:
			if not node.is_in_group(_group):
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


func _on_added(node: Node) -> void:
	if node.is_in_group(_group):
		_stale = true


# A node leaving the tree is still in its groups here.
func _on_removed(node: Node) -> void:
	if not _stale and node.is_in_group(_group):
		_stale = true
