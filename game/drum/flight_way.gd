## How far a chamber may carry the hero along a line (rules §8яъ, §8яу.32): short of a wall and of a pit.
## No class_name: preload it.
extends RefCounted

## The way is looked over for pits in steps of this; he stops this short of a wall or a pit.
const PIT_STEP := 0.25
const MARGIN := 0.5


## The metres from `from` along `aim` he may fly: `limit` at most.
static func reach(shot: Shot, from: Vector3, aim: Vector3, limit: float) -> float:
	var free := limit
	var up := Vector3(0.0, Shot.LINE_HEIGHT, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from + up, from + aim * limit + up, Layers.WORLD)
	var hit := shot.hero.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		free = maxf((Shot.flat(hit["position"] as Vector3) - from).length() - MARGIN, 0.0)
	var arena := shot.arena()
	if arena == null:
		return free
	var travelled := 0.0
	while travelled + PIT_STEP <= free:
		if arena.over_pit(from + aim * (travelled + PIT_STEP), MARGIN):
			return travelled
		travelled += PIT_STEP
	return free


## The least metres worth a flight (`module/flight_least`): a shorter one is none.
static func least() -> float:
	return Tuning.f(&"module/flight_least", ModuleDb.PRESET_TUNING[&"module/flight_least"])
