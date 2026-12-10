## Psychosis: the base given by installed modules plus what the run has piled up.
## Rules §8яа (task 22): the base 0 by default (psychosis grows by the shots), and
## a floor - psychosis never below it (`floor_level`: the accumulated part kept at
## it or over; raise_floor(), to_floor()).
## A model without nodes or time. It holds no reference to the drum: every
## question takes the installed module ids (Drum.module_ids()).
## Rules: docs/features/drum-brawl/design.md, sections 5 and 6.
class_name Psychosis
extends RefCounted

## The top of the scale.
const MAX := 100.0
## Psychosis never above this (the neighbours' tour: short of the breakdown at
## MAX, NeighbourTour.PSYCHOSIS_TOP); MAX in the game. RunDirector's F1Part sets it.
static var ceiling: float = MAX

const DEFAULTS: Dictionary[StringName, float] = {
	## Rules §8яа.1 (task 22): no base of the modules - psychosis is the shots'.
	&"psychosis/base_normal": 0.0,
	&"psychosis/base_handmade": 0.0,
	&"psychosis/per_glitch": 12.0,
	&"psychosis/black_recharge_low": 30.0,
	&"psychosis/black_recharge_high": 8.0,
	&"psychosis/glitch_mid": 40.0,
	&"psychosis/glitch_high": 70.0,
	## Rules §8д.21 (task 13, the author's decision): no bonus of psychosis by default.
	&"psychosis/bonus_max": 0.0,
	&"psychosis/start_accumulated": 0.0,
	&"rest/psychosis_relief": 25.0,
	## Task 8 (rules §8б.16, game-developer's upgrades «Препарат Н-7» x0.75 and
	## «Без тормозов» x1.25): what add() and add_glitch() put on the accumulated.
	&"psychosis/gain_scale": 1.0,
}

## The part of psychosis that glitches and mad modules add and a rest room takes
## away. Never below 0 and never above MAX minus the base. Change it through
## setup(), add(), relieve() and fit().
var accumulated: float = 0.0
## Rules §8яа.1: the floor - the accumulated part never below it; only up in a run.
var floor_level: float = 0.0


## Reads every key once so that the debug HUD lists them before they are used.
static func register_tuning() -> void:
	for key in DEFAULTS:
		_t(key)


## The base of a set of installed modules: handmade ones weigh more.
static func base(module_ids: Array[StringName]) -> float:
	var total := 0.0
	for id in module_ids:
		var def := ModuleDb.get_def(id)
		if def == null:
			push_error("unknown module `%s` in the psychosis base" % id)
			continue
		total += _t(&"psychosis/base_handmade") if def.handmade else _t(&"psychosis/base_normal")
	return total


## How much can be accumulated with these modules installed.
static func accumulated_cap(module_ids: Array[StringName]) -> float:
	return maxf(minf(ceiling, MAX) - base(module_ids), 0.0)


## A new run: accumulated psychosis starts from `psychosis/start_accumulated`.
func setup(module_ids: Array[StringName]) -> void:
	# §8яа.1: a new run (a death's too) - the floor 0.
	floor_level = 0.0
	accumulated = clampf(_t(&"psychosis/start_accumulated"), 0.0, accumulated_cap(module_ids))


## Call after the installed modules change: a larger base lowers the cap.
func fit(module_ids: Array[StringName]) -> void:
	accumulated = clampf(accumulated, minf(floor_level, accumulated_cap(module_ids)), accumulated_cap(module_ids))


## Psychosis on the 0..MAX scale: base plus accumulated.
func total(module_ids: Array[StringName]) -> float:
	return minf(base(module_ids) + accumulated, MAX)


## Adds accumulated psychosis up to the cap, `amount` times
## `psychosis/gain_scale` (`scaled` false: `amount` as it is). Returns how much
## was really added.
func add(amount: float, module_ids: Array[StringName], scaled: bool = true) -> float:
	var gain := maxf(_t(&"psychosis/gain_scale"), 0.0) if scaled else 1.0
	var before := minf(accumulated, accumulated_cap(module_ids))
	accumulated = clampf(before + maxf(amount, 0.0) * gain, 0.0, accumulated_cap(module_ids))
	return accumulated - before


## What every glitch adds (`psychosis/per_glitch`). Pick the glitch tier first:
## its severity goes by psychosis at the moment of the shot.
func add_glitch(module_ids: Array[StringName]) -> float:
	return add(_t(&"psychosis/per_glitch"), module_ids)


## Takes accumulated psychosis away, not below zero. Returns how much was taken.
func relieve(amount: float) -> float:
	var before := accumulated
	accumulated = maxf(accumulated - maxf(amount, 0.0), minf(floor_level, before))
	return before - accumulated


## §8яа.3: the accumulated part down to the floor. Returns how much was taken.
func to_floor() -> float:
	return relieve(accumulated)


## §8яа: the floor raised to `value` (never down; at most MAX), psychosis lifted
## to it if under it. Returns the floor now.
func raise_floor_to(value: float) -> float:
	floor_level = clampf(maxf(floor_level, value), 0.0, MAX)
	accumulated = maxf(accumulated, floor_level)
	return floor_level


## What entering a rest room takes away (`rest/psychosis_relief`).
func relieve_rest() -> float:
	return relieve(_t(&"rest/psychosis_relief"))


## The bonus as a fraction: `psychosis/bonus_max` at full psychosis, linear below.
func bonus(module_ids: Array[StringName]) -> float:
	return _t(&"psychosis/bonus_max") * total(module_ids) / MAX


## The hero's damage is multiplied by this.
func damage_scale(module_ids: Array[StringName]) -> float:
	return 1.0 + bonus(module_ids)


## Damage the hero takes is multiplied by this.
func damage_taken_scale(module_ids: Array[StringName]) -> float:
	return 1.0 / (1.0 + bonus(module_ids))


## How hard a glitch hits now: 0 below `psychosis/glitch_mid`, 1 from it,
## 2 from `psychosis/glitch_high`.
func tier(module_ids: Array[StringName]) -> int:
	var value := total(module_ids)
	if value >= _t(&"psychosis/glitch_high"):
		return 2
	if value >= _t(&"psychosis/glitch_mid"):
		return 1
	return 0


## How long the black chamber takes to load a glitch when the recharge starts
## now: `psychosis/black_recharge_low` at 0, `..._high` at MAX, linear between.
func recharge_time(module_ids: Array[StringName]) -> float:
	return lerpf(
		_t(&"psychosis/black_recharge_low"), _t(&"psychosis/black_recharge_high"),
		total(module_ids) / MAX
	)


static func _t(key: StringName) -> float:
	return Tuning.f(key, DEFAULTS[key])
