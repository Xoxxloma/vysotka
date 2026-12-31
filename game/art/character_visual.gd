## The look of a character (D-037): the art model under it, scaled to its height, with its animations and a floor spot
## (art bible §2: teal under the hero, dark red under an enemy, a brighter and larger red under an elite; gold is the allies').
## Gameplay does not see it; with no model (no Git LFS, `art/models` = 0) the grey capsule stays. Models look +Z, the game -Z.
class_name CharacterVisual
extends Node3D

## The characters' visual layer: the spot (a decal) paints layer 1 only, never a body.
const CHARACTER_LAYER := Layers.RENDER_CHARACTER
## A run or walk clip played at most this much faster than its own pace (_clip_speed_max()).
const CLIP_SPEED_MAX := 2.5
const SPOT_DEPTH := 0.6
## The spot's fade at the top and the bottom of its box: as good as none inside it.
const SPOT_FADE := 0.01
## The body moves faster than this: it walks; faster than `run_from`: it runs.
const MOVE_FROM := 0.3
const BLEND_SEC := 0.15
const FLASH_SEC := 0.08
const FLASH_PACE := preload("res://core/flash_pace.gd")
## The cycles of the Meshy library without a drift of their own are made for a
## walk of 1.4 m/s and a run of 4.5 m/s at 1.8 m.
const LIBRARY_WALK_SPEED := 1.4
const LIBRARY_RUN_SPEED := 4.5
## The colours of the spot live here only; a scene says whose spot it is (spot_kind).
const SPOT_COLOR_HERO := Color(0.24, 0.62, 0.6)
const SPOT_COLOR_ENEMY := Color(0.42, 0.05, 0.04)
## Rules §7 (D-043): an elite's spot is a deeper, more saturated red, and bigger.
const SPOT_COLOR_ELITE := Color(0.62, 0.01, 0.01)
const ELITE_SPOT_SCALE := 1.4
const ELITE_SPOT_STRENGTH := 0.75
## NONE: no spot at all - decor on a character's model (the meat proxies: no enemy, no red).
enum SpotKind { ENEMY, HERO, NONE }

## Which model: a folder of game/art/characters.
@export var model_name: StringName = &""
## The height the model is shown at, in metres.
@export var height: float = 1.8
## The nodes of the grey capsule to hide once the model is in, from the character.
@export var capsule_parts: Array[NodePath] = []
@export var walk_animation: String = "Walking"
@export var run_animation: String = "Running"
## Standing, this clip plays round (the hero's boxing stance, rules §8г.22);
## empty or missing: a frame of the walk, held.
@export var idle_animation: String = ""
## Above this speed of the body the run is played, below it the walk.
@export var run_from: float = 3.5
## The spot under the feet: whose it is (the colour follows: hero, enemy, an
## elite enemy a brighter red, larger), how wide, how strong.
@export var spot_kind: SpotKind = SpotKind.ENEMY
@export var spot_radius: float = 0.6
@export var spot_strength: float = 0.45
## A faint light of its own: the floor of the flats is dark, a tint alone sinks in it.
@export var spot_glow: float = 0.6
## True: this node turns the model itself (the hero); false: its parent does.
@export var turn_self: bool = false
## Animations that keep their hips over the spot all through (the game moves the
## body itself: a lunge, a dash); the walk and the run lose their drift only.
@export var pinned_animations: PackedStringArray = PackedStringArray()
## A mesh of the hidden capsule (from the character) whose look the model wears
## over its own: the hero's flash and the blink of the hurt i-frames, which the
## character draws on its capsule. Empty: nothing is copied.
@export var mirror_mesh: NodePath = NodePath()
## How much of the copied look shows over the model.
const MIRROR_ALPHA := 0.7
## The rims' order over a body (add_rim), under a hit's flash: §8ял.3 the inspector's mark «БРАК» (the enemy near
## the hero hits harder - its red pulse, faster than the aura's), then §8як.18 a healer's aura (its red rim,
## pulsing with the ring), then the capsule's mirror.
const RIM_MARK := 0
const RIM_AURA := 1
## Rules §8г.15: an enemy hit jerks back - its model, not its body - even with no knockback.
## The Flinch node between the look and the model moves (the model keeps its own transform
## for a subclass's poses).
const FLINCH_SEC := 0.16
const FLINCH_BACK := 0.16
const FLINCH_TILT := 0.22
const FLINCH_NODE := "Flinch"
## The clip of death, from `death_from` seconds of it. Empty: no corpse.
@export var death_animation: String = ""
@export var death_from: float = 0.0
## A look that fits its death (fit_death) plays its clip's window (DEATH_WINDOWS) in
## t2/death_sec seconds, the corpse lying from the window's end; 0: the whole clip from
## death_from at its own speed.
const DEATH_SEC_KEY := &"t2/death_sec"
## The borrowed deaths' windows (seconds of the clip), from the fall's start to lying, measured
## on the hips of the tier 2 models.
const DEATH_WINDOWS: Dictionary[String, Vector2] = {
	"death_knee": Vector2(1.3, 2.7),
	"death_flyback": Vector2(0.0, 1.4),
}
## The fitted death's window (fit_death); none: (INF, INF).
var death_window: Vector2 = Vector2.INF
## The corpse lies this long after its clip, then sinks this deep in this time.
const CORPSE_LINGER := 0.8
const CORPSE_SINK := 0.8
const CORPSE_SINK_SEC := 0.6
## How far past the drawn body (metres) the box a mesh is culled by reaches: a
## blow, a lunge, a flight up after a hit go that far out of the standing pose.
const CULL_MARGIN := 1.6
## Every corpse is in this group: whoever looks over the scene can tell it from a character.
const CORPSES_GROUP := &"corpses"

## The colour of the spot, from spot_kind (and the elite).
var spot_color: Color = SPOT_COLOR_ENEMY
var model: Node3D
## The model's box in its file (_take_model): what culls the parts put on later (adopt).
var _drawn: AABB = AABB()
var animation_player: AnimationPlayer
var skeleton: Skeleton3D
var spot: Decal
## The character this look belongs to: the first CharacterBody3D up the tree.
var host: CharacterBody3D
## §8яо.2: the clip's speed asked last and as played (_world_speed).
var _world_base: float = 1.0
var _world_applied: float = 1.0
## Height of the model as the file has it, and the scale between.
var file_height: float = 0.0
var model_scale: float = 1.0
var natural_walk_speed: float = LIBRARY_WALK_SPEED
var natural_run_speed: float = LIBRARY_RUN_SPEED
## Where in its cycle this one's walk is (0..1): a crowd must not step in time.
var anim_phase: float = 0.0

var _meshes: Array[MeshInstance3D] = []
## The model's own materials, taken when this node goes (_notification): they go after the model.
var _paint_held: Array[Material] = []
var _action: String = ""
var _action_left: float = 0.0
## Seconds of the action's part still to play, and where that part ends in its clip.
var _action_play_left: float = 0.0
var _action_to: float = 0.0
var _moving: bool = false
var _running: bool = false
## Its legs stand whatever its body goes at (a stunned one its neighbours shove, StunSway): the shove is no step.
var stands: bool = false
var _flash_left: float = 0.0
## How often its body may light up: its host's own count (Actor.flash_pace), one of its own with no such host.
var _flash_pace := FLASH_PACE.new()
var _flash_material: StandardMaterial3D
## One flash material for every figure, kept for the game (§11.1: no material made in a fight).
static var _flash_shared: StandardMaterial3D
## The look of the flash running now: white for a hit, another colour by flash_color().
var _flash_now: Material
var _next_blend: float = -1.0
## hold_pose's blend in: seconds left, the second it is held at.
var _settle_left: float = -1.0
var _settle_at: float = 0.0
var _mirror: MeshInstance3D
## A look of the capsule -> the overlay that stands for it on the model.
var _mirrored: Dictionary[Material, Material] = {}
var _overlay: Material
## What a hit's flash or a rim is drawn by on this model (a phantom's shifted twin, Material -> Material); none: itself.
var overlay_twin: Callable
var _freeze_left: float = -1.0
## The jerk back of a hit: seconds left (-1: none), which way (the world, flat).
var _flinch: Node3D
var _flinch_left: float = -1.0
## Its player paused by its host's freeze (§8як.18): played on when it ends.
var _paused_by_freeze: bool = false
## A model's skin is drawn from its clips' hips, which stand lower or higher than the file's
## rest - each clip its own. Its stand, walk and run are measured each (_clip_lift: the median
## of 12 moments' lowest points) and the model is lifted by the clip it plays (eased,
## GROUND_LIFT_SPEED) on the Flinch node (BruteLook and JumperLook move the model itself every
## frame). Metres in the look's space; one model at one height is measured once.
var ground_lift: float = 0.0
## The lift of each clip measured (idle, walk, run -> metres).
var ground_lifts: Dictionary = {}
static var _lifts: Dictionary = {}
## The rules' rims (add_rim): order -> rule, and the orders sorted.
static var _rims: Dictionary[int, Callable] = {}
static var _rim_orders: Array = []
## The spot's pictures by colour and glow (_spot_texture), shared by every body.
static var _spot_textures: Dictionary = {}
const GROUND_LIFT_SPEED := 0.5
const GROUND_SAMPLES := 12
## The lift's limits: a model off by more is wrong some other way.
const GROUND_LIFT_MAX := 0.3
var _flinch_way: Vector3 = Vector3.ZERO
## What names one more clip its movement may play (StunSway's dizzy idle), "" none now: warm_up() measures it too.
var warm_clips: Array[Callable] = []


func _ready() -> void:
	for key in ArtModel.TUNING_DEFAULTS:
		Tuning.f(key, ArtModel.TUNING_DEFAULTS[key])
	host = _find_host()
	if host is Actor:
		_flash_pace = (host as Actor).flash_pace
	# By its body's order of coming (Actor.appearance), not the global generator: the look is no part of the
	# run's chance, and the same fight starts its clips alike.
	anim_phase = fposmod(float((host as Actor).appearance % 9973) * 0.6180339, 1.0) if host is Actor else 0.0
	if ArtModel.models_on() and not model_name.is_empty():
		_take_model(ArtModel.load_scene(ArtModel.character_path(model_name)))
		_ground()
	# The capsule stays as it was, with no spot: the spot would tint its foot.
	if has_model():
		spot_color = SPOT_COLOR_HERO if spot_kind == SpotKind.HERO else SPOT_COLOR_ENEMY
		# Actor.is_elite is set before the enemy enters the tree.
		if spot_kind == SpotKind.ENEMY and host is Actor and (host as Actor).is_elite:
			spot_color = SPOT_COLOR_ELITE
			spot_radius *= ELITE_SPOT_SCALE
			spot_strength = maxf(spot_strength, ELITE_SPOT_STRENGTH)
		if spot_kind != SpotKind.NONE:
			_build_spot()
		# The character adds parts of its capsule in its own _ready (the bar of an elite).
		_hide_capsule.call_deferred()
	set_process(has_model())


## Going: a mesh lets go of its own materials (a warm copy, a rim on it) before its render instance, and an
## instance changed since the last draw (headless draws none) reads them when it is freed - the engine's
## «Parameter "material" is null». Held here, they outlive the model: this node's fields go after its children.
func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	for node: Variant in _meshes:
		if not is_instance_valid(node):
			continue
		var mesh := node as MeshInstance3D
		for material: Material in [mesh.material_override, mesh.material_overlay]:
			if material != null:
				_paint_held.append(material)
		for surface in mesh.get_surface_override_material_count():
			var material := mesh.get_surface_override_material(surface)
			if material != null:
				_paint_held.append(material)


func _process(delta: float) -> void:
	if not has_model():
		return
	# §8яо.2: its host's share of the world's pace (the hero x1).
	var world := WorldTime.of(host)
	delta *= world
	_flash_left = maxf(_flash_left - delta, 0.0)
	_set_overlay(_wanted_overlay())
	_tick_flinch(delta)
	# §8як.18: its host frozen (Enemy.freeze) - its pose held as it is, nothing driven nor
	# ended; on again where it stood.
	if host is Actor and (host as Actor).is_frozen():
		if animation_player.is_playing():
			animation_player.pause()
			_paused_by_freeze = true
		return
	if _paused_by_freeze:
		_paused_by_freeze = false
		animation_player.play()
	_drive(delta)
	_world_speed(world)
	_follow_ground(delta)
	if not _action.is_empty():
		if _settle_left >= 0.0:
			# A held pose blending in: kept at its second till the blend is done.
			_settle_left -= delta
			animation_player.seek(_settle_at, true)
			if _settle_left < 0.0:
				animation_player.pause()
		_action_left -= delta
		if _action_play_left > 0.0:
			_action_play_left -= delta
			# The part is played: its last frame is held for the rest of the action.
			if _action_play_left <= 0.0 and _action_left > 0.0:
				animation_player.seek(_action_to, true)
				animation_player.pause()
		if _action_left <= 0.0:
			_end_action()
	elif _freeze_left >= 0.0:
		_freeze_left -= delta
		if _freeze_left < 0.0 and not _moving:
			animation_player.pause()


## §8яо.2: its clip at `world` (WorldTime.of its host) of the speed whatever set
## it last asked (an action's, the walk's pace) - the hero's x1.
func _world_speed(world: float) -> void:
	if not is_equal_approx(animation_player.speed_scale, _world_applied):
		_world_base = animation_player.speed_scale
	_world_applied = _world_base * world
	animation_player.speed_scale = _world_applied


## True when the model is in (not the grey capsule).
func has_model() -> bool:
	return model != null and animation_player != null


## What plays now: the action, or the animation of the movement; empty without a model.
func current_animation() -> String:
	if not has_model():
		return ""
	return _action if not _action.is_empty() else String(animation_player.assigned_animation)


func current_action() -> String:
	return _action


## The meshes of the model's body (not the copies a subclass hangs on them).
func body_meshes() -> Array[MeshInstance3D]:
	return _meshes


## Rules §8г.15: the model jerks back along `direction` (flat; zero: back from
## where it faces) and comes back in FLINCH_SEC. The body stays where it is.
func flinch(direction: Vector3) -> void:
	if not has_model() or _flinch == null:
		return
	var way := Vector3(direction.x, 0.0, direction.z)
	if way.length() < 0.01:
		way = global_basis.z
		way.y = 0.0
	if way.length() < 0.01:
		return
	_flinch_way = way.normalized()
	_flinch_left = FLINCH_SEC


## True when the model is stood on the floor by its stand's drawn skin (_ground);
## a look seated by its own clips' fit says no (AllyLook).
func _grounds() -> bool:
	return true


## The model's lowest drawn point in its stand put on the floor (ground_lift).
func _ground() -> void:
	if not has_model() or _flinch == null or not _grounds():
		return
	ground_lift = _wanted_lift()
	_flinch.position.y = ground_lift


## The lift of `clip` (metres, up +): measured the first time it is asked, once
## a model, a clip and a height (a subclass's clips come after _ready: the hero's
## Mixamo, the Trio's personas).
func lift_of(clip: String) -> float:
	if not ground_lifts.has(clip):
		var key := "%s|%s|%.3f" % [model_name, clip, height]
		if not _lifts.has(key):
			_lifts[key] = _clip_lift(clip)
		ground_lifts[clip] = float(_lifts[key])
	return float(ground_lifts[clip])


## The work of a first of its kind done ahead of a fight (EnemyWarmup): the lifts of its movement's clips, each a
## skinning by hand of tens of ms the first time a body of the kind takes a step.
func warm_up() -> void:
	if not has_model() or _flinch == null or not _grounds():
		return
	var clips := _gaits()
	for named: Callable in warm_clips:
		var more: String = named.call()
		clips.append(more)
	for clip in clips:
		if not clip.is_empty() and animation_player.has_animation(clip):
			lift_of(clip)


## Every clip its movement may play: a look that picks among several adds them.
func _gaits() -> Array[String]:
	return [idle_animation, walk_animation, run_animation]


## How many models its kind comes on, one drawn for each body; take_model_of_kind() picks one before it loads.
func models_of_kind() -> int:
	return 1


func take_model_of_kind(_which: int) -> void:
	pass


## The lift of the clip the movement plays now (the run's, the walk's, the
## stand's - the walk's with no stand of its own); an action keeps the last.
func _wanted_lift() -> float:
	var clip := run_animation if _running else (walk_animation if _moving else idle_animation)
	if clip.is_empty() or not animation_player.has_animation(clip):
		clip = walk_animation
	if not animation_player.has_animation(clip):
		return ground_lift
	return lift_of(clip)


func _follow_ground(delta: float) -> void:
	if _flinch == null or not _grounds() or not _action.is_empty():
		return
	ground_lift = move_toward(ground_lift, _wanted_lift(), GROUND_LIFT_SPEED * delta)
	if _flinch_left < 0.0:
		_flinch.position.y = ground_lift


## How far `clip`'s lowest point is under the floor (metres, up +), as its skin
## draws it: the feet's and shins' vertices (the lowest are there) skinned over
## the clip's own poses (MixamoClip.pose_at - the player and its state untouched;
## no engine bake: it has no skin headless) - the median of GROUND_SAMPLES
## moments' lowest (a walk's planted sole rises and falls with its step).
func _clip_lift(clip: String) -> float:
	var animation := animation_player.get_animation(clip)
	if animation == null or skeleton == null:
		return 0.0
	var skins := _foot_skins()
	if skins.is_empty():
		return 0.0
	var length := maxf(animation.length, 0.001)
	# The skeleton's space in the look's, the flinch's own lift left out.
	var to_look := global_transform.affine_inverse() * skeleton.global_transform
	var lows: Array[float] = []
	for k in GROUND_SAMPLES:
		var pose := MixamoClip.pose_at(animation, skeleton, length * float(k) / float(GROUND_SAMPLES))
		var lowest := INF
		for item: Dictionary in skins:
			var binds: PackedInt32Array = item["binds"]
			var bind_poses: Array = item["bind_poses"]
			var matrices: Array[Transform3D] = []
			for b in binds.size():
				matrices.append((pose[binds[b]] as Transform3D) * (bind_poses[b] as Transform3D) if binds[b] >= 0 and pose.has(binds[b]) else Transform3D.IDENTITY)
			var vertices: PackedVector3Array = item["vertices"]
			var bones: PackedInt32Array = item["bones"]
			var weights: PackedFloat32Array = item["weights"]
			var per: int = item["per"]
			for v in vertices.size():
				var at := Vector3.ZERO
				for w in per:
					var weight := weights[v * per + w]
					if weight > 0.0:
						at += (matrices[bones[v * per + w]] * vertices[v]) * weight
				lowest = minf(lowest, (to_look * at).y)
		if lowest < INF:
			lows.append(lowest - _flinch.position.y)
	if lows.is_empty():
		return 0.0
	lows.sort()
	return clampf(-lows[lows.size() / 2], -GROUND_LIFT_MAX, GROUND_LIFT_MAX)


## The skinned meshes' feet and shins: their vertices (led by a Foot, Toe or Leg
## bone - every vertex of a mesh with none), bones, weights, the skin's binds.
## Kept per mesh resource for every copy of the model.
static var _foot_cache: Dictionary = {}


func _foot_skins() -> Array:
	var found: Array = []
	for mesh in _meshes:
		if not is_instance_valid(mesh) or mesh.skin == null or not mesh.mesh is ArrayMesh:
			continue
		var key := "%d|%d" % [mesh.mesh.get_instance_id(), mesh.skin.get_instance_id()]
		if not _foot_cache.has(key):
			_foot_cache[key] = _foot_skin(mesh)
		found.append_array(_foot_cache[key])
	return found


func _foot_skin(mesh: MeshInstance3D) -> Array:
	var binds := PackedInt32Array()
	var bind_poses: Array = []
	for b in mesh.skin.get_bind_count():
		var bone := mesh.skin.get_bind_bone(b)
		if bone < 0:
			bone = skeleton.find_bone(mesh.skin.get_bind_name(b))
		binds.append(bone)
		bind_poses.append(mesh.skin.get_bind_pose(b))
	var out: Array = []
	var array_mesh := mesh.mesh as ArrayMesh
	for surface in array_mesh.get_surface_count():
		var arrays := array_mesh.surface_get_arrays(surface)
		if arrays[Mesh.ARRAY_BONES] == null:
			continue
		var all: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var all_weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var all_bones := PackedInt32Array(arrays[Mesh.ARRAY_BONES])
		var per := int(all_weights.size() / maxi(all.size(), 1))
		var picked := PackedInt32Array()
		for v in all.size():
			var lead := 0
			for w in per:
				if all_weights[v * per + w] > all_weights[v * per + lead]:
					lead = w
			var bind := all_bones[v * per + lead]
			var bone := binds[bind] if bind < binds.size() else -1
			var bone_name := skeleton.get_bone_name(bone) if bone >= 0 else ""
			if bone_name.contains("Foot") or bone_name.contains("Toe") or (bone_name.contains("Leg") and not bone_name.contains("UpLeg")):
				picked.append(v)
		if picked.is_empty():
			for v in all.size():
				picked.append(v)
		var vertices := PackedVector3Array()
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		for v in picked:
			vertices.append(all[v])
			for w in per:
				bones.append(all_bones[v * per + w])
				weights.append(all_weights[v * per + w])
		out.append({"binds": binds, "bind_poses": bind_poses, "vertices": vertices, "bones": bones, "weights": weights, "per": per})
	return out


func _tick_flinch(delta: float) -> void:
	if _flinch_left < 0.0 or _flinch == null:
		return
	_flinch_left -= delta
	var done := clampf(1.0 - _flinch_left / FLINCH_SEC, 0.0, 1.0)
	# Out fast, back slower.
	var amount := sin(PI * pow(done, 0.55))
	if _flinch_left <= 0.0:
		_flinch_left = -1.0
		amount = 0.0
	var local := to_local(global_position + _flinch_way)
	_flinch.position = local * FLINCH_BACK * amount + Vector3(0.0, ground_lift, 0.0)
	var axis := Vector3.UP.cross(local)
	_flinch.basis = Basis(axis.normalized(), FLINCH_TILT * amount) if axis.length() > 0.0001 else Basis.IDENTITY


## A white flash over the model: the character was hit.
func flash() -> void:
	if not has_model():
		return
	_flash_now = _flash_material
	_flash_left = FLASH_SEC
	_set_overlay(_wanted_overlay())


## Plays `action_name` from `from_sec` of the clip so that it lasts `duration`
## (the clip runs faster or slower to fit), then holds its last frame `hold_sec`
## and goes back to the movement. False without such an animation.
func play_action(action_name: String, duration: float = -1.0, from_sec: float = 0.0, to_sec: float = -1.0, hold_sec: float = 0.0) -> bool:
	if not has_model() or not animation_player.has_animation(action_name):
		return false
	var clip := animation_player.get_animation(action_name)
	var end := clip.length if to_sec < 0.0 else minf(to_sec, clip.length)
	var span := maxf(end - from_sec, 0.01)
	var speed := 1.0 if duration <= 0.0 else span / duration
	_action = action_name
	_action_left = span / speed + maxf(hold_sec, 0.0)
	_action_play_left = span / speed
	_action_to = end
	_freeze_left = -1.0
	_settle_left = -1.0
	animation_player.speed_scale = speed
	if animation_player.assigned_animation == action_name:
		animation_player.stop()
	var blend := BLEND_SEC * 0.5
	if _next_blend > 0.0:
		blend = _next_blend
		_next_blend = -1.0
	animation_player.play(action_name, blend)
	animation_player.seek(from_sec, true)
	return true


## Holds `action_name` still at `at_sec` of its clip until the next action or
## end_action(): a pose made of a frame (an arm stretched out).
func hold_pose(action_name: String, at_sec: float) -> bool:
	if not has_model() or not animation_player.has_animation(action_name):
		return false
	# From another clip the pose blends in first: kept playing at `at_sec` through BLEND_SEC,
	# paused after. A player paused at once never ends its blend and the pose is never drawn.
	var blend := 0.0 if animation_player.assigned_animation == StringName(action_name) else BLEND_SEC
	_action = action_name
	_action_left = INF
	_action_play_left = 0.0
	_freeze_left = -1.0
	animation_player.speed_scale = 1.0
	animation_player.play(action_name, blend)
	animation_player.seek(at_sec, true)
	_settle_at = at_sec
	_settle_left = blend if blend > 0.0 else -1.0
	if blend <= 0.0:
		animation_player.pause()
	return true


## True while a held pose still blends in (hold_pose).
func is_settling() -> bool:
	return _settle_left >= 0.0


## A held pose (hold_pose) moved to `at_sec` - kept there through its blend in too.
func seek_held(at_sec: float) -> void:
	_settle_at = at_sec
	animation_player.seek(at_sec, true)


## Stops the action now and goes back to the movement.
func end_action() -> void:
	if not _action.is_empty():
		_end_action()


## Turns the model to look along `direction` (flat); only for a look that turns itself.
func face(direction: Vector3) -> void:
	if not turn_self or Vector2(direction.x, direction.z).length() < 0.01:
		return
	rotation.y = atan2(-direction.x, -direction.z)


## One frame of what the character does. The base plays the movement: a
## subclass adds its actions and calls super.
func _drive(_delta: float) -> void:
	if not _action.is_empty() or host == null:
		return
	if _read_step():
		_apply_movement(false)
	if _moving:
		var natural := natural_run_speed if _running else natural_walk_speed
		animation_player.speed_scale = clampf(_step_speed() / natural, 0.5, _clip_speed_max())
	if turn_self and _moving:
		face(host.velocity)


## §8яо.2: its host's pace as if the world ran as ever (the clip slowed by _world_speed).
func _step_speed() -> float:
	return Vector2(host.velocity.x, host.velocity.z).length() / maxf(WorldTime.of(host), 0.01)


## Its legs by its host's step now: standing, walking or running; true when that changed.
func _read_step() -> bool:
	var speed := 0.0 if stands else _step_speed()
	var moving := speed > MOVE_FROM
	var running := moving and speed > run_from
	var changed := moving != _moving or running != _running
	_moving = moving
	_running = running
	return changed


## How much faster than its own pace a run or walk clip may play (feet slide past it).
func _clip_speed_max() -> float:
	return CLIP_SPEED_MAX


func _end_action() -> void:
	_action = ""
	_action_left = 0.0
	_action_play_left = 0.0
	_settle_left = -1.0
	_apply_movement(true)


## The next clip played (an action or the movement) blends in over `seconds`
## (the hero rising from the floor after the brute's slam).
func blend_next(seconds: float) -> void:
	_next_blend = seconds


## Its movement's clip (walk, run or idle) played anew now: a look driven from outside
## (a proxy with no host, a stun's sway) after it changed idle_animation.
func replay_movement() -> void:
	_apply_movement(true)


## Stood on the floor by its stand now, not eased in.
func ground_now() -> void:
	_ground()


## The hold of the walk's frame dropped: a clip played from outside plays on.
func unfreeze() -> void:
	_freeze_left = -1.0


func _blend() -> float:
	var out := _next_blend if _next_blend > 0.0 else BLEND_SEC
	_next_blend = -1.0
	return out


func _apply_movement(force: bool) -> void:
	if not has_model() or not _action.is_empty():
		return
	var wanted := run_animation if _running else walk_animation
	if not animation_player.has_animation(wanted):
		wanted = walk_animation
	if _moving:
		_freeze_left = -1.0
		if force or animation_player.assigned_animation != wanted or not animation_player.is_playing():
			animation_player.play(wanted, _blend())
			animation_player.seek(anim_phase * animation_player.current_animation_length, true)
		return
	if not idle_animation.is_empty() and animation_player.has_animation(idle_animation):
		# A hold of the walk's frame set before must not pause the stance.
		_freeze_left = -1.0
		animation_player.speed_scale = 1.0
		if force or animation_player.assigned_animation != idle_animation or not animation_player.is_playing():
			animation_player.play(idle_animation, _blend())
		return
	# Standing: a frame of the walk of its own. From another animation the stand
	# blends in first and freezes after: a paused player never ends a blend.
	var from_other := animation_player.assigned_animation != walk_animation
	var blend := _blend()
	animation_player.speed_scale = 1.0
	animation_player.play(walk_animation, blend)
	animation_player.seek(anim_phase * animation_player.current_animation_length, true)
	if from_other:
		_freeze_left = blend
	else:
		animation_player.pause()


func _find_host() -> CharacterBody3D:
	var walker := get_parent()
	while walker != null:
		if walker is CharacterBody3D:
			return walker
		walker = walker.get_parent()
	return null


## The body `height` is the height of (the model whole; a look with things over his head: without them).
func _body_box() -> AABB:
	return ArtModel.bounds(model)


func _take_model(scene: Node3D) -> void:
	if scene == null:
		return
	model = scene
	model.name = "Model"
	var box := _body_box()
	file_height = box.size.y
	model_scale = height / file_height if file_height > 0.01 else 1.0
	model.scale = Vector3.ONE * model_scale
	# The models look along +Z, the game along -Z.
	model.rotation.y = PI
	_flinch = Node3D.new()
	_flinch.name = FLINCH_NODE
	add_child(_flinch)
	_flinch.add_child(model)
	animation_player = ArtModel.animation_player_of(model)
	skeleton = ArtModel.skeleton_of(model)
	if animation_player == null:
		push_warning("art: %s has no animations, it stands still" % model_name)
		_flinch.queue_free()
		_flinch = null
		model = null
		return
	for animation_name in animation_player.get_animation_list():
		var animation := animation_player.get_animation(animation_name)
		var name := String(animation_name)
		var looping := name == walk_animation or name == run_animation
		animation.loop_mode = Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
		var how := ArtModel.Pin.ALL if pinned_animations.has(name) else ArtModel.Pin.DRIFT
		ArtModel.pin_hips(animation, skeleton, model, how)
	natural_walk_speed = ArtModel.natural_speed(animation_player, walk_animation, model_scale, LIBRARY_WALK_SPEED)
	natural_run_speed = ArtModel.natural_speed(animation_player, run_animation, model_scale, LIBRARY_RUN_SPEED)
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.layers = 1 << (CHARACTER_LAYER - 1)
		_meshes.append(mesh)
	_drawn = box
	_fit_culling(box)
	ArtToon.attach(model)
	# What its body puts on the model (an enemy's red line and silhouette, Enemy.dress_model).
	if host is Actor:
		(host as Actor).dress_model(model)
	if _flash_shared == null:
		_flash_shared = StandardMaterial3D.new()
		_flash_shared.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash_shared.albedo_color = Color(1.0, 1.0, 1.0, 0.85)
		_flash_shared.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_material = _flash_shared
	if host != null:
		_hide_capsule()
		if not mirror_mesh.is_empty():
			_mirror = host.get_node_or_null(mirror_mesh) as MeshInstance3D
		var health := host.get_node_or_null(^"Health") as Health
		if health != null:
			health.damaged.connect(_on_damaged)
			health.died.connect(_on_died)
	_apply_movement(true)


## A skinned mesh is culled by its file's box, and under an armature turned upright (the
## creep's, Z-up) that box lies on its side: the creep vanished near the screen's edge. Every
## mesh is culled by the drawn body instead, with CULL_MARGIN round it.
func _fit_culling(drawn: AABB) -> void:
	for mesh in _meshes:
		_fit_one(mesh, drawn)


func _fit_one(mesh: MeshInstance3D, drawn: AABB) -> void:
	var to_model := ArtModel.to_root(mesh, model)
	var scale := to_model.basis.get_scale()
	var units := model_scale * minf(scale.x, minf(scale.y, scale.z))
	var margin := CULL_MARGIN / units if units > 0.0001 else CULL_MARGIN
	mesh.custom_aabb = (to_model.affine_inverse() * drawn).grow(margin)


## A part put on the model later (the brute's armour plates on its bones): on
## the characters' layer as the body (the spot never paints it, the lights
## light it as they light the body) and culled by the drawn body. Its own
## materials and overlays stay its own (not the body's flash).
func adopt(mesh: MeshInstance3D) -> void:
	mesh.layers = 1 << (CHARACTER_LAYER - 1)
	if has_model() and _drawn.has_volume() and mesh.is_inside_tree():
		_fit_one(mesh, _drawn)


func _hide_capsule() -> void:
	if host == null or not has_model():
		return
	for path in capsule_parts:
		var part := host.get_node_or_null(path) as Node3D
		if part != null:
			part.visible = false


func _on_damaged(hit: HitInfo) -> void:
	if hit.lights_up() and _flash_pace.begins():
		flash()
	if spot_kind == SpotKind.ENEMY and not hit.over_time and not hit.on_guard:
		flinch(hit.direction)


## The death of `clip_name` (DEATH_WINDOWS) played in t2/death_sec - tier 2's enemies' looks,
## after their death_animation is set.
func fit_death(clip_name: String) -> void:
	if not DEATH_WINDOWS.has(clip_name):
		return
	death_window = DEATH_WINDOWS[clip_name]
	# Read now: in the F1 panel before the first death.
	Tiers.tuned(DEATH_SEC_KEY)


## Seconds its death's window plays in (0: the clip whole at its own speed).
func death_seconds() -> float:
	return maxf(Tiers.tuned(DEATH_SEC_KEY), 0.0) if death_window.is_finite() else 0.0


## The model leaves the dying character as a corpse (a plain node) that plays `death_animation`, lies a moment
## and sinks; no clip, or a fall down the shaft: no corpse.
func _on_died(hit: HitInfo) -> void:
	# §8як.11: the dead are no danger - no red silhouette through a column.
	if has_model():
		SeeThrough.drop_body_copies(model)
		# Nor what its body put on (Actor.undress_model).
		if host is Actor:
			(host as Actor).undress_model(model)
	if not has_model() or death_animation.is_empty() or not animation_player.has_animation(death_animation):
		return
	if hit != null and hit.tag == HitInfo.TAG_SHAFT:
		return
	var place := host.get_parent() if host != null else null
	if place == null:
		return
	var corpse := Node3D.new()
	corpse.name = "Corpse"
	corpse.add_to_group(CORPSES_GROUP)
	place.add_child(corpse)
	corpse.global_transform = model.global_transform
	_set_overlay(null)
	model.reparent(corpse, true)
	var clip := animation_player.get_animation(death_animation)
	animation_player.speed_scale = 1.0
	var played := maxf(clip.length - death_from, 0.0)
	var seconds := death_seconds()
	if seconds > 0.0:
		# Its window in `seconds`, the corpse lying from its end.
		var start := clampf(death_window.x, 0.0, clip.length)
		var end := clampf(death_window.y, start, clip.length)
		var speed := (end - start) / seconds if end > start else 1.0
		animation_player.play_section(death_animation, start, end, BLEND_SEC, speed)
		played = (end - start) / speed
	else:
		animation_player.play(death_animation, BLEND_SEC)
		animation_player.seek(death_from, true)
	var sink := corpse.create_tween()
	sink.tween_interval(played + CORPSE_LINGER)
	sink.tween_property(corpse, ^"position:y", corpse.position.y - CORPSE_SINK, CORPSE_SINK_SEC)
	sink.tween_callback(corpse.queue_free)
	if spot != null:
		spot.visible = false
	model = null
	animation_player = null
	_meshes.clear()
	set_process(false)


## A flash of `color` over the model for `seconds` (a creep that turns hard, say).
func flash_color(color: Color, seconds: float) -> void:
	if not has_model():
		return
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(color, 0.8)
	_flash_now = material
	_flash_left = seconds
	_set_overlay(_wanted_overlay())


func _wanted_overlay() -> Material:
	if _flash_left > 0.0:
		return _flash_now if _flash_now != null else _flash_material
	var rim := _rim_of(host)
	if rim != null:
		return rim
	if _mirror == null or _mirror.material_override == null:
		return null
	var source := _mirror.material_override
	if not _mirrored.has(source):
		var copy := StandardMaterial3D.new()
		copy.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		copy.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var base := source as BaseMaterial3D
		var colour := base.albedo_color if base != null else Color.WHITE
		if base != null and base.emission_enabled:
			colour = colour.lerp(base.emission, 0.5)
		copy.albedo_color = Color(colour, MIRROR_ALPHA)
		_mirrored[source] = copy
	return _mirrored[source]


## §1.2: the rims the kinds' rules lay over a figure, by RIM_* order - `rule` func(host: CharacterBody3D) ->
## Material, null: none of its. Each rule adds its own as its script loads; the same order again replaces it.
static func add_rim(order: int, rule: Callable) -> void:
	_rims[order] = rule
	_rim_orders = _rims.keys()
	_rim_orders.sort()


## The rim over `body` now: the first rule by order that gives one; null - none.
static func _rim_of(body: CharacterBody3D) -> Material:
	for order: int in _rim_orders:
		var rule: Callable = _rims[order]
		var rim: Material = rule.call(body) if rule.is_valid() else null
		if rim != null:
			return rim
	return null


func _set_overlay(material: Material) -> void:
	if material == _overlay:
		return
	_overlay = material
	for mesh in _meshes:
		if is_instance_valid(mesh):
			mesh.material_overlay = overlay_twin.call(material) if overlay_twin.is_valid() else material


## A disc that fades from the middle to nothing: no rim, fixed size, dull.
## The glow ignores alpha: its disc fades to black instead.
func _build_spot() -> void:
	spot = Decal.new()
	spot.name = "Spot"
	spot.texture_albedo = _spot_texture(spot_color)
	spot.texture_emission = _spot_texture(spot_color, true)
	spot.emission_energy = spot_glow
	spot.albedo_mix = spot_strength
	spot.size = Vector3(spot_radius * 2.0, SPOT_DEPTH, spot_radius * 2.0)
	# Not 0: the renderer fades by pow(1 - depth, fade), and a surface right at the
	# box's top or bottom (the near wall's curb, SPOT_DEPTH / 2 high) made it
	# pow(0, 0) - a white blot with black stripes over the curb by every body near it.
	spot.upper_fade = SPOT_FADE
	spot.lower_fade = SPOT_FADE
	spot.cull_mask = 1
	add_child(spot)


static func _spot_texture(color: Color, glow: bool = false) -> GradientTexture2D:
	# One picture per colour and glow, shared: not two new textures a body.
	var key := "%s|%s" % [color.to_html(), glow]
	if not _spot_textures.has(key):
		_spot_textures[key] = _new_spot_texture(color, glow)
	return _spot_textures[key]


static func _new_spot_texture(color: Color, glow: bool) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_offset(0, 0.0)
	gradient.set_color(0, Color(color, 1.0))
	gradient.set_offset(1, 1.0)
	gradient.set_color(1, Color.BLACK if glow else Color(color, 0.0))
	gradient.add_point(0.45, color * 0.8 if glow else Color(color, 0.8))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 128
	texture.height = 128
	return texture
