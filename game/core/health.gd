## Hit points of one actor. The only place where hp changes - and the armour
## over them (the hero's «Броня», rules §8м.2). §8м-armor
class_name Health
extends Node

signal changed(hp: float, max_hp: float)
signal damaged(hit: HitInfo)
signal died(hit: HitInfo)
## A hit came while invulnerable and did nothing («Встречный» reads it).
signal dodged(hit: HitInfo)
## The armour over hp changed (rules §8м.2, the hero's «Броня»).
signal armor_changed(armor: float, max_armor: float)

@export var max_hp: float = 10.0

## What a `non_lethal` hit leaves.
const NON_LETHAL_FLOOR := 1.0

## Hit points, always in [0, max_hp]. A write from outside goes through the setter:
## it clamps and tells `changed` when the value moved - and never kills or raises
## (that is apply_hit's and restore_to's). Inside, the methods write `_hp` and tell
## `changed` themselves. Only Health emits `changed`.
var hp: float:
	get:
		return _hp
	set(value):
		var next := clampf(value, 0.0, max_hp)
		if is_equal_approx(next, _hp):
			return
		_hp = next
		changed.emit(_hp, max_hp)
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
## The owner's alone (its script sets it once): a rule from outside is an interceptor
## (add_hit_interceptor), never a swap of this one (docs/engineering.md §14 П2).
var pre_hit: Callable = Callable()
## The owner's say before death: `func(hit: HitInfo) -> bool`; true - he lives on (it
## has given hp back: the hero's extra lives) and `died` does not come. The owner's
## alone, as pre_hit: from outside - add_death_interceptor.
var before_death: Callable = Callable()

var _hp: float = 0.0
var _dead: bool = false
## A blow has taken the last of hp and its word is still going out (apply_hit).
var _falling: bool = false
## The rules from outside on a hit and on a death (a mark, a room's law), each its own
## system's: added and taken off by it, never another's (add_hit_interceptor).
var _hit_interceptors: Array[Callable] = []
var _death_interceptors: Array[Callable] = []


func _ready() -> void:
	reset()


func is_dead() -> bool:
	return _dead


## A rule from outside on every hit that is not true damage (the inspector's mark, a
## room's law): `func(hit: HitInfo) -> bool`, asked before the owner's pre_hit while
## its system holds it - added and taken off by that system alone, whatever the others
## did meanwhile. In no order that matters: a rule scales `hit.amount`, refuses the hit
## (false: absorbed), or makes it true damage with its last amount (`hit.true_damage`:
## the owner's pre_hit is not asked; a rule that scales leaves such a hit alone).
## The same rule twice - once.
func add_hit_interceptor(rule: Callable) -> void:
	if rule.is_valid() and not _hit_interceptors.has(rule):
		_hit_interceptors.append(rule)


## Takes off `rule` (add_hit_interceptor); the others stay as they are.
func remove_hit_interceptor(rule: Callable) -> void:
	_hit_interceptors.erase(rule)


## A rule from outside on a blow that leaves no hp (an easter's room: no death there):
## `func(hit: HitInfo) -> bool`, true - he lives on (it gave hp back), asked before the
## owner's before_death, which is not asked then. Held as add_hit_interceptor's.
func add_death_interceptor(rule: Callable) -> void:
	if rule.is_valid() and not _death_interceptors.has(rule):
		_death_interceptors.append(rule)


## Takes off `rule` (add_death_interceptor); the others stay as they are.
func remove_death_interceptor(rule: Callable) -> void:
	_death_interceptors.erase(rule)


## Restores full hp and armour and clears the dead flag.
func reset() -> void:
	_dead = false
	_hp = max_hp
	changed.emit(_hp, max_hp)
	refill_armor()


## Returns true when the hit dealt damage. Emits `died` exactly once, however many blows a listener of this one's
## word (`damaged`, Events.enemy_hit) lands inside it: the death is of the blow that took the last of hp, and one more
## on him while that word goes out does nothing.
##
## The interceptors from outside are asked first, then `pre_hit` (neither for a hit
## with `true_damage`): each may change `hit.amount` or return false, and then the
## hit is absorbed (add_hit_interceptor: an interceptor may make it true damage, and
## then pre_hit is not asked). What lands takes
## the armour first (`hit.armor_taken`), the rest hp (rules §8м.2): a hit all
## into the armour still lands - `damaged`, true. A `non_lethal` hit leaves at
## least NON_LETHAL_FLOOR hp; at that floor already, with no armour, it does nothing.
func apply_hit(hit: HitInfo) -> bool:
	if _dead or (_falling and _hp <= 0.0) or hit.amount <= 0.0:
		return false
	if invulnerable:
		dodged.emit(hit)
		return false
	if not hit.true_damage and not _intercepted(hit):
		return false
	if pre_hit.is_valid() and not hit.true_damage:
		var passed: Variant = pre_hit.call(hit)
		if (passed is bool and not passed) or hit.amount <= 0.0:
			return false
	hit.armor_taken = minf(maxf(armor, 0.0), hit.amount)
	var left := _hp - (hit.amount - hit.armor_taken)
	if hit.non_lethal or never_dies:
		left = maxf(left, minf(_hp, NON_LETHAL_FLOOR))
		if left >= _hp and hit.armor_taken <= 0.0:
			return false
	if hit.armor_taken > 0.0:
		armor -= hit.armor_taken
		armor_changed.emit(armor, max_armor)
	_hp = maxf(left, 0.0)
	_falling = _hp <= 0.0
	changed.emit(_hp, max_hp)
	damaged.emit(hit)
	var ends := not _dead and _hp <= 0.0 and not _spared(hit)
	_falling = false
	if ends:
		_dead = true
		died.emit(hit)
	return true


## Every interceptor from outside asked of `hit` (a copy of the list: one may take
## itself off as it answers); false - one of them absorbed it.
func _intercepted(hit: HitInfo) -> bool:
	var landed := true
	for rule: Callable in _hit_interceptors.duplicate():
		if not rule.is_valid():
			_hit_interceptors.erase(rule)
			continue
		var passed: Variant = rule.call(hit)
		if passed is bool and not passed:
			landed = false
	return landed and hit.amount > 0.0


## At 0 hp: an interceptor from outside, else the owner's before_death, kept him (it
## gave hp back).
func _spared(hit: HitInfo) -> bool:
	for rule: Callable in _death_interceptors.duplicate():
		if not rule.is_valid():
			_death_interceptors.erase(rule)
			continue
		if rule.call(hit) and _hp > 0.0:
			return true
	return before_death.is_valid() and before_death.call(hit) and _hp > 0.0


## Changes the maximum. A higher maximum also heals by the gain when `heal_gain`
## is true (never a dead actor); a lower one clamps hp. Emits `changed` once.
func set_max_hp(value: float, heal_gain: bool = true) -> void:
	var new_max := maxf(value, 0.0)
	if is_equal_approx(new_max, max_hp):
		return
	var gain := new_max - max_hp
	max_hp = new_max
	if gain > 0.0 and heal_gain and not _dead:
		_hp += gain
	_hp = minf(_hp, max_hp)
	changed.emit(_hp, max_hp)


## A blow that would have landed but for the i-frames, from an attacker that
## does not strike an invulnerable target at all (the creep's lunge): `dodged`.
func note_dodged(hit: HitInfo) -> void:
	if not _dead and invulnerable:
		dodged.emit(hit)


## Gives hp back, never the armour (rules §8м.2).
func heal(amount: float) -> void:
	if _dead or amount <= 0.0:
		return
	_hp = minf(_hp + amount, max_hp)
	changed.emit(_hp, max_hp)


## Up again with `share` of the most (never under `least` hp, never over the most):
## the dead flag cleared, `changed` told. A second wind, a copy at full health.
func restore_to(share: float, least: float = 0.0) -> void:
	_dead = false
	_hp = clampf(maxf(max_hp * share, least), 0.0, max_hp)
	changed.emit(_hp, max_hp)


## Takes `amount` hp without a blow: no armour, no `damaged`, never `died` - it
## leaves at least NON_LETHAL_FLOOR (or what there is, if less). Emits `changed`.
func drain(amount: float) -> void:
	if _dead or amount <= 0.0:
		return
	var left := maxf(_hp - amount, minf(_hp, NON_LETHAL_FLOOR))
	if left >= _hp:
		return
	_hp = left
	changed.emit(_hp, max_hp)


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
