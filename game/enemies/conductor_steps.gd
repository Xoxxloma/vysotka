## Where the Conductor may stand and how he crosses his stage: its floor and its podium (given by his room, else
## round the place he came in), what stands on it, a glide of his from spot to spot in a set time - through the hero,
## never into a wall or a stand.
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
## His run along a way is felt out by steps this long (m).
const FEEL := 0.2

var podium: Vector3 = Vector3.INF
## The stage's floor (the world's XZ) and what stands on it: the orchestra's stands, the fallen chandelier.
var stage: Rect2
var blocks: Array[Rect2] = []
var _body: Enemy
var _goal: Vector3 = Vector3.ZERO
var _left: float = 0.0


func _init(body: Enemy) -> void:
	_body = body


func lay(p_stage: Rect2, p_podium: Vector3) -> void:
	stage = p_stage
	podium = Flat.of(p_podium)


## The stage where none was given: round the body where it stands now.
func lay_if_bare() -> void:
	if podium == Vector3.INF:
		var here := Flat.of(_body.global_position)
		lay(Rect2(Vector2(here.x, here.z) - BARE * 0.5, BARE), here)


## `point` brought onto the stage's floor, off what stands on it.
func inside(point: Vector3) -> Vector3:
	var at := _on_floor(Vector2(point.x, point.z))
	for block in blocks:
		var grown := block.grow(_body.body_radius)
		if not grown.has_point(at):
			continue
		var best := Vector2.INF
		for spot: Vector2 in [Vector2(grown.position.x, at.y), Vector2(grown.end.x, at.y), Vector2(at.x, grown.position.y), Vector2(at.x, grown.end.y)]:
			# A side against the wall leaves him no room.
			if _on_floor(spot).is_equal_approx(spot) and (best == Vector2.INF or spot.distance_to(at) < best.distance_to(at)):
				best = spot
		if best != Vector2.INF:
			at = best
	return Vector3(at.x, 0.0, at.y)


func _on_floor(at: Vector2) -> Vector2:
	var floor_rect := stage.grow(-EDGE)
	return at.clamp(floor_rect.position, floor_rect.end)


## How far he runs from where he is along `way` before the wall or one of `ahead`, `metres` at most.
func run_of(way: Vector3, metres: float, ahead: Array[Rect2]) -> float:
	var here := Flat.of(_body.global_position)
	var run := 0.0
	while run < metres:
		var next := minf(run + FEEL, metres)
		var spot := here + way * next
		var at := Vector2(spot.x, spot.z)
		if not _on_floor(at).is_equal_approx(at):
			return run
		for block in ahead:
			# He may stand by one already: only going deeper into it stops him.
			var grown := block.grow(_body.body_radius)
			if grown.has_point(at) and at.distance_to(block.get_center()) < Vector2(here.x, here.z).distance_to(block.get_center()):
				return run
		run = next
	return run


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


## Off to `to` (brought onto the free floor) in `seconds`: nobody's body stops him on the way.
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
