## Acceptance helper, rules §8и: the three in the basement - their places, figures and bones, the
## probes of seats and surfaces, the walk to them and the talk window; test_qa_trio15*.
extends "res://tests/qa/qa_base.gd"

const PLACE_GROUPS: Array[StringName] = [&"basement_allies", &"allies"]
const WHO: Array[StringName] = [&"teacher", &"engineer", &"doctor"]
const IN := {&"run/basement": 1.0, &"creep/damage": 0.0, &"wave/spawn_telegraph": 0.0}
const BLEND := 0.3
## The three's places by who (the nodes with `who` in the places' group).
func _places() -> Dictionary:
	var out := {}
	for group in PLACE_GROUPS:
		for node in tree.get_nodes_in_group(group):
			if main.is_ancestor_of(node) and node.get(&"who") != null and not out.has(StringName(node.get(&"who"))):
				out[StringName(node.get(&"who"))] = node
		if not out.is_empty():
			return out
	return out


## The figure of a place: the node with work_clips() - an AllyFigure or an AllyLook (the place itself or a child).
static func figure_of(place: Node) -> Node3D:
	if place == null:
		return null
	if place is AllyFigure or place is AllyLook:
		return place as Node3D
	for node in place.find_children("*", "", true, false):
		if node is AllyFigure or node is AllyLook:
			return node as Node3D
	return null


## `method` of the place, or else of its figure; null when neither has it.
static func ask_place(place: Node, method: StringName, args: Array = []) -> Variant:
	if place.has_method(method):
		return place.callv(method, args)
	var figure := figure_of(place)
	if figure != null and figure.has_method(method):
		return figure.callv(method, args)
	return null


func _in_basement() -> bool:
	return director.in_basement()


func _flat_local(point: Vector3) -> Vector2:
	var local := arena.to_local(point)
	return Vector2(local.x, local.z)


static func _skeleton(figure: Node) -> Skeleton3D:
	var found := figure.find_children("*", "Skeleton3D", true, false)
	return found[0] as Skeleton3D if not found.is_empty() else null


static func _bone_index(skeleton: Skeleton3D, suffix: String) -> int:
	for i in skeleton.get_bone_count():
		if skeleton.get_bone_name(i).ends_with(suffix):
			return i
	return -1


## The drawn places of the bones ending with `suffixes` (after the modifiers ran: read in
## skeleton_updated); Vector3.INF for a bone not found.
func _drawn(figure: Node, suffixes: Array) -> Dictionary:
	var out := {}
	var skeleton := _skeleton(figure)
	if skeleton == null:
		return out
	await skeleton.skeleton_updated
	for suffix: String in suffixes:
		var index := _bone_index(skeleton, suffix)
		out[suffix] = skeleton.global_transform * skeleton.get_bone_global_pose(index).origin if index >= 0 else Vector3.INF
	return out


# --- drawn solids (the inside test) -------------------------------------------------------

## The flat front of the drawn hips (a reading of _drawn()): the line from the left thigh
## to the right turned a right angle up (Mixamo's bones, +Z ahead: the left thigh at +X);
## ZERO when a bone is missing.
static func _hips_front(reading: Dictionary) -> Vector3:
	var left: Vector3 = reading.get("LeftUpLeg", Vector3.INF)
	var right: Vector3 = reading.get("RightUpLeg", Vector3.INF)
	if left == Vector3.INF or right == Vector3.INF:
		return Vector3.ZERO
	return Vector3.UP.cross(flat(right - left)).normalized()


func _ready_for(what: String) -> bool:
	return true


func _open(run_seed: int, knobs: Dictionary = IN) -> void:
	await start_main(run_seed, knobs)
	await physics_frames(10)
