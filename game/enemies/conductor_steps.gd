## Where the Conductor plays: his stage's floor and his podium on it (given by his room, else round the place he came
## in), what stands on it.
## No class_name: preload("res://enemies/conductor_steps.gd").
extends RefCounted

## The stage round him when no room gave one.
const BARE := Vector2(24.0, 18.0)

var podium: Vector3 = Vector3.INF
## The stage's floor (the world's XZ) and what stands on it: the orchestra's stands.
var stage: Rect2
var blocks: Array[Rect2] = []
var _body: Enemy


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
