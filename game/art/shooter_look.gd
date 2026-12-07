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

## The plan 26 A1 sheet (the critic: «замедленная съёмка»; §8яд.6's window
## x0.8-1.4 for every role): its model's RunFast puts its feet 6-8 m/s back for
## its 4.5 m/s body. Its run is Mixamo's «Run Forward» (the rifle at the chest,
## the 8-way set; the lead's pick of four by the sheet: its planted foot 3.88 m/s,
## x1.16 at 4.5), its natural speed its feet's (MixamoClip.planted_pace). The
## fixer and the welder wear this look too.
const RUN_FILE := "res://art/characters/shooter/anims/mixamo/rifle_run_forward.fbx"
const RUN_LIBRARY := &"shooter_runs"
const RUN_NAME := &"rifle_run_forward"
## The run put on the shooter's skeleton and its pace (model units a second), once.
static var _run: Animation
static var _run_pace: float = 0.0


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
	animation_player.add_animation_library(RUN_LIBRARY, library)
	run_animation = "%s/%s" % [RUN_LIBRARY, RUN_NAME]
	if _run_pace > 0.05:
		natural_run_speed = _run_pace * model_scale


func _drive(delta: float) -> void:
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
