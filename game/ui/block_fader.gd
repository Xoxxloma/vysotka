## Makes a block of the HUD see-through while something of the fight is drawn
## under it: an enemy that is awake, an enemy bullet, the player. The text stays
## readable through its outline and the bullet under it stays visible.
##
## Looked at every frame: what is under a block changes with the camera.
## A block that asks not to be faded (the large evacuation plan, opened on
## purpose) is left alone: see `add_block`.
class_name BlockFader
extends Node

const GROUPS: Array[StringName] = [&"enemies", &"enemy_projectiles", &"player"]
## How see-through a covered block is, and how fast it gets there and back.
const COVERED_ALPHA := 0.28
const FADE_SEC := 0.15
## A thing this close to a block on the screen already counts as under it.
const MARGIN := 10.0
## Bodies are looked at on the floor and at this height, bullets where they are.
const BODY_HEIGHT := 1.0

## One watched block: `area` is what it covers, `target` is what is faded.
class Entry:
	extends RefCounted
	var area: Control
	var target: CanvasItem
	## Method of `target` that returns true while the block must stay solid; empty: none.
	var solid_when: StringName


var _entries: Array[Entry] = []


## Watches `area` and fades `target` (default: the area itself). `solid_when`
## names a method of the target that returns true while it must not be faded.
func add_block(area: Control, target: CanvasItem = null, solid_when: StringName = &"") -> void:
	var entry := Entry.new()
	entry.area = area
	entry.target = target if target != null else area
	entry.solid_when = solid_when
	_entries.append(entry)


func _process(delta: float) -> void:
	var points := _fight_points()
	for entry in _entries:
		if not is_instance_valid(entry.area) or not is_instance_valid(entry.target):
			continue
		var wanted := 1.0
		if entry.area.is_visible_in_tree() and not _is_solid(entry):
			var rect := entry.area.get_global_rect().grow(MARGIN)
			for point in points:
				if rect.has_point(point):
					wanted = COVERED_ALPHA
					break
		var step := delta / FADE_SEC if FADE_SEC > 0.0 else 1.0
		entry.target.modulate.a = move_toward(entry.target.modulate.a, wanted, step)


## True when something of the fight is under `area` right now.
func is_covered(area: Control) -> bool:
	if not area.is_visible_in_tree():
		return false
	var rect := area.get_global_rect().grow(MARGIN)
	for point in _fight_points():
		if rect.has_point(point):
			return true
	return false


func _is_solid(entry: Entry) -> bool:
	return entry.solid_when != &"" and entry.target.has_method(entry.solid_when) and entry.target.call(entry.solid_when)


## Screen points of everything that must stay in view.
func _fight_points() -> Array[Vector2]:
	var points: Array[Vector2] = []
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return points
	for group in GROUPS:
		for node in get_tree().get_nodes_in_group(group):
			var body := node as Node3D
			if body == null or not body.is_inside_tree() or body.is_queued_for_deletion():
				continue
			# A sleeper under the text threatens nobody; a dead body neither.
			if body.has_method(&"is_dormant") and body.call(&"is_dormant"):
				continue
			var health := body.get_node_or_null(^"Health") as Health
			if health != null and health.is_dead():
				continue
			var at := body.global_position
			var probes: Array[Vector3] = [at]
			if group != &"enemy_projectiles":
				probes.append(at + Vector3.UP * BODY_HEIGHT)
			for probe in probes:
				if not camera.is_position_behind(probe):
					points.append(camera.unproject_position(probe))
	return points
