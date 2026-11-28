## Live-tunable gameplay numbers (autoload `Tuning`).
##
## Read a value where it is used, every time it is used:
##     var speed := Tuning.f(&"player/speed", 7.0)
## The first read registers the key with its default; the debug HUD lists every
## registered key and edits it with `set_value`. Never cache the result.
extends Node

signal registered(key: StringName)
signal value_changed(key: StringName, value: float)

var _values: Dictionary[StringName, float] = {}
var _defaults: Dictionary[StringName, float] = {}


func f(key: StringName, default: float) -> float:
	if not _values.has(key):
		_values[key] = default
		_defaults[key] = default
		registered.emit(key)
	return _values[key]


func set_value(key: StringName, value: float) -> void:
	if not _values.has(key):
		_defaults[key] = value
		_values[key] = value
		registered.emit(key)
	elif is_equal_approx(_values[key], value):
		return
	else:
		_values[key] = value
	value_changed.emit(key, value)


func has_key(key: StringName) -> bool:
	return _values.has(key)


func default_of(key: StringName) -> float:
	return _defaults.get(key, 0.0)


## Registered keys, sorted, so the HUD order is stable.
func keys() -> Array[StringName]:
	var out: Array[StringName] = _values.keys()
	out.sort()
	return out


func reset_all() -> void:
	for key: StringName in _values.keys():
		set_value(key, _defaults[key])
