## A number rounded to two decimals: every number of the run's log is written so (its parts, the easters, the
## playtest's table). In the core: the log, the director's parts and the rooms' scripts round alike. No class_name:
## preload("res://core/hundredths.gd").
extends RefCounted


## `value` rounded to two decimals.
static func of(value: float) -> float:
	return roundf(value * 100.0) / 100.0
