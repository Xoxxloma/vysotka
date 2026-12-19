## The look of the shooter (task 4, its model of variant A, assets/characters/
## shooter): it walks unsteadily and runs on its clips; aiming and in the burst it
## holds the rivet gun out (a frame of Walk_Forward_While_Shooting: the gun up,
## the game keeps the body still); the bottle's windup is the middle of
## Crouch_Pull_and_Throw - the crouch and the pull, fitted to the windup - and
## the throw its arm up; a stun, a throw and a hold are Hit_Reaction; death,
## dying_backwards.
class_name ShooterLook
extends CharacterVisual

enum Mode { MOVE, AIM, WINDUP, STUN, HELD, THROWN }

const SHOOT := "Walk_Forward_While_Shooting"
const THROW := "Crouch_Pull_and_Throw"
const HIT := "Hit_Reaction"
## Walk_Forward_While_Shooting: the gun held out at this frame.
const AIM_AT := 0.2
## Crouch_Pull_and_Throw: crouched with the bottle drawn back by PULL_FROM, the
## arm up by ARM_UP, the throw through by THROWN_BY (seconds of the clip).
const PULL_FROM := 2.2
const ARM_UP := 3.6
const THROWN_BY := 4.4
const THROW_SEC := 0.3
## Hit_Reaction: the blow taken by HIT_BY.
const HIT_BY := 0.6
const STUN_SEC := 0.35
const THROWN_SEC := 0.45

var mode: Mode = Mode.MOVE
## Task 81.5: a stun that did not knock it down - it stands and sways (art/stun_sway.gd).
const STUN_SWAY := preload("res://art/stun_sway.gd")
var sway: STUN_SWAY = STUN_SWAY.new(self)

## The plan 26 A1 sheet (the critic: «замедленная съёмка»; §8яд.6's window
## x0.8-1.4 for every role): its model's RunFast puts its feet 6-8 m/s back for
## its 4.5 m/s body. Its run is Mixamo's «Run Forward» (the rifle at the chest,
## the 8-way set; the lead's pick of four by the sheet: its planted foot 3.88 m/s,
## x1.16 at 4.5 - 4.64, x0.97, since planted_pace takes the foot flat on the
## floor, task 28), its natural speed its feet's (MixamoClip.planted_pace). The
## fixer and the welder wear this look too.
const RUN_FILE := "res://art/characters/shooter/anims/mixamo/rifle_run_forward.fbx"
const RUN_LIBRARY := &"shooter_runs"
const RUN_NAME := &"rifle_run_forward"
## The run put on the shooter's skeleton and its pace (model units a second), once.
static var _run: Animation
static var _run_pace: float = 0.0
## The lead (after ab3a185): its Unsteady_Walk played at x1.92 at 2.7 m/s - three
## gaits instead: the walk, the hero's jog (Mixamo's «Jog Forward», put on its
## skeleton) and the run, each kept within §8яд.6's window (x0.8-1.4 of its
## clip's own pace - the planted foot's, MixamoClip.planted_pace, the walk's too:
## its recorded travel ran ahead of its feet). Where one clip hands over to the
## next: inside both windows (their overlap's middle), or with no overlap in the
## gap's middle - each out of its window by as little (gait_bounds()).
const JOG_FILE := "res://art/characters/hero/anims/mixamo/jog_forward.fbx"
const JOG_NAME := &"jog_forward"
## Its walk (the lead, task 28): planted_pace on the planted foot flat on the floor
## (since the moving check) read its jog 2.3 m/s, not 1.84, and its Unsteady_Walk
## 0.86 - no clip within 15 % of its window over ~1.2-1.7 m/s. The hero's brisk
## walk (Mixamo's «Male Hurried Walk», his shelter's candidate) put on its
## skeleton: 1.41 m/s on it, its window over 1.13-1.97 meets the jog's from 1.84.
## Without the file its model's own walk.
const WALK_FILE := "res://art/characters/hero/anims/mixamo/walk_hurried.fbx"
const WALK_NAME := &"walk_hurried"
## A gait held this share past its bound before the next takes over (no flicker).
const GAIT_HOLD := 0.05
static var _jog: Animation
static var _jog_pace: float = 0.0
static var _walk: Animation
static var _walk_pace: float = 0.0
## The speeds the jog takes over from the walk and the run from the jog (m/s).
var jog_from: float = INF
var run_over: float = INF


func _ready() -> void:
	super._ready()
	if has_model():
		_take_run()


func _take_run() -> void:
	if _run == null:
		if not ResourceLoader.exists(RUN_FILE):
			return
		var to_model := ArtModel.to_root(skeleton, model)
		var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
		_run = MixamoClip.retarget(load(RUN_FILE) as PackedScene, skeleton, to_model, to_skeleton, MixamoClip.HIPS_HEIGHT)
		if _run == null:
			return
		_run.loop_mode = Animation.LOOP_LINEAR
		_run_pace = MixamoClip.planted_pace(_run, skeleton, to_model)
	var library := AnimationLibrary.new()
	library.add_animation(RUN_NAME, _run)
	if _jog == null and ResourceLoader.exists(JOG_FILE):
		var to_model := ArtModel.to_root(skeleton, model)
		var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
		_jog = MixamoClip.retarget(load(JOG_FILE) as PackedScene, skeleton, to_model, to_skeleton, MixamoClip.HIPS_HEIGHT)
		if _jog != null:
			_jog.loop_mode = Animation.LOOP_LINEAR
			_jog_pace = MixamoClip.planted_pace(_jog, skeleton, to_model)
	if _walk == null and _walk_pace <= 0.0:
		var to_model := ArtModel.to_root(skeleton, model)
		if ResourceLoader.exists(WALK_FILE):
			var to_skeleton := animation_player.get_node(animation_player.root_node).get_path_to(skeleton)
			_walk = MixamoClip.retarget(load(WALK_FILE) as PackedScene, skeleton, to_model, to_skeleton, MixamoClip.HIPS_HEIGHT)
		if _walk != null:
			_walk.loop_mode = Animation.LOOP_LINEAR
			_walk_pace = MixamoClip.planted_pace(_walk, skeleton, to_model)
		elif animation_player.has_animation(walk_animation):
			_walk_pace = MixamoClip.planted_pace(animation_player.get_animation(walk_animation), skeleton, to_model)
	if _jog != null:
		library.add_animation(JOG_NAME, _jog)
	if _walk != null:
		library.add_animation(WALK_NAME, _walk)
	animation_player.add_animation_library(RUN_LIBRARY, library)
	if _walk != null:
		walk_animation = "%s/%s" % [RUN_LIBRARY, WALK_NAME]
	run_animation = "%s/%s" % [RUN_LIBRARY, RUN_NAME]
	if _run_pace > 0.05:
		natural_run_speed = _run_pace * model_scale
	if _walk_pace > 0.05:
		natural_walk_speed = _walk_pace * model_scale
	var bounds := gait_bounds()
	if bounds.x < INF:
		jog_from = bounds.x
		run_over = bounds.y
		# CharacterVisual "runs" from the jog on: the jog and the run its two clips.
		run_from = jog_from


## [the jog from, the run from] (m/s) by the three clips' paces; INF without the jog.
func gait_bounds() -> Vector2:
	if _jog_pace <= 0.05 or _walk_pace <= 0.05 or _run_pace <= 0.05:
		return Vector2(INF, INF)
	var walk := _walk_pace * model_scale
	var jog := _jog_pace * model_scale
	var run := _run_pace * model_scale
	return Vector2(_handover(walk, jog), _handover(jog, run))


## The speed a clip of pace `slow` hands over to one of `fast`: the middle of
## their windows' overlap, or of the gap between them.
static func _handover(slow: float, fast: float) -> float:
	return (slow * 1.4 + fast * 0.8) * 0.5


## The jog or the run (with a moving body over the jog's bound), by the speed.
func _pick_gait() -> void:
	if _jog == null or host == null or run_over == INF:
		return
	var speed := Vector2(host.velocity.x, host.velocity.z).length()
	var jogging := run_animation.ends_with(JOG_NAME)
	var wanted := jogging
	if jogging and speed > run_over * (1.0 + GAIT_HOLD):
		wanted = false
	elif not jogging and speed < run_over * (1.0 - GAIT_HOLD):
		wanted = true
	if wanted == jogging and run_animation.begins_with(RUN_LIBRARY):
		return
	run_animation = "%s/%s" % [RUN_LIBRARY, JOG_NAME if wanted else RUN_NAME]
	natural_run_speed = (_jog_pace if wanted else _run_pace) * model_scale
	if _running and current_action().is_empty():
		_apply_movement(false)


func _drive(delta: float) -> void:
	sway.tick(delta)
	_pick_gait()
	var shooter := host as Shooter
	if shooter != null:
		var next := _mode_of(shooter)
		if next != mode:
			var was := mode
			mode = next
			_enter(shooter, was)
	super._drive(delta)


func _mode_of(shooter: Shooter) -> Mode:
	if shooter.is_thrown():
		return Mode.THROWN
	if shooter.is_held():
		return Mode.HELD
	if shooter.is_stunned():
		return Mode.STUN
	if shooter.is_aiming():
		return Mode.AIM
	if shooter.is_winding_up():
		return Mode.WINDUP
	return Mode.MOVE


func _enter(shooter: Shooter, was: Mode) -> void:
	match mode:
		Mode.AIM:
			hold_pose(SHOOT, AIM_AT)
		Mode.WINDUP:
			var windup := shooter.windup_left()
			play_action(THROW, windup if windup > 0.0 else shooter.tune(&"shooter/bottle_windup"), PULL_FROM, ARM_UP, INF)
		Mode.STUN:
			if not sway.begin():
				play_action(HIT, STUN_SEC, 0.0, HIT_BY, INF)
		Mode.THROWN:
			play_action(HIT, THROWN_SEC, 0.0, HIT_BY, INF)
		Mode.HELD:
			hold_pose(HIT, HIT_BY * 0.5)
		Mode.MOVE:
			if was == Mode.WINDUP:
				# The bottle has left the hand: the throw through, then the walk.
				play_action(THROW, THROW_SEC, ARM_UP, THROWN_BY)
			else:
				end_action()
