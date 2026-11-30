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
