## What the chambers' own passives do to the numbers by their rows alone, each at its level: grow the shot's metres
## (`grows`), harden its every blow (`stronger`), lie on the hero's knobs (`lays`), turn its shape (PassiveEffect.shape). The
## host does it by these (Passives), and a card says its number by them before the passive is taken: `with` - a passive as
## if held at `level`, whether the drum holds it or not. No class_name: preload("res://drum/passive_numbers.gd").
extends RefCounted

const SIZE := preload("res://drum/shot_size.gd")

## A passive's effect with no port, to read its knobs and turn a shape by.
static var _effects_cache: Dictionary[StringName, PassiveEffect] = {}


## `size` of a shot of `of_chamber` grown by its own passives in `drum` (null none).
static func grow(size: SIZE, drum: Drum, of_chamber: StringName, with: StringName = ModuleDb.NONE, level: int = 0) -> void:
	size.grown.clear()
	for effect in _acting(drum, of_chamber, with, level):
		var grows := ModuleDb.get_def(effect.id).grows
		for key in grows:
			size.grown[key] = size.grown.get(key, 0.0) + effect.tune(grows[key])


## The share the own passives of `of_chamber` in `drum` make every blow of its shot harder by, whoever it falls on.
static func stronger(drum: Drum, of_chamber: StringName, with: StringName = ModuleDb.NONE, level: int = 0) -> float:
	var out := 0.0
	for effect in _acting(drum, of_chamber, with, level):
		var share := ModuleDb.get_def(effect.id).stronger
		out += effect.tune(share) if share != &"" else 0.0
	return out


## The shape of `shot` turned as the own passives of its chamber in `drum` turn it, none of them at work.
static func turn(shot: Shot, drum: Drum, with: StringName = ModuleDb.NONE, level: int = 0) -> void:
	for effect in _acting(drum, shot.id, with, level):
		effect.shape(shot)


## The source of what `id`'s row lays: not its own id, by which its effect may lay more for a while.
static func source_of(id: StringName) -> StringName:
	return StringName("%s/lays" % id)


## What passive `id` lays on the knobs while it is held at `level`, each through `add` (key, op, value).
static func lay(add: Callable, id: StringName, level: int) -> void:
	var lays := ModuleDb.get_def(id).lays
	for key in lays:
		add.call(key, Tuning.Op.ADD, _at(id, level).tune(lays[key]))


## The own passives of `of_chamber` in `drum`, each at its level.
static func _acting(drum: Drum, of_chamber: StringName, with: StringName, level: int) -> Array[PassiveEffect]:
	var ids: Array[StringName] = []
	if drum != null:
		ids = drum.module_ids()
	if with != ModuleDb.NONE and not ids.has(with):
		ids.append(with)
	var out: Array[PassiveEffect] = []
	for id in ids:
		var def := ModuleDb.get_def(id)
		if def == null or def.chamber == ModuleDb.NONE or def.chamber != of_chamber:
			continue
		var effect := _at(id, level if id == with else drum.level_of(id))
		if effect != null:
			out.append(effect)
	return out


## Passive `id`'s effect at `level`; null when its row names none.
static func _at(id: StringName, level: int) -> PassiveEffect:
	if not _effects_cache.has(id):
		_effects_cache[id] = PassiveEffect.of(id)
	var effect := _effects_cache[id]
	if effect != null:
		effect.supposed = level
	return effect
