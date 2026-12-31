## The floor the hero has in the Conductor's fight (docs/tasks/122_orchestra_fight.md): the stage's off its walls and the
## stands on it.
## No class_name: preload("res://enemies/conductor_ways.gd").
extends RefCounted

const STEPS := preload("res://enemies/conductor_steps.gd")
## The hero's body keeps this far from a wall or a stand (m).
const HERO_ROOM := 0.5
## A place along a ray is looked for this often (m), so far to each side of the point nearest to him.
const FEEL := 0.5
const FEEL_STEPS := 8

var _steps: STEPS


func _init(steps: STEPS) -> void:
	_steps = steps


func is_floor(at: Vector3) -> bool:
	var spot := Vector2(at.x, at.z)
	if not _steps.stage.grow(-HERO_ROOM).has_point(spot):
		return false
	return not _steps.blocks.any(func(block: Rect2) -> bool: return block.grow(HERO_ROOM).has_point(spot))


## Whether some floor of the ray from the podium along `way` is within `metres` of `hero`.
func ray_near(hero: Vector3, way: Vector3, metres: float) -> bool:
	var along := (hero - _steps.podium).dot(way)
	for index in range(-FEEL_STEPS, FEEL_STEPS + 1):
		var at := _steps.podium + way * (along + index * FEEL)
		if along + index * FEEL > HERO_ROOM and Flat.distance(at, hero) <= metres and is_floor(at):
			return true
	return false
