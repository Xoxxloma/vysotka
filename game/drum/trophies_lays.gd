## What the trophies lay on the hero's knobs while they sit in their slots (their rows' `lays`): the trophies lay it and a
## card's number is counted by it. `rows` - the owner's defaults (Trophies.TUNING). No class_name:
## preload("res://drum/trophies_lays.gd").
extends RefCounted


## What each of the trophies `ids` adds to a knob, through `add` (key, op, value).
static func lay(add: Callable, ids: Array[StringName], rows: Dictionary[StringName, float]) -> void:
	for id in ids:
		var lays := ModuleDb.get_def(id).lays
		for key in lays:
			add.call(key, Tuning.Op.ADD, maxf(Tuning.f(lays[key], rows[lays[key]]), 0.0))
