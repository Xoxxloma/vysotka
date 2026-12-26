## The Conductor's stage's chandelier once it has fallen: it lies in everybody's way till the next one, and his lunge
## into it holds him. No class_name: preload("res://enemies/conductor_chandelier.gd").
extends RefCounted

const FLOOR := preload("res://rooms/palace/palace_floor.gd")
const STEPS := preload("res://enemies/conductor_steps.gd")
const HIGH := 1.6

## Its place in the world's XZ; no area - none lies.
var lies: Rect2 = Rect2()

var _body: Enemy
var _steps: STEPS
var _wall: StaticBody3D
var _nav_rect: Rect2


func _init(body: Enemy, steps: STEPS) -> void:
	_body = body
	_steps = steps


## Down at `at` (the world), `radius` m of it in the way: whoever is under it is set out.
func lay(at: Vector3, radius: float) -> void:
	clear()
	lies = Rect2(Vector2(at.x, at.z) - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
	_steps.blocks.append(lies)
	FLOOR.set_out_of_circle(_body, at, radius * sqrt(2.0))
	_wall = FLOOR.wall("FallenChandelier", Rect2(-lies.size * 0.5, lies.size), HIGH, Layers.RAIL | Layers.EDGE)
	_wall.position = Vector3(at.x, HIGH * 0.5, at.z)
	_wall.top_level = true
	var arena := FLOOR.arena_of(_body)
	# Part of the room, gone with it: his own parent is the run's.
	var room := arena.get_node_or_null(^"Geometry") if arena != null else null
	(room if room != null else _body.get_parent()).add_child(_wall)
	if arena != null:
		var spot := FLOOR.local(arena, at)
		_nav_rect = Rect2(spot - lies.size * 0.5, lies.size)
		FLOOR.block(arena, _nav_rect)


func clear() -> void:
	if not lies.has_area():
		return
	_steps.blocks.erase(lies)
	lies = Rect2()
	if is_instance_valid(_wall):
		_wall.queue_free()
	FLOOR.unblock(FLOOR.arena_of(_body), _nav_rect)


## True when his run of `metres` along `way` from where he stands ends in it.
func holds(way: Vector3, metres: float) -> bool:
	return lies.has_area() and _steps.run_of(way, metres, [lies]) < _steps.run_of(way, metres, [])
