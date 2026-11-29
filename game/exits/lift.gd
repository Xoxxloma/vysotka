## Lift that takes the player off a floor: doors, the cabin floor, the green
## sign above the doors, a board that counts the wait down and shows who rides
## inside.
##
## It knows no rules. Its owner (ExitDirector) starts the countdown, opens and
## closes the doors, says how many ride in the cabin and decides when the floor
## ends; the lift shows that and reports where the player's body is.
##
## Placement: the root sits on the floor in the middle of the doorway, local -Z
## pointing out of the cabin into the hall. The doorway is DOORWAY_WIDTH wide, the
## cabin is DOORWAY_WIDTH x CABIN_DEPTH behind it (+Z). The walls round the cabin
## belong to the level.
class_name Lift
extends Node3D

## The player's body came into the call zone in front of the doors. Emitted on
## every entry, from the hall or out of the cabin, whatever the lift is doing.
signal approached
## The player's body is in the cabin, past the doors.
signal cabin_entered
signal cabin_exited

## Every way off the floor is in this group.
const GROUP := &"exits"
## Green means a way out, and nothing else on a floor is green.
const EXIT_COLOR := Color(0.2, 1.0, 0.45)
const DOORWAY_WIDTH := 4.0
const CABIN_DEPTH := 2.0
## The call zone reaches this far into the hall from the doors.
const CALL_DEPTH := 3.0
## As tall as the level's walls stop a bullet and a look.
const DOOR_HEIGHT := 1.4
const DOOR_THICKNESS := 0.2
## The body counts as in the cabin when its centre is this far past the doorway.
const CABIN_STEP_IN := 0.4
## Radius of the player's body capsule.
const BODY_RADIUS := 0.4
const ZONE_HEIGHT := 2.0
## How long the leaves take to slide all the way, either way.
const DOOR_MOVE_SEC := 0.35
## What is left of a leaf's width when it has slid into the jamb.
const LEAF_OPEN_SCALE := 0.06
## Those who ride are shown as figures on the board, at most this many.
const CARGO_SHOWN_MAX := 10
const CARGO_STEP := 0.4
## Those who ride came on a call of the house: the colour of the alarm.
const CARGO_COLOR := Color(1.0, 0.82, 0.2)
const SIGN_GLOW_IDLE := 1.2
const SIGN_GLOW_OPEN := 3.5
const SIGN_GLOW_PEAK := 5.0
const LIGHT_IDLE := 1.5
const LIGHT_OPEN := 3.0
const PULSE_HZ_START := 1.0
const PULSE_HZ_END := 5.0
const TIMER_EPSILON := 0.00001

var _open: bool = false
## 0 closed .. 1 open: where the leaves are drawn. The doorway itself is shut or
## free at once, the leaves catch up.
var _leaves_opened: float = 0.0
var _waiting: bool = false
var _wait_total: float = 0.0
var _wait_left: float = 0.0
var _pulse_phase: float = 0.0
var _cargo: int = 0
var _sign_material: StandardMaterial3D
var _cargo_material: StandardMaterial3D
var _cargo_mesh: CapsuleMesh
var _leaf_width: float = DOORWAY_WIDTH * 0.5

@onready var _doors: StaticBody3D = $Doors
@onready var _leaf_left: MeshInstance3D = $LeafLeft
@onready var _leaf_right: MeshInstance3D = $LeafRight
@onready var _sign: MeshInstance3D = $Sign
@onready var _threshold: MeshInstance3D = $Threshold
@onready var _light: OmniLight3D = $Light
@onready var _cabin_light: OmniLight3D = $CabinLight
@onready var _board: Label3D = $Board
@onready var _cargo_row: Node3D = $Cargo
@onready var _call_zone: Area3D = $CallZone
@onready var _cabin_zone: Area3D = $CabinZone


func _ready() -> void:
	add_to_group(GROUP)
	# Fixed to the floor and redrawn in place: interpolation would only smear it.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_sign_material = StandardMaterial3D.new()
	_sign_material.albedo_color = EXIT_COLOR
	_sign_material.emission_enabled = true
	_sign_material.emission = EXIT_COLOR
	_sign.material_override = _sign_material
	_threshold.material_override = _sign_material
	_cargo_material = StandardMaterial3D.new()
	_cargo_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cargo_material.albedo_color = CARGO_COLOR
	_cargo_mesh = CapsuleMesh.new()
	_cargo_mesh.radius = 0.13
	_cargo_mesh.height = 0.56
	_cargo_mesh.radial_segments = 8
	_cargo_mesh.rings = 2
	_cargo_mesh.material = _cargo_material
	_board.modulate = EXIT_COLOR
	_light.light_color = EXIT_COLOR
	_doors.collision_layer = Layers.WORLD
	_doors.collision_mask = 0
	# The doors stand just inside the cabin, so the hall keeps its whole floor.
	_add_box(_doors, Vector3(DOORWAY_WIDTH, DOOR_HEIGHT, DOOR_THICKNESS), DOOR_THICKNESS * 0.5)
	_add_box(_call_zone, Vector3(DOORWAY_WIDTH, ZONE_HEIGHT, CALL_DEPTH), -CALL_DEPTH * 0.5)
	# The zone starts deeper than the doorway by the body's radius on top of
	# CABIN_STEP_IN: an area sees a body as soon as their shapes touch.
	var cabin_from := CABIN_STEP_IN + BODY_RADIUS
	_add_box(_cabin_zone, Vector3(DOORWAY_WIDTH, ZONE_HEIGHT, CABIN_DEPTH - cabin_from), (cabin_from + CABIN_DEPTH) * 0.5)
	for zone: Area3D in [_call_zone, _cabin_zone]:
		zone.collision_layer = 0
		zone.collision_mask = Layers.PLAYER_BODY
		zone.monitorable = false
	_call_zone.body_entered.connect(_on_call_zone_entered)
	_cabin_zone.body_entered.connect(_on_cabin_entered)
	_cabin_zone.body_exited.connect(_on_cabin_exited)
	_show_leaves()
	_show_idle()


## Shows a countdown of `duration_sec` on the board; the sign pulses faster
## towards its end. Only a display: at zero the board holds "0" until open().
## A countdown already running starts over. Does nothing once the doors are open.
func start_wait(duration_sec: float) -> void:
	if _open:
		return
	_waiting = true
	_wait_total = maxf(duration_sec, 0.0)
	_wait_left = _wait_total
	_pulse_phase = 0.0
	set_physics_process(true)
	_show_wait()


## True from start_wait() until open().
func is_waiting() -> bool:
	return _waiting


## Seconds left on the board; 0 when nothing is counted.
func wait_left() -> float:
	return _wait_left if _waiting else 0.0


## Opens the doors: from this call on the doorway stops nobody. Ends a countdown.
func open() -> void:
	if _open:
		return
	_open = true
	_waiting = false
	_wait_left = 0.0
	_doors.collision_layer = 0
	set_physics_process(true)
	_show_open()


## Closes the doors: from this call on the doorway is a wall again, whoever
## stands in it. The lift is back to where it started: start_wait() and open()
## work as before.
func close() -> void:
	if not _open:
		return
	_open = false
	_doors.collision_layer = Layers.WORLD
	set_physics_process(true)
	_show_idle()


func is_open() -> bool:
	return _open


## How many ride in the cabin and have not stepped out; 0 clears the board.
func set_cargo(count: int) -> void:
	_cargo = maxi(count, 0)
	var shown := mini(_cargo, CARGO_SHOWN_MAX)
	while _cargo_row.get_child_count() < shown:
		var figure := MeshInstance3D.new()
		figure.mesh = _cargo_mesh
		figure.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cargo_row.add_child(figure)
	for i in _cargo_row.get_child_count():
		var figure := _cargo_row.get_child(i) as MeshInstance3D
		figure.visible = i < shown
		figure.position = Vector3((float(i) - float(shown - 1) * 0.5) * CARGO_STEP, _cargo_mesh.height * 0.5, 0.0)


func cargo() -> int:
	return _cargo


func _physics_process(delta: float) -> void:
	var leaves_goal := 1.0 if _open else 0.0
	if _leaves_opened != leaves_goal:
		_leaves_opened = move_toward(_leaves_opened, leaves_goal, delta / DOOR_MOVE_SEC)
		_show_leaves()
	if _waiting:
		if _wait_left > 0.0:
			_wait_left -= delta
			if _wait_left <= TIMER_EPSILON:
				_wait_left = 0.0
		var done := 1.0 if _wait_total <= 0.0 else 1.0 - _wait_left / _wait_total
		_pulse_phase += delta * TAU * lerpf(PULSE_HZ_START, PULSE_HZ_END, done)
		_show_wait()
	elif _leaves_opened == leaves_goal:
		set_physics_process(false)


## A box collider under `parent`, standing on the floor, centred at local Z `at_z`.
func _add_box(parent: CollisionObject3D, size: Vector3, at_z: float) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(0.0, size.y * 0.5, at_z)
	parent.add_child(collider)


func _on_call_zone_entered(_body: Node3D) -> void:
	approached.emit()


func _on_cabin_entered(_body: Node3D) -> void:
	cabin_entered.emit()


func _on_cabin_exited(_body: Node3D) -> void:
	cabin_exited.emit()


# --- looks -----------------------------------------------------------------------

## A steady green sign: the way out is here, nothing is happening yet.
func _show_idle() -> void:
	_sign_material.emission_energy_multiplier = SIGN_GLOW_IDLE
	_light.light_energy = LIGHT_IDLE
	_cabin_light.visible = false
	_board.visible = false


## The board counts whole seconds down; the sign and the light pulse.
func _show_wait() -> void:
	var wave := 0.5 + 0.5 * cos(_pulse_phase)
	_sign_material.emission_energy_multiplier = lerpf(SIGN_GLOW_IDLE, SIGN_GLOW_PEAK, wave)
	_light.light_energy = lerpf(LIGHT_IDLE, LIGHT_OPEN, wave)
	_board.text = str(ceili(_wait_left - TIMER_EPSILON))
	_board.visible = true


## Bright and steady, the cabin lit: come in.
func _show_open() -> void:
	_sign_material.emission_energy_multiplier = SIGN_GLOW_OPEN
	_light.light_energy = LIGHT_OPEN
	_cabin_light.visible = true
	_board.visible = false


## Each leaf shrinks towards its own jamb as the doors open.
func _show_leaves() -> void:
	var kept := lerpf(1.0, LEAF_OPEN_SCALE, _leaves_opened)
	var half := DOORWAY_WIDTH * 0.5
	_leaf_left.scale.x = kept
	_leaf_left.position.x = -half + _leaf_width * kept * 0.5
	_leaf_right.scale.x = kept
	_leaf_right.position.x = half - _leaf_width * kept * 0.5
