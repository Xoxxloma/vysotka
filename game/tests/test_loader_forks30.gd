## Task 30.4 (the author: «очень странные растягивающиеся руки у тяжёлого крипа
## на втором уровне - будто текстура ломается»): the loader's forks are bones of
## their own (LeftFork / RightFork) that ForkHold slides out along the thrust's
## strip (up to ~4 m) and turns over its head in the lift's toss; Meshy had laid
## 269 triangles between each fork and the hand or forearm gripping it, and those
## stretched from its hands to its forks (dev2's frames: .logs/game-developer2/
## t30/arms). tools/models/rig/loader_glue.py cut them: no triangle of its skin
## joins a vertex its fork leads to one another bone leads.
extends TestCase


func _model_required(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	return not file.get_buffer(24).get_string_from_ascii().begins_with("version https://git-lfs")


func test_no_skin_joins_a_fork_to_its_arm() -> bool:
	var path := ArtModel.character_path(&"loader")
	var scene := load(path) as PackedScene if ResourceLoader.exists(path) else null
	if scene == null:
		check(not _model_required(path), "its model loads: %s" % path)
		return true
	var model := scene.instantiate() as Node3D
	add_node(model)
	var forks := 0
	var glue := 0
	var triangles := 0
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.skin == null or mesh_instance.mesh == null:
			continue
		var skin := mesh_instance.skin
		var skeleton := mesh_instance.get_node_or_null(mesh_instance.skeleton) as Skeleton3D
		for surface in mesh_instance.mesh.get_surface_count():
			var arrays := mesh_instance.mesh.surface_get_arrays(surface)
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			if bones.is_empty() or indices.is_empty():
				continue
			var per := bones.size() / (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			var on_fork := PackedByteArray()
			on_fork.resize(bones.size() / per)
			for vertex in on_fork.size():
				var best := 0
				for k in per:
					if weights[vertex * per + k] > weights[vertex * per + best]:
						best = k
				var bind := bones[vertex * per + best]
				var name := String(skin.get_bind_name(bind))
				if name.is_empty() and skeleton != null:
					name = skeleton.get_bone_name(skin.get_bind_bone(bind))
				on_fork[vertex] = 1 if name.ends_with("Fork") else 0
				forks += on_fork[vertex]
			for t in range(0, indices.size(), 3):
				triangles += 1
				var count := on_fork[indices[t]] + on_fork[indices[t + 1]] + on_fork[indices[t + 2]]
				if count > 0 and count < 3:
					glue += 1
	check(forks > 500, "control: its forks' vertices on their bones (%d)" % forks)
	check(triangles > 5000, "control: its skin's triangles (%d)" % triangles)
	check_eq(glue, 0, "no triangle joins a fork to a hand or forearm (they stretched when the fork slid out)")
	return true
