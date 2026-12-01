## Hit points of one actor. The only place where hp changes.
class_name Health
extends Node

signal changed(hp: float, max_hp: float)
signal damaged(hit: HitInfo)
signal died(hit: HitInfo)
## A hit came while invulnerable and did nothing (task 8: «Встречный» reads it).
signal dodged(hit: HitInfo)

@export var max_hp: float = 10.0

## What a `non_lethal` hit leaves.
const NON_LETHAL_FLOOR := 1.0

var hp: float = 0.0
## While true every hit is ignored (dash i-frames, spawn protection).
var invulnerable: bool = false
## The owner's say before damage: `func(hit: HitInfo) -> bool`. It may change
## `hit.amount`; false means the hit is absorbed. Not asked when `hit.true_damage`.
var pre_hit: Callable = Callable()

var _dead: bool = false


func _ready() -> void:
	reset()


func is_dead() -> bool:
	return _dead


## Restores full hp and clears the dead flag.
func reset() -> void:
	_dead = false
	hp = max_hp
	changed.emit(hp, max_hp)


## Returns true when the hit dealt damage. Emits `died` exactly once.
##
## `pre_hit` is asked first (never for a hit with `true_damage`): it may change
## `hit.amount` or return false, and then the hit is absorbed. A `non_lethal`
## hit leaves at least NON_LETHAL_FLOOR hp; at that floor already it does nothing.
func apply_hit(hit: HitInfo) -> bool:
	if _dead or hit.amount <= 0.0:
		return false
	if invulnerable:
		dodged.emit(hit)
		return false
	if pre_hit.is_valid() and not hit.true_damage:
		var passed: Variant = pre_hit.call(hit)
		if (passed is bool and not passed) or hit.amount <= 0.0:
			return false
	var left := hp - hit.amount
	if hit.non_lethal:
		left = maxf(left, minf(hp, NON_LETHAL_FLOOR))
		if left >= hp:
			return false
	hp = maxf(left, 0.0)
	changed.emit(hp, max_hp)
	damaged.emit(hit)
	if hp <= 0.0:
		_dead = true
		died.emit(hit)
	return true


## Changes the maximum. A higher maximum also heals by the gain when `heal_gain`
## is true (never a dead actor); a lower one clamps hp. Emits `changed` once.
func set_max_hp(value: float, heal_gain: bool = true) -> void:
	var new_max := maxf(value, 0.0)
	if is_equal_approx(new_max, max_hp):
		return
	var gain := new_max - max_hp
	max_hp = new_max
	if gain > 0.0 and heal_gain and not _dead:
		hp += gain
	hp = minf(hp, max_hp)
	changed.emit(hp, max_hp)


## A blow that would have landed but for the i-frames, from an attacker that
## does not strike an invulnerable target at all (the creep's lunge): `dodged`.
func note_dodged(hit: HitInfo) -> void:
	if not _dead and invulnerable:
		dodged.emit(hit)


func heal(amount: float) -> void:
	if _dead or amount <= 0.0:
		return
	hp = minf(hp + amount, max_hp)
	changed.emit(hp, max_hp)
