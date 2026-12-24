## Rules §8ял.9: the clean edge of a hole in tier 2's floor - angle iron, the yellow-black band and a low
## tube railing, as the freight lift's shaft (ShaftLook.frame), or the edge of the tier's own lift (LiftLook.rim);
## «Капремонт»'s falls take it without railings.
## Only the look: the body and the fall stay the room's (§2.13). No class_name: preload it.
extends RefCounted

const EDGE_NAME := "PitEdge"


## The edge of hole `rect` (the room's coordinates, XZ; the floor at y 0) under
## `parent` (its children placed in the room's coordinates: `parent` at the
## room's origin, the room's Geometry): on `sides` (outward normals of
## ShaftLook.SIDES - (0,-1) north, (0,1) south, (-1,0) west, (1,0) east; empty
## all four; a side against a wall not given), with its railing or not; `own` the
## tier's lift's look, null the freight lift's. The node made, named EDGE_NAME.
static func build(rect: Rect2, parent: Node3D, sides: Array[Vector2] = [], railings: bool = true, own: LiftLook = null) -> Node3D:
	var open: Array[Vector2] = sides.duplicate() if not sides.is_empty() else ShaftLook.SIDES.duplicate()
	var edge := Node3D.new()
	edge.name = EDGE_NAME
	if own != null:
		own.rim(edge, rect, 0.0, open, railings)
	else:
		ShaftLook.frame(edge, rect, 0.0, open, railings)
	if parent != null:
		# Several under one parent: PitEdge, PitEdge2, ... (readable).
		parent.add_child(edge, true)
	return edge
