## The workshops' stencils (T2Materials.stencil) after game-developer2's room
## bench: a TextMesh laid out its letters anew each time (the lathe hall's
## dozen numbers ~240 ms of every entry's build). A stencil is one shared
## TextMesh a letter now, made once a run; its root, named «Stencil», draws
## nothing and keeps the text.
extends TestCase


func test_a_mesh_a_letter_shared_and_centred() -> bool:
	var first := T2Materials.stencil("Т-047", 0.22)
	var second := T2Materials.stencil("Т-147", 0.22)
	add_node(first)
	add_node(second)
	await frames(1)
	check(first.mesh == null and String(first.name) == "Stencil", "the root draws nothing, named as before")
	check_eq(String(first.get_meta(&"text", "")), "Т-047", "its text kept")
	var letters := first.get_children().filter(func(node: Node) -> bool: return node is MeshInstance3D)
	check_eq(letters.size(), 5, "a mesh a letter")
	var other := second.get_children().filter(func(node: Node) -> bool: return node is MeshInstance3D)
	check((letters[0] as MeshInstance3D).mesh == (other[0] as MeshInstance3D).mesh, "the same letter one mesh, made once")
	check((letters[3] as MeshInstance3D).mesh == (other[3] as MeshInstance3D).mesh, "«4» shared too")
	check((letters[0] as Node3D).position.x < 0.0 and (letters[4] as Node3D).position.x > 0.0, "centred on its root")
	for i in range(1, letters.size()):
		check((letters[i] as Node3D).position.x > (letters[i - 1] as Node3D).position.x, "in order, left to right")
	var spaced := T2Materials.stencil("ЦЕХ № 3", 0.4)
	add_node(spaced)
	check_eq(spaced.get_children().size(), 5, "no mesh for a space: Ц Е Х № 3")
	return true
