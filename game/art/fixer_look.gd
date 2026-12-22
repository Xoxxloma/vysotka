## The fixer on its own model (assets/characters/fixer, fixed_t28.glb: its pack on Spine2 whole).
## Rules §8як.14: amber lights on its antennas' tips and a flat dish on a mast over its pack -
## primitives on Spine2, placed by its own vertices at rest. Mixamo clips on its skeleton.
class_name FixerLook
extends CharacterVisual

enum Mode { MOVE, SET, STUN }

const LIBRARY := &"fixer"
const RUN_PATH := "res://art/characters/loader/anims/mixamo/sprint_standard.fbx"
const RUN_CLIP := "sprint_standard"
const SET_PATH := "res://art/characters/engineer/anims/mixamo/working_device.fbx"
const SET_CLIP := "working_device"
const HERO_DIR := "res://art/characters/hero/anims/mixamo/%s.fbx"
const IDLE_CLIP := "idle_breathing"
const HURT_CLIP := "hurt_body"
const DEATH_CLIP := "death_knee"
const HURT_BY := 0.6
const STUN_SEC := 0.3
## §8як.14: the antennas' lights (the tech's amber, hue 0.085 - below the allies' ochre 0.10)
## and the dish.
const TIP_COLOR := Color(1.0, 0.559, 0.1)
const TIP_RADIUS := 0.05
const DISH_RADIUS := 0.3
const DISH_THICK := 0.03
const MAST_RADIUS := 0.02
## The dish this high over the head's top (model units).
const DISH_OVER := 0.2
const STEEL_DARK := Color(0.12, 0.13, 0.15)
const SPINE := "mixamorig_Spine2"

var mode: Mode = Mode.MOVE
var tips: Array[MeshInstance3D] = []
var dish: MeshInstance3D

static var _made: Dictionary = {}


func _take_model(scene: Node3D) -> void:
	super._take_model(scene)
	if not has_model() or skeleton == null or animation_player == null:
		return
	var library := AnimationLibrary.new()
	for clip_name: String in [RUN_CLIP, SET_CLIP, IDLE_CLIP, HURT_CLIP, DEATH_CLIP]:
		var clip := _clip(clip_name)
		if clip != null:
			library.add_animation(clip_name, clip)
	animation_player.add_animation_library(LIBRARY, library)
	if library.has_animation(RUN_CLIP):
		walk_animation = library_clip(RUN_CLIP)
		run_animation = library_clip(RUN_CLIP)
		natural_walk_speed = _pace_of(RUN_CLIP) * model_scale
		natural_run_speed = natural_walk_speed
	if library.has_animation(IDLE_CLIP):
		idle_animation = library_clip(IDLE_CLIP)
	if library.has_animation(DEATH_CLIP):
		death_animation = library_clip(DEATH_CLIP)
		# From its fall to lying in t2/death_sec.
		fit_death(DEATH_CLIP)
	_dress_pack()
	_apply_movement(true)


## The clip `clip_name` by its full name in the look's library (as the player knows it).
func library_clip(clip_name: String) -> String:
	return "%s/%s" % [LIBRARY, clip_name]


func _clip(clip_name: String) -> Animation:
	if _made.has(clip_name):
		return _made[clip_name]
	var path := RUN_PATH if clip_name == RUN_CLIP else (SET_PATH if clip_name == SET_CLIP else HERO_DIR % clip_name)
	var clip: Animation = null
	if ResourceLoader.exists(path):
		var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
		var hips := MixamoClip.HIPS_HEIGHT if clip_name in [RUN_CLIP, DEATH_CLIP] else MixamoClip.HIPS_NONE
		clip = MixamoClip.retarget(load(path) as PackedScene, skeleton, ArtModel.to_root(skeleton, model), to_skeleton, hips)
	if clip == null:
		push_warning("art: the fixer's clip %s is missing" % path)
	else:
		var looping := clip_name in [RUN_CLIP, IDLE_CLIP, SET_CLIP]
		clip.loop_mode = Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
		ArtModel.pin_hips(clip, skeleton, model, ArtModel.Pin.DRIFT)
	_made[clip_name] = clip
	return clip


## `clip_name`'s own pace (model units a second), measured once for them all.
func _pace_of(clip_name: String) -> float:
	var key := "pace|" + clip_name
	if not _made.has(key):
		var clip := animation_player.get_animation(library_clip(clip_name))
		_made[key] = MixamoClip.planted_pace(clip, skeleton, ArtModel.to_root(skeleton, model))
	return float(_made[key])


## §8як.14: the amber lights on its antennas' two highest tips and the flat dish
## on its mast over the pack - on Spine2, by its own vertices at rest (the pack's
## core behind the spine, the tips the highest of each side over the head).
func _dress_pack() -> void:
	var skinned := _skinned_mesh()
	var spine := skeleton.find_bone(SPINE)
	var head_top := skeleton.find_bone("mixamorig_HeadTop_End")
	if skinned == null or spine < 0 or head_top < 0:
		return
	var bind := _bind(skinned, spine)
	var spine_at := bind.affine_inverse().origin
	var top_y := _bind(skinned, head_top).affine_inverse().origin.y
	var rest := _rest_points(skinned, spine_at.z, top_y)
	var pack := rest[0]
	if pack.is_empty():
		return
	var parts := _pack_parts(spine, bind)
	for tip in _tips(rest[1]):
		tips.append(_tip_light(parts, tip))
	_dish_on_mast(parts, pack, top_y)


## The model's skinned body (the last skinned "Mesh_0").
func _skinned_mesh() -> MeshInstance3D:
	var skinned: MeshInstance3D = null
	for node in model.find_children("Mesh_0", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).skin != null:
			skinned = node
	return skinned


## `skinned`'s vertices at rest: [the pack's core behind the spine, what stands over the head's top].
static func _rest_points(skinned: MeshInstance3D, spine_z: float, top_y: float) -> Array[PackedVector3Array]:
	var pack := PackedVector3Array()
	var above := PackedVector3Array()
	for surface in skinned.mesh.get_surface_count():
		for v: Vector3 in skinned.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
			if v.z < spine_z - 0.06 and v.y < top_y:
				pack.append(v)
			if v.y > top_y + 0.03 and v.z < spine_z + 0.05:
				above.append(v)
	return [pack, above]


## The holder on Spine2 and the node of the pack's parts under it, at the bind pose.
func _pack_parts(spine: int, bind: Transform3D) -> Node3D:
	var holder := BoneAttachment3D.new()
	holder.name = "PackBone"
	holder.bone_idx = spine
	skeleton.add_child(holder)
	var parts := Node3D.new()
	parts.name = "PackParts"
	parts.transform = bind
	holder.add_child(parts)
	return parts


## One amber light on an antenna's tip.
static func _tip_light(parts: Node3D, tip: Vector3) -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.radius = TIP_RADIUS
	ball.height = TIP_RADIUS * 2.0
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = TIP_COLOR
	ball.material = hot
	var light := MeshInstance3D.new()
	light.name = "TipLight"
	light.mesh = ball
	light.position = tip
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parts.add_child(light)
	return light


## The dish flat on its mast over the pack's middle.
func _dish_on_mast(parts: Node3D, pack: PackedVector3Array, top_y: float) -> void:
	var middle := _centre(pack)
	var mast_top := Vector3(middle.x, top_y + DISH_OVER, middle.z)
	var steel := Node3D.new()
	steel.name = "Dish"
	parts.add_child(steel)
	steel.add_child(_mast(mast_top, _top(pack)))
	dish = _plate(mast_top)
	steel.add_child(dish)
	ArtToon.apply(steel, ArtToon.mode)
	# §8як.13: the enemy's red line round them too.
	if host is Enemy:
		_red_line(steel)


static func _mast(mast_top: Vector3, pack_top: float) -> MeshInstance3D:
	var mast := CylinderMesh.new()
	mast.top_radius = MAST_RADIUS
	mast.bottom_radius = MAST_RADIUS
	mast.height = maxf(mast_top.y - pack_top, 0.05)
	mast.material = _paint()
	var rod := MeshInstance3D.new()
	rod.name = "Mast"
	rod.mesh = mast
	rod.position = Vector3(mast_top.x, (mast_top.y + pack_top) * 0.5, mast_top.z)
	return rod


static func _plate(mast_top: Vector3) -> MeshInstance3D:
	var disc := CylinderMesh.new()
	disc.top_radius = DISH_RADIUS
	disc.bottom_radius = DISH_RADIUS
	disc.height = DISH_THICK
	disc.material = _paint()
	var plate := MeshInstance3D.new()
	plate.name = "Plate"
	plate.mesh = disc
	plate.position = mast_top
	return plate


static func _red_line(steel: Node3D) -> void:
	for node in steel.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		for surface in part.mesh.get_surface_count():
			part.set_surface_override_material(surface, EnemyLine.lined(part.get_active_material(surface)))


func _bind(mesh: MeshInstance3D, bone: int) -> Transform3D:
	for i in mesh.skin.get_bind_count():
		if mesh.skin.get_bind_bone(i) == bone or mesh.skin.get_bind_name(i) == StringName(skeleton.get_bone_name(bone)):
			return mesh.skin.get_bind_pose(i)
	return skeleton.get_bone_global_rest(bone).affine_inverse()


static func _centre(points: PackedVector3Array) -> Vector3:
	var sum := Vector3.ZERO
	for p in points:
		sum += p
	return sum / maxf(points.size(), 1.0)


static func _top(points: PackedVector3Array) -> float:
	var top := -INF
	for p in points:
		top = maxf(top, p.y)
	return top


## The highest point of each side (x) of what stands over the head: the antennas.
static func _tips(points: PackedVector3Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if points.is_empty():
		return out
	var middle := _centre(points).x
	for side in 2:
		var best := Vector3(0.0, -INF, 0.0)
		for p in points:
			if (p.x < middle) == (side == 0) and p.y > best.y:
				best = p
		if best.y > -INF:
			out.append(best)
	return out


static func _paint() -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = STEEL_DARK
	return paint


func _drive(delta: float) -> void:
	var fixer := host as Fixer
	if fixer != null and has_model():
		var next := _mode_of(fixer)
		if next != mode:
			mode = next
			_enter()
	super._drive(delta)


func _mode_of(fixer: Fixer) -> Mode:
	if fixer.is_stunned():
		return Mode.STUN
	if fixer.is_setting():
		return Mode.SET
	return Mode.MOVE


func _enter() -> void:
	match mode:
		Mode.SET:
			play_action(library_clip(SET_CLIP), -1.0, 0.0, -1.0, INF)
		Mode.STUN:
			play_action(library_clip(HURT_CLIP), STUN_SEC, 0.0, _length(HURT_CLIP) * HURT_BY, INF)
		_:
			end_action()


func _length(clip_name: String) -> float:
	var full := library_clip(clip_name)
	return animation_player.get_animation(full).length if animation_player.has_animation(full) else 0.0
