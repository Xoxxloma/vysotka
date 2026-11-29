## The container a carrier leaves behind: touch it to pick an implant.
##
## Placed by RunDirector. The first time the player's body touches it after the
## arm delay it announces `taken` and Events.implant_case_taken, then removes
## itself. It knows nothing about implants or the choice.
class_name ImplantCase
extends Node3D

## Emitted once, just before the case removes itself.
signal taken

const GROUP := &"implant_cases"
const PLAYER_GROUP := &"player"
## The colour of everything about implants (docs/features/levels/design.md, rule 12).
const COLOR := Color(0.1, 0.9, 1.0)
const TUNING_DEFAULTS: Dictionary[StringName, float] = {
	## Seconds after the drop before the case can be taken: the drop is seen first.
	&"pickup/case_arm_delay": 0.35,
}
const BOB_HEIGHT := 0.08
const BOB_HZ := 0.7
const SPIN_SPEED := 1.4

var _age: float = 0.0
var _taken: bool = false

@onready var _pickup: Area3D = $Pickup
@onready var _visual: Node3D = $Visual


func _ready() -> void:
	add_to_group(GROUP)
	for key in TUNING_DEFAULTS:
		Tuning.f(key, TUNING_DEFAULTS[key])


func _process(delta: float) -> void:
	# Looks only: the pick-up area does not move.
	_visual.position.y = sin(_age * TAU * BOB_HZ) * BOB_HEIGHT
	_visual.rotate_y(SPIN_SPEED * delta)


func _physics_process(delta: float) -> void:
	_age += delta
	if not is_armed():
		return
	# Polled, not signalled: the player may already stand on the case when it arms.
	for body in _pickup.get_overlapping_bodies():
		if body.is_in_group(PLAYER_GROUP):
			take()
			return
	# A dashing player is off the body layer; its hurtbox still passes through.
	for area in _pickup.get_overlapping_areas():
		var holder := area.get_parent()
		if holder != null and holder.is_in_group(PLAYER_GROUP):
			take()
			return


## True once the case can be picked up.
func is_armed() -> bool:
	return not _taken and _age >= Tuning.f(&"pickup/case_arm_delay", TUNING_DEFAULTS[&"pickup/case_arm_delay"])


func is_taken() -> bool:
	return _taken


## Picks the case up, whoever asks. Does nothing the second time.
func take() -> void:
	if _taken:
		return
	_taken = true
	set_physics_process(false)
	taken.emit()
	Events.implant_case_taken.emit(self)
	queue_free()
