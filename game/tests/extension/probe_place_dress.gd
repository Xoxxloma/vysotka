## The stand-in dress of the extension probe «a place's own look» (test_extension_place_dress.gd): its wall, floor,
## column, way in, exit, a loop to hear and a thing of its own; its hole's edge the probe lift's, with no lift to run.
extends TierDress

const PROBE_LIFT := preload("res://tests/extension/probe_lift.gd")
const COLUMN := "ProbeColumn"
const WAY := "ProbeWay"
const EXIT := "ProbeExit"
const THING := "ProbeThing"
const AMBIENCE := &"amb_probe_loop"

var wall_paint := StandardMaterial3D.new()
var floor_paint := StandardMaterial3D.new()

var _lift: LiftLook = PROBE_LIFT.new()


func lift_look() -> LiftLook:
	return _lift


func ambience() -> StringName:
	return AMBIENCE


func wall() -> StandardMaterial3D:
	return wall_paint


func floor_of(_layout: RoomLayout) -> StandardMaterial3D:
	return floor_paint


func build_obstacle(holder: Node3D, layout: RoomLayout, index: int) -> bool:
	if layout.obstacle_kind(index) != PlaceKit.PILLAR:
		return false
	holder.add_child(_box(COLUMN))
	return true


func furnish(look: Node3D, _layout: RoomLayout) -> void:
	look.add_child(_box(THING))


func dress_exit_grate(door: Door) -> bool:
	DoorLook.hang(door, _box("Leaf"), EXIT)
	return true


func way_look(kind: StringName, size: Vector2) -> Node3D:
	if kind != RoomLayout.ENTRY_BREACH:
		return null
	var root := Node3D.new()
	root.set_meta(&"probe", WAY)
	root.set_meta(&"size", size)
	return root


static func _box(node_name: String) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.name = node_name
	made.mesh = BoxMesh.new()
	return made
