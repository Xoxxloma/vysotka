## The player's weapons as one scene: hang it under Player/WeaponMount.
##
## Owns the ammo rule of the game: the gun never refills by itself, every enemy
## damaged by a melee swing gives rounds back, and a melee kill gives a bonus.
class_name Loadout
extends Node3D

## Node with get_aim_direction(). Left empty, the nearest such parent is used;
## with none the weapons aim along their own -Z.
@export var aimer: Node:
	set(value):
		aimer = value
		_push_state()

## False: the weapons do not react to input.
var enabled: bool = true:
	set(value):
		enabled = value
		_push_state()

@onready var melee: MeleeWeapon = $Melee
@onready var gun: Gun = $Gun


func _ready() -> void:
	if aimer == null:
		aimer = _find_aimer()
	_push_state()
	melee.hit_landed.connect(_on_melee_hit_landed)


func _find_aimer() -> Node:
	var node := get_parent()
	while node != null:
		if node.has_method(&"get_aim_direction"):
			return node
		node = node.get_parent()
	return null


func _push_state() -> void:
	# The setters also run before the children exist (scene instantiation).
	if melee == null or gun == null:
		return
	melee.aimer = aimer
	gun.aimer = aimer
	melee.enabled = enabled
	gun.enabled = enabled


func _on_melee_hit_landed(hurtbox: Hurtbox, _hit: HitInfo) -> void:
	var rounds := roundi(Tuning.f(&"gun/ammo_per_melee_hit", 1.0))
	if hurtbox.health != null and hurtbox.health.is_dead():
		rounds += roundi(Tuning.f(&"gun/ammo_per_melee_kill", 1.0))
	gun.add_ammo(rounds)
