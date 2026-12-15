## Task 31.10's test decree (test_decree31): what the director called and when;
## a knob of its own while it lasts, a node of the room's; holds the room's
## clear while `hold` is set.
extends Decree

## A real knob, so no key of the test is left in F1's list.
const KNOB := &"decree/per_tier"

## templates() of the next one made gives these (none: the path's own).
static var next_places: Array[StringName] = []

## The hooks in the order the director called them.
var calls: Array[StringName] = []
var ticked: float = 0.0
var hold: bool = false
var marker: Node3D


func templates(_path: StringName, _tier: int) -> Array[StringName]:
	calls.append(&"templates")
	return next_places.duplicate()


func shape(_layout: RoomLayout) -> void:
	calls.append(&"shape")


func begin() -> void:
	calls.append(&"begin")
	modify(KNOB, Tuning.Op.SET, 7.0)
	marker = own(Node3D.new()) as Node3D
	marker.name = "DecreeProbeMarker"
	count("begun")


func tick(delta: float) -> void:
	if not calls.has(&"tick"):
		calls.append(&"tick")
	ticked += delta


func holds_clear() -> bool:
	return hold


func cleared() -> void:
	calls.append(&"cleared")


func end() -> void:
	calls.append(&"end")
	super()
