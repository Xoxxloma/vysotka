## A tier's own lift (docs/engineering.md §14 П4): what stands round a shaft and rides through it in place of the
## house's freight lift - TierDress.lift_look() gives it, ShaftLook, PitEdge and FreightLift draw by it. It only
## draws: the hole, the edge, the fall, the lift's timing and its knobs are the house's. One of it serves every room
## of the tier, so it keeps nothing of a room: what changes hangs on the node landing() gave.
class_name LiftLook
extends RefCounted


## The edge of `hole` under `edge` (the room's coordinates, the floor at `top`) on its `open` sides (ShaftLook.SIDES)
## and, with `railings`, its low fence there. A clean drop of the floor (EnvTargets) wears it as well.
func rim(_edge: Node3D, _hole: Rect2, _top: float, _open: Array[Vector2], _railings: bool) -> void:
	pass


## What tells of a coming lift by the shaft of `layout` (doors on the wall, an arrow of its floor); null - nothing.
func landing(_layout: RoomLayout, _hole: Rect2, _top: float, _open: Array[Vector2]) -> Node3D:
	return null


## The box of the far wall landing() takes in `layout` (the room's coordinates): the wall's own relief - pilasters, a
## rail - keeps off it; an empty one - none of it.
func on_wall(_layout: RoomLayout, _hole: Rect2) -> AABB:
	return AABB()


## The lift comes: `along` its way 0..1 from the warning's start to the pass's end, 0.5 as its floor passes this one,
## `up` or down; on what landing() gave (`at`, null without one). Every tick.
func tell(_at: Node3D, _along: float, _up: bool) -> void:
	pass


## The pass is over.
func calm(_at: Node3D) -> void:
	pass


## The cabin for a shaft of `size` metres, its floor's underside at 0, its open side to +Z; no body.
func cabin(_size: Vector2) -> Node3D:
	return Node3D.new()


## The top of the floor of cabin `_made` (cabin()'s) over its own 0 (m).
func cabin_floor(_made: Node3D) -> float:
	return 0.0


## The light in the shaft: the still one and the coming cabin's.
func light() -> Color:
	return Color.WHITE
