## The walls win: a body pushed out of another body (the hero out of an enemy, an enemy out of its neighbour) goes no
## deeper into a wall, a thing or a pit's edge for it. Asked after a body's own move, by the hero (Player) and by every
## enemy (Enemy). No class_name: preload("res://core/walls_first.gd").
extends RefCounted

## What holds a body whoever presses it; of these the edges only when its mask has them now.
const EDGES := Layers.RAIL | Layers.EDGE
## A move that left the body deeper than this in what it met, m: something held it there.
const PRESSED_IN := 0.05


## A body met in this frame's move (an enemy, the hero), or a wall it is pressed into: the move names the deepest
## contact alone, and between a wall and a body that is the wall as often as not.
static func pressed(body: CharacterBody3D) -> bool:
	for index in body.get_slide_collision_count():
		var met := body.get_slide_collision(index)
		if met.get_collider() is CharacterBody3D or met.get_depth() > PRESSED_IN:
			return true
	return false


## Out of the walls and the things alone - its own recovery with only them in its mask (the edges too while they hold it).
static func out_of_world(body: CharacterBody3D) -> void:
	var mask := body.collision_mask
	body.collision_mask = Layers.WORLD | (mask & EDGES)
	body.move_and_collide(Vector3.ZERO)
	body.collision_mask = mask
