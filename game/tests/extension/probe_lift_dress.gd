## The stand-in dress of the extension probe «a tier's own lift» (test_extension_lift.gd): its lift, no chute hatches
## in its rooms, its drops clean openings, its own door to come in by.
extends TierDress

const PROBE_LIFT := preload("res://tests/extension/probe_lift.gd")
## Any model of the game that no way in wears; its size.
const DOOR := "barrel"
const DOOR_SIZE := Vector3(1.6, 2.5, 0.3)

var _lift: LiftLook = PROBE_LIFT.new()


func lift_look() -> LiftLook:
	return _lift


func takes_hatches() -> bool:
	return false


func way_door() -> WayDoor:
	return WayDoor.new(DOOR, DOOR_SIZE)


func clean_drops() -> bool:
	return true
