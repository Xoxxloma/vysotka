## The look of the creep with blades (D-037): its clips follow its states.
## The windup is the first part of Thrust_Slash (the blade drawn back), the lunge
## is its thrust, the rest after it the way back. A stun knocks it down
## (BeHit_FlyUp from where it falls) and it lies till the stun is over; thrown,
## it flies (BeHit_FlyUp from the start); held, it hangs limp. The times of the
## states are the creep's own: the clip is fitted to them.
class_name CreepLook
extends CharacterVisual

enum Mode { MOVE, WINDUP, LUNGE, RECOVERY, STUN, HELD, THROWN, FEINT }

const ATTACK := "Thrust_Slash"
const HIT := "BeHit_FlyUp"
## Thrust_Slash: the blade is drawn back by WINDUP_END, the thrust is done by
## LUNGE_END, the creep is back on guard by RECOVERY_END (seconds of the clip).
const WINDUP_END := 0.65
const LUNGE_END := 0.95
const RECOVERY_END := 1.35
## BeHit_FlyUp: up in the air till FALL_FROM, on the floor by DOWN_AT.
const FALL_FROM := 0.55
const DOWN_AT := 0.75
## A feint: the end of the windup, played fast.
const FEINT_FROM := 0.3
const FALL_SEC := 0.2
const THROWN_SEC := 0.45
## The way back after the lunge, when the creep's own rest is shorter or longer.
const RECOVERY_SEC := 0.35

var mode: Mode = Mode.MOVE


func _drive(delta: float) -> void:
	var creep := host as Creep
	if creep != null:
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
	match mode:
		Mode.WINDUP:
			var windup := creep.windup_left()
			play_action(ATTACK, windup if windup > 0.0 else creep.tune(&"creep/windup"), 0.0, WINDUP_END, INF)
		Mode.LUNGE:
			play_action(ATTACK, creep.tune(&"creep/lunge_duration"), WINDUP_END, LUNGE_END, INF)
		Mode.RECOVERY:
			play_action(ATTACK, RECOVERY_SEC, LUNGE_END, RECOVERY_END)
		Mode.FEINT:
			# The blade drawn back in a hurry, and dropped: a bluff.
			play_action(ATTACK, Creep.FEINT_HOP_SEC + Creep.FEINT_BACK_SEC, FEINT_FROM, WINDUP_END)
		Mode.STUN:
			play_action(HIT, FALL_SEC, FALL_FROM, DOWN_AT, INF)
		Mode.THROWN:
			play_action(HIT, THROWN_SEC, 0.0, DOWN_AT, INF)
		Mode.HELD:
			hold_pose(HIT, 0.0)
		Mode.MOVE:
			end_action()
