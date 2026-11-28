## Points at a thing of the hunt while it is outside the frame: the calling
## loudspeaker (rooms are wider than the frame, so without it the player cannot
## know where to shoot), or the snitch on its way to one.
##
## Works only while it tracks something: _process is off the rest of the time.
class_name HuntPointer
extends EdgePointer

const LABEL_TEXT := "ДИНАМИК"
const RUNNER_LABEL_TEXT := "СТУКАЧ"

## The word next to the arrow; set before the node enters the tree.
var label_text: String = LABEL_TEXT


func _ready() -> void:
	super._ready()
	set_label_text(label_text)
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
