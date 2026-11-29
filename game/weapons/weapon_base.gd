## Shared plumbing of the player's weapons: who aims, where an attack starts and
## a buffered press of the weapon's input action.
##
## A weapon never knows the player class. It asks `aimer` (any node with
## get_aim_direction()) and falls back to its own -Z.
class_name WeaponBase
extends Node3D

## World height attacks are cast at: the middle of a standing actor (floor is y = 0).
const ATTACK_HEIGHT := 1.0
## A press is tried at least once even when the tuned buffer is zero.
const MIN_BUFFER_SEC := 0.001
## A Hurtbox in this group is a thing in the room, not an enemy (the weak slab
## in the floor). A round flies over it to the enemy behind and lands on it only
## when it met no enemy on its line.
const SCENERY_GROUP := &"scenery_hurtboxes"

## Node with get_aim_direction() (the player). Loadout sets it.
var aimer: Node = null
## False: input is ignored, a buffered press is dropped and an attack in progress
## is cancelled (the owner died, a menu opened). Direct try_*() calls still work.
var enabled: bool = true:
	set(value):
		enabled = value
		if not enabled:
			_buffer_left = 0.0
			_cancel()

var _buffer_left: float = 0.0


func _ready() -> void:
	# Registers every key at start, so the debug HUD lists them before the first use.
	for key: StringName in _tuning():
		tune(key)


func _physics_process(delta: float) -> void:
	_advance(delta)
	if Input.is_action_just_pressed(_action()):
		press()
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


## True while the owner is in its dash: no attack comes out of the i-frames.
func owner_is_dashing() -> bool:
	if not is_instance_valid(aimer) or not aimer.has_method(&"is_dashing"):
		return false
	var dashing: Variant = aimer.call(&"is_dashing")
	return dashing is bool and dashing


## True when the owner has a Health child and it is dead.
func owner_is_dead() -> bool:
	if not is_instance_valid(aimer):
		return false
	var node := aimer.get_node_or_null(^"Health")
	if node is Health:
		var owner_health: Health = node
		return owner_health.is_dead()
	return false


## Flat, normalized, never zero.
func aim_direction() -> Vector3:
	if is_instance_valid(aimer) and aimer.has_method(&"get_aim_direction"):
		var raw: Variant = aimer.call(&"get_aim_direction")
		if raw is Vector3:
			var aimed: Vector3 = raw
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
