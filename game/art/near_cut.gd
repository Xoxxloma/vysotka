## What stands in a room's near wall, cut as low as that wall is drawn (ArenaFrame.NEAR_WALL_VISUAL_HEIGHT): the camera
## looks at its back, whole it would hide the floor behind it. Its foot stays - a threshold, the jambs', the leaves' -
## with a slab of cut masonry on it. No class_name: preload it.
extends RefCounted

const NAME := "NearCut"
## Two heights nearer than this are one.
const EPS := 0.0001


## Cuts the meshes under `parts` (nodes of `root`) at `high` over `root`'s floor.
static func cut(root: Node3D, parts: Array[NodePath], high: float) -> void:
	var section := PackedVector3Array()
	for path in parts:
		var part := root.get_node_or_null(path) as Node3D
		if part == null:
			continue
		var meshes: Array[Node] = [part]
		meshes.append_array(part.find_children("*", "MeshInstance3D", true, false))
		for node in meshes:
			var shown := node as MeshInstance3D
			if shown != null and shown.mesh != null:
				_cut_mesh(shown, _to_root(shown, root), high, section)
	if section.is_empty():
		return
	var box := AABB(section[0], Vector3.ZERO)
	for point in section:
		box = box.expand(point)
	var slab := BoxMesh.new()
	slab.size = Vector3(box.size.x, RoomKit.CUT_HEIGHT, box.size.z)
	var masonry := StandardMaterial3D.new()
	masonry.albedo_color = RoomKit.ENTRY_FRAME
	masonry.roughness = 0.9
	slab.material = masonry
	var cap := MeshInstance3D.new()
	cap.name = NAME
	cap.mesh = slab
	cap.position = Vector3(box.get_center().x, high + RoomKit.CUT_HEIGHT * 0.5, box.get_center().z)
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(cap)


static func _to_root(node: Node3D, root: Node3D) -> Transform3D:
	var out := node.transform
	var above := node.get_parent() as Node3D
	while above != null and above != root:
		out = above.transform * out
		above = above.get_parent() as Node3D
	return out


## `shown`'s mesh without what is over `high` (`to_root`: its place), its surfaces' materials as they were; the points
## of its cut edges join `section`. All of it over the cut: not shown.
static func _cut_mesh(shown: MeshInstance3D, to_root: Transform3D, high: float, section: PackedVector3Array) -> void:
	var source := shown.mesh
	var box := to_root * source.get_aabb()
	if box.end.y <= high + EPS:
		return
	var worn: Array[Material] = []
	var out := ArrayMesh.new()
	for surface in source.get_surface_count():
		var arrays := _cut_surface(source.surface_get_arrays(surface), to_root, high, section)
		if arrays.is_empty():
			continue
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(worn.size(), source.surface_get_material(surface))
		worn.append(shown.get_surface_override_material(surface))
	if worn.is_empty():
		shown.visible = false
		return
	shown.mesh = out
	for surface in worn.size():
		shown.set_surface_override_material(surface, worn[surface])


## The surface `arrays` under the cut, its triangles across it cut along it; [] with none of it there.
static func _cut_surface(arrays: Array, to_root: Transform3D, high: float, section: PackedVector3Array) -> Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var corners := PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] == null:
		corners = PackedInt32Array(range(points.size()))
	else:
		corners = arrays[Mesh.ARRAY_INDEX]
	var over := PackedFloat32Array()
	for point in points:
		over.append((to_root * point).y - high)
	# The corners left: each a share of the way from one point to another ([from, to, share]; a point itself: share 0).
	var kept: Array[Vector3] = []
	for first in range(0, corners.size(), 3):
		var ring: Array[Vector3] = []
		for k in 3:
			var a := corners[first + k]
			var b := corners[first + (k + 1) % 3]
			if over[a] <= EPS:
				ring.append(Vector3(a, a, 0.0))
			if (over[a] <= EPS) != (over[b] <= EPS):
				ring.append(Vector3(a, b, over[a] / (over[a] - over[b])))
				section.append(to_root * points[a].lerp(points[b], ring[-1].z))
		for k in range(1, ring.size() - 1):
			kept.append_array([ring[0], ring[k], ring[k + 1]] as Array[Vector3])
	if kept.is_empty():
		return []
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = _between(points, kept)
	if arrays[Mesh.ARRAY_NORMAL] != null:
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		out[Mesh.ARRAY_NORMAL] = _between(normals, kept)
	if arrays[Mesh.ARRAY_TEX_UV] != null:
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var laid := PackedVector2Array()
		for corner in kept:
			laid.append(uvs[int(corner.x)].lerp(uvs[int(corner.y)], corner.z))
		out[Mesh.ARRAY_TEX_UV] = laid
	if arrays[Mesh.ARRAY_TANGENT] != null:
		var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
		var along := PackedFloat32Array()
		for corner in kept:
			along.append_array(tangents.slice(int(corner.x) * 4, int(corner.x) * 4 + 4))
		out[Mesh.ARRAY_TANGENT] = along
	return out


static func _between(values: PackedVector3Array, corners: Array[Vector3]) -> PackedVector3Array:
	var out := PackedVector3Array()
	for corner in corners:
		out.append(values[int(corner.x)].lerp(values[int(corner.y)], corner.z))
	return out
