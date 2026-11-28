## Points at the calling loudspeaker while it is outside the frame. Rooms are
## wider than the frame, so without it the player cannot know where to shoot.
##
## Works only during a call: _process is off the rest of the time.
class_name HuntPointer
extends EdgePointer

const LABEL_TEXT := "ДИНАМИК"


func _ready() -> void:
	super._ready()
	set_label_text(LABEL_TEXT)
	set_color(UiStyle.COLOR_HUNT_CALL)
	set_process(is_tracking())


func track(speaker: Node3D) -> void:
	_time = 0.0
	set_process(true)
	point_at(speaker)


func clear() -> void:
	set_process(false)
	point_at(null)


func is_tracking() -> bool:
	return get_pointed() != null
