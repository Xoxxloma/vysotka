## The Trio's way across the floor (§7а.4, §8яц.6-7): what her run or her lunge meets ahead, the way off it a blow
## pushes whom it finds, where the hero will be. Geometry of a body and its aim; no class_name, preload it.
extends RefCounted

## A run's or a lunge's first moment counts no crash (what the step before it touched).
const SETTLE := 0.05


## True when the last step of `body` met something ahead along `aim` (flat, unit).
static func hit_ahead(body: CharacterBody3D, aim: Vector3) -> bool:
	for i in body.get_slide_collision_count():
		var normal := body.get_slide_collision(i).get_normal()
		var flat_normal := Vector3(normal.x, 0.0, normal.z)
		if flat_normal.length() > 0.1 and flat_normal.normalized().dot(aim) < -0.5:
			return true
	return false


## Off the path from `from` along `aim`, to the side `point` is on, and on ahead.
static func off_path(from: Vector3, aim: Vector3, point: Vector3) -> Vector3:
	var to := Flat.of(point) - Flat.of(from)
	var side := to - aim * to.dot(aim)
	return (side.normalized() + aim * 0.5).normalized() if side.length() > 0.05 else aim


## The way from `body` to where its target will be in `seconds` (his walk now), flat.
static func lead_aim(body: Enemy, seconds: float) -> Vector3:
	var ahead := body.target.global_position + ((body.target as CharacterBody3D).velocity * seconds if body.target is CharacterBody3D else Vector3.ZERO)
	var to := Flat.of(ahead) - Flat.of(body.global_position)
	return to.normalized() if to.length() > 0.1 else body.direction_to_target()
