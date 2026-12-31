## What the run's endings reach of the run (docs/engineering.md §14 П1): the live run and its answers - the tier, the
## room's type - and the scene's house's count (asked as it is: the house comes later). The run's assembly (services.gd)
## fills it as it makes the service; the service names no director.
## No class_name: preload("res://run/director/endings_port.gd").
extends RefCounted

const LIVE := preload("res://run/run_live.gd")
const SCENE := preload("res://run/director/scene_port.gd")

## The live run (its state and RunState).
var live: LIVE
## The run's scene (its things asked as they are when asked).
var scene: SCENE


## Rules §8с.1: the tier the run is on; 0 with no run.
func tier() -> int:
	return live.tier_number()


## The type of the room in progress (TierPlan.*); empty with no run.
func room_type() -> StringName:
	return live.room_type()


## Rules §8ц: the house's memory of the runs; null with none.
func house() -> HouseMemory:
	return scene.house()
