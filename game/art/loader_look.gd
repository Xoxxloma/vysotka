## Task 28, §5: the loader on its own model (assets/characters/loader,
## fixed_t28.glb: its forks are its hands; LeftFork / RightFork, tools/models/
## rig/loader_forks.py). Its forks are held in its body's axes (ForkHold, after
## the clips): carried lifted as it runs, lowered level for the aim and the ram.
## Its clips borrowed onto its skeleton (MixamoClip): it runs on two_cycle_sprint
## (dev1's frames: 4.71 m/s at 2.1 m, x1.27 at 6 m/s, in its height's window);
## the aim and the ram are its rest pose held, leant forward, the forks low (the
## lead: no run keeps up with 14 m/s - the body slides, dust under it); into a
## wall run_to_stop_wall, then dizzy_idle while stunned; its ram run out on the
## open floor run_to_stop, then dizzy; a stun of any other kind dizzy; it stands
## in idle_warden, dies in death_knee. Rules §8як.15's two more: the thrust - the
## forks drawn back level through its windup with the shock worker's jab's draw,
## shot out along the strip at the blow and back; the lift - the forks down to
## the floor through its windup, then swung up over its head and back through
## the hold (the hero carried by Loader._carry). A red beacon on its battery,
## steady as eyes and visors are (the lead: it was the one enemy with no red).
class_name LoaderLook
extends CharacterVisual

enum Mode { MOVE, AIM, RAM, RECOVER, STUN, THRUST, STRUCK, LIFT, TOSS }

const LIBRARY := &"loader"
const CLIP_DIR := "res://art/characters/loader/anims/mixamo/%s.fbx"
const HERO_DIR := "res://art/characters/hero/anims/mixamo/%s.fbx"
const IDLE_PATH := "res://art/characters/boss_triple/anims/mixamo/idle_warden.fbx"
const RUN_CLIP := "two_cycle_sprint"
const WALL_CLIP := "run_to_stop_wall"
const SKID_CLIP := "run_to_stop"
const DIZZY_CLIP := "dizzy_idle"
const IDLE_CLIP := "idle_warden"
const HURT_CLIP := "hurt_body"
const DEATH_CLIP := "death_knee"
const POSE_CLIP := "ram_pose"
const JAB_PATH := "res://art/characters/shock/anims/mixamo/lead_jab_long.fbx"
const JAB_CLIP := "lead_jab_long"
## The thrust: the forks drawn back (model units), shot out at the blow in
## SHOT_SEC to the strip's end, back over the rest of its recovery.
const DRAW_BACK := -0.25
const SHOT_SEC := 0.1
## The lift: the forks' tilt down to the floor, then up over the head and back.
const LIFT_TILT := 12.0
const TOSS_TILT := -150.0
const TOSS_LIFT := 0.6
const LIFT_LEAN := 10.0
## The forks' tines from their bone's head to their tips (model units, the rig's).
const TINE_REACH := 1.4
## (Its run's own pace: MixamoClip.planted_pace on this model, a56d360 - dev1's
## frames' 4.71 m/s at 2.1 m; times its body's growth, the brute's, read from
## its host's grown_scale: the look is ready before the host grows.)
## The poses (ForkHold): the forks' lift as it runs (model units), the leans of
## the aim and the ram (degrees).
const CARRY_LIFT := 0.25
const AIM_LEAN := 8.0
const RAM_LEAN := 16.0
const POSE_SEC := 0.2
## Into the wall: its stop this long, then dizzy.
const WALL_SEC := 0.6
const RECOVER_SEC := 0.6
## The beacon: its size (model units), its red.
const BEACON_RADIUS := 0.07
const BEACON_HEIGHT := 0.1
## Task 30.4, the lead after 0b98992 (the forks shot out on the thrust read as
## loose pieces): a telescopic rod for each fork - ROD_RADII.size() nested steel
## tubes (metres, outer to inner) from its carriage at home (by the hand) to the
## fork where ForkHold slid it, each ROD_OVERLAP into the next; drawn while the
## forks are out past ROD_FROM (model units of ForkHold.reach), hidden at home.
## Toon-lit as the figure is (ArtToon: the characters' layer has its own key);
## no enemy's red line round them (a thin rod would read as a red line).
const ROD_RADII: Array[float] = [0.065, 0.05, 0.036]
const ROD_OVERLAP := 0.08
const ROD_FROM := 0.15
const ROD_COLOR := Color(0.55, 0.57, 0.6)

var mode: Mode = Mode.MOVE
var fork_hold: ForkHold
var beacon: MeshInstance3D
## The forks' rods (one a fork, in fork_hold.forks' order), each its tubes.
var rods: Array[Node3D] = []
var _dizzy_in: float = -1.0
## Seconds in the mode (the thrust's and the toss's motions by it).
var _in_mode: float = 0.0
var jab_blow: float = -1.0

static var _made: Dictionary = {}


func _take_model(scene: Node3D) -> void:
	super._take_model(scene)
	if not has_model() or skeleton == null or animation_player == null:
		return
	var library := AnimationLibrary.new()
	for clip_name: String in [RUN_CLIP, WALL_CLIP, SKID_CLIP, DIZZY_CLIP, IDLE_CLIP, HURT_CLIP, DEATH_CLIP, POSE_CLIP, JAB_CLIP]:
		var clip := _clip(clip_name)
		if clip != null:
			library.add_animation(clip_name, clip)
	animation_player.add_animation_library(LIBRARY, library)
	if library.has_animation(RUN_CLIP):
		walk_animation = library_clip(RUN_CLIP)
		run_animation = library_clip(RUN_CLIP)
		var enemy := host as Enemy
		var grown := enemy.grown_scale() if enemy != null else 1.0
		natural_walk_speed = _pace_of(RUN_CLIP) * model_scale * grown
		natural_run_speed = natural_walk_speed
	if library.has_animation(IDLE_CLIP):
		idle_animation = library_clip(IDLE_CLIP)
	if library.has_animation(DEATH_CLIP):
		death_animation = library_clip(DEATH_CLIP)
		# Task 30.5: from its fall to lying in t2/death_sec (the tier 1 creep's).
		fit_death(DEATH_CLIP)
	if library.has_animation(JAB_CLIP):
		jab_blow = MixamoClip.impact_of(library.get_animation(JAB_CLIP), skeleton)
	_hold_forks()
	_light_beacon()
	_apply_movement(true)


## The clip `clip_name` by its full name in the look's library (as the player knows it).
func library_clip(clip_name: String) -> String:
	return "%s/%s" % [LIBRARY, clip_name]


func _clip(clip_name: String) -> Animation:
	if _made.has(clip_name):
		return _made[clip_name]
	var clip: Animation = null
	if clip_name == POSE_CLIP:
		clip = _rest_pose()
	else:
		var path := HERO_DIR % clip_name
		if clip_name == IDLE_CLIP:
			path = IDLE_PATH
		elif clip_name == JAB_CLIP:
			path = JAB_PATH
		elif clip_name in [RUN_CLIP, WALL_CLIP, SKID_CLIP, DIZZY_CLIP]:
			path = CLIP_DIR % clip_name
		if ResourceLoader.exists(path):
			var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
			var to_model := ArtModel.to_root(skeleton, model)
			# The stops have no In Place: their hips keep only their rise and fall.
			clip = MixamoClip.retarget(load(path) as PackedScene, skeleton, to_model, to_skeleton, MixamoClip.HIPS_HEIGHT)
		if clip == null:
			push_warning("art: the loader's clip %s is missing" % path)
		else:
			var looping := clip_name in [RUN_CLIP, DIZZY_CLIP, IDLE_CLIP]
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


## Its rest pose as a clip of one moment (held for the aim and the ram; the
## lean and the forks are ForkHold's).
func _rest_pose() -> Animation:
	var clip := Animation.new()
	clip.length = 0.1
	var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
	for bone in skeleton.get_bone_count():
		var rest := skeleton.get_bone_rest(bone)
		var track := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track, NodePath("%s:%s" % [to_skeleton, skeleton.get_bone_name(bone)]))
		clip.rotation_track_insert_key(track, 0.0, rest.basis.get_rotation_quaternion())
		if skeleton.get_bone_parent(bone) < 0:
			var place := clip.add_track(Animation.TYPE_POSITION_3D)
			clip.track_set_path(place, NodePath("%s:%s" % [to_skeleton, skeleton.get_bone_name(bone)]))
			clip.position_track_insert_key(place, 0.0, rest.origin)
	return clip


func _hold_forks() -> void:
	var forks: Array[int] = []
	for bone_name: String in ["LeftFork", "RightFork"]:
		var bone := skeleton.find_bone(bone_name)
		if bone >= 0:
			forks.append(bone)
	if forks.is_empty():
		push_warning("art: the loader's model has no fork bones")
		return
	fork_hold = ForkHold.new()
	fork_hold.name = "ForkHold"
	fork_hold.forks = forks
	for bone_name: String in ["mixamorig_Spine", "mixamorig_Spine1", "mixamorig_Spine2"]:
		var bone := skeleton.find_bone(bone_name)
		if bone >= 0:
			fork_hold.spines.append(bone)
	fork_hold.model_axes = ArtModel.to_root(skeleton, model).basis.orthonormalized().inverse()
	fork_hold.lift = CARRY_LIFT
	skeleton.add_child(fork_hold)
	_make_rods()


## Task 30.4: the forks' telescopic rods (ROD_RADII), placed on the drawn pose
## (each time ForkHold has moved them: its modification_processed).
func _make_rods() -> void:
	var steel := StandardMaterial3D.new()
	steel.albedo_color = ROD_COLOR
	for bone in fork_hold.forks:
		var rod := Node3D.new()
		rod.name = "Rod" + String(skeleton.get_bone_name(bone))
		rod.top_level = true
		rod.visible = false
		add_child(rod)
		for i in ROD_RADII.size():
			var tube := MeshInstance3D.new()
			tube.name = "Tube%d" % i
			var mesh := CylinderMesh.new()
			mesh.top_radius = ROD_RADII[i]
			mesh.bottom_radius = ROD_RADII[i]
			mesh.height = 1.0
			mesh.radial_segments = 12
			mesh.rings = 1
			mesh.material = steel
			tube.mesh = mesh
			tube.layers = 1 << (CHARACTER_LAYER - 1)
			tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rod.add_child(tube)
		ArtToon.apply(rod, ArtToon.mode)
		rods.append(rod)
	fork_hold.modification_processed.connect(_place_rods)


func _place_rods() -> void:
	var out := has_model() and fork_hold != null and is_instance_valid(skeleton) and fork_hold.reach > ROD_FROM
	var front := (fork_hold.model_axes * Vector3.BACK).normalized() if fork_hold != null else Vector3.BACK
	for k in rods.size():
		var rod := rods[k]
		rod.visible = out
		if not out:
			continue
		var head := skeleton.get_bone_global_pose(fork_hold.forks[k]).origin
		var to := skeleton.global_transform * head
		var from := skeleton.global_transform * (head - front * fork_hold.reach)
		var along := to - from
		var length := along.length()
		if length < 0.01:
			rod.visible = false
			continue
		var y := along / length
		var x := y.cross(Vector3.UP)
		if x.length() < 0.01:
			x = y.cross(Vector3.RIGHT)
		x = x.normalized()
		rod.global_transform = Transform3D(Basis(x, y, x.cross(y)), from)
		var part := length / ROD_RADII.size()
		for i in ROD_RADII.size():
			var start := maxf(i * part - ROD_OVERLAP, 0.0)
			var end := minf((i + 1) * part + ROD_OVERLAP, length)
			(rod.get_child(i) as Node3D).transform = Transform3D(Basis.from_scale(Vector3(1.0, end - start, 1.0)), Vector3(0.0, (start + end) * 0.5, 0.0))


## The red beacon on the battery's top at its back (its highest vertex behind
## the spine, the model at rest), on Spine2.
func _light_beacon() -> void:
	var skinned: MeshInstance3D = null
	for node in model.find_children("*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).skin != null:
			skinned = node
			break
	var spine := skeleton.find_bone("mixamorig_Spine2")
	if skinned == null or spine < 0:
		return
	var bind := Transform3D.IDENTITY
	for i in skinned.skin.get_bind_count():
		if skinned.skin.get_bind_bone(i) == spine or skinned.skin.get_bind_name(i) == StringName("mixamorig_Spine2"):
			bind = skinned.skin.get_bind_pose(i)
	var back := bind.affine_inverse().origin.z - 0.3
	var top := Vector3(0.0, -INF, 0.0)
	for surface in skinned.mesh.get_surface_count():
		for v: Vector3 in skinned.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
			if v.z < back and v.y > top.y:
				top = v
	if top.y == -INF:
		return
	var holder := BoneAttachment3D.new()
	holder.name = "BeaconBone"
	holder.bone_idx = spine
	skeleton.add_child(holder)
	beacon = MeshInstance3D.new()
	beacon.name = "Beacon"
	var lamp := CylinderMesh.new()
	lamp.top_radius = BEACON_RADIUS * 0.8
	lamp.bottom_radius = BEACON_RADIUS
	lamp.height = BEACON_HEIGHT
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Palette.DANGER
	lamp.material = red
	beacon.mesh = lamp
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon.transform = bind * Transform3D(Basis.IDENTITY, top + Vector3(0.0, BEACON_HEIGHT * 0.5, 0.0))
	holder.add_child(beacon)


func _drive(delta: float) -> void:
	var loader := host as Loader
	if loader != null and has_model():
		var next := _mode_of(loader)
		if next != mode:
			mode = next
			_enter(loader)
		if _dizzy_in > 0.0:
			_dizzy_in -= delta
			if _dizzy_in <= 0.0 and mode == Mode.STUN:
				end_action()
		_in_mode += delta
		_move_forks(loader)
	super._drive(delta)


func _mode_of(loader: Loader) -> Mode:
	if loader.is_stunned():
		return Mode.STUN
	match loader.state:
		Brute.State.CHARGE_WINDUP:
			return Mode.AIM
		Brute.State.CHARGE:
			return Mode.RAM
		Brute.State.RECOVERY:
			return Mode.RECOVER
		Brute.State.PISTON:
			return Mode.THRUST
		Brute.State.JAMMED:
			return Mode.STRUCK
		Brute.State.GRAB_WINDUP:
			return Mode.LIFT
		Brute.State.GRAB_HOLD:
			return Mode.TOSS
	return Mode.MOVE


func _enter(loader: Loader) -> void:
	_dizzy_in = -1.0
	_in_mode = 0.0
	idle_animation = library_clip(IDLE_CLIP)
	if fork_hold != null:
		fork_hold.lean = 0.0
		fork_hold.lift = CARRY_LIFT
		fork_hold.tilt = 0.0
	match mode:
		Mode.AIM, Mode.RAM:
			play_action(library_clip(POSE_CLIP), POSE_SEC, 0.0, 0.0, INF)
			if fork_hold != null:
				fork_hold.lean = AIM_LEAN if mode == Mode.AIM else RAM_LEAN
				fork_hold.lift = 0.0
		Mode.RECOVER:
			play_action(library_clip(SKID_CLIP), RECOVER_SEC, 0.0, -1.0, INF)
			if fork_hold != null:
				fork_hold.lift = 0.0
		Mode.STUN:
			# Dizzy while it lasts (its idle), after its stop: into a wall the
			# wall's, its ram run out the open floor's.
			idle_animation = library_clip(DIZZY_CLIP)
			if fork_hold != null:
				fork_hold.lift = 0.0
			var stop := WALL_CLIP if loader.is_open() else SKID_CLIP
			var seconds := WALL_SEC if loader.is_open() else minf(loader.tune(&"loader/skid"), 1.0)
			if animation_player.has_animation(library_clip(stop)):
				play_action(library_clip(stop), seconds, 0.0, -1.0, INF)
				_dizzy_in = seconds
			else:
				end_action()
		Mode.THRUST:
			if jab_blow > 0.0:
				play_action(library_clip(JAB_CLIP), loader.tune(&"loader/thrust_windup"), 0.0, jab_blow * 0.85, INF)
		Mode.STRUCK:
			if jab_blow > 0.0:
				play_action(library_clip(JAB_CLIP), loader.tune(&"loader/thrust_recovery"), jab_blow * 0.85, -1.0, INF)
		Mode.LIFT, Mode.TOSS:
			play_action(library_clip(POSE_CLIP), POSE_SEC, 0.0, 0.0, INF)
		_:
			end_action()


## The forks through the thrust and the lift (by the seconds in the mode).
func _move_forks(loader: Loader) -> void:
	if fork_hold == null:
		return
	match mode:
		Mode.THRUST:
			var windup := maxf(loader.tune(&"loader/thrust_windup"), 0.001)
			fork_hold.lift = 0.0
			fork_hold.reach = DRAW_BACK * clampf(_in_mode / windup, 0.0, 1.0)
		Mode.STRUCK:
			# Out to the strip's end (its metres in model units), then back.
			var out := loader.tune(&"loader/thrust_length") / maxf(model_scale * loader.body_size, 0.001) - TINE_REACH
			var back := maxf(loader.tune(&"loader/thrust_recovery") - SHOT_SEC, 0.001)
			fork_hold.lift = 0.0
			if _in_mode < SHOT_SEC:
				fork_hold.reach = lerpf(DRAW_BACK, out, _in_mode / SHOT_SEC)
			else:
				fork_hold.reach = lerpf(out, 0.0, clampf((_in_mode - SHOT_SEC) / back, 0.0, 1.0))
		Mode.LIFT:
			var windup := maxf(loader.tune(&"loader/lift_windup"), 0.001)
			var done := clampf(_in_mode / windup, 0.0, 1.0)
			fork_hold.lift = 0.0
			fork_hold.reach = 0.0
			fork_hold.tilt = LIFT_TILT * done
			fork_hold.lean = LIFT_LEAN * done
		Mode.TOSS:
			var hold := maxf(loader.tune(&"loader/lift_hold"), 0.001)
			var done := clampf(_in_mode / hold, 0.0, 1.0)
			fork_hold.tilt = lerpf(LIFT_TILT, TOSS_TILT, done)
			fork_hold.lift = TOSS_LIFT * sin(PI * done)
			fork_hold.lean = LIFT_LEAN * (1.0 - done)
		_:
			fork_hold.reach = 0.0
