## The models of the game (D-037): copies of the art folder's GLBs inside res://
## (game/art/characters/<name>/fixed.glb, imported by Godot) and what every user
## of them needs.
##
## load_scene() gives a fresh instance, or null with a warning when the model is
## not there: a clone without Git LFS has a pointer in place of the GLB and the
## importer makes nothing of it. The caller then keeps its grey capsule. A model
## loaded once stays loaded: without that the last of its instances to go would
## take it along, and the next one would load it again (a quarter of a second
## for the brute, his textures and their mipmaps).
## `art/models` = 0 asks for the capsules on purpose (the author's comparison).
##
## bounds() measures a model as it is drawn. A skinned mesh is drawn through its
## bones: under an armature turned upright (a GLB made Z-up, like the creep's)
## the box of the mesh alone lies on its side.
##
## pin_hips() keeps an animation in place. A walk or a run that carries the hips
## forward would slide off and snap back; "forward" is in the floor of the
## model, not of its skeleton. Two ways: the drift from the first key to the
## last is taken out and what the hips do on the way stays (a lunge that comes
## back), or the hips never leave their spot (the game moves the body itself).
## The animations of one imported scene are shared by all its instances: a
## pinned animation remembers it was pinned and how far its hips drifted.
class_name ArtModel
extends RefCounted

const CHARACTERS_DIR := "res://art/characters"
const MODEL_FILE := "fixed.glb"
const MODELS_KEY := &"art/models"
## The one place where the default of the art keys lives.
const TUNING_DEFAULTS: Dictionary[StringName, float] = {
	## 1: the models of the characters; 0: the grey capsules.
	&"art/models": 1.0,
}
## Hips that drift further than this in an animation: root motion, taken out.
const ROOT_MOTION_LIMIT := 0.3
## On an Animation: how it was pinned (PIN_*) and how far its hips drifted
## before (metres of the file; -1: they did not).
const META_PINNED := &"art_model_pinned"
const META_TRAVEL := &"art_model_travel"
enum Pin { NONE, DRIFT, ALL }

## Path -> the scene loaded from it; null: not there (warned once).
static var _scenes: Dictionary[String, PackedScene] = {}


## The model file of character `name` (a folder of game/art/characters).
static func character_path(name: StringName) -> String:
	return CHARACTERS_DIR.path_join(String(name)).path_join(MODEL_FILE)


## True unless `art/models` asks for the capsules.
static func models_on() -> bool:
	return Tuning.f(MODELS_KEY, TUNING_DEFAULTS[MODELS_KEY]) >= 0.5


## A fresh instance of the model at `path`, or null with a warning.
static func load_scene(path: String) -> Node3D:
	if not _scenes.has(path):
		_scenes[path] = _load_packed(path)
	var packed := _scenes[path]
	if packed == null:
		return null
	var scene := packed.instantiate() as Node3D
	if scene == null:
		push_warning("art: %s has no 3D root" % path)
	return scene


static func _load_packed(path: String) -> PackedScene:
	if not ResourceLoader.exists(path):
		push_warning("art: no model at %s (missing, or a Git LFS pointer: run `git lfs pull`)" % path)
		return null
	var packed := load(path) as PackedScene
	if packed == null:
		push_warning("art: %s is no scene" % path)
	return packed


## The box of every mesh under `root` as it is drawn, in the space of `root`
## (the rest pose of a skinned model). A skinned mesh goes through bone rest x
## bind pose, the same matrix for every bone of a mesh bound in its rest pose,
## so one bind is enough.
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


## The first skeleton and animation player of `model`; null when it has none.
static func skeleton_of(model: Node) -> Skeleton3D:
	var found := model.find_children("*", "Skeleton3D", true, false)
	return found[0] as Skeleton3D if not found.is_empty() else null


static func animation_player_of(model: Node) -> AnimationPlayer:
	var found := model.find_children("*", "AnimationPlayer", true, false)
	return found[0] as AnimationPlayer if not found.is_empty() else null


## Keeps the hips of `animation` in place in the floor of `model` (see the
## class notes): DRIFT takes the drift from the first key to the last out and
## starts the hips over their rest spot; ALL keeps them over it all through.
## Height stays. Returns the metres they drifted before (-1: under
## ROOT_MOTION_LIMIT, left as it was). An animation already pinned is not
## touched again: what it drifted before is remembered.
static func pin_hips(animation: Animation, skeleton: Skeleton3D, model: Node3D, how: Pin) -> float:
	if animation.has_meta(META_PINNED):
		return animation.get_meta(META_TRAVEL, -1.0)
	var travel := _pin(animation, skeleton, model, how)
	animation.set_meta(META_PINNED, how)
	animation.set_meta(META_TRAVEL, travel)
	return travel


## Metres per second `animation_name` is made for, at a scale of `scale`: its
## own drift over its length, or `fallback` when its hips do not drift.
static func natural_speed(player: AnimationPlayer, animation_name: String, scale: float, fallback: float) -> float:
	if player == null or not player.has_animation(animation_name):
		return fallback * scale
	var animation := player.get_animation(animation_name)
	var travel: float = animation.get_meta(META_TRAVEL, -1.0)
	if travel > 0.0 and animation.length > 0.0:
		return travel / animation.length * scale
	return fallback * scale


static func _pin(animation: Animation, skeleton: Skeleton3D, model: Node3D, how: Pin) -> float:
	for track in animation.get_track_count():
		if animation.track_get_type(track) != Animation.TYPE_POSITION_3D:
			continue
		var path := animation.track_get_path(track)
		if not String(path).ends_with("Hips"):
			continue
		var keys := animation.track_get_key_count(track)
		if keys < 2:
			return -1.0
		# The space of the track's values in the model: the skeleton's own place
		# (a turned armature) and the rest of the hips' parent bone.
		var space := Transform3D.IDENTITY
		var bone := -1
		if skeleton != null:
			space = to_root(skeleton, model)
			bone = skeleton.find_bone(String(path.get_concatenated_subnames()))
			if bone >= 0 and skeleton.get_bone_parent(bone) >= 0:
				space = space * skeleton.get_bone_global_rest(skeleton.get_bone_parent(bone))
		var start := space * (animation.track_get_key_value(track, 0) as Vector3)
		var end := space * (animation.track_get_key_value(track, keys - 1) as Vector3)
		var drift := Vector2(end.x - start.x, end.z - start.z)
		var furthest := 0.0
		for key in keys:
			var at := space * (animation.track_get_key_value(track, key) as Vector3)
			furthest = maxf(furthest, Vector2(at.x - start.x, at.z - start.z).length())
		if how == Pin.NONE or (how == Pin.DRIFT and drift.length() < ROOT_MOTION_LIMIT):
			return drift.length() if drift.length() >= ROOT_MOTION_LIMIT else -1.0
		if how == Pin.ALL and furthest < 0.05:
			return -1.0
		var rest := start
		if bone >= 0:
			rest = space * skeleton.get_bone_rest(bone).origin
		var back := space.affine_inverse()
		var length := animation.length
		for key in keys:
			var at := space * (animation.track_get_key_value(track, key) as Vector3)
			var pinned := Vector3(rest.x, at.y, rest.z)
			if how == Pin.DRIFT:
				var share := animation.track_get_key_time(track, key) / length if length > 0.0 else 0.0
				pinned = Vector3(rest.x + at.x - start.x - drift.x * share, at.y, rest.z + at.z - start.z - drift.y * share)
			animation.track_set_key_value(track, key, back * pinned)
		return drift.length() if drift.length() >= ROOT_MOTION_LIMIT else -1.0
	return -1.0
