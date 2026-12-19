## Task 28, §5: the shock worker on its own model (assets/characters/shock,
## fixed_t28.glb: stooped, a piston for its right hand, a claw for its left, a
## pack with hoses; its pack painted pure yellow, rules §8як.14 - the author's
## choice of the three alike from above). Its clips are borrowed (MixamoClip):
## it runs on running_lean (Mixamo, af409aa: a stooped run; dev1's frames),
## its blow is lead_jab_long (a jab with a lunge; mirrored when its striking
## hand is the left - the piston is its right), stands in the hero's
## idle_fight, a stun knocks it down (the loader's «stunned», held at its lowest),
## thrown it flies the same, held it hangs in hurt_body, it dies in death_knee.
## The creep's states drive it as they drive the creep's look (Creep: windup,
## lunge, recovery, feint). Its growth (Shock: redder, bigger) is the host's.
## shock/yellow_hold (F1, 1/0): its toon keeps the pack's yellow whole
## (toon.gdshader's yellow window) or greys it as every other colour.
class_name ShockLook
extends CharacterVisual

enum Mode { MOVE, WINDUP, LUNGE, RECOVERY, FEINT, STUN, HELD, THROWN }

const LIBRARY := &"shock"
const RUN_PATH := "res://art/characters/shock/anims/mixamo/running_lean.fbx"
const RUN_CLIP := "running_lean"
## (Its run's own pace: MixamoClip.planted_pace on this model, a56d360 - dev1's
## frames' 4.71 m/s; x1.40 at 6.6, its height's window's edge, §8як.14. A
## borrowed clip has no travel of its own for ArtModel.natural_speed.)
const JAB_PATH := "res://art/characters/shock/anims/mixamo/lead_jab_long.fbx"
const JAB_CLIP := "lead_jab_long"
const FALL_PATH := "res://art/characters/loader/anims/mixamo/stunned.fbx"
const FALL_CLIP := "stunned"
const HERO_DIR := "res://art/characters/hero/anims/mixamo/%s.fbx"
const IDLE_CLIP := "idle_fight"
const HURT_CLIP := "hurt_body"
const DEATH_CLIP := "death_knee"
## The jab: drawn back by WINDUP_SHARE of the way to its blow over the
## telegraph, through the blow in the lunge, the rest the way back.
const WINDUP_SHARE := 0.85
const BLOW_AFTER := 0.15
const RECOVERY_SEC := 0.35
## A feint: from this share of the draw to its end, quick.
const FEINT_FROM := 0.4
## The fall of a stun and of a throw, to its lowest; held there.
const FALL_SEC := 0.4
const THROWN_SEC := 0.45
const HURT_AT := 0.5
const YELLOW_KEY := &"shock/yellow_hold"
const HANDS: Array[String] = ["mixamorig_LeftHand", "mixamorig_RightHand"]

var mode: Mode = Mode.MOVE
## Task 81.5: a stun that did not knock it down - it stands and sways (art/stun_sway.gd).
const STUN_SWAY := preload("res://art/stun_sway.gd")
var sway: STUN_SWAY = STUN_SWAY.new(self)
## The jab's blow (seconds of its clip, the striking hand furthest out front).
var jab_blow: float = -1.0
## True when lead_jab_long struck with the left hand and was mirrored.
var jab_mirrored: bool = false
## The fall's lowest moment (its hips lowest).
var fall_down: float = -1.0

## The clips put on this model's skeleton, shared by every shock worker: clip
## name -> [Animation, blow or lowest moment, mirrored].
static var _made: Dictionary = {}


func _take_model(scene: Node3D) -> void:
	super._take_model(scene)
	if not has_model() or skeleton == null or animation_player == null:
		return
	var library := AnimationLibrary.new()
	for clip_name: String in [RUN_CLIP, JAB_CLIP, FALL_CLIP, IDLE_CLIP, HURT_CLIP, DEATH_CLIP]:
		var made := _clip(clip_name)
		if made.is_empty():
			continue
		library.add_animation(clip_name, made[0] as Animation)
		if clip_name == JAB_CLIP:
			jab_blow = float(made[1])
			jab_mirrored = bool(made[2])
		elif clip_name == FALL_CLIP:
			fall_down = float(made[1])
	animation_player.add_animation_library(LIBRARY, library)
	if library.has_animation(RUN_CLIP):
		walk_animation = _named(RUN_CLIP)
		run_animation = _named(RUN_CLIP)
		natural_walk_speed = _pace_of(RUN_CLIP) * model_scale
		natural_run_speed = natural_walk_speed
	if library.has_animation(IDLE_CLIP):
		idle_animation = _named(IDLE_CLIP)
	if library.has_animation(DEATH_CLIP):
		death_animation = _named(DEATH_CLIP)
		# Task 30.5: from its fall to lying in t2/death_sec (the tier 1 creep's).
		fit_death(DEATH_CLIP)
	_hold_yellow()
	if not Tuning.value_changed.is_connected(_on_tuning):
		Tuning.value_changed.connect(_on_tuning)
	_apply_movement(true)


func _exit_tree() -> void:
	if Tuning.value_changed.is_connected(_on_tuning):
		Tuning.value_changed.disconnect(_on_tuning)


func _named(clip_name: String) -> String:
	return "%s/%s" % [LIBRARY, clip_name]


## `clip_name` on this model's skeleton, made once for every shock worker.
func _clip(clip_name: String) -> Array:
	if _made.has(clip_name):
		return _made[clip_name]
	var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
	var to_model := ArtModel.to_root(skeleton, model)
	var clip: Animation = null
	match clip_name:
		RUN_CLIP:
			if ResourceLoader.exists(RUN_PATH):
				clip = MixamoClip.retarget(load(RUN_PATH) as PackedScene, skeleton, to_model, to_skeleton, MixamoClip.HIPS_HEIGHT)
		JAB_CLIP:
			if ResourceLoader.exists(JAB_PATH):
				clip = MixamoClip.retarget(load(JAB_PATH) as PackedScene, skeleton, to_model, to_skeleton, MixamoClip.HIPS_HEIGHT)
		FALL_CLIP:
			if ResourceLoader.exists(FALL_PATH):
				clip = MixamoClip.retarget(load(FALL_PATH) as PackedScene, skeleton, to_model, to_skeleton, MixamoClip.HIPS_HEIGHT)
		_:
			var path := HERO_DIR % clip_name
			if ResourceLoader.exists(path):
				var hips := MixamoClip.HIPS_HEIGHT if clip_name == DEATH_CLIP else MixamoClip.HIPS_NONE
				clip = MixamoClip.retarget(load(path) as PackedScene, skeleton, to_model, to_skeleton, hips)
	if clip == null:
		push_warning("art: the shock worker's clip %s is missing" % clip_name)
		_made[clip_name] = []
		return []
	var moment := -1.0
	var mirrored := false
	if clip_name == JAB_CLIP:
		# The piston is the right hand: a jab of the left is mirrored onto it.
		if _reach(clip, HANDS[0]) > _reach(clip, HANDS[1]):
			clip = MixamoClip.mirrored(clip, skeleton)
			mirrored = true
		moment = MixamoClip.impact_of(clip, skeleton)
	elif clip_name == FALL_CLIP:
		moment = _lowest(clip)
	var looping := clip_name == RUN_CLIP or clip_name == IDLE_CLIP
	clip.loop_mode = Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
	ArtModel.pin_hips(clip, skeleton, model, ArtModel.Pin.DRIFT)
	_made[clip_name] = [clip, moment, mirrored]
	return _made[clip_name]


## `clip_name`'s own pace (model units a second), measured once for them all.
func _pace_of(clip_name: String) -> float:
	var key := "pace|" + clip_name
	if not _made.has(key):
		var clip := animation_player.get_animation(_named(clip_name))
		_made[key] = MixamoClip.planted_pace(clip, skeleton, ArtModel.to_root(skeleton, model))
	return float(_made[key])


## How far `hand` gets out in front of the chest in `clip` (the skeleton's front).
func _reach(clip: Animation, hand: String) -> float:
	var bone := skeleton.find_bone(hand)
	var chest := skeleton.find_bone(MixamoClip.BONE_PREFIX + MixamoClip.CHEST)
	if bone < 0 or chest < 0:
		return 0.0
	var front := MixamoClip.frame_of(skeleton).z
	var best := -INF
	var steps := maxi(int(clip.length * 30.0), 2)
	for i in steps + 1:
		var pose := MixamoClip.pose_at(clip, skeleton, clip.length * i / steps)
		best = maxf(best, ((pose[bone] as Transform3D).origin - (pose[chest] as Transform3D).origin).dot(front))
	return best


## The second `clip`'s hips are lowest (a fall's down).
func _lowest(clip: Animation) -> float:
	var hips := skeleton.find_bone(MixamoClip.HIPS)
	if hips < 0:
		return clip.length
	var up := MixamoClip.frame_of(skeleton).y
	var best := 0.0
	var lowest := INF
	var steps := maxi(int(clip.length * 30.0), 2)
	for i in steps + 1:
		var time := clip.length * i / steps
		var height := ((MixamoClip.pose_at(clip, skeleton, time)[hips] as Transform3D).origin).dot(up)
		if height < lowest:
			lowest = height
			best = time
	return best


## §8як.14: its toon keeps the yellow window whole (shock/yellow_hold 1) or not.
func _hold_yellow() -> void:
	if model == null:
		return
	var hold := Tuning.f(YELLOW_KEY, 1.0)
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for surface in mesh.get_surface_override_material_count():
			var toon := mesh.get_surface_override_material(surface) as ShaderMaterial
			if toon != null and toon.shader == ArtToon.TOON_SHADER:
				toon.set_shader_parameter(&"yellow_hold", hold)


func _on_tuning(key: StringName, _value: float) -> void:
	if key == YELLOW_KEY:
		_hold_yellow()


func _drive(delta: float) -> void:
	sway.tick(delta)
	var creep := host as Creep
	if creep != null and has_model():
		var next := _mode_of(creep)
		if next != mode:
			mode = next
			_enter(creep)
	super._drive(delta)


func _mode_of(creep: Creep) -> Mode:
	if creep.is_thrown():
		return Mode.THROWN
	if creep.is_held():
		return Mode.HELD
	if creep.is_stunned():
		return Mode.STUN
	match creep.state:
		Creep.State.WINDUP:
			return Mode.WINDUP
		Creep.State.LUNGE:
			return Mode.LUNGE
		Creep.State.RECOVERY:
			return Mode.RECOVERY
		Creep.State.FEINT:
			return Mode.FEINT
	return Mode.MOVE


func _enter(creep: Creep) -> void:
	var jab := _named(JAB_CLIP)
	var fall := _named(FALL_CLIP)
	var drawn := jab_blow * WINDUP_SHARE
	match mode:
		Mode.WINDUP:
			if jab_blow > 0.0:
				var windup := creep.windup_left()
				play_action(jab, windup if windup > 0.0 else creep.tune(&"creep/windup"), 0.0, drawn, INF)
		Mode.LUNGE:
			if jab_blow > 0.0:
				play_action(jab, creep.tune(&"creep/lunge_duration"), drawn, jab_blow + BLOW_AFTER, INF)
		Mode.RECOVERY:
			if jab_blow > 0.0:
				play_action(jab, RECOVERY_SEC, jab_blow + BLOW_AFTER, -1.0)
		Mode.FEINT:
			if jab_blow > 0.0:
				play_action(jab, Creep.FEINT_HOP_SEC + Creep.FEINT_BACK_SEC, drawn * FEINT_FROM, drawn)
		Mode.STUN:
			if not sway.begin() and fall_down > 0.0:
				play_action(fall, FALL_SEC, 0.0, fall_down, INF)
		Mode.THROWN:
			if fall_down > 0.0:
				play_action(fall, THROWN_SEC, 0.0, fall_down, INF)
		Mode.HELD:
			if animation_player.has_animation(_named(HURT_CLIP)):
				hold_pose(_named(HURT_CLIP), animation_player.get_animation(_named(HURT_CLIP)).length * HURT_AT)
		_:
			end_action()
