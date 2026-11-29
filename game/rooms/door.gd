## A doorway in the far wall of a room, with a sign above it. Closed while the
## room is fought; open(kind, label) lights it up and the player leaves by walking
## into it: `entered(kind)` is emitted once.
##
## Walking past is not walking in: the player must stand in the doorway and push
## into the wall (his move input points into the door) for PUSH_SEC without a
## break. Somebody who runs along the wall and brushes the doorway stays in the
## room, and so does one who slides along it on a diagonal key.
##
## The node stands on the inner face of the wall and its +Z points into the room
## (Arena places it from RoomLayout.doors).
class_name Door
extends Node3D

## The player walked in. `kind` is what open() was given.
signal entered(kind: StringName)

## Every door of the room is in this group.
const GROUP := &"doors"
const KIND_NEXT := &"next"
const KIND_FIGHT := &"fight"
const KIND_REST := &"rest"
const WIDTH := 2.4
const HEIGHT := 2.6
## How far into the room the place the player walks into reaches.
const DEPTH := 1.2
## How long the player has to push into the doorway to go through it.
const PUSH_SEC := 0.15
## The move input counts as pushing into the door within this many degrees of
## straight into the wall, the edge included (rules, section 8.3). A keyboard
## diagonal (45 degrees) is running along the wall, not into it.
const PUSH_DEG := 30.0
## Rounding slack of the edge: a push of exactly PUSH_DEG counts.
const PUSH_EDGE := 0.000001
## A stick tilted less than this is not pushing anywhere.
const PUSH_MIN_INPUT := 0.2
const COLOR_CLOSED := Color(0.05, 0.05, 0.07)
const COLOR_FRAME := Color(0.3, 0.32, 0.4)
## Neutral, as everything in a room that is not a character or a danger: the
## sign says where a door leads; the rest is told by green, never by a signal colour.
const COLORS: Dictionary[StringName, Color] = {
	KIND_NEXT: Palette.WHITE,
	KIND_FIGHT: Palette.WHITE,
	KIND_REST: Palette.GREEN,
}

var kind: StringName = &""

var _open: bool = false
var _pushed: float = 0.0
var _panel: MeshInstance3D
var _panel_material: StandardMaterial3D
var _label: Label3D
var _trigger: Area3D


func _ready() -> void:
	add_to_group(GROUP)
	_build()
	_show()


## Opens the doorway: `p_kind` says where it leads, `label` is written above it.
func open(p_kind: StringName, label: String) -> void:
	kind = p_kind
	_open = true
	_pushed = 0.0
	_label.text = label
	_show()


func close() -> void:
	_open = false
	_show()


func is_open() -> bool:
	return _open


func get_label() -> String:
	return _label.text if _open else ""


## The point on the floor in front of the door: where to walk to go through it.
func get_entry_point() -> Vector3:
	return global_position + global_basis.z * (DEPTH * 0.5)


func _show() -> void:
	var color: Color = COLORS.get(kind, COLORS[KIND_NEXT]) if _open else COLOR_CLOSED
	_panel_material.albedo_color = color
	_label.visible = _open
	_label.modulate = color
	# Deferred: a door may be opened from inside a physics callback.
	_trigger.set_deferred(&"monitoring", _open)


func _build() -> void:
	var frame_material := StandardMaterial3D.new()
	frame_material.albedo_color = COLOR_FRAME
	var frame_mesh := BoxMesh.new()
	frame_mesh.size = Vector3(WIDTH + 0.4, HEIGHT + 0.2, 0.12)
	frame_mesh.material = frame_material
	var frame := MeshInstance3D.new()
	frame.name = "Frame"
	frame.mesh = frame_mesh
	frame.position = Vector3(0.0, (HEIGHT + 0.2) * 0.5, 0.06)
	add_child(frame)

	_panel_material = StandardMaterial3D.new()
	_panel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(WIDTH, HEIGHT, 0.06)
	panel_mesh.material = _panel_material
	_panel = MeshInstance3D.new()
	_panel.name = "Panel"
	_panel.mesh = panel_mesh
	_panel.position = Vector3(0.0, HEIGHT * 0.5, 0.15)
	add_child(_panel)

	_label = Label3D.new()
	_label.name = "Label"
	_label.font_size = 72
	_label.outline_size = 18
	_label.pixel_size = 0.008
	_label.outline_modulate = Color.BLACK
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.position = Vector3(0.0, HEIGHT + 0.9, 0.3)
	add_child(_label)

	_trigger = Area3D.new()
	_trigger.name = "Trigger"
	_trigger.collision_layer = Layers.PICKUP
	_trigger.collision_mask = Layers.PLAYER_BODY
	_trigger.monitorable = false
	_trigger.monitoring = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(WIDTH, 2.0, DEPTH)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(0.0, 1.0, DEPTH * 0.5)
	_trigger.add_child(collider)
	add_child(_trigger)


func _physics_process(delta: float) -> void:
	if not _open:
		return
	if _player_pushes_in():
		_pushed += delta
	else:
		_pushed = 0.0
	if _pushed >= PUSH_SEC - 0.0001:
		# One doorway, one exit: whoever listens changes the room.
		_open = false
		_pushed = 0.0
		_show()
		entered.emit(kind)


## True while a player stands in the doorway and steers into the wall. A player
## without control (stunned, dead, behind a screen) asks for no walk at all.
func _player_pushes_in() -> bool:
	if not _trigger.monitoring:
		return false
	var into := -global_basis.z
	var edge := cos(deg_to_rad(PUSH_DEG)) - PUSH_EDGE
	for body: Node3D in _trigger.get_overlapping_bodies():
		var player := body as Player
		if player == null:
			continue
		var wanted := player.get_move_input()
		if wanted.length() < PUSH_MIN_INPUT:
			continue
		if wanted.normalized().dot(into) >= edge:
			return true
	return false
