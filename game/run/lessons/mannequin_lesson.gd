## A lesson with practice mannequins: they stand under it and go with it.
## No class_name: preload("res://run/lessons/mannequin_lesson.gd").
extends "res://run/lessons/lesson.gd"


## A mannequin at `at`, standing under the lesson.
func add_mannequin(at: Vector2, sturdy: bool = false) -> Mannequin:
	var body := Roles.packed_scene_of(Roles.MANNEQUIN).instantiate() as Mannequin
	body.sturdy = sturdy
	body.setup(port.hero, port.arena.nav)
	add_child(body)
	body.global_position = Vector3(at.x, 0.0, at.y)
	body.reset_physics_interpolation()
	return body


func is_mannequin(body: Node) -> bool:
	return body is Mannequin and is_ancestor_of(body)
