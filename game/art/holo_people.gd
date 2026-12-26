## Tier 4's holograms of people (docs/levels/tier4.md §1.0), the hall's spectators and the toastmaster, drawn
## alike: each in his own picture turned one cold neutral white - dark clothes, a light face and hands - with a soft
## edge and slow lines, no grain and no white contour (those are the glitch's); a fault is a blink and dropped pieces.
## baked() turns a posed model into still meshes: MultiMesh draws no skeleton.
class_name HoloPeople
extends RefCounted

const DIR := "res://art/characters/holo_people/%s/fixed.glb"
const ANIMS := "res://art/characters/holo_people/anims/mixamo/%s.fbx"
const SHADER := preload("res://art/holo_people.gdshader")
## Cold neutral white (tier4.md: saturation up to 0.05, blue over green up to 0.03).
const TINT := Color(0.94, 0.95, 0.955)
## How bright a hologram's clothes and skin are, of the tint: the face is what the eye finds.
const CLOTH := 0.24
const SKIN := 0.86
## The light of a thing in the hands, of the tint.
const THING := 0.72
## What a seated one holds: nothing, opera glasses at the eyes, the evening's programme.
enum Held { NONE, GLASSES, PROGRAMME }
## The glasses' two barrels (m) this far either side of the middle and before the eyes; the wrist of the hand that
## holds them from there (to his right, down, back).
const BARREL := Vector3(0.05, 0.05, 0.1)
const BARREL_ASIDE := 0.034
const BARREL_OUT := 0.07
const GLASSES_WRIST := Vector3(-0.08, -0.1, -0.02)
## The eyes over the head's bone, of the way to its top; before it (m).
const EYES_UP := 0.45
const EYES_OUT := 0.1
## The programme's card (m), its lean back to the reader, how far past the wrist.
const CARD := Vector3(0.17, 0.012, 0.24)
const CARD_LEAN := 0.7
const CARD_PAST_WRIST := 0.12
## A mark in u past any picture's: the point is a thing's, its light in v (holo_people.gdshader).
const THING_U := 2.0
## The levels of detail's angles (ImporterMesh.generate_lods).
const LOD_MERGE := 60.0
const LOD_SPLIT := 25.0

static var _materials: Dictionary[String, ShaderMaterial] = {}
static var _baked: Dictionary[String, Array] = {}
static var _seconds: Dictionary = {}


## A pose to bake: `clip` (anims/mixamo) at `second`, `held` in the hands.
class Take:
	var clip: String
	var second: float
	var held: Held

	func _init(p_clip: String, p_second: float, p_held: Held = Held.NONE) -> void:
		clip = p_clip
		second = p_second
		held = p_held


## A pose baked: its still mesh and where its neck is in it (the head turns round it).
class Pose:
	var mesh: ArrayMesh
	var neck: Vector3


## The points of a mesh as they are gathered.
class Points:
	var at := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	func arrays() -> Array:
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = at
		out[Mesh.ARRAY_NORMAL] = normals
		out[Mesh.ARRAY_TEX_UV] = uvs
		out[Mesh.ARRAY_INDEX] = indices
		return out

	## A box of `size` at `transform`, a thing's.
	func add_box(size: Vector3, transform: Transform3D) -> void:
		var box := BoxMesh.new()
		box.size = size
		var from := at.size()
		var made := box.get_mesh_arrays()
		var made_normals: PackedVector3Array = made[Mesh.ARRAY_NORMAL]
		at.append_array(transform * (made[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		for normal in made_normals:
			normals.append(transform.basis * normal)
			uvs.append(Vector2(THING_U, THING))
		for index in made[Mesh.ARRAY_INDEX] as PackedInt32Array:
			indices.append(from + index)


## The holograms' material of model `who` in his own picture (made once, kept: no shader compiled in a fight,
## engineering §11); `who` "" - a thing's of light, no picture.
static func material(who: String) -> ShaderMaterial:
	if not _materials.has(who):
		var made := ShaderMaterial.new()
		made.shader = SHADER
		made.set_shader_parameter(&"tint", TINT)
		made.set_shader_parameter(&"cloth", CLOTH if who != "" else THING)
		made.set_shader_parameter(&"skin", SKIN if who != "" else THING)
		made.set_shader_parameter(&"picture", _picture(who))
		_materials[who] = made
	return _materials[who]


## The material of a seated `who`: he stirs by himself, his head round `neck` (Pose).
static func seated(who: String, neck: Vector3) -> ShaderMaterial:
	var key := who + " seated"
	if not _materials.has(key):
		var made := material(who).duplicate() as ShaderMaterial
		made.set_shader_parameter(&"living", 1.0)
		made.set_shader_parameter(&"neck", neck)
		_materials[key] = made
	return _materials[key]


## The picture of model `who`; null without its file.
static func _picture(who: String) -> Texture2D:
	var path := DIR % who
	if who == "" or not ResourceLoader.exists(path):
		return null
	var model := (load(path) as PackedScene).instantiate()
	var out: Texture2D = null
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var worn := node.get_active_material(0) as BaseMaterial3D
		if worn != null and worn.albedo_texture != null:
			out = worn.albedo_texture
	model.free()
	return out


## Model `who` (a folder of holo_people) in `takes`, one still mesh each, in the model's space (metres of its file),
## its lowest point on y 0, thinned to `most` triangles; made once a game for `who` and kept. `under` holds the
## model while it is posed (a node in the tree). Empty without the files.
static func baked(who: String, takes: Array[Take], most: int, under: Node) -> Array[Pose]:
	var key := "%s %d %s" % [who, most, takes.map(func(take: Take) -> String: return "%s:%.2f:%d" % [take.clip, take.second, take.held])]
	if _baked.has(key):
		return _baked[key]
	var out: Array[Pose] = []
	var path := DIR % who
	if not ResourceLoader.exists(path) or takes.any(func(take: Take) -> bool: return not ResourceLoader.exists(ANIMS % take.clip)):
		return out
	var model := (load(path) as PackedScene).instantiate() as Node3D
	model.visible = false
	under.add_child(model)
	var skeleton := ArtModel.skeleton_of(model)
	if skeleton != null:
		var clips: Dictionary[String, Animation] = {}
		# The same triangles in every pose: a hall's poses swap cleanly.
		var triangles := PackedInt32Array()
		for take in takes:
			if not clips.has(take.clip):
				clips[take.clip] = MixamoClip.retarget(load(ANIMS % take.clip) as PackedScene, skeleton, ArtModel.to_root(skeleton, model), NodePath("."))
			var points := _posed(model, skeleton, clips[take.clip], take)
			if triangles.is_empty():
				triangles = _thinned(points, most)
			points.indices = triangles.duplicate()
			out.append(_pose(model, skeleton, points, take.held))
	model.free()
	_baked[key] = out
	return out


## The points of `model` in `take` of `clip`. Skinned here, not by MeshInstance3D.bake_mesh_from_current_skeleton_pose
## (its skin is registered only a frame after it enters the tree): each vertex by its bones' poses times their binds,
## in the skeleton's space, then the model's.
static func _posed(model: Node3D, skeleton: Skeleton3D, clip: Animation, take: Take) -> Points:
	_set_pose(skeleton, clip, take.second)
	var to_model := ArtModel.to_root(skeleton, model)
	if take.held == Held.GLASSES:
		_reach(skeleton, to_model, _glasses(skeleton, to_model) + GLASSES_WRIST)
	var points := Points.new()
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or mesh.skin == null:
			continue
		var binds := _binds(mesh, skeleton)
		for surface in mesh.mesh.get_surface_count():
			_skin_surface(mesh.mesh.surface_get_arrays(surface), binds, to_model, points)
	return points


## `points` with what is `held` in the hands made a mesh: its lowest point on the floor, its middle over its origin.
static func _pose(model: Node3D, skeleton: Skeleton3D, points: Points, held: Held) -> Pose:
	var out := Pose.new()
	out.mesh = ArrayMesh.new()
	if points.at.is_empty():
		return out
	var low := Vector3(INF, INF, INF)
	var high := Vector3(-INF, -INF, -INF)
	for point in points.at:
		low = low.min(point)
		high = high.max(point)
	var shift := Vector3(-(low.x + high.x) * 0.5, -low.y, -(low.z + high.z) * 0.5)
	var to_model := ArtModel.to_root(skeleton, model)
	match held:
		Held.GLASSES:
			var eyes := _glasses(skeleton, to_model)
			for side: float in [-1.0, 1.0]:
				points.add_box(BARREL, Transform3D(Basis.IDENTITY, eyes + Vector3(BARREL_ASIDE * side, 0.0, 0.0)))
		Held.PROGRAMME:
			var wrist := _bone_at(skeleton, to_model, "RightHand")
			var along := (wrist - _bone_at(skeleton, to_model, "RightForeArm")).normalized()
			points.add_box(CARD, Transform3D(Basis(Vector3.RIGHT, CARD_LEAN), wrist + along * CARD_PAST_WRIST + Vector3(0.0, CARD.z * 0.5 * sin(CARD_LEAN), 0.0)))
	for i in points.at.size():
		points.at[i] += shift
	out.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, points.arrays())
	out.neck = _bone_at(skeleton, to_model, "Neck") + shift
	return out


## Bone `bone` of `skeleton` as it stands now, in the model's space.
static func _bone_at(skeleton: Skeleton3D, to_model: Transform3D, bone: String) -> Vector3:
	var index := skeleton.find_bone(MixamoClip.BONE_PREFIX + bone)
	return to_model * skeleton.get_bone_global_pose(index).origin if index >= 0 else Vector3.ZERO


## The middle of the opera glasses at the eyes as the head stands now, in the model's space.
static func _glasses(skeleton: Skeleton3D, to_model: Transform3D) -> Vector3:
	var head := _bone_at(skeleton, to_model, "Head")
	var top := _bone_at(skeleton, to_model, "HeadTop_End")
	return head.lerp(top, EYES_UP) + Vector3(0.0, 0.0, EYES_OUT + BARREL_OUT)


## The right hand's wrist brought to `target` (the model's space), the elbow down and out: two bones, no clip has it.
static func _reach(skeleton: Skeleton3D, to_model: Transform3D, target: Vector3) -> void:
	var upper := skeleton.find_bone(MixamoClip.BONE_PREFIX + "RightArm")
	var fore := skeleton.find_bone(MixamoClip.BONE_PREFIX + "RightForeArm")
	var hand := skeleton.find_bone(MixamoClip.BONE_PREFIX + "RightHand")
	if upper < 0 or fore < 0 or hand < 0:
		return
	var from_model := to_model.affine_inverse()
	var shoulder := skeleton.get_bone_global_pose(upper).origin
	var elbow := skeleton.get_bone_global_pose(fore).origin
	var wrist := skeleton.get_bone_global_pose(hand).origin
	var long := shoulder.distance_to(elbow)
	var short := elbow.distance_to(wrist)
	var way := from_model * target - shoulder
	var reach := clampf(way.length(), absf(long - short) * 1.05, (long + short) * 0.98)
	way = way.normalized()
	var down := (from_model.basis * Vector3(-0.5, -1.0, 0.1)).normalized()
	down = (down - way * down.dot(way)).normalized()
	var near := (long * long - short * short + reach * reach) / (2.0 * reach)
	var bent := shoulder + way * near + down * sqrt(maxf(long * long - near * near, 0.0))
	_swing(skeleton, upper, elbow - shoulder, bent - shoulder)
	wrist = skeleton.get_bone_global_pose(hand).origin
	elbow = skeleton.get_bone_global_pose(fore).origin
	_swing(skeleton, fore, wrist - elbow, shoulder + way * reach - elbow)


## `bone` turned about its own joint so that `from` points along `to` (the skeleton's space).
static func _swing(skeleton: Skeleton3D, bone: int, from: Vector3, to: Vector3) -> void:
	var pose := skeleton.get_bone_global_pose(bone)
	pose.basis = Basis(Quaternion(from.normalized(), to.normalized())) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)
	skeleton.force_update_all_bone_transforms()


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


## One surface's `arrays` skinned by `binds` into the model's space (`to_model`), appended to `points`.
static func _skin_surface(arrays: Array, binds: Array[Transform3D], to_model: Transform3D, points: Points) -> void:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var vertex_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var surface_indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if vertices.is_empty() or bones.is_empty():
		return
	var per := bones.size() / vertices.size()
	var base := points.at.size()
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
		points.at.append(to_model * at)
		points.normals.append((to_model.basis * normal).normalized())
		points.uvs.append(uvs[v] if v < uvs.size() else Vector2.ZERO)
	if surface_indices.is_empty():
		for v in vertices.size():
			points.indices.append(base + v)
	else:
		for index in surface_indices:
			points.indices.append(base + index)


## The triangles of `points` thinned to at most `most` (the engine's own levels of detail: the picture and the edges
## stay); the thinnest there is when none is that thin.
static func _thinned(points: Points, most: int) -> PackedInt32Array:
	var out := points.indices
	if out.size() / 3 <= most:
		return out
	var levels := ImporterMesh.new()
	levels.add_surface(Mesh.PRIMITIVE_TRIANGLES, points.arrays())
	levels.generate_lods(LOD_MERGE, LOD_SPLIT, [])
	for level in levels.get_surface_lod_count(0):
		out = levels.get_surface_lod_indices(0, level)
		if out.size() / 3 <= most:
			break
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
