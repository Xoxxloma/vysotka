## Tier 4's holograms of people (docs/levels/tier4.md §1.0), the hall's spectators and the toastmaster, drawn
## alike: a dim cold neutral white with slow bands, no grain and no white contour (those are the glitch's); a fault
## is a blink and dropped pieces. baked() turns a posed model into still meshes: MultiMesh draws no skeleton.
class_name HoloPeople
extends RefCounted

const DIR := "res://art/characters/holo_people/%s/fixed.glb"
const ANIMS := "res://art/characters/holo_people/anims/mixamo/%s.fbx"
## Cold neutral white, dim (tier4.md: saturation up to 0.05, blue over green up to 0.03).
const TINT := Color(0.6, 0.61, 0.62)
const ALPHA := 0.26
const CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_prepass_alpha, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.6, 0.61, 0.62, 1.0);
uniform float alpha = 0.26;
uniform float dropout = 0.0;
uniform float seed = 0.0;
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	// Broad slow bands running up; no grain, no rim.
	float phase = fract(world.y * 1.6 - TIME * 0.22);
	float band = 0.82 + 0.18 * smoothstep(0.0, 0.25, phase) * (1.0 - smoothstep(0.55, 0.8, phase));
	// A fault: pieces of it gone, dark rectangles, changing a few times a second.
	vec2 cell = floor(vec2((world.x + world.z) * 2.5, world.y * 4.0));
	float roll = fract(sin(dot(cell, vec2(12.9898, 78.233)) + seed + floor(TIME * 6.0) * 0.37) * 43758.5453);
	float gone = step(1.0 - dropout, roll);
	ALBEDO = tint.rgb * band;
	ALPHA = alpha * band * (1.0 - gone);
}
"""

static var _shader: Shader
static var _material: ShaderMaterial
static var _baked: Dictionary = {}
static var _seconds: Dictionary = {}
static var _thinned: Dictionary = {}
## thinned(): its grid's first cell (m of the model's file), grown this much a try,
## no bigger than this.
const THIN_CELL := 0.02
const THIN_GROW := 1.25
const THIN_CELL_MOST := 0.2


## The shared material (made once, kept: no shader compiled in a fight, engineering §11).
static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = shader()
		_material.set_shader_parameter(&"tint", TINT)
		_material.set_shader_parameter(&"alpha", ALPHA)
	return _material


static func shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	return _shader


## Model `who` (a folder of holo_people) at `seconds` of clip `clip` (anims/mixamo) as
## still meshes, one for each second, in the model's space (metres of its file), its
## lowest point on y 0; made once a game and kept. `under` holds the model while it is
## posed (a node in the tree). Empty without the files.
static func baked(who: String, clip: String, seconds: Array[float], under: Node) -> Array[ArrayMesh]:
	var key := "%s %s %s" % [who, clip, seconds]
	if _baked.has(key):
		return _baked[key]
	var out: Array[ArrayMesh] = []
	var path := DIR % who
	var clip_path := ANIMS % clip
	if not ResourceLoader.exists(path) or not ResourceLoader.exists(clip_path):
		return out
	var model := (load(path) as PackedScene).instantiate() as Node3D
	model.visible = false
	under.add_child(model)
	var skeleton := ArtModel.skeleton_of(model)
	if skeleton != null:
		var animation := MixamoClip.retarget(load(clip_path) as PackedScene, skeleton, ArtModel.to_root(skeleton, model), NodePath("."))
		for second in seconds:
			out.append(_pose(model, skeleton, animation, second))
	model.free()
	_baked[key] = out
	return out


## The pose of `clip` at `second` set on `skeleton`, its meshes baked into one.
## Skinned here, not by MeshInstance3D.bake_mesh_from_current_skeleton_pose (its skin is registered only
## a frame after it enters the tree): each vertex by its bones' poses times their binds, in the
## skeleton's space, then the model's.
static func _pose(model: Node3D, skeleton: Skeleton3D, clip: Animation, second: float) -> ArrayMesh:
	_set_pose(skeleton, clip, second)
	var to_model := ArtModel.to_root(skeleton, model)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or mesh.skin == null:
			continue
		var binds := _binds(mesh, skeleton)
		for surface in mesh.mesh.get_surface_count():
			_skin_surface(mesh.mesh.surface_get_arrays(surface), binds, to_model, points, normals, indices)
	return _on_floor(points, normals, indices)


## `skeleton` reset and set in the pose of `clip` (none: its rest) at `second`.
static func _set_pose(skeleton: Skeleton3D, clip: Animation, second: float) -> void:
	skeleton.reset_bone_poses()
	if clip != null:
		for track in clip.get_track_count():
			var bone := skeleton.find_bone(String(clip.track_get_path(track).get_concatenated_subnames()))
			if bone < 0:
				continue
			match clip.track_get_type(track):
				Animation.TYPE_ROTATION_3D:
					skeleton.set_bone_pose_rotation(bone, clip.rotation_track_interpolate(track, second))
				Animation.TYPE_POSITION_3D:
					skeleton.set_bone_pose_position(bone, clip.position_track_interpolate(track, second))
	skeleton.force_update_all_bone_transforms()


## Each bind of `mesh`'s skin as its bone stands now times its bind pose, in the skeleton's space.
static func _binds(mesh: MeshInstance3D, skeleton: Skeleton3D) -> Array[Transform3D]:
	var binds: Array[Transform3D] = []
	for bind in mesh.skin.get_bind_count():
		var bone := mesh.skin.get_bind_bone(bind)
		if bone < 0:
			bone = skeleton.find_bone(mesh.skin.get_bind_name(bind))
		binds.append(skeleton.get_bone_global_pose(maxi(bone, 0)) * mesh.skin.get_bind_pose(bind))
	return binds


## One surface's `arrays` skinned by `binds` into the model's space (`to_model`), appended to
## `points`, `normals` and `indices`.
static func _skin_surface(arrays: Array, binds: Array[Transform3D], to_model: Transform3D, points: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array) -> void:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var vertex_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var surface_indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if vertices.is_empty() or bones.is_empty():
		return
	var per := bones.size() / vertices.size()
	var base := points.size()
	for v in vertices.size():
		var at := Vector3.ZERO
		var normal := Vector3.ZERO
		for k in per:
			var weight := weights[v * per + k]
			if weight <= 0.0:
				continue
			var moved := binds[bones[v * per + k]]
			at += moved * vertices[v] * weight
			if not vertex_normals.is_empty():
				normal += moved.basis * vertex_normals[v] * weight
		points.append(to_model * at)
		normals.append((to_model.basis * normal).normalized())
	if surface_indices.is_empty():
		for v in vertices.size():
			indices.append(base + v)
	else:
		for index in surface_indices:
			indices.append(base + index)


## The mesh of `points`, `normals` and `indices`, its lowest point on the floor, its middle over its
## origin (empty without points).
static func _on_floor(points: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array) -> ArrayMesh:
	var out := ArrayMesh.new()
	if points.is_empty():
		return out
	var low := Vector3(INF, INF, INF)
	var high := Vector3(-INF, -INF, -INF)
	for point in points:
		low = low.min(point)
		high = high.max(point)
	var shift := Vector3(-(low.x + high.x) * 0.5, -low.y, -(low.z + high.z) * 0.5)
	for i in points.size():
		points[i] += shift
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


## `poses` (baked() of one model: the same vertices in the same order) thinned to at
## most `most` triangles by vertex clustering - one grid of cells laid on the first
## pose, each cell's vertices one (their middle in each pose), the triangles folded
## away dropped: the same topology in every pose, so a hall's poses swap cleanly.
## Kept per poses and `most`. The hall's spectators draw a thinned copy.
static func thinned(poses: Array[ArrayMesh], most: int) -> Array[ArrayMesh]:
	if poses.is_empty():
		return poses
	var key := [poses.map(func(mesh: ArrayMesh) -> int: return mesh.get_instance_id()), most]
	if _thinned.has(key):
		return _thinned[key]
	var first: Array = poses[0].surface_get_arrays(0)
	var points: PackedVector3Array = first[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = first[Mesh.ARRAY_INDEX]
	var cell := THIN_CELL
	var cluster := PackedInt32Array()
	var triangles := PackedInt32Array()
	while true:
		cluster = _clusters(points, cell)
		triangles = _folded(indices, cluster)
		if triangles.size() / 3 <= most or cell > THIN_CELL_MOST:
			break
		cell *= THIN_GROW
	var count := 0
	for c in cluster:
		count = maxi(count, c + 1)
	var out: Array[ArrayMesh] = []
	for pose in poses:
		var arrays: Array = pose.surface_get_arrays(0)
		var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normal: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var sums := PackedVector3Array()
		var normals := PackedVector3Array()
		var weights := PackedInt32Array()
		sums.resize(count)
		normals.resize(count)
		weights.resize(count)
		for v in at.size():
			sums[cluster[v]] += at[v]
			normals[cluster[v]] += normal[v]
			weights[cluster[v]] += 1
		for c in count:
			sums[c] /= float(maxi(weights[c], 1))
			normals[c] = normals[c].normalized()
		var thin := []
		thin.resize(Mesh.ARRAY_MAX)
		thin[Mesh.ARRAY_VERTEX] = sums
		thin[Mesh.ARRAY_NORMAL] = normals
		thin[Mesh.ARRAY_INDEX] = triangles
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, thin)
		out.append(mesh)
	_thinned[key] = out
	return out


## Each of `points`' cluster (its cell of `cell` m), numbered from 0.
static func _clusters(points: PackedVector3Array, cell: float) -> PackedInt32Array:
	var cells: Dictionary[Vector3i, int] = {}
	var out := PackedInt32Array()
	out.resize(points.size())
	for v in points.size():
		var at := Vector3i((points[v] / cell).floor())
		if not cells.has(at):
			cells[at] = cells.size()
		out[v] = cells[at]
	return out


## `indices`' triangles in clusters, the folded ones (two corners one) and the twice
## laid ones dropped.
static func _folded(indices: PackedInt32Array, cluster: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	var seen: Dictionary[Vector3i, bool] = {}
	for t in range(0, indices.size() - 2, 3):
		var a := cluster[indices[t]]
		var b := cluster[indices[t + 1]]
		var c := cluster[indices[t + 2]]
		if a == b or b == c or a == c:
			continue
		var sorted := [a, b, c]
		sorted.sort()
		var key := Vector3i(sorted[0], sorted[1], sorted[2])
		if seen.has(key):
			continue
		seen[key] = true
		out.append_array([a, b, c])
	return out


## The second of clip `clip` its two hands are furthest apart (`apart`) or nearest, on
## model `who`'s skeleton; 0 without the files.
static func hands_second(who: String, clip: String, apart: bool, under: Node) -> float:
	var key := "%s %s %s" % [who, clip, apart]
	if not _seconds.has(key):
		_seconds[key] = _hands_second(who, clip, apart, under)
	return _seconds[key]


static func _hands_second(who: String, clip: String, apart: bool, under: Node) -> float:
	var path := DIR % who
	var clip_path := ANIMS % clip
	if not ResourceLoader.exists(path) or not ResourceLoader.exists(clip_path):
		return 0.0
	var model := (load(path) as PackedScene).instantiate() as Node3D
	model.visible = false
	under.add_child(model)
	var skeleton := ArtModel.skeleton_of(model)
	var best := 0.0
	if skeleton != null:
		var animation := MixamoClip.retarget(load(clip_path) as PackedScene, skeleton, ArtModel.to_root(skeleton, model), NodePath("."))
		var left := skeleton.find_bone(MixamoClip.BONE_PREFIX + "LeftHand")
		var right := skeleton.find_bone(MixamoClip.BONE_PREFIX + "RightHand")
		var score := -INF
		var steps := maxi(int(animation.length * 30.0), 1)
		for step in steps + 1:
			var time := animation.length * step / steps
			var poses := MixamoClip.pose_at(animation, skeleton, time)
			var gap := ((poses[left] as Transform3D).origin - (poses[right] as Transform3D).origin).length()
			var value := gap if apart else -gap
			if value > score:
				score = value
				best = time
	model.free()
	return best
