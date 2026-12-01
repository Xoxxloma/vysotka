## Which enemy is "in focus" for the highlight mode `focus` of the art test:
## the one the hero's fist or grab would take now.
extends RefCounted

## Wider than the reach of the fists and the grab of the prototype (2.2 m), so
## the mark comes a step before the blow.
const REACH := 3.0
## The grab's arc (160 degrees) holds the fists' (110): either would do.
const ARC_DEG := 160.0


## The enemy in focus: the nearest of `enemies` (Node3D) no further than REACH
## from `hero_position` on the floor, within ARC_DEG around `facing` (the aim
## or, with no aim, where the hero looks). Null when nobody is there.
static func enemy_in_focus(hero_position: Vector3, facing: Vector3, enemies: Array) -> Node3D:
	var look := Vector3(facing.x, 0.0, facing.z)
	if look.length() < 0.001:
		return null
	look = look.normalized()
	var half_arc := deg_to_rad(ARC_DEG) * 0.5
	var best: Node3D = null
	var best_distance := INF
	for candidate in enemies:
		var enemy := candidate as Node3D
		if enemy == null or not is_instance_valid(enemy):
			continue
		var offset := enemy.global_position - hero_position
		offset.y = 0.0
		var distance := offset.length()
		if distance > REACH or distance >= best_distance:
			continue
		# Right on top of the hero there is no direction: in focus.
		if distance > 0.05 and look.angle_to(offset / distance) > half_arc:
			continue
		best = enemy
		best_distance = distance
	return best
