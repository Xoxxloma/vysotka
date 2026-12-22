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

const HEAVY := preload("res://run/cards/heavy.gd")
const AGILE := preload("res://run/cards/agile.gd")
const SHOOTER := preload("res://run/cards/shooter.gd")
const NEUTRAL := preload("res://run/cards/neutral.gd")
const CROSSINGS := preload("res://run/cards/crossings.gd")
const PSYCH := preload("res://run/cards/psych.gd")
const TABLES: Array[GDScript] = [HEAVY, AGILE, SHOOTER, NEUTRAL, CROSSINGS, PSYCH]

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


## True for a card of step 2's tables (a chamber not: ModuleDb's).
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


## A card's style (&"" neutral, a crossing, a rung's own style in `style`); a
## chamber's mark is run/card_marks.gd's.
static func style_of(id: StringName) -> StringName:
	if has(id):
		var each := row(id)
		return &"" if each.has("pair") else StringName(each.get("style", &""))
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
	var written := _table_line(_tables[id], id)
	return written if not written.is_empty() else str(row(id).get("text", ""))


## `table`'s line() for `id` (each table's static functions, typed).
static func _table_line(table: GDScript, id: StringName) -> String:
	match table:
		HEAVY:
			return HEAVY.line(id)
		AGILE:
			return AGILE.line(id)
		SHOOTER:
			return SHOOTER.line(id)
		NEUTRAL:
			return NEUTRAL.line(id)
		CROSSINGS:
			return CROSSINGS.line(id)
		PSYCH:
			return PSYCH.line(id)
	return ""


## Its tables' modifiers for `taken` (id -> times).
static func apply(taken: Dictionary, add: Callable) -> void:
	HEAVY.apply(taken, add)
	AGILE.apply(taken, add)
	SHOOTER.apply(taken, add)
	NEUTRAL.apply(taken, add)
	CROSSINGS.apply(taken, add)
	PSYCH.apply(taken, add)


## Card `id` taken in `run`: its table's on_take, when it has one.
static func on_take(run: RunState, id: StringName) -> void:
	if not has(id):
		return
	match _tables[id]:
		HEAVY:
			HEAVY.on_take(run, id)
		AGILE:
			AGILE.on_take(run, id)
		SHOOTER:
			SHOOTER.on_take(run, id)
		NEUTRAL:
			NEUTRAL.on_take(run, id)
		CROSSINGS:
			CROSSINGS.on_take(run, id)
		PSYCH:
			PSYCH.on_take(run, id)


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
