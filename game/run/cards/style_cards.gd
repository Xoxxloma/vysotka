## Rules §8яс.10-15 (task 44.5, step 2; matrix v3 docs/tasks/44_matrix.html, the
## author's answers 8842f021; the lead's): the cards of step 2 - each style's new
## upgrades, the neutral ones, the crossings and each style's rung - one table a
## owner (heavy.gd dev1, agile.gd dev2, shooter.gd dev3, neutral.gd dev1,
## crossings.gd dev2), this the one place that reads them all. A table:
##   ROWS: Array[Dictionary] - {id, title, style (Styles.HEAVY... or &"" neutral),
##     text (the matrix's line - the card's till line() writes one; the catalog's
##     line, word for word, once the critic's patch brings it)}; a crossing's `pair`
##     [style, style]; a rung's `rung` true (never offered: task 67 - it comes on the
##     stairs after the run's first boss, RewardsPart.grant_stairs_rung). Task 67: the
##     «Раз» gone - a card's levels 1-3 (run/card_levels.gd), a rung's and a crossing's none.
##   AUGMENTS (shooter.gd): its chambers' ids -> style (ModuleDb rows of their own).
##   TUNING: its knobs at upgrade/power 1 (the matrix's number ÷ 1.5 by its kind of
##     gain - POWERED: Upgrades.Gain; the card says the game's number, powered()), a
##     level's `<knob>_l2`, `<knob>_l3` (Upgrades.leveled). Whole things (charges,
##     blows) never grow with the power (WHOLE, or no knob at all).
##   line(id) -> String: the card's line by the knobs ("" for the row's text).
##   apply(taken, add): the modifiers of its cards taken (add.call(key, op, value),
##     Upgrades.SOURCE): a card acts by its knobs - the systems read them, 0 off.
##   on_take(run, id): what a card does to the run as it is taken (most: nothing).
## Not offered at step 1 (upgrade/styles_step 1): none of them is in a pool there.
class_name StyleCards
extends RefCounted

const TABLES: Array[GDScript] = [
	preload("res://run/cards/heavy.gd"),
	preload("res://run/cards/agile.gd"),
	preload("res://run/cards/shooter.gd"),
	preload("res://run/cards/neutral.gd"),
	preload("res://run/cards/crossings.gd"),
	preload("res://run/cards/psych.gd"),
]

static var _rows: Dictionary = {}
static var _tables: Dictionary = {}


## A table's constant `name` (null when it has none).
static func _const(table: GDScript, name: String) -> Variant:
	return table.get_script_constant_map().get(name)


static func _index() -> void:
	if not _rows.is_empty():
		return
	for table: GDScript in TABLES:
		for row: Dictionary in _const(table, "ROWS"):
			_rows[row["id"]] = row
			_tables[row["id"]] = table


## True for a card of step 2's tables (an augmentation of AUGMENTS not: ModuleDb's).
static func has(id: StringName) -> bool:
	_index()
	return _rows.has(id)


static func row(id: StringName) -> Dictionary:
	_index()
	return _rows.get(id, {})


## The cards a choice may hold at step 2, in the tables' order: neither a rung nor
## a crossing (Styles.open_crossings brings those).
static func offered_ids() -> Array[StringName]:
	_index()
	var out: Array[StringName] = []
	for table: GDScript in TABLES:
		for each: Dictionary in _const(table, "ROWS"):
			if not each.get("rung", false) and not each.has("pair"):
				out.append(each["id"])
	return out


## Every id of the tables (the rungs and the crossings too).
static func all_ids() -> Array[StringName]:
	_index()
	var out: Array[StringName] = []
	for table: GDScript in TABLES:
		for each: Dictionary in _const(table, "ROWS"):
			out.append(each["id"])
	return out


static func title(id: StringName) -> String:
	return str(row(id).get("title", id))


## A card's style (&"" neutral, a crossing, a rung's own style in `style`); an
## augmentation of a table's AUGMENTS too.
static func style_of(id: StringName) -> StringName:
	if has(id):
		var each := row(id)
		return &"" if each.has("pair") else StringName(each.get("style", &""))
	for table: GDScript in TABLES:
		var augments: Variant = _const(table, "AUGMENTS")
		if augments is Dictionary and (augments as Dictionary).has(id):
			return augments[id]
	return &""


## A crossing's two styles, [] for any other card.
static func pair(id: StringName) -> Array:
	return row(id).get("pair", [])


## The crossings' ids.
static func crossings() -> Array[StringName]:
	_index()
	var out: Array[StringName] = []
	for id: StringName in _rows:
		if _rows[id].has("pair"):
			out.append(id)
	return out


## `style`'s rung's id (&"" none).
static func rung_of(style: StringName) -> StringName:
	_index()
	for id: StringName in _rows:
		if _rows[id].get("rung", false) and _rows[id].get("style", &"") == style:
			return id
	return &""


static func is_rung(id: StringName) -> bool:
	return bool(row(id).get("rung", false))


## The card's line: its table's by the knobs, else the matrix's text.
static func line(id: StringName) -> String:
	if not has(id):
		return ""
	var written := str(_tables[id].call(&"line", id))
	return written if not written.is_empty() else str(row(id).get("text", ""))


## Its tables' modifiers for `taken` (id -> times).
static func apply(taken: Dictionary, add: Callable) -> void:
	for table: GDScript in TABLES:
		table.call(&"apply", taken, add)


## Card `id` taken in `run`: its table's on_take, when it has one.
static func on_take(run: RunState, id: StringName) -> void:
	if has(id):
		_tables[id].call(&"on_take", run, id)


## A knob of the tables: its default (has_knob first).
static func has_knob(key: StringName) -> bool:
	for table: GDScript in TABLES:
		if (_const(table, "TUNING") as Dictionary).has(key):
			return true
	return false


static func default_of(key: StringName) -> float:
	for table: GDScript in TABLES:
		var tuning: Dictionary = _const(table, "TUNING")
		if tuning.has(key):
			return float(tuning[key])
	return 0.0


## A knob's kind of gain (Upgrades.Gain), -1 none (as it is tuned).
static func gain_of(key: StringName) -> int:
	for table: GDScript in TABLES:
		var powered: Variant = _const(table, "POWERED")
		if powered is Dictionary and (powered as Dictionary).has(key):
			return int(powered[key])
	return -1


## Every knob of the tables (Upgrades.register: F1 lists them).
static func knobs() -> Array[StringName]:
	var out: Array[StringName] = []
	for table: GDScript in TABLES:
		for key: StringName in (_const(table, "TUNING") as Dictionary):
			out.append(key)
	return out
