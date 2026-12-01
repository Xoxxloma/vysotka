## Models of the art folder (`assets/` of the repository) loaded while the game
## runs, with GLTFDocument: no copies under res://, nothing for the importer, one
## source of truth. A file that is not there, or is only a Git LFS pointer, is
## no model: null and a warning, never an error.
##
## Nothing is ever written into `assets/`: it is the source of truth under Git
## LFS, only the asset skill writes there. GLTFDocument by itself extracts the
## embedded images next to the file; here they stay in memory.
extends RefCounted

const GLB_MAGIC := "glTF"


## The folder of the repository: one level above the Godot project.
static func repo_root() -> String:
	return ProjectSettings.globalize_path("res://").path_join("..").simplify_path()


## `relative` (like "assets/characters/hero/fixed.glb") in the repository.
static func asset_path(relative: String) -> String:
	return repo_root().path_join(relative)


## True when `path` is a binary glTF: not missing, not a Git LFS pointer.
static func is_glb(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 12:
		return false
	return file.get_buffer(4).get_string_from_ascii() == GLB_MAGIC


## The scene of the GLB at `path`, or null with a warning.
static func load_glb(path: String) -> Node3D:
	if not is_glb(path):
		push_warning("art test: no model at %s (missing, or a Git LFS pointer: run `git lfs pull`)" % path)
		return null
	var document := GLTFDocument.new()
	var state := new_state()
	var error := document.append_from_file(path, state)
	if error != OK:
		push_warning("art test: cannot read %s (%s)" % [path, error_string(error)])
		return null
	return document.generate_scene(state) as Node3D


## A picture of the art folder (PNG) as a texture with mipmaps, read now;
## null with a warning when it is not there (or is a Git LFS pointer).
static func load_texture(path: String) -> Texture2D:
	if not FileAccess.file_exists(path):
		push_warning("art test: no picture at %s" % path)
		return null
	var image := Image.load_from_file(path)
	if image == null or image.is_empty():
		push_warning("art test: cannot read the picture %s (a Git LFS pointer? run `git lfs pull`)" % path)
		return null
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## The state a GLB is read into: its textures stay in memory. The default
## extracts them as <name>_Image_N.png beside the GLB (a window run does).
static func new_state() -> GLTFState:
	var state := GLTFState.new()
	state.handle_binary_image = GLTFState.HANDLE_BINARY_EMBED_AS_UNCOMPRESSED
	return state


## Triangles of every mesh under `root` (the node itself included).
static func triangle_count(root: Node) -> int:
	var total := 0
	var meshes: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		meshes.append(root)
	for node in meshes:
		var mesh := (node as MeshInstance3D).mesh
		if mesh == null:
			continue
		for surface in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface)
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if indices.size() > 0:
				total += int(indices.size() / 3.0)
			else:
				total += int((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3.0)
	return total


## The box of every mesh under `root` as it is drawn, in the space of `root`
## (the rest pose of a skinned model). A skinned mesh is drawn through its
## bones: its vertices go through bone rest x bind pose, the same matrix for
## every bone of a mesh bound in its rest pose, so one bind is enough. Under an
## armature turned upright (a GLB made Z-up, like the creep's) the box of the
## mesh alone lies on its side.
static func bounds(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		var piece := to_root(mesh_instance, root) * skin_offset(mesh_instance) * mesh_instance.mesh.get_aabb()
		box = piece if first else box.merge(piece)
		first = false
	return box


## Where the skin takes the vertices of `mesh_instance` from its own space:
## bone rest x bind pose; identity for a mesh without a skin.
static func skin_offset(mesh_instance: MeshInstance3D) -> Transform3D:
	var skin := mesh_instance.skin
	if skin == null or skin.get_bind_count() == 0:
		return Transform3D.IDENTITY
	var skeleton := mesh_instance.get_node_or_null(mesh_instance.skeleton) as Skeleton3D
	if skeleton == null:
		return Transform3D.IDENTITY
	var bone := skin.get_bind_bone(0)
	if bone < 0:
		bone = skeleton.find_bone(skin.get_bind_name(0))
	if bone < 0:
		return Transform3D.IDENTITY
	return skeleton.get_bone_global_rest(bone) * skin.get_bind_pose(0)


## The transform from `node` to `root` (root's own left out).
static func to_root(node: Node3D, root: Node3D) -> Transform3D:
	var out := Transform3D.IDENTITY
	var walker: Node = node
	while walker != root and walker is Node3D:
		out = (walker as Node3D).transform * out
		walker = walker.get_parent()
	return out
