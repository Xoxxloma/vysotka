## Live-tunable gameplay numbers (autoload `Tuning`).
##
## Read a value where it is used, every time it is used:
##     var speed := Tuning.f(&"player/speed", 7.0)
## The first read registers the key with its default; the debug HUD lists every
## registered key and edits its base value with `set_value`. Never cache the result.
##
## Systems of the run (psychosis, rage, a glitch) change numbers through modifiers,
## not by writing base values:
##     effective = (base + sum of ADD) * product of MUL, or the last SET when one exists.
## Modifiers belong to a source id and are removed with that id, so a new run
## starts clean without touching what the author tuned in the HUD.
extends Node

signal registered(key: StringName)
## The effective value of `key` changed (base edit or modifier change).
signal value_changed(key: StringName, value: float)

enum Op { ADD, MUL, SET }

var _values: Dictionary[StringName, float] = {}
var _defaults: Dictionary[StringName, float] = {}
## key -> Array of {source: StringName, op: Op, value: float}, in the order they were added.
var _modifiers: Dictionary[StringName, Array] = {}
var _effective: Dictionary[StringName, float] = {}


## Effective value: the base (default or HUD edit) with modifiers applied.
func f(key: StringName, default: float) -> float:
	if not _values.has(key):
		_values[key] = default
		_defaults[key] = default
		_effective[key] = _compute(key)
		registered.emit(key)
	return _effective[key]


## Base value, without modifiers. This is what the debug HUD shows and edits.
func base(key: StringName, default: float) -> float:
	f(key, default)
	return _values[key]


func set_value(key: StringName, value: float) -> void:
	if not _values.has(key):
		_defaults[key] = value
		_values[key] = value
		_effective[key] = _compute(key)
		registered.emit(key)
		value_changed.emit(key, _effective[key])
		return
	if is_equal_approx(_values[key], value):
		return
	_values[key] = value
	_refresh(key)


func has_key(key: StringName) -> bool:
	return _values.has(key)


func default_of(key: StringName) -> float:
	return _defaults.get(key, 0.0)


## Registered keys, sorted, so the HUD order is stable.
func keys() -> Array[StringName]:
	var out: Array[StringName] = _values.keys()
	out.sort()
	return out


## Puts every base value back to its default. Modifiers stay.
func reset_all() -> void:
	for key: StringName in _values.keys():
		set_value(key, _defaults[key])


## Adds a modifier owned by `source` (the id of whoever added it). The key does not have to be
## registered yet: the modifier applies as soon as somebody reads it.
func add_modifier(source: StringName, key: StringName, op: Op, value: float) -> void:
	if not _modifiers.has(key):
		_modifiers[key] = []
	_modifiers[key].append({"source": source, "op": op, "value": value})
	_refresh(key)


## Removes every modifier added by `source`.
func remove_modifiers(source: StringName) -> void:
	for key: StringName in _modifiers.keys():
		var kept: Array = _modifiers[key].filter(
			func(modifier: Dictionary) -> bool: return modifier["source"] != source
		)
		if kept.size() == _modifiers[key].size():
			continue
		if kept.is_empty():
			_modifiers.erase(key)
		else:
			_modifiers[key] = kept
		_refresh(key)


## Removes the modifiers of every source whose id starts with `prefix`
## (everything one system added under ids like "psychosis:...").
func remove_modifiers_with_prefix(prefix: String) -> void:
	var sources: Dictionary[StringName, bool] = {}
	for key: StringName in _modifiers:
		for modifier: Dictionary in _modifiers[key]:
			var source: StringName = modifier["source"]
			if String(source).begins_with(prefix):
				sources[source] = true
	for source in sources:
		remove_modifiers(source)


## Removes all modifiers, whoever added them.
func clear_modifiers() -> void:
	var touched: Array[StringName] = _modifiers.keys()
	_modifiers.clear()
	for key in touched:
		_refresh(key)


func has_modifiers(key: StringName) -> bool:
	return _modifiers.has(key)


func _refresh(key: StringName) -> void:
	if not _values.has(key):
		return  # not read yet: f() computes it on the first read
	var value := _compute(key)
	if _effective.has(key) and is_equal_approx(_effective[key], value):
		return
	_effective[key] = value
	value_changed.emit(key, value)


func _compute(key: StringName) -> float:
	var value := _values[key]
	if not _modifiers.has(key):
		return value
	var add := 0.0
	var mul := 1.0
	var has_set := false
	var set_to := 0.0
	for modifier: Dictionary in _modifiers[key]:
		match modifier["op"]:
			Op.ADD:
				add += modifier["value"]
			Op.MUL:
				mul *= modifier["value"]
			Op.SET:
				has_set = true
				set_to = modifier["value"]
	if has_set:
		return set_to
	return (value + add) * mul
