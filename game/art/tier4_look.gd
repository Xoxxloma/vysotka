## Task 105.2: the look of tier 4's enemies («Дворец»: Кордебалет, Балерина, Скрипач,
## Трубач, Рояль, певица «Колокола») on their Meshy models (assets/characters/<name>,
## Meshy's rig with Mixamo names through fix_meshy_rig.py; the game's copy in
## art/characters/<name>/fixed.glb). No behaviour here - the enemy's script (another
## slice) calls the look's attack as on tier 3's (windup, strike, attack, stop_attack);
## a stun, a hold, a throw, a hit's flash and the death come from Enemy and
## CharacterVisual (the toon, the red line round the silhouette, the spot).
##
## Its clips are Mixamo's from the author's account (X Bot, no skin, 30 fps), in
## art/characters/<name>/anims/mixamo/: its run, its attack, an idle of its own when it
## has one (ANIMS); the rest the hero's as on tier 3 (a hurt, thrown, held, a death).
## Unlike tier 3's its arms swing in the run and the idle (it holds nothing of its own
## model's); a thing of Godot's in a hand (the violinist's) rides its bone.
## No class_name below this one: each enemy's look is a file (preload or a scene's script).
class_name Tier4Look
extends Tier3Look

const ANIMS := "res://art/characters/%s/anims/mixamo/%s.fbx"
## The dull red of its iron (the art bible: red is the enemies' eyes and iron), lit.
const IRON_RED := Color(0.75, 0.04, 0.03)


func _holds_things() -> bool:
	return false


## The path of its own Mixamo clip `clip` (ANIMS).
func _own_anim(clip: String) -> String:
	return ANIMS % [model_name, clip]


## Its own idle's clip name (ANIMS); empty: the hero's breathing.
func _idle_clip() -> String:
	return ""


func _clip_path(part: String) -> String:
	if part == IDLE and not _idle_clip().is_empty():
		return _own_anim(_idle_clip())
	return super._clip_path(part)


## The blow lands where its hands are furthest out in front (a swing, a lunge).
func _hit_at(clip: Animation) -> float:
	return MixamoClip.impact_of(clip, skeleton) if clip != null else 0.0


# --- things on its bones -------------------------------------------------------

## A node riding bone `bone_name` (Mixamo's short name), placed at `in_model` (a
## transform in the model's own space at its rest pose - the model's metres before
## the look's scale, +Z its front); its children drawn in metres. Null without the bone.
func ride_bone(bone_name: String, in_model: Transform3D, node_name: String) -> Node3D:
	if skeleton == null:
		return null
	var bone := skeleton.find_bone(MixamoClip.BONE_PREFIX + bone_name)
	if bone < 0:
		return null
	var attachment := BoneAttachment3D.new()
	attachment.name = node_name + "Bone"
	attachment.bone_idx = bone
	skeleton.add_child(attachment)
	# Its children in metres: the model is drawn `model_scale` times its file.
	var placed := Transform3D(in_model.basis.scaled(Vector3.ONE / maxf(model_scale, 0.0001)), in_model.origin)
	var to_model := ArtModel.to_root(skeleton, model)
	var held := Node3D.new()
	held.name = node_name
	held.transform = skeleton.get_bone_global_rest(bone).affine_inverse() * to_model.affine_inverse() * placed
	attachment.add_child(held)
	return held


## The point of bone `bone_name` at the rest pose, in the model's space (ZERO without it).
func bone_rest_in_model(bone_name: String) -> Vector3:
	if skeleton == null:
		return Vector3.ZERO
	var bone := skeleton.find_bone(MixamoClip.BONE_PREFIX + bone_name)
	if bone < 0:
		return Vector3.ZERO
	return ArtModel.to_root(skeleton, model) * skeleton.get_bone_global_rest(bone).origin


## The model's own extent (its file's metres) along z at `height` (model space) within
## `half_width` of its middle: [the back's z, the front's z] - where a thing on the back
## or the chest touches its body. [0, 0] without a mesh there.
func body_depth_at(height: float, half_width: float = 0.08, band: float = 0.06) -> Vector2:
	var back := INF
	var front := -INF
	for mesh in body_meshes():
		if mesh.mesh == null:
			continue
		var to_model := ArtModel.to_root(mesh, model)
		for surface in mesh.mesh.get_surface_count():
			var points: PackedVector3Array = mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for point in points:
				var at := to_model * point
				if absf(at.y - height) < band and absf(at.x) < half_width:
					back = minf(back, at.z)
					front = maxf(front, at.z)
	return Vector2(back, front) if back < INF else Vector2.ZERO


## A plain material for its things (no signal unless it is its red iron).
static func paint(colour: Color, glow: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.7
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = colour
		material.emission_energy_multiplier = glow
	return material


## A box of `size` at `at` under `parent`, in `material`.
static func box(parent: Node3D, size: Vector3, at: Vector3, material: Material, name: String = "") -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var part := MeshInstance3D.new()
	if not name.is_empty():
		part.name = name
	part.mesh = mesh
	part.material_override = material
	part.position = at
	parent.add_child(part)
	return part


## Things put on its model after it was styled (on its bones, under the model): on
## the characters' layer, culled with the body, styled as the body is (the toon, the
## red line), each seen through a column as the body (SeeThrough). Its glowing parts
## go on after this (a picture, a lit string): the toon would grey them.
func dress_things(things: Array[Node3D]) -> void:
	if not has_model():
		return
	for thing in things:
		if thing == null:
			continue
		for node in thing.find_children("*", "MeshInstance3D", true, false):
			adopt(node as MeshInstance3D)
	ArtToon.apply(model, ArtToon.mode_of(model))
	if host is Enemy:
		for thing in things:
			if thing != null:
				SeeThrough.add_body_copies(thing)


## A part of its own Mixamo clip at `path` (seconds from, to) it keeps - the rest of the
## clip is no idle (a violin raised and lowered at its ends); Vector2.ZERO: the whole.
func _window(_path: String) -> Vector2:
	return Vector2.ZERO


func _retarget(path: String, hips: int, to_model: Transform3D, to_skeleton: NodePath) -> Animation:
	var clip := super._retarget(path, hips, to_model, to_skeleton)
	var window := _window(path)
	if clip == null or window == Vector2.ZERO:
		return clip
	return trimmed(clip, window.x, minf(window.y, clip.length))


## `clip` from `from` to `to` (s), its keys moved to start at 0, a key at each end.
static func trimmed(clip: Animation, from: float, to: float) -> Animation:
	var out := Animation.new()
	out.length = maxf(to - from, 0.01)
	for track in clip.get_track_count():
		var kind := clip.track_get_type(track)
		if kind != Animation.TYPE_ROTATION_3D and kind != Animation.TYPE_POSITION_3D:
			continue
		var made := out.add_track(kind)
		out.track_set_path(made, clip.track_get_path(track))
		var times: Array[float] = [from]
		for key in clip.track_get_key_count(track):
			var time := clip.track_get_key_time(track, key)
			if time > from and time < to:
				times.append(time)
		times.append(to)
		for time in times:
			if kind == Animation.TYPE_ROTATION_3D:
				out.rotation_track_insert_key(made, time - from, clip.rotation_track_interpolate(track, time))
			else:
				out.position_track_insert_key(made, time - from, clip.position_track_interpolate(track, time))
	return out


## A node riding bone `bone_name`, placed at `target` (the skeleton's space: where it is
## at the pose `poses` - MixamoClip.pose_at of a clip - its basis's axes the thing's)
## so that it keeps that place on the bone through every clip; its children in metres.
func ride_bone_posed(bone_name: String, poses: Dictionary, target: Transform3D, node_name: String) -> Node3D:
	if skeleton == null:
		return null
	var bone := skeleton.find_bone(MixamoClip.BONE_PREFIX + bone_name)
	if bone < 0 or not poses.has(bone):
		return null
	var attachment := BoneAttachment3D.new()
	attachment.name = node_name + "Bone"
	attachment.bone_idx = bone
	skeleton.add_child(attachment)
	# A unit of the skeleton's space in metres.
	var unit := ArtModel.to_root(skeleton, model).basis.get_scale().x * model_scale
	var placed := Transform3D(target.basis.orthonormalized().scaled(Vector3.ONE / maxf(unit, 0.0001)), target.origin)
	var held := Node3D.new()
	held.name = node_name
	held.transform = (poses[bone] as Transform3D).affine_inverse() * placed
	attachment.add_child(held)
	return held


## The skeleton's units in a metre (ride_bone_posed's targets are in them).
func skeleton_units() -> float:
	var unit := ArtModel.to_root(skeleton, model).basis.get_scale().x * model_scale
	return 1.0 / maxf(unit, 0.0001)
