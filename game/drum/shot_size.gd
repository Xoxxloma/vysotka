## How the metres of one module's shot grow (rules §8яяг.21): its level's share, its own passives', «Дальнобой»'s and an
## overclock's add up, together no more than `most`. The one place of it: the shot (Shot.tune) asks it, a card's metres too
## (run/hero_numbers.gd), no effect and no passive knows. Made by ModuleLevels.sizes(). No class_name:
## preload("res://drum/shot_size.gd").
extends RefCounted

## «Дальнобой»'s factor (module/reach_scale); an overclock's (overclock/area).
var far: float = 1.0
var reach: float = 1.0
## What its chamber's own passives add: knob -> share (passive_numbers.gd: grow).
var grown: Dictionary[StringName, float] = {}
## The knobs in metres (ShooterEffects.measure: a reach, a radius, a width, a flight, no angle), a set.
var metres: Dictionary[StringName, bool] = {}
## The numbers that are this shot's own (knob -> its value in the knob's place): a passive's shot (ModuleEffects.let_off).
var own: Dictionary[StringName, float] = {}
## All the shares together at most (module/size_most).
var most: float = INF


## The knob `key` (its default `default`) for the shot: a metres' one grown, any other as it is; `more` - a share of this
## shot alone, under the same limit.
func tune(key: StringName, default: float, more: float = 0.0) -> float:
	var value: float = own[key] if own.has(key) else Tuning.f(key, default)
	var base := value if own.has(key) else Tuning.base(key, default)
	if not metres.has(key) or base <= 0.0:
		return value
	var share: float = value / base - 1.0 + grown.get(key, 0.0) + more
	return _sized(base, share)


## `length` metres that are no knob of the module's (a passive's own) for the shot.
func lengthened(length: float) -> float:
	return _sized(length, 0.0)


func _sized(base: float, share: float) -> float:
	return base * (1.0 + minf(share + far - 1.0 + reach - 1.0, most))
