## The look of the brute (D-037): it walks and runs on its clips; its blows have
## no clip of their own (Elbow_Strike does not fit them), so they are poses made
## in code on the model: how much it is squashed, how far it leans forward, how
## far it is pushed along its facing.
##
## The circle: it crouches through the windup, then rises sharply and slams the
## body down, and comes back up through its rest. The piston: it leans back through
## the windup, thrusts forward at the blow and stays bent and shaking while jammed.
## The charge (D-040): it hunches low and trembles while its piston hisses, then
## runs leaning hard into it. Stunned (a module, a wall met in a charge): it sags
## and sways. Death: the Dead clip.
## «Наскок» (task 60.9) plays the author's mix of two Mixamo clips (task 60.11,
## brute_leap_clip.gd): its windup, its jump and its open stand after the blow
## each over its state's own time, then back to his stance.
class_name BruteLook
extends CharacterVisual

enum Mode { MOVE, SLAM_WINDUP, SLAM, PISTON_WINDUP, JAMMED, STUN, CHARGE_WINDUP, CHARGE, LEAP, CIRCLE }

## A pose: x = squash (height scale), y = lean forward (radians), z = push forward (metres).
const NEUTRAL := Vector3(1.0, 0.0, 0.0)
const CROUCH := Vector3(0.84, 0.18, 0.0)
const RISE := Vector3(1.12, -0.1, 0.0)
const SLAMMED := Vector3(0.9, 0.35, 0.0)
const LEAN_BACK := Vector3(0.92, -0.25, -0.15)
const THRUST := Vector3(1.05, 0.45, 0.5)
const BENT := Vector3(0.95, 0.35, 0.35)
const SAG := Vector3(0.93, 0.2, 0.0)
const HUNCH := Vector3(0.8, 0.42, -0.1)
const RAM := Vector3(0.96, 0.5, 0.15)
## The hunch trembles this much while the piston hisses.
const TREMBLE := 0.025
## Task 25, section 8 (the author: «замах тарана и поршня выглядит как медленное
## заклинание»): the piston's lean back and the ram's hunch reached in this long,
## at a blow's own speed, then held - trembling, the piston hissing and steaming -
## to the windup's end (`brute/piston_windup`, `brute/charge_windup` unchanged).
const WINDUP_TO_POSE := 0.25
## The tremble comes up over this long once the pose is held.
const TREMBLE_IN := 0.1
## The piston's steam: from its end (the right hand's bone), while a windup holds.
const STEAM_BONE := "mixamorig_RightHand"
const STEAM_COLOR := Color(0.9, 0.91, 0.93, 0.6)
## Standing, his stance: the grab clip's first frame (feet together), held - the
## model has no idle of its own (a walk's frame stood frozen under the windups).
const STANCE := "stance"
## The slam: the rise takes RISE_SEC, the blow down SLAM_SEC, the way back BACK_SEC.
const RISE_SEC := 0.07
const SLAM_SEC := 0.09
const BACK_SEC := 0.45
const THRUST_SEC := 0.06
const SHAKE := 0.02
const SWAY := 0.06
## How fast a pose follows its target outside the blows (per second).
const FOLLOW := 12.0

## The grab of the hero (the critic's review of the run 1): the arms rise
## through the windup, stay up while he is held, and come down with the throw
## in ARMS_DOWN_SEC (ArmsRaise over the animation).
const ARMS_DOWN_SEC := 0.15
## Rules §8г.22: the grab is the author's Mixamo «Grab And Slam» on the brute's
## skeleton (MixamoClip) - its catch (the hands furthest out in front) at the
## end of the windup (`brute/grab_windup`), its slam (the hands lowest after)
## at the end of the hold (`brute/grab_hold`), the rest of it the way back in
## GRAB_BACK_SEC. With it the arms are the clip's, not ArmsRaise's.
const GRAB_DIR := "res://art/characters/brute/anims/mixamo"
const GRAB_CLIP := "grab_slam"
const GRAB_LIBRARY := "brute_mixamo"
const GRAB_BACK_SEC := 0.4
const GRAB_SAMPLES := 48
## The lead: the dip between the lift and the heave is cut (one slam): the
## hands' tops LIFT_MIN over their height at the catch, the joint CUT_BLEND long.
const LIFT_MIN := 0.2
const CUT_BLEND := 0.25
const HANDS: Array[String] = ["mixamorig_LeftHand", "mixamorig_RightHand"]
## The lead: through the windup the piston arm stays down and forward - the
## grab must not look like the piston's blow; the clip has the body, the legs
## and the left arm till the catch, all of it after.
const HEAD := "mixamorig_Head"
const PISTON_BONES: Array[String] = ["mixamorig_RightShoulder", "mixamorig_RightArm", "mixamorig_RightForeArm", "mixamorig_RightHand"]
const WINDUP_SUFFIX := "_windup"
## The plan 26 A1 sheet (the lead after 4d7b83a): the author's «рука в бинтах
## деформированная» in his «длинная атака» - in the grab his bandaged left fist
## bent 102 degrees off its forearm and its skin folded; held to WRIST_MAX
## (MixamoClip.clamp_bend) it goes on the forearm's line. Its wrist stays where it
## was: the catch and the slam (found by the hands' places) are as before.
const LEFT_HAND := "mixamorig_LeftHand"
const WRIST_MAX := 70.0
## The lead after 95dabcb: his own (Meshy) clips the fist bends past it in - his
## walk (on screen most of the time; 89 degrees), his deaths (89, 83) - held as
## well. The probe: the fist's lowest point over the floor the same in each, the
## clamp taking it lower by 4 cm at most, a metre up. One import of the model
## for every wearer: clamped in place, once more a no-op.
const OWN_HELD: Array[String] = ["Walking", "Dead", "Fall_Dead_from_Abdominal_Injury"]

## Task 60.11 (the author: «ясен хуй нам нужна анимация», then «4» on the sheet of
## mixes): «Наскок» as the mix of «Mutant Jump Attack» (its crouch and takeoff, its
## flight low) and «Mutant Punch» (the piston's blow at the landing).
const LEAP_CLIP := "leap"
const LEAP_SOURCES: Array[String] = ["mutant_jump_attack", "mutant_punch"]
const LEAP_MIX := preload("res://art/brute_leap_clip.gd")
## Task 68.6 (the author: «удар вокруг — нужна другая анимация»): the circle's clip
## by `brute/circle_clip` (brute_circle_clip.gd; 0 - the code's poses above).
const CIRCLE_MIX := preload("res://art/brute_circle_clip.gd")
const CIRCLE_CLIP := "circle_%d"

## The clip on the brute's skeleton and its seconds, once a process.
static var _grab: Animation
static var _grab_catch: float = -1.0
static var _grab_slam: float = -1.0
static var _grab_windup: Animation
static var _leap: Animation
## Task 68.6: the circle's clips made, by variant.
static var _circles: Dictionary[int, Animation] = {}
## Task 35 (dev3's wave-entry frame, the first brutes' batch ~15 ms): his own
## clips held once a process (one import of the model for every wearer - each
## body clamped them again, a no-op that walked every key), by their ids.
static var _wrists_held: Dictionary = {}
## The steam's puff, paint and fade made once a process and kept: a body's own
## (a new particle material each) went with the last brute of a wave and its
## shader was compiled anew at the next (33.11e: 16-35 ms in a window).
static var _steam_mesh: QuadMesh
static var _steam_paint: StandardMaterial3D
static var _steam_fade: Gradient

var mode: Mode = Mode.MOVE
## The pose shown now (see NEUTRAL).
var pose: Vector3 = NEUTRAL
## How far the arms are raised now, 0..1 (the grab).
var arms: float = 0.0
var _mode_time: float = 0.0
var _base_scale: Vector3 = Vector3.ONE
var _arms_raise: ArmsRaise
## Its grab clip on its player ("" without it) and the state it plays for.
var grab_clip: String = ""
var grab_catch: float = -1.0
var grab_slam: float = -1.0
var grab_windup_clip: String = ""
var _grab_state: int = -1
## «Наскок»'s clip on its player ("" without it), the state it played for, and
## whether the open stand now is the leap's (JAMMED after LEAP).
var leap_clip: String = ""
var _leap_state: int = -1
var _leap_open: bool = false
## Task 68.6: the state the circle's clip was last chosen for; whether it plays.
var _circle_state: int = -1
var _circle_on: bool = false
## Task 25, section 8: the piston's steam (null without a model).
var _steam: CPUParticles3D


func _ready() -> void:
	super._ready()
	if has_model():
		_base_scale = model.scale
		if skeleton != null:
			_arms_raise = ArmsRaise.new()
			_arms_raise.name = "ArmsRaise"
			_arms_raise.front = self
			skeleton.add_child(_arms_raise)
			_load_grab()
			_load_leap()
			_hold_left_wrist()
			_add_steam()
			# Standing from the start: his stance now (it is set after the base's first look).
			_apply_movement(true)


## His own clips of OWN_HELD with the bandaged fist held to WRIST_MAX.
func _hold_left_wrist() -> void:
	for clip_name in OWN_HELD:
		if animation_player.has_animation(clip_name):
			var clip := animation_player.get_animation(clip_name)
			if _wrists_held.has(clip.get_instance_id()):
				continue
			MixamoClip.clamp_bend(clip, skeleton, LEFT_HAND, WRIST_MAX)
			_wrists_held[clip.get_instance_id()] = true


## The modifier that raises the arms; null without a model.
func arms_raise() -> ArmsRaise:
	return _arms_raise


func _drive(delta: float) -> void:
	var brute := host as Brute
	if brute != null and has_model():
		# First: the leap's open stand is known before the mode is chosen.
		_play_leap(brute)
		_play_circle(brute)
		var next := _mode_of(brute)
		if next != mode:
			mode = next
			_mode_time = 0.0
		_mode_time += delta
		_pose(brute, delta)
		_apply_pose()
		_raise_arms(brute, delta)
		_play_grab(brute)
		_hiss_steam()
	super._drive(delta)


func _mode_of(brute: Brute) -> Mode:
	if brute.is_stunned():
		return Mode.STUN
	if not leap_clip.is_empty() and (brute.state == Brute.State.LEAP_WINDUP or brute.state == Brute.State.LEAP
			or (brute.state == Brute.State.JAMMED and _leap_open)):
		# Task 60.11: the clip moves him; the code's poses stand aside.
		return Mode.LEAP
	if _circle_on:
		return Mode.CIRCLE
	match brute.state:
		Brute.State.TELEGRAPH:
			return Mode.SLAM_WINDUP
		Brute.State.RECOVERY:
			return Mode.SLAM
		Brute.State.PISTON, Brute.State.LEAP_WINDUP:
			# Task 60.9: «Наскок» winds up as the piston (leaning back, its arm hissing).
			return Mode.PISTON_WINDUP
		Brute.State.JAMMED:
			return Mode.JAMMED
		Brute.State.CHARGE_WINDUP:
			return Mode.CHARGE_WINDUP
		Brute.State.CHARGE, Brute.State.LEAP:
			return Mode.CHARGE
	return Mode.MOVE


func _pose(brute: Brute, delta: float) -> void:
	match mode:
		Mode.SLAM_WINDUP:
			var total := brute.tune(&"brute/telegraph")
			pose = NEUTRAL.lerp(CROUCH, clampf(_mode_time / total, 0.0, 1.0) if total > 0.0 else 1.0)
		Mode.SLAM:
			if _mode_time < RISE_SEC:
				pose = CROUCH.lerp(RISE, _mode_time / RISE_SEC)
			elif _mode_time < RISE_SEC + SLAM_SEC:
				pose = RISE.lerp(SLAMMED, (_mode_time - RISE_SEC) / SLAM_SEC)
			else:
				pose = SLAMMED.lerp(NEUTRAL, ease(clampf((_mode_time - RISE_SEC - SLAM_SEC) / BACK_SEC, 0.0, 1.0), 0.5))
		Mode.PISTON_WINDUP:
			pose = _held(LEAN_BACK)
		Mode.JAMMED:
			if _mode_time < THRUST_SEC:
				pose = LEAN_BACK.lerp(THRUST, _mode_time / THRUST_SEC)
			else:
				var settle := clampf((_mode_time - THRUST_SEC) / 0.2, 0.0, 1.0)
				pose = THRUST.lerp(BENT, settle) + Vector3(0.0, sin(_mode_time * 40.0) * SHAKE, 0.0)
		Mode.CHARGE_WINDUP:
			pose = _held(HUNCH)
		Mode.CHARGE:
			pose = pose.lerp(RAM, clampf(delta * FOLLOW * 2.0, 0.0, 1.0))
		Mode.STUN:
			pose = pose.lerp(SAG, clampf(delta * FOLLOW, 0.0, 1.0))
		Mode.MOVE, Mode.LEAP, Mode.CIRCLE:
			pose = pose.lerp(NEUTRAL, clampf(delta * FOLLOW, 0.0, 1.0))


## Task 25, section 8: a windup's pose - `target` in WINDUP_TO_POSE (eased out, a
## blow's speed), then held, trembling.
func _held(target: Vector3) -> Vector3:
	var share := clampf(_mode_time / WINDUP_TO_POSE, 0.0, 1.0)
	share = 1.0 - (1.0 - share) * (1.0 - share)
	var shake := clampf((_mode_time - WINDUP_TO_POSE) / TREMBLE_IN, 0.0, 1.0)
	return NEUTRAL.lerp(target, share) + Vector3(sin(_mode_time * 55.0) * TREMBLE * shake, 0.0, 0.0)


## True while a windup's pose is held (its piston hisses and steams).
func holding_windup() -> bool:
	if mode == Mode.LEAP:
		# «Наскок»'s windup: its piston hisses as the piston's did.
		return _leap_state == int(Brute.State.LEAP_WINDUP) and _mode_time >= WINDUP_TO_POSE * 0.5
	return (mode == Mode.PISTON_WINDUP or mode == Mode.CHARGE_WINDUP) and _mode_time >= WINDUP_TO_POSE * 0.5


## The piston's steam: soft puffs from its end, rising and thinning (ChamberFx's
## lit sprites; steam is the world's white-grey, no signal).
func _add_steam() -> void:
	if skeleton == null or skeleton.find_bone(STEAM_BONE) < 0:
		return
	var holder := BoneAttachment3D.new()
	holder.name = "PistonSteam"
	holder.bone_name = STEAM_BONE
	skeleton.add_child(holder)
	_steam = CPUParticles3D.new()
	_steam.name = "Steam"
	_steam.emitting = false
	# Its puffs ride with him (he stands through a windup): none left hanging
	# behind his back as his pose leans and trembles.
	_steam.local_coords = true
	_steam.amount = 14
	_steam.lifetime = 0.5
	_steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_steam.emission_sphere_radius = 0.08
	_steam.direction = Vector3.UP
	_steam.spread = 50.0
	_steam.initial_velocity_min = 0.8
	_steam.initial_velocity_max = 1.6
	_steam.damping_min = 1.0
	_steam.damping_max = 2.0
	_steam.gravity = Vector3(0.0, 0.6, 0.0)
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.5))
	grow.add_point(Vector2(1.0, 1.8))
	_steam.scale_amount_curve = grow
	if _steam_mesh == null:
		_steam_mesh = ChamberFx._soft_puff(0.4)
		_steam_paint = ChamberFx._soft_particles()
		_steam_fade = ChamberFx._fading(STEAM_COLOR)
	_steam.mesh = _steam_mesh
	_steam.material_override = _steam_paint
	_steam.color = STEAM_COLOR
	_steam.color_ramp = _steam_fade
	holder.add_child(_steam)


## The piston's steam on while a windup holds.
func _hiss_steam() -> void:
	if _steam != null:
		_steam.emitting = holding_windup()


## The steam's particles (tests; null without a model).
func steam() -> CPUParticles3D:
	return _steam


func _apply_pose() -> void:
	model.scale = Vector3(_base_scale.x, _base_scale.y * pose.x, _base_scale.z)
	model.rotation.x = pose.y
	model.rotation.z = sin(_mode_time * 3.0) * SWAY if mode == Mode.STUN else 0.0
	# The model looks along -Z of this node: forward is -Z.
	model.position = Vector3(0.0, 0.0, -pose.z)


## The arms with the grab: up through the windup (as far as it has gone), up while
## the hero is held, down in ARMS_DOWN_SEC after.
func _raise_arms(brute: Brute, delta: float) -> void:
	match brute.state:
		Brute.State.GRAB_WINDUP:
			var total := brute.tune(&"brute/grab_windup")
			arms = clampf(1.0 - brute.grab_left() / total, 0.0, 1.0) if total > 0.0 else 1.0
		Brute.State.GRAB_HOLD:
			arms = 1.0
		_:
			arms = move_toward(arms, 0.0, delta / ARMS_DOWN_SEC)
	if not grab_clip.is_empty():
		# §8г.22: the clip raises them.
		arms = 0.0
	if _arms_raise != null:
		_arms_raise.amount = arms


## §8г.22: the windup plays the clip to its catch, the hold to its slam.
func _play_grab(brute: Brute) -> void:
	if grab_clip.is_empty():
		return
	var state := int(brute.state)
	if state == _grab_state:
		return
	var was := _grab_state
	_grab_state = state
	match brute.state:
		Brute.State.GRAB_WINDUP:
			play_action(grab_windup_clip, brute.tune(&"brute/grab_windup"), 0.0, grab_catch, INF)
		Brute.State.GRAB_HOLD:
			play_action(grab_clip, brute.tune(&"brute/grab_hold"), grab_catch, grab_slam, INF)
		_:
			if was == int(Brute.State.GRAB_HOLD) and current_action() == grab_clip:
				play_action(grab_clip, GRAB_BACK_SEC, grab_slam, -1.0)
			elif was == int(Brute.State.GRAB_WINDUP) and current_action() == grab_windup_clip:
				end_action()


## Task 60.11: «Наскок»'s parts, each over its state's time - the windup to the
## takeoff, the jump to the blow (`brute/leap_sec`), the open stand after it (its
## JAMMED, `brute/leap_recovery` × rest_scale) - then his movement again.
func _play_leap(brute: Brute) -> void:
	if leap_clip.is_empty():
		return
	var state := int(brute.state)
	if state == _leap_state:
		return
	var was := _leap_state
	_leap_state = state
	_leap_open = false
	match brute.state:
		Brute.State.LEAP_WINDUP:
			play_action(leap_clip, brute.tune(&"brute/leap_windup"), 0.0, LEAP_MIX.WINDUP_END, INF)
		Brute.State.LEAP:
			play_action(leap_clip, brute.tune(&"brute/leap_sec"), LEAP_MIX.WINDUP_END, LEAP_MIX.LAND, INF)
		Brute.State.JAMMED when was == int(Brute.State.LEAP):
			_leap_open = true
			play_action(leap_clip, brute.tune(&"brute/leap_recovery") * brute.rest_scale(), LEAP_MIX.LAND, LEAP_MIX.END)
		_:
			if current_action() == leap_clip:
				end_action()


## Task 68.6: the circle by its clip (`brute/circle_clip` not 0) - the windup to its
## blow over `brute/telegraph`, the pause after it over `brute/recovery` × rest_scale;
## «Об пол» throws dust round to the circle's edge at the blow.
func _play_circle(brute: Brute) -> void:
	var state := int(brute.state)
	if state == _circle_state:
		return
	var was := _circle_state
	var on := _circle_on
	_circle_state = state
	_circle_on = false
	match brute.state:
		Brute.State.TELEGRAPH:
			var variant := int(brute.tune(&"brute/circle_clip"))
			var clip := _circle_clip(variant)
			_circle_on = not clip.is_empty() and play_action(clip, brute.tune(&"brute/telegraph"), 0.0, CIRCLE_MIX.BLOW, INF)
		Brute.State.RECOVERY when on and was == int(Brute.State.TELEGRAPH):
			_circle_on = play_action(current_action(), brute.tune(&"brute/recovery") * brute.rest_scale(), CIRCLE_MIX.BLOW, CIRCLE_MIX.END)
			if current_action() == _circle_name(CIRCLE_MIX.FLOOR) and brute.get_parent() != null:
				ChamberFx.dust_ring(brute.get_parent(), brute.slam_centre(), brute.tune(&"brute/slam_radius") * brute.body_size)
		_:
			if on:
				end_action()


func _circle_name(variant: int) -> String:
	return "%s/%s" % [GRAB_LIBRARY, CIRCLE_CLIP % variant]


## The circle's clip of `variant` on its player ("" for 0 or without its source).
func _circle_clip(variant: int) -> String:
	if variant <= 0 or not CIRCLE_MIX.SOURCES.has(variant):
		return ""
	if not _circles.has(variant):
		var path: String = CIRCLE_MIX.SOURCES[variant]
		if not ResourceLoader.exists(path):
			return ""
		var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
		var source := MixamoClip.retarget(load(path) as PackedScene, skeleton, ArtModel.to_root(skeleton, model), to_skeleton, MixamoClip.HIPS_ALL)
		var made := CIRCLE_MIX.make(variant, source, skeleton)
		if made == null:
			return ""
		MixamoClip.clamp_bend(made, skeleton, LEFT_HAND, WRIST_MAX)
		_circles[variant] = made
	var library: AnimationLibrary
	if animation_player.has_animation_library(GRAB_LIBRARY):
		library = animation_player.get_animation_library(GRAB_LIBRARY)
	else:
		library = AnimationLibrary.new()
		animation_player.add_animation_library(GRAB_LIBRARY, library)
	var clip_name := CIRCLE_CLIP % variant
	if not library.has_animation(clip_name):
		library.add_animation(clip_name, _circles[variant])
	return _circle_name(variant)


## The author's two clips on this brute's skeleton, mixed (brute_leap_clip.gd).
func _load_leap() -> void:
	if _leap == null:
		var clips: Array[Animation] = []
		var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
		for source in LEAP_SOURCES:
			var path := GRAB_DIR.path_join(source + ".fbx")
			if not ResourceLoader.exists(path):
				return
			var clip := MixamoClip.retarget(load(path) as PackedScene, skeleton, ArtModel.to_root(skeleton, model), to_skeleton, MixamoClip.HIPS_ALL)
			if clip == null:
				return
			clips.append(clip)
		_leap = LEAP_MIX.make(clips[0], clips[1], skeleton)
		MixamoClip.clamp_bend(_leap, skeleton, LEFT_HAND, WRIST_MAX)
	var library: AnimationLibrary
	if animation_player.has_animation_library(GRAB_LIBRARY):
		library = animation_player.get_animation_library(GRAB_LIBRARY)
	else:
		library = AnimationLibrary.new()
		animation_player.add_animation_library(GRAB_LIBRARY, library)
	if not library.has_animation(LEAP_CLIP):
		library.add_animation(LEAP_CLIP, _leap)
	leap_clip = "%s/%s" % [GRAB_LIBRARY, LEAP_CLIP]


## The author's clip on this brute's skeleton, its catch and slam found.
func _load_grab() -> void:
	var path := GRAB_DIR.path_join(GRAB_CLIP + ".fbx")
	if _grab == null:
		if not ResourceLoader.exists(path):
			return
		var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
		_grab = MixamoClip.retarget(load(path) as PackedScene, skeleton, ArtModel.to_root(skeleton, model), to_skeleton, MixamoClip.HIPS_HEIGHT)
		if _grab == null:
			return
		# Found on the clip as made (its victim before it at the catch), then
		# its turn taken out.
		_grab_catch = MixamoClip.impact_of(_grab, skeleton)
		_grab_slam = _lowest_hands_after(_grab, skeleton, _grab_catch)
		if _grab_catch > 0.0 and _grab_slam > _grab_catch:
			# The lead: one slam - the dip between the lift and the heave cut.
			var tops := _lift_tops(_grab, skeleton, _grab_catch, _grab_slam)
			if tops.x > 0.0 and tops.y > tops.x + CUT_BLEND:
				_grab = _cut(_grab, tops.x, tops.y, CUT_BLEND)
				_grab_slam -= tops.y - tops.x - CUT_BLEND
			_face_forward(_grab, skeleton, _grab_catch, _grab_slam)
		MixamoClip.clamp_bend(_grab, skeleton, LEFT_HAND, WRIST_MAX)
		# The piston's arm held at the clip's first frame (hanging down and
		# forward): its keys but the first gone. (Removed tracks would leave the
		# arm where the last animation put it.)
		_grab_windup = _grab.duplicate(true) as Animation
		for track in _grab_windup.get_track_count():
			var bone := String(_grab_windup.track_get_path(track).get_concatenated_subnames())
			if PISTON_BONES.has(bone) or bone.begins_with("mixamorig_RightHand"):
				for key in range(_grab_windup.track_get_key_count(track) - 1, 0, -1):
					_grab_windup.track_remove_key(track, key)
	if _grab_catch <= 0.0 or _grab_slam <= _grab_catch:
		return
	var library: AnimationLibrary
	if animation_player.has_animation_library(GRAB_LIBRARY):
		library = animation_player.get_animation_library(GRAB_LIBRARY)
	else:
		library = AnimationLibrary.new()
		animation_player.add_animation_library(GRAB_LIBRARY, library)
	if not library.has_animation(GRAB_CLIP):
		library.add_animation(GRAB_CLIP, _grab)
		library.add_animation(GRAB_CLIP + WINDUP_SUFFIX, _grab_windup)
	# Task 25, section 8: standing, his stance - the clip's first frame, held.
	if not library.has_animation(STANCE):
		var stance := _grab.duplicate(true) as Animation
		for track in stance.get_track_count():
			for key in range(stance.track_get_key_count(track) - 1, 0, -1):
				stance.track_remove_key(track, key)
		stance.length = 1.0
		stance.loop_mode = Animation.LOOP_LINEAR
		library.add_animation(STANCE, stance)
	idle_animation = "%s/%s" % [GRAB_LIBRARY, STANCE]
	grab_clip = "%s/%s" % [GRAB_LIBRARY, GRAB_CLIP]
	grab_windup_clip = grab_clip + WINDUP_SUFFIX
	grab_catch = _grab_catch
	grab_slam = _grab_slam


## The lead: the slam is before the brute (§7). As made, the clip catches
## its victim before it, then turns its hips some 120° and slams him behind
## it (measured). Its windup is kept; from the catch to the slam its hips turn
## evenly from their heading at the catch to the one that bends it straight
## forward at the slam (its head before its hips), its own sway in between
## taken out; after the slam they keep that heading.
static func _face_forward(clip: Animation, skeleton: Skeleton3D, catch_at: float, slam_at: float) -> void:
	var hips := skeleton.find_bone(MixamoClip.HIPS)
	var head := skeleton.find_bone(HEAD)
	if hips < 0 or head < 0:
		return
	var parent := skeleton.get_bone_parent(hips)
	var above := skeleton.get_bone_global_rest(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
	var at_catch: Dictionary = MixamoClip.pose_at(clip, skeleton, catch_at)
	var at_slam: Dictionary = MixamoClip.pose_at(clip, skeleton, slam_at)
	var from := _yaw_of((at_catch[hips] as Transform3D).basis.get_rotation_quaternion())
	var bend := (at_slam[head] as Transform3D).origin - (at_slam[hips] as Transform3D).origin
	var to := _yaw_of((at_slam[hips] as Transform3D).basis.get_rotation_quaternion()) - atan2(bend.x, bend.z)
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D or String(clip.track_get_path(track).get_concatenated_subnames()) != MixamoClip.HIPS:
			continue
		for key in clip.track_get_key_count(track):
			var time := clip.track_get_key_time(track, key)
			if time <= catch_at:
				continue
			var heading := lerp_angle(from, to, smoothstep(catch_at, slam_at, time))
			var turned := above * (clip.track_get_key_value(track, key) as Quaternion)
			var back := Quaternion(Vector3.UP, angle_difference(_yaw_of(turned), heading))
			clip.track_set_key_value(track, key, (above.inverse() * back * turned).normalized())


## Where a turn points its forward (+Z) round the up axis.
static func _yaw_of(turn: Quaternion) -> float:
	var forward := Basis(turn).z
	return atan2(forward.x, forward.z)


## The lead: the held hero is in the clip's hands - the middle of its hands
## now (world); INF without the clip.
func grab_hands() -> Vector3:
	if grab_clip.is_empty() or skeleton == null or not is_inside_tree():
		return Vector3.INF
	var middle := Vector3.ZERO
	for hand in HANDS:
		var bone := skeleton.find_bone(hand)
		if bone < 0:
			return Vector3.INF
		middle += skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin * (1.0 / HANDS.size())
	return middle


## The slam after `from`: the hands lifted highest (the hero up), then lowest
## after that (him down on the floor), sampled.
static func _lowest_hands_after(clip: Animation, skeleton: Skeleton3D, from: float) -> float:
	var times: Array[float] = []
	var heights: Array[float] = []
	for i in GRAB_SAMPLES + 1:
		var at := from + (clip.length - from) * float(i) / GRAB_SAMPLES
		times.append(at)
		heights.append(_hands_height(clip, skeleton, at))
	var peak := 0
	for i in heights.size():
		if heights[i] > heights[peak]:
			peak = i
	var low := peak
	for i in range(peak + 1, heights.size()):
		if heights[i] < heights[low]:
			low = i
	return times[low]


## The lead: the clip lifts its victim, lowers him to the floor, heaves him
## up again and slams him - one slam wanted. The hands' first top after `from`
## (the lift) and their last before `to` (the heave), each LIFT_MIN over their
## height at `from`; -1 each without.
static func _lift_tops(clip: Animation, skeleton: Skeleton3D, from: float, to: float) -> Vector2:
	var times: Array[float] = []
	var heights: Array[float] = []
	for i in GRAB_SAMPLES + 1:
		var at := lerpf(from, to, float(i) / GRAB_SAMPLES)
		times.append(at)
		heights.append(_hands_height(clip, skeleton, at))
	var first := -1.0
	var last := -1.0
	for i in range(1, heights.size() - 1):
		if heights[i] >= heights[i - 1] and heights[i] >= heights[i + 1] and heights[i] > heights[0] + LIFT_MIN:
			if first < 0.0:
				first = times[i]
			last = times[i]
	return Vector2(first, last)


## `clip` without its stretch from `from` to `to`: the keys after it come
## `blend` after `from`, the poses at both ends kept (their keys between them
## smooth the joint).
static func _cut(clip: Animation, from: float, to: float, blend: float) -> Animation:
	var shift := to - from - blend
	var out := Animation.new()
	out.length = clip.length - shift
	out.loop_mode = clip.loop_mode
	for track in clip.get_track_count():
		var type := clip.track_get_type(track)
		var copy := out.add_track(type)
		out.track_set_path(copy, clip.track_get_path(track))
		out.track_set_interpolation_type(copy, clip.track_get_interpolation_type(track))
		for key in clip.track_get_key_count(track):
			var time := clip.track_get_key_time(track, key)
			if time < from:
				out.track_insert_key(copy, time, clip.track_get_key_value(track, key))
			elif time > to:
				out.track_insert_key(copy, time - shift, clip.track_get_key_value(track, key))
		match type:
			Animation.TYPE_ROTATION_3D:
				out.track_insert_key(copy, from, clip.rotation_track_interpolate(track, from))
				out.track_insert_key(copy, from + blend, clip.rotation_track_interpolate(track, to))
			Animation.TYPE_POSITION_3D:
				out.track_insert_key(copy, from, clip.position_track_interpolate(track, from))
				out.track_insert_key(copy, from + blend, clip.position_track_interpolate(track, to))
			Animation.TYPE_SCALE_3D:
				out.track_insert_key(copy, from, clip.scale_track_interpolate(track, from))
				out.track_insert_key(copy, from + blend, clip.scale_track_interpolate(track, to))
	return out


## The middle of the hands' heights with `clip` at `at` (the skeleton's space).
static func _hands_height(clip: Animation, skeleton: Skeleton3D, at: float) -> float:
	var poses: Dictionary = MixamoClip.pose_at(clip, skeleton, at)
	var height := 0.0
	for hand in HANDS:
		# pose_at keys its poses by the bones' indices.
		var bone := skeleton.find_bone(hand)
		if poses.has(bone):
			height += (poses[bone] as Transform3D).origin.y / HANDS.size()
	return height
