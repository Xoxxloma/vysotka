## What the hero's knobs come to on him, with their limits: his health, his dash, his run, the damage he takes. He lives by
## these counts and a card's number is taken by them too (run/hero_numbers.gd). `rows` - the owner's defaults
## (Player.TUNING_DEFAULTS). No class_name: preload("res://player/player_numbers.gd").
extends RefCounted


static func max_hp(rows: Dictionary[StringName, float]) -> float:
	return maxf(_of(&"player/max_hp", rows), 1.0)


static func dash_charges(rows: Dictionary[StringName, float]) -> int:
	return clampi(roundi(_of(&"player/dash_charges", rows)), 1, Hero.dash_charges_cap())


## Seconds a charge comes back in.
static func dash_recharge(rows: Dictionary[StringName, float]) -> float:
	return _of(&"player/dash_cooldown", rows)


## The metres of a dash with nothing in its way.
static func dash_length(rows: Dictionary[StringName, float]) -> float:
	return _of(&"player/dash_speed", rows) * _of(&"player/dash_duration", rows)


## His run, m/s.
static func run_speed(rows: Dictionary[StringName, float]) -> float:
	return _of(&"player/speed", rows)


## The share of a blow he takes.
static func damage_taken(rows: Dictionary[StringName, float]) -> float:
	return maxf(_of(&"player/damage_taken_scale", rows), 0.0)


static func _of(key: StringName, rows: Dictionary[StringName, float]) -> float:
	return Tuning.f(key, rows[key])
