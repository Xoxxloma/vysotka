## A patch laid on the room's floor that changes how a push slides over it (rules §8яб.5:
## «Таран-привод»'s wet floor, WetFloor). A body asks friction_at() where it stands; the patch
## answers by covers() and its `friction`. In the world's layer: enemies ask it without
## naming the drum's trophies (docs/engineering.md §1.2).
class_name FloorPatch
extends Node3D

## Every patch laid that wets its floor (a look-only one leaves it).
const PATCHES := &"floor_patches"

## The share of a push's friction on it: under 1 slides farther.
var friction: float = 1.0


func _ready() -> void:
	add_to_group(PATCHES)


## True when `point` (any height) lies on it.
func covers(_point: Vector3) -> bool:
	return false


## The friction share of a push at `point`: the least of the patches lying there, else 1.
static func friction_at(tree: SceneTree, point: Vector3) -> float:
	if tree == null:
		return 1.0
	var least := 1.0
	for node in tree.get_nodes_in_group(PATCHES):
		var patch := node as FloorPatch
		if patch != null and not patch.is_queued_for_deletion() and patch.covers(point):
			least = minf(least, patch.friction)
	return least
