## The stand-in dress of the extension probe «a tier's own lift» (test_extension_lift.gd): its lift, no chute hatches
## in its rooms, its drops clean openings.
extends TierDress

const PROBE_LIFT := preload("res://tests/extension/probe_lift.gd")

var _lift: LiftLook = PROBE_LIFT.new()


func lift_look() -> LiftLook:
	return _lift


func takes_hatches() -> bool:
	return false


func clean_drops() -> bool:
	return true
