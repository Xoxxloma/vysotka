## Rules §8яц.2 (task 59, the lead on the hall's corners: the star's spokes at a
## hero in a corner drawn in by its things to 0.4-0.6 m, the foreman 1.3-1.6 m off
## him, unbitten): while the star runs, the foreman shoves a hero nearer him than
## t2boss/star_push_from straight away from him - a push as the chain's knockback
## (t2boss/chain_knockback), no damage, once in PUSH_SEC at most. The workers and
## the star's middle stay where they are. The lead (the corners): a wall or a thing
## on that way nearer than REACH - along it instead, to the side with more free
## floor (its tangent from where the way hits it). The Brigade's child "StarPush".
extends Node

const TUNING: Dictionary[StringName, float] = {
	&"t2boss/star_push_from": 2.2,
}
const PUSH_SEC := 0.5
## How far a shove carries him (m, the chain's knockback slowing): a wall nearer
## turns it along; the free floor each side looked for this far.
const REACH := 1.5
const LOOK := 4.0
const EYE := 1.0

var brigade: Brigade
## The shoves so far (tests, the record).
var pushes: int = 0
var _left: float = 0.0


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func _ready() -> void:
	name = "StarPush"
	brigade = get_parent() as Brigade
	tuned(&"t2boss/star_push_from")


func _physics_process(delta: float) -> void:
	_left = maxf(_left - WorldTime.delta(self, delta), 0.0)
	if brigade == null or _left > 0.0 or brigade.form != Brigade.Form.STAR or not brigade.running or not brigade.is_active():
		return
	var boss := brigade.foreman()
	var hero := brigade.target
	if not is_instance_valid(boss) or not is_instance_valid(hero) or not hero.has_method(&"apply_knockback"):
		return
	var away := Vector3(hero.global_position.x - boss.global_position.x, 0.0, hero.global_position.z - boss.global_position.z)
	if away.length() >= tuned(&"t2boss/star_push_from"):
		return
	_left = PUSH_SEC
	pushes += 1
	var way := away.normalized() if away.length() > 0.01 else Vector3.BACK
	hero.call(&"apply_knockback", _along_walls(hero.global_position, way) * Brigade.tuned(&"t2boss/chain_knockback"))


## `way` from `at`, or - a wall or a thing on it nearer than REACH - its tangent there,
## to the side with the more free floor.
func _along_walls(at: Vector3, way: Vector3) -> Vector3:
	var hit := _ray(at, way, REACH)
	if hit.is_empty():
		return way
	var normal := Vector3((hit["normal"] as Vector3).x, 0.0, (hit["normal"] as Vector3).z).normalized()
	var side := normal.cross(Vector3.UP).normalized()
	if side.length_squared() < 0.001:
		return way
	var ahead := way - normal * way.dot(normal)
	var free := [_free(at, side), _free(at, -side)]
	# Head-on: the freer side; aslant: its own side unless the other is clearly freer.
	if ahead.length() > 0.2 and float(free[0 if ahead.dot(side) > 0.0 else 1]) >= REACH:
		return (side if ahead.dot(side) > 0.0 else -side)
	return side if float(free[0]) >= float(free[1]) else -side


func _free(at: Vector3, way: Vector3) -> float:
	var hit := _ray(at, way, LOOK)
	return LOOK if hit.is_empty() else Vector2(at.x, at.z).distance_to(Vector2((hit["position"] as Vector3).x, (hit["position"] as Vector3).z))


func _ray(at: Vector3, way: Vector3, length: float) -> Dictionary:
	if not is_inside_tree():
		return {}
	var from := Vector3(at.x, EYE, at.z)
	var query := PhysicsRayQueryParameters3D.create(from, from + way * length, Layers.WORLD)
	return brigade.get_world_3d().direct_space_state.intersect_ray(query)
