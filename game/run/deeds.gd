## Rules §8л.3: the deeds that open rows of the shelter's shop over their tier - each once done in a run stays done in
## the save. The run's end reports what it measured (reach), the shop asks what a row waits for (waiting). A new deed is
## a row of TABLE; one the game does not name joins by give(). No class_name: preload("res://run/deeds.gd").
extends RefCounted

## What a run measures: its psychosis' highest over its floor.
const PSYCHOSIS_OVER := &"psychosis_over"
const TUNING: Dictionary[StringName, float] = {
	## «A run on psychosis»: this much over the floor (the cobalt).
	&"deed/psychosis_over": 30.0,
}
## id -> the row of its DeedDef.
const TABLE: Dictionary[StringName, Dictionary] = {
	# §8яу.21: the two act on the psychosis over the floor alone - sold to one who has played on it.
	&"psychosis": {
		"measure": PSYCHOSIS_OVER, "key": &"deed/psychosis_over", "opens": [&"booster", &"clock"],
		"words": &"SHOP_TEXT_LOCKED_PSYCHOSIS",
	},
}
## The save's section (MetaStore.section_value): a deed's id -> done.
const SECTION := "deeds"

## The deeds give() added, by id.
static var _deed_registry: Dictionary[StringName, DeedDef] = {}
## The table's rows made on the first ask.
static var _made_cache: Dictionary[StringName, DeedDef] = {}


static func register() -> void:
	for key: StringName in TUNING:
		Tuning.f(key, TUNING[key])


## The extension point of a new deed (docs/engineering.md §14 П4); take() takes it back.
static func give(def: DeedDef) -> void:
	_deed_registry[def.id] = def


static func take(id: StringName) -> void:
	_deed_registry.erase(id)


static func all() -> Array[DeedDef]:
	if _made_cache.is_empty():
		for id: StringName in TABLE:
			_made_cache[id] = DeedDef.from_row(id, TABLE[id])
	var out: Array[DeedDef] = []
	out.assign(_made_cache.values() + _deed_registry.values())
	return out


static func done(def: DeedDef) -> bool:
	var kept: bool = MetaStore.section_value(SECTION, def.id, false)
	return kept


## The deed the shop's row `row` still waits for; null none.
static func waiting(row: StringName) -> DeedDef:
	for def in all():
		if def.opens.has(row) and not done(def):
			return def
	return null


## How far a deed's measure must go.
static func goal(def: DeedDef) -> float:
	return Tuning.f(def.key, Knob.default_of(def.key))


## What a row waiting for `def` says.
static func words(def: DeedDef) -> String:
	return Strings.of(def.words) % roundi(goal(def))


## `run` ended with its `measure` at `value` at the most: the deeds it did kept. A run with no progress of its own
## (RunState.writes_progress) does none.
static func reach(run: RunState, measure: StringName, value: float) -> void:
	if run == null or not run.writes_progress:
		return
	for def in all():
		if def.measure == measure and value >= goal(def) and not done(def):
			MetaStore.set_section_value(SECTION, def.id, true)


## Every deed done (the test build's «Открыть всё»).
static func do_all() -> void:
	for def in all():
		MetaStore.set_section_value(SECTION, def.id, true)
