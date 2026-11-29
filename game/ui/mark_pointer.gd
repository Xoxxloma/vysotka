## An edge arrow towards one given thing while it is outside the frame: the lift
## that was called, the case of an implant on the floor. The word and the colour
## are set before the node enters the tree.
##
## Works only while it tracks something: _process is off the rest of the time.
class_name MarkPointer
extends EdgePointer

## The word next to the arrow.
var label_text: String = ""
var color: Color = UiStyle.COLOR_TEXT


func _ready() -> void:
	super._ready()
	set_label_text(label_text)
	set_color(color)
	set_process(is_tracking())


func track(node: Node3D) -> void:
	_time = 0.0
	set_process(true)
	point_at(node)


func clear() -> void:
	set_process(false)
	point_at(null)


func is_tracking() -> bool:
	return get_pointed() != null
