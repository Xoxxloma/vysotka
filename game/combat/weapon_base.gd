## Shared plumbing of what the player attacks with: who aims, where an attack starts and a buffered press.
## A weapon never knows the player class: it asks `aimer` (the Hero contract) and falls back to its own -Z.
class_name WeaponBase
extends Node3D

const INPUT_DEVICE := preload("res://core/input_device.gd")
## World height attacks are cast at: the middle of a standing actor (floor is y = 0).
const ATTACK_HEIGHT := 1.0
## §8г.15: a swing's arc is a thin edge at its reach (a filled fan hid the hit's flash), this wide,
## this bright, fading over unscaled seconds so a hit-stop does not hold it.
const ARC_EDGE := 0.08
const ARC_ALPHA := 0.25
## A press is tried at least once even when the tuned buffer is zero.
const MIN_BUFFER_SEC := 0.001
## `fists/damage_scale` scales every blow of the hero's hands, the Fists' and the Strike's. Its default lives
## here, under both (Fists.TUNING names it): the Fists name the Strike, so the Strike reads it without naming
## them back - that load cycle left scripts in use at exit.
const HAND_SCALE_DEFAULT := 1.0
## The hero who holds it. Empty: found among the parents in _ready().
var aimer: Hero = null
## False: input is ignored, a buffered press is dropped and an attack in progress
## is cancelled (the owner died, a menu opened). Direct try_*() calls still work.
var enabled: bool = true:
	set(value):
		enabled = value
		if not enabled:
			_buffer_left = 0.0
			_cancel()

var _buffer_left: float = 0.0
## The physics frame the tree unpaused on: the press that shut a screen is no blow (§8э.1).
var _unpaused_at: int = -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_unpaused_at = Engine.get_physics_frames()


func _ready() -> void:
	if aimer == null:
		aimer = _find_aimer()
	# Registers every key at start, so the debug HUD lists them before the first use.
	for key: StringName in _tuning():
		tune(key)


func _physics_process(delta: float) -> void:
	_advance(delta)
	if INPUT_DEVICE.pressed_in_world(_action(), _unpaused_at) and not _pointer_on_interface():
		press()
	if not owner_in_control():
		_buffer_left = 0.0
		return
	if _buffer_left <= 0.0:
		return
	# A press made during the dash waits for the dash to end, however long it is.
	if owner_is_dashing():
		return
	if _use():
		_buffer_left = 0.0
	else:
		_buffer_left = maxf(_buffer_left - delta, 0.0)


## Same as pressing the weapon's action: remembered for the buffer time and
## used on the first physics tick the weapon is able to act.
func press() -> void:
	if enabled:
		_buffer_left = maxf(_buffer_sec(), MIN_BUFFER_SEC)


## Reads one of this weapon's Tuning keys. An unknown key is a script error.
func tune(key: StringName) -> float:
	return Tuning.f(key, _tuning()[key])


## `fists/damage_scale` now: what every blow of the hero's hands is multiplied by.
func hand_scale() -> float:
	return Tuning.f(&"fists/damage_scale", HAND_SCALE_DEFAULT)


## Seconds this weapon still holds the hands after its own blow (the Fists' finisher): the weapon beside it
## starts nothing meanwhile. None by default.
func finisher_lock_left() -> float:
	return 0.0


## True while the owner is in its dash: no attack comes out of the i-frames.
func owner_is_dashing() -> bool:
	return is_instance_valid(aimer) and aimer.is_dashing()


## True when the owner has a Health child and it is dead (the Actor's `health`: that child, §11.2).
func owner_is_dead() -> bool:
	if not is_instance_valid(aimer):
		return false
	return is_instance_valid(aimer.health) and aimer.health.is_dead()


## False when the owner is dead, stunned, in a flight it does not steer, calm (the shelter, §8к.7) or its
## `control_enabled` is off: the weapon then starts nothing.
func owner_in_control() -> bool:
	if owner_is_dead():
		return false
	if not is_instance_valid(aimer):
		return true
	if aimer.is_stunned() or aimer.is_launching():
		return false
	if aimer.is_calm():
		return false
	return aimer.control_enabled


## Flat, normalized, never zero.
func aim_direction() -> Vector3:
	if is_instance_valid(aimer):
		var aimed := aimer.get_aim_direction()
		var flat := Vector3(aimed.x, 0.0, aimed.z)
		if flat.length_squared() > 0.0001:
			return flat.normalized()
	var forward := -global_basis.z
	forward.y = 0.0
	if forward.length_squared() > 0.0001:
		return forward.normalized()
	return Vector3.FORWARD


func attack_origin() -> Vector3:
	var here := global_position
	return Vector3(here.x, ATTACK_HEIGHT, here.z)


## The node reported as HitInfo.source.
func attacker() -> Node:
	if is_instance_valid(aimer):
		return aimer
	return self


func _find_aimer() -> Hero:
	var node := get_parent()
	while node != null:
		if node is Hero:
			return node
		node = node.get_parent()
	return null


## True while the mouse is over a control that takes clicks (the debug panel).
func _pointer_on_interface() -> bool:
	var viewport := get_viewport()
	return viewport != null and viewport.gui_get_hovered_control() != null


## Rules §8г.15: the edge of a swing's arc, ARC_EDGE wide inside `reach`, from
## -half_arc to half_arc about `aim`, round `origin`.
static func draw_arc_edge(mesh: ImmediateMesh, origin: Vector3, aim: Vector3, reach: float, half_arc: float, segments: int) -> void:
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in segments + 1:
		var way := aim.rotated(Vector3.UP, lerpf(-half_arc, half_arc, float(i) / segments))
		mesh.surface_add_vertex(origin + way * reach)
		mesh.surface_add_vertex(origin + way * maxf(reach - ARC_EDGE, 0.0))
	mesh.surface_end()


## How much of an arc shown `age` unscaled seconds ago for `seconds` is left, 1..0.
static func arc_left(age: float, seconds: float) -> float:
	return clampf(1.0 - age / maxf(seconds, 0.001), 0.0, 1.0)


## `delta` of a tick without the time scale: a hit-stop's slowed tick is a whole one.
static func unscaled(delta: float) -> float:
	return delta / Engine.time_scale if Engine.time_scale > 0.0 else 0.0


static func make_glow_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	return material


# --- for subclasses ---------------------------------------------------------

## This script's Tuning keys with their defaults (the only place a default lives).
func _tuning() -> Dictionary[StringName, float]:
	return {}


## Input action that triggers the weapon.
func _action() -> StringName:
	return &""


func _buffer_sec() -> float:
	return 0.0


## Advance cooldowns and visuals. Runs before input is read.
func _advance(_delta: float) -> void:
	pass


## Drop an attack that has started but not landed yet.
func _cancel() -> void:
	pass


## Try to act on a buffered press. Return true when the press is consumed.
func _use() -> bool:
	return true
