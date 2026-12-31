## Engineering §11.2: a reader keeps a holder's descendants of one class in a DescendantList, which answers the same
## nodes in the same order as holder.find_children at that moment: those there at first, those coming later (deep,
## before others in the tree's order), moved under it, gone, freed, the holder coming into the tree with new ones.
extends TestCase


func _same(list: DescendantList, holder: Node, label: String) -> void:
	check_eq(list.nodes(), holder.find_children("*", "MeshInstance3D", true, false), label)


func _mesh(label: String) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	return mesh


func test_the_same_descendants_in_the_same_order_as_find_children() -> bool:
	var holder := add_node(Node3D.new()) as Node3D
	var arm := Node3D.new()
	holder.add_child(arm)
	arm.add_child(_mesh("A"))
	var list := DescendantList.new(holder, MeshInstance3D)
	_same(list, holder, "the one there at first")
	holder.add_child(_mesh("B"))
	_same(list, holder, "one come later")
	var deep := _mesh("Deep")
	arm.add_child(deep)
	_same(list, holder, "one come deep, before B in the tree's order")
	check_eq(list.nodes().size(), 3, "control: three")
	var other := add_node(Node3D.new()) as Node3D
	other.add_child(_mesh("Elsewhere"))
	_same(list, holder, "one under another node is not its")
	deep.reparent(other)
	_same(list, holder, "one moved away")
	deep.reparent(holder)
	_same(list, holder, "and back, last")
	holder.get_child(1).queue_free()
	await frames(1)
	_same(list, holder, "one freed")
	arm.add_child(Node3D.new())
	_same(list, holder, "a node of another class is not one")
	check(list.first() == holder.find_children("*", "MeshInstance3D", true, false)[0], "the first the tree's first")
	return true


func test_a_holder_coming_into_the_tree_with_new_ones() -> bool:
	var holder := Node3D.new()
	var list := DescendantList.new(holder, MeshInstance3D)
	holder.add_child(_mesh("Built"))
	add_node(holder)
	_same(list, holder, "made under it out of the tree: seen once it comes in")
	return true


## Gone and come between two reads: one freed as another comes, one moved away and back - those alive, in the
## tree's order.
func test_changes_between_two_reads() -> bool:
	var holder := add_node(Node3D.new()) as Node3D
	var a := _mesh("A")
	var b := _mesh("B")
	var c := _mesh("C")
	holder.add_child(a)
	holder.add_child(b)
	holder.add_child(c)
	var list := DescendantList.new(holder, MeshInstance3D)
	_same(list, holder, "three")
	b.free()
	holder.add_child(_mesh("D"))
	_same(list, holder, "one freed as another came: the same count, not the freed one")
	var other := add_node(Node3D.new()) as Node3D
	a.reparent(other)
	a.reparent(holder)
	_same(list, holder, "one moved away and back with no read between: last, as in the tree")
	return true
