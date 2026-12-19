## Hit points of one actor. The only place where hp changes - and the armour
## over them (the hero's «Броня», rules §8м.2). §8м-armor
class_name Health
extends Node

signal changed(hp: float, max_hp: float)
signal damaged(hit: HitInfo)
signal died(hit: HitInfo)
## A hit came while invulnerable and did nothing (task 8: «Встречный» reads it).
signal dodged(hit: HitInfo)
## The armour over hp changed (rules §8м.2, the hero's «Броня»).
signal armor_changed(armor: float, max_armor: float)

@export var max_hp: float = 10.0

## What a `non_lethal` hit leaves.
const NON_LETHAL_FLOOR := 1.0

var hp: float = 0.0
## Points of armour over hp (rules §8м.2; the hero's «Броня», 0 for every other
## actor): a hit that lands takes them first - after pre_hit, true damage too -
## and the rest goes into hp. Healing never fills it: refill_armor() does.
var armor: float = 0.0
var max_armor: float = 0.0
## While true every hit is ignored (dash i-frames, spawn protection).
var invulnerable: bool = false
## While true every hit is `non_lethal` (the hero on the neighbours' tour, NeighbourTour).
var never_dies: bool = false
## The owner's say before damage: `func(hit: HitInfo) -> bool`. It may change
## `hit.amount`; false means the hit is absorbed. Not asked when `hit.true_damage`.
var pre_hit: Callable = Callable()
## The owner's say before death: `func(hit: HitInfo) -> bool`; true - he lives on (it
## has given hp back; the hero's extra lives, task 80) and `died` does not come.
var before_death: Callable = Callable()

var _dead: bool = false


func _ready() -> void:
	reset()


func is_dead() -> bool:
	return _dead


## Restores full hp and armour and clears the dead flag.
func reset() -> void:
	_dead = false
	hp = max_hp
	changed.emit(hp, max_hp)
	refill_armor()


## Returns true when the hit dealt damage. Emits `died` exactly once.
##
## `pre_hit` is asked first (never for a hit with `true_damage`): it may change
## `hit.amount` or return false, and then the hit is absorbed. What lands takes
## the armour first (`hit.armor_taken`), the rest hp (rules §8м.2): a hit all
## into the armour still lands - `damaged`, true. A `non_lethal` hit leaves at
## least NON_LETHAL_FLOOR hp; at that floor already, with no armour, it does nothing.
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
	hit.armor_taken = minf(maxf(armor, 0.0), hit.amount)
	var left := hp - (hit.amount - hit.armor_taken)
	if hit.non_lethal or never_dies:
		left = maxf(left, minf(hp, NON_LETHAL_FLOOR))
		if left >= hp and hit.armor_taken <= 0.0:
			return false
	if hit.armor_taken > 0.0:
		armor -= hit.armor_taken
		armor_changed.emit(armor, max_armor)
	hp = maxf(left, 0.0)
	changed.emit(hp, max_hp)
	damaged.emit(hit)
	if hp <= 0.0 and before_death.is_valid() and before_death.call(hit) and hp > 0.0:
		return true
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


## Gives hp back, never the armour (rules §8м.2).
func heal(amount: float) -> void:
	if _dead or amount <= 0.0:
		return
	hp = minf(hp + amount, max_hp)
	changed.emit(hp, max_hp)


## Changes the armour's maximum; the armour is cut to it, never filled (it fills
## at refill_armor()). Emits `armor_changed` when either changed.
func set_max_armor(value: float) -> void:
	var new_max := maxf(value, 0.0)
	var new_armor := minf(armor, new_max)
	if is_equal_approx(new_max, max_armor) and is_equal_approx(new_armor, armor):
		return
	max_armor = new_max
	armor = new_armor
	armor_changed.emit(armor, max_armor)


## The armour full (the hero: as he leaves the shelter and as every room of a
## run starts, rules §8м.2). Emits `armor_changed`.
func refill_armor() -> void:
	armor = max_armor
	armor_changed.emit(armor, max_armor)
