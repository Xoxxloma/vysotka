## What the run's endings reach of the run (docs/engineering.md §14 П1): the live run and the director's answers -
## the tier, the room's type, the house's count. The director fills it as it makes the service (the answers read
## the run as it is when asked: the house comes later); the service names no director.
## No class_name: preload("res://run/director/endings_port.gd").
extends RefCounted

const LIVE := preload("res://run/run_live.gd")

## The live run (its state and RunState).
var live: LIVE
## The director's answers to the calls below (each the call of the same name).
var on_tier: Callable
var on_room_type: Callable
var on_house: Callable


## Rules §8с.1: the tier the run is on; 0 with no run.
func tier() -> int:
	return on_tier.call()


## The type of the room in progress (TierPlan.*); empty with no run.
func room_type() -> StringName:
	return on_room_type.call()


## Rules §8ц: the house's memory of the runs; null with none.
func house() -> HouseMemory:
	return on_house.call()
