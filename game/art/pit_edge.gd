## Task 31.9b (rules §8ял.9, the last point: tier 2's floor in order - «ямы —
## технологические проёмы с ровным краем, стальной окантовкой, жёлто-чёрной
## кромкой и аккуратными перилами»): the clean edge of a hole in tier 2's
## floor - the angle iron round it, the workshops' yellow-black band outside it
## and a low tube railing past the band, as the freight lift's shaft has them
## (ShaftLook.frame, task 29). Shared with «Капремонт»'s falls on tier 2
## (game-developer2: `railings` false - a section falls in the middle of the
## floor). Only the look: the body, the edge that keeps walkers out and the fall
## stay the room's (§2.13). No class_name: preload("res://art/pit_edge.gd").
extends RefCounted

const EDGE_NAME := "PitEdge"


## The edge of hole `rect` (the room's coordinates, XZ; the floor at y 0) under
## `parent` (its children placed in the room's coordinates: `parent` at the
## room's origin, the room's Geometry): on `sides` (outward normals of
## ShaftLook.SIDES - (0,-1) north, (0,1) south, (-1,0) west, (1,0) east; empty
## all four; a side against a wall not given), with its railing or not. The
## node made, named EDGE_NAME.
static func build(rect: Rect2, parent: Node3D, sides: Array[Vector2] = [], railings: bool = true) -> Node3D:
	var open: Array[Vector2] = sides.duplicate() if not sides.is_empty() else ShaftLook.SIDES.duplicate()
	var edge := Node3D.new()
	edge.name = EDGE_NAME
	ShaftLook.frame(edge, rect, 0.0, open, railings)
	if parent != null:
		# Several under one parent: PitEdge, PitEdge2, ... (readable).
		parent.add_child(edge, true)
	return edge
