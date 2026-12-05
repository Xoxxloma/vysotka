## Rules §8к.5 (task 16, D-053): the shelter's way out - its blast door, shut
## till E (it never takes a walk into it). The hero within BasementTalk.REACH of
## its point on the floor before the door sees «E — выйти» by the door; E leads
## up to the tier's first room (BasementTalk.exit_asked, the director). It hangs
## under the door it opens: +Z into the room.
class_name BasementExit
extends Node3D

const GROUP := &"basement_exit"
## Rules §8н.13, §8н.15б: its hint, the key of the device in it (Strings.hint).
const HINT := &"HINT_EXIT"
## The hint by the door: this far into the room and this high (within 2 m of the
## door), in the neutral white of the doors' signs.
const HINT_OUT := 0.9
const HINT_HEIGHT := 1.5
const HINT_FONT := 40
const HINT_COLOR := Palette.WHITE

var door: Door
var _hint: Label3D


## The way out by `p_door` (added under it).
static func make(p_door: Door) -> BasementExit:
	var node := BasementExit.new()
	node.name = "Exit"
	node.door = p_door
	return node


func _ready() -> void:
	add_to_group(GROUP)
	_hint = Label3D.new()
	_hint.name = "Hint"
	_hint.text = Strings.hint(HINT, false)
	_hint.font_size = HINT_FONT
	_hint.outline_size = 18
	_hint.pixel_size = 0.008
	_hint.modulate = HINT_COLOR
	_hint.outline_modulate = Color.BLACK
	_hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hint.no_depth_test = true
	_hint.position = Vector3(0.0, HINT_HEIGHT, HINT_OUT)
	_hint.visible = false
	add_child(_hint)


## The point on the floor (world) the reach of the way out is measured from:
## before the door, where a hero walks up to it.
func exit_from() -> Vector3:
	if is_instance_valid(door) and door.is_inside_tree():
		return door.get_entry_point()
	return global_position if is_inside_tree() else Vector3.ZERO


## «E — выйти» by the door (`text`: the key of the device) or nothing.
func show_hint(on: bool, text: String = "") -> void:
	_hint.visible = on
	if on:
		_hint.text = text if not text.is_empty() else Strings.hint(HINT, false)


func is_hint_visible() -> bool:
	return _hint != null and _hint.visible


func hint_text() -> String:
	return _hint.text if _hint != null else ""


## The hint's label (QA reads where it stands).
func hint_label() -> Label3D:
	return _hint
