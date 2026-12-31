## The class's first room, the store: junk across the way broken by any punch, then a pit only a dash crosses. Done
## on the pit's far side, however he got there.
extends "res://run/lessons/lesson.gd"

const HINT_PUNCH := &"CLASS_HINT_PUNCH"
const HINT_DASH := &"CLASS_HINT_DASH"
## Punches a pile of the junk takes: two of a series.
const JUNK_HITS := 2

var _punched: bool = false


func room() -> StringName:
	return ClassRooms.STORE


func place() -> StringName:
	return &"CLASS_PLACE_STORE"


func board() -> StringName:
	return &"CLASS_STORE"


func begin() -> void:
	for thing in Breakables.of(port.arena):
		if thing.index >= 0:
			thing.soften(JUNK_HITS)
	Events.thing_broken.connect(_on_thing_broken)
	tell(HINT_PUNCH)


func _on_thing_broken(_thing: Node3D, break_class: StringName, _cause: StringName) -> void:
	_punched = _punched or break_class == Breakable.COVER


func _physics_process(_delta: float) -> void:
	if is_passed or port.hero == null:
		return
	var at := hero_at().z
	if at < ClassRooms.STORE_PIT.position.y:
		pass_on()
	elif _punched or at < ClassRooms.STORE_JUNK_Z:
		# Past the junk with a dash: the punch is not asked of him there.
		tell(HINT_DASH)
	else:
		tell(HINT_PUNCH)
