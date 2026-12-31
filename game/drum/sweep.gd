## Whoever stands by the way of what goes past (rules §8яяг): a body dragged or thrown, the hero drawn or in his dash. Each
## is met once by one sweep. No class_name: preload("res://drum/sweep.gd").
extends RefCounted

const REACH_FX := preload("res://drum/reach_fx.gd")
const SPARKS := 14
const SPARK_SPEED := 4.5
const SPARK_LIFE := 0.4

## Whom it has met, whom it is not to meet (instance ids).
var touched: Dictionary[int, bool] = {}


func spare(enemy: Actor) -> void:
	touched[enemy.get_instance_id()] = true


## Those of `among` whose body the way `from` - `to` passes within `reach` m of, not met before: met now.
func meet(among: Array[Actor], from: Vector3, to: Vector3, reach: float) -> Array[Actor]:
	var out: Array[Actor] = []
	for enemy in among:
		if touched.has(enemy.get_instance_id()):
			continue
		var here := Shot.flat(enemy.global_position)
		if here.distance_to(Geometry3D.get_closest_point_to_segment(here, from, to)) - Shot.body_of(enemy) > reach:
			continue
		spare(enemy)
		out.append(enemy)
	return out


## Those it meets on the way `from` - `to` (meet) knocked: `knock` (enemy, the way aside for it) called for each, sparks
## off it under `room`.
func pass_by(among: Array[Actor], from: Vector3, to: Vector3, reach: float, room: Node, knock: Callable) -> void:
	var way := (to - from).normalized()
	if way == Vector3.ZERO:
		return
	for enemy in meet(among, from, to, reach):
		var here := Shot.flat(enemy.global_position)
		var near := Geometry3D.get_closest_point_to_segment(here, from, to)
		var aside := Vector3(-way.z, 0.0, way.x)
		if aside.dot(here - near) < 0.0 or (here.distance_to(near) < Shot.POINT_BLANK and enemy.appearance % 2 == 0):
			aside = -aside
		sparks(room, enemy.global_position)
		knock.call(enemy, aside)


## Sparks off the body at `at`, under `room`.
static func sparks(room: Node, at: Vector3) -> void:
	var holder := Node3D.new()
	room.add_child(holder)
	REACH_FX.burst(holder, Vector3(at.x, 1.0, at.z), SPARKS, SPARK_SPEED, SPARK_LIFE)
	holder.create_tween().tween_callback(holder.queue_free).set_delay(SPARK_LIFE + 0.1)
