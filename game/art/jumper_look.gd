## The look of the jumper (rules §7, the author's choice 5: assets/characters/
## jumper - its legs sprung pistons): it hops about the hero on Jump_Run and
## stands in Idle; its leap is Basic_Jump from the take-off to the landing,
## fitted to the flight - the height is the game's (Jumper lifts the look on its
## arc), the clip's own rise taken off the model; stuck after the landing it is
## crouched from the landing and rises by the window's end; a stun, a throw and
## a hold are Hit_Reaction; death, dying_backwards. (Meshy's
## Jump_and_Slam_Back_Down is a fall on the back, not a landing: not used.)
class_name JumperLook
extends CharacterVisual

enum Mode { MOVE, LEAP, STUCK, STUN, HELD, THROWN }

const HOP := "Jump_Run"
const IDLE := "Idle"
const JUMP := "Basic_Jump"
const HIT := "Hit_Reaction"
const HIPS := "mixamorig_Hips"
## Basic_Jump (seconds of the clip): leaving the floor from its crouch by
## TAKE_OFF, down in the landing's crouch by LAND, up straight by RISE.
const TAKE_OFF := 1.47
const LAND := 2.57
const RISE := 3.67
const HIT_BY := 0.6
const STUN_SEC := 0.35
const THROWN_SEC := 0.45

var mode: Mode = Mode.MOVE
## Task 81.5: a stun that did not knock it down - it stands and sways (art/stun_sway.gd).
const STUN_SWAY := preload("res://art/stun_sway.gd")
var sway: STUN_SWAY = STUN_SWAY.new(self)
## The hips' height standing (in the model's measure), what a leap's rise is told from.
var _stand_hips: float = NAN


func _take_model(scene: Node3D) -> void:
	super._take_model(scene)
	if has_model() and skeleton != null and skeleton.find_bone(HIPS) >= 0:
		_stand_hips = _hips_height(skeleton.get_bone_global_rest(skeleton.find_bone(HIPS)).origin)


func _hips_height(pose_origin: Vector3) -> float:
	return (ArtModel.to_root(skeleton, model) * pose_origin).y


func _process(delta: float) -> void:
	super._process(delta)
	_keep_to_the_arc()


func _drive(delta: float) -> void:
	sway.tick(delta)
	var jumper := host as Jumper
	if jumper != null:
		var next := _mode_of(jumper)
		if next != mode:
			mode = next
			_enter(jumper)
	super._drive(delta)


func _mode_of(jumper: Jumper) -> Mode:
	if jumper.is_thrown():
		return Mode.THROWN
	if jumper.is_held():
		return Mode.HELD
	if jumper.is_leaping():
		return Mode.LEAP
	if jumper.is_stuck():
		return Mode.STUCK
	if jumper.is_stunned():
		return Mode.STUN
	return Mode.MOVE


func _enter(jumper: Jumper) -> void:
	match mode:
		Mode.LEAP:
			# The flight: from the take-off to the landing, down with the body.
			var flight := jumper.leap_left()
			play_action(JUMP, flight if flight > 0.0 else 0.8, TAKE_OFF, LAND, INF)
		Mode.STUCK:
			# Crouched from the landing, it rises as the window ends.
			play_action(JUMP, jumper.tune(&"jumper/stuck"), LAND, RISE, INF)
		Mode.STUN:
			if not sway.begin():
				play_action(HIT, STUN_SEC, 0.0, HIT_BY, INF)
		Mode.THROWN:
			play_action(HIT, THROWN_SEC, 0.0, HIT_BY, INF)
		Mode.HELD:
			hold_pose(HIT, HIT_BY * 0.5)
		Mode.MOVE:
			end_action()


## In the flight the clip's hips rise over its stance as it jumps: that much is
## taken off the model, the arc of Jumper (its look lifted) is the height.
func _keep_to_the_arc() -> void:
	if not has_model() or skeleton == null or is_nan(_stand_hips):
		return
	var lift := 0.0
	if mode == Mode.LEAP:
		var bone := skeleton.find_bone(HIPS)
		lift = maxf(_hips_height(skeleton.get_bone_global_pose(bone).origin) - _stand_hips, 0.0) * model_scale
	model.position.y = -lift
