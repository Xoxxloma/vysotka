## Where the Conductor may stand and how he crosses his stage: its floor and its podium (given by his room, else
## round the place he came in), a glide of his from spot to spot in a set time - through the hero, never into a wall.
## No class_name: preload("res://enemies/conductor_steps.gd").
extends RefCounted

## His body keeps this far from the stage's edge (m).
const EDGE := 1.0
## The stage round him when no room gave one.
const BARE := Vector2(24.0, 18.0)
## The ways a spot away from a point is looked for, off the straight one (degrees); the first with this share of the
## whole way free is taken, else the longest.
const TURNS: Array[float] = [0.0, 40.0, -40.0, 80.0, -80.0, 120.0, -120.0]
const ENOUGH := 0.8

var podium: Vector3 = Vector3.INF
var _stage: Rect2
var _body: Enemy
var _goal: Vector3 = Vector3.ZERO
var _left: float = 0.0


func _init(body: Enemy) -> void:
	_body = body


func lay(stage: Rect2, p_podium: Vector3) -> void:
	_stage = stage
	podium = Flat.of(p_podium)


## The stage where none was given: round the body where it stands now.
func lay_if_bare() -> void:
	if podium == Vector3.INF:
		var here := Flat.of(_body.global_position)
		lay(Rect2(Vector2(here.x, here.z) - BARE * 0.5, BARE), here)


## `point` brought onto the stage's floor.
func inside(point: Vector3) -> Vector3:
	var floor_rect := _stage.grow(-EDGE)
	return Vector3(clampf(point.x, floor_rect.position.x, floor_rect.end.x), 0.0, clampf(point.z, floor_rect.position.y, floor_rect.end.y))


## The spot `metres` from him away from `from`, turned aside where the stage ends.
func away_from(from: Vector3, metres: float) -> Vector3:
	var here := Flat.of(_body.global_position)
	var way := here - Flat.of(from)
	way = way.normalized() if way.length() > 0.05 else -_body.facing
	var best := here
	for turn in TURNS:
		var spot := inside(here + way.rotated(Vector3.UP, deg_to_rad(turn)) * metres)
		if Flat.distance(spot, here) >= metres * ENOUGH:
			return spot
		if Flat.distance(spot, here) > Flat.distance(best, here):
			best = spot
	return best


## Off to `to` (brought onto the stage) in `seconds`: nobody's body stops him on the way.
func glide(to: Vector3, seconds: float) -> void:
	_goal = inside(to)
	_left = maxf(seconds, 0.01)
	_body.collision_layer = 0
	_body.collision_mask = Layers.WORLD


func is_gliding() -> bool:
	return _left > 0.0


func tick(delta: float) -> void:
	if _left <= 0.0:
		return
	_body.move_velocity = (_goal - Flat.of(_body.global_position)) / maxf(_left, delta)
	_left -= delta
	if _left <= 0.0:
		halt()


## The glide over: his body in the way again.
func halt() -> void:
	_left = 0.0
	_body.collision_layer = Layers.ENEMY_BODY
	_body.collision_mask = Enemy.BODY_MASK
