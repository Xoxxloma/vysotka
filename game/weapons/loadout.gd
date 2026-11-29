## The player's weapons as one scene: hang it under Player/WeaponMount.
##
## Owns the ammo rule of the game: the gun never refills by itself, every enemy
## damaged in melee gives rounds back, and a melee kill gives a bonus. A dash
## that damages enemies (HitInfo.KIND_DASH from the aimer) counts as melee.
## Implants bend the rule through Tuning keys only (see Gun.TUNING, MeleeWeapon.TUNING).
class_name Loadout
extends Node3D

const HEAL_PER_TRIGGER := 1.0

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

## Melee and dash kills counted towards the next `melee/kills_per_heal` heal.
var _kills_towards_heal: int = 0

@onready var melee: MeleeWeapon = $Melee
@onready var gun: Gun = $Gun


func _ready() -> void:
	if aimer == null:
		aimer = _find_aimer()
	_push_state()
	melee.swing_resolved.connect(_on_swing_resolved)
	Events.enemy_hit.connect(_on_enemy_hit)


## Puts exactly `count` rounds in the gun, between 0 and its maximum. Call after
## the loadout is in the tree: the gun loads a full magazine in its _ready().
func set_ammo(count: int) -> void:
	gun.set_ammo(count)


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


func _on_swing_resolved(hits: int, kills: int) -> void:
	if hits <= 0:
		return
	var rounds := gun.rounds_for_melee(hits, kills)
	if hits >= 2:
		rounds += roundi(melee.tune(&"melee/multi_hit_bonus"))
	gun.add_ammo(rounds)
	_count_kills(kills)


## The player's dash cutting through an enemy is a melee hit of one enemy.
func _on_enemy_hit(enemy: Node3D, hit: HitInfo) -> void:
	if hit.kind != HitInfo.KIND_DASH or aimer == null or hit.source != aimer:
		return
	var kills := 1 if _was_killed(enemy) else 0
	gun.add_ammo(gun.rounds_for_melee(1, kills))
	_count_kills(kills)


## Events.enemy_hit arrives before the enemy is flagged dead: read its hp.
func _was_killed(enemy: Node3D) -> bool:
	if not is_instance_valid(enemy):
		return false
	var node := enemy.get_node_or_null(^"Health")
	if node is Health:
		var enemy_health: Health = node
		return enemy_health.hp <= 0.0
	return false


## Every `melee/kills_per_heal`-th kill heals the owner. The count also runs at full health.
func _count_kills(kills: int) -> void:
	var per_heal := roundi(melee.tune(&"melee/kills_per_heal"))
	if per_heal <= 0:
		_kills_towards_heal = 0
		return
	_kills_towards_heal += kills
	while _kills_towards_heal >= per_heal:
		_kills_towards_heal -= per_heal
		var owner_health := _owner_health()
		if owner_health != null:
			owner_health.heal(HEAL_PER_TRIGGER)


func _owner_health() -> Health:
	if not is_instance_valid(aimer):
		return null
	var node := aimer.get_node_or_null(^"Health")
	if node is Health:
		return node
	return null
