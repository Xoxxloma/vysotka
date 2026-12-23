## The contracts for tests (RoomInfo, RunSummary, ShotResult): one made of its fields in a line, as a test's room,
## end or shot of the drum.
## A key the class has not is an error - the test names a field that is not there. RunSummary's `seed` and `pass`
## (words of the language) are its run_seed and passed. No class_name: `const Contracts := preload(...)`.
extends RefCounted

const SUMMARY_NAMES: Dictionary[String, String] = {"seed": "run_seed", "pass": "passed"}


## A room of `fields` (RoomInfo's names), the rest its defaults.
static func room(fields: Dictionary = {}) -> RoomInfo:
	var out := RoomInfo.new()
	_fill(out, fields, {})
	return out


## An end of `fields` (RunSummary's names; `seed`, `pass` too), the rest its defaults.
static func summary(fields: Dictionary = {}) -> RunSummary:
	var out := RunSummary.new()
	_fill(out, fields, SUMMARY_NAMES)
	return out


## A shot of the drum of `fields` (ShotResult's names), the rest its defaults - as Events.drum_fired carries it.
static func shot(fields: Dictionary = {}) -> ShotResult:
	var out := ShotResult.new()
	_fill(out, fields, {})
	return out


static func _fill(out: Object, fields: Dictionary, names: Dictionary[String, String]) -> void:
	for key: Variant in fields:
		var said := str(key)
		var mapped: String = names.get(said, said)
		var field := StringName(mapped)
		if not field in out:
			push_error("%s has no field %s" % [out, field])
			continue
		var now: Variant = out.get(field)
		var value: Variant = fields[key]
		if now is Array:
			var list: Array = now
			var items: Array = value
			list.assign(items)
		elif now is Dictionary:
			var dict: Dictionary = now
			var pairs: Dictionary = value
			dict.assign(pairs)
		else:
			out.set(field, type_convert(value, typeof(now)))
