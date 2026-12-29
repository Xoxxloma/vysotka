## The registry of the run's cards (rules §8б.13-16, §8яс.10-15): one CardTable a file (heavy, agile, shooter,
## neutral, crossings, psych) - each style's cards of both steps, the neutral ones, the crossings, the rungs. The one
## place that reads the tables; a new table is one entry (TABLES, registered first; or register_table at run time).
class_name StyleCards
extends RefCounted

const HEAVY := preload("res://run/cards/heavy.gd")
const AGILE := preload("res://run/cards/agile.gd")
const SHOOTER := preload("res://run/cards/shooter.gd")
const NEUTRAL := preload("res://run/cards/neutral.gd")
const CROSSINGS := preload("res://run/cards/crossings.gd")
const PSYCH := preload("res://run/cards/psych.gd")
const TABLES: Array[GDScript] = [HEAVY, AGILE, SHOOTER, NEUTRAL, CROSSINGS, PSYCH]


## The registry built: the tables registered (TABLES' first), each card's row and table, the ids in order.
class Registry:
	extends RefCounted
	var tables: Array[CardTable] = []
	var rows: Dictionary[StringName, Dictionary] = {}
	var table_of: Dictionary[StringName, CardTable] = {}
	var ids: Array[StringName] = []

	func _init(registered: Array[CardTable]) -> void:
		tables = registered.duplicate()
		var first: Array[Dictionary] = []
		var rest: Array[StringName] = []
		for table: CardTable in tables:
			for row: Dictionary in table.rows():
				rows[row["id"]] = row
				table_of[row["id"]] = table
				if row.has("catalog"):
					first.append(row)
				else:
					rest.append(row["id"])
		first.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["catalog"]) < int(b["catalog"]))
		for row: Dictionary in first:
			ids.append(row["id"])
		ids.append_array(rest)


## Built once, anew when a table comes or goes; the tables registered (TABLES' once, then any at run time).
static var _registry: Registry = null
static var _registered: Array[CardTable] = []
static var _tables_registered: bool = false


static func _built() -> Registry:
	_register_tables()
	if _registry == null:
		_registry = Registry.new(_registered)
	return _registry


## TABLES into the registry, once, before any other.
static func _register_tables() -> void:
	if _tables_registered:
		return
	_tables_registered = true
	for script: GDScript in TABLES:
		register_table(script.new() as CardTable)


## The registry as built now: a reader's cache by card (Upgrades.owner_of) is good while this stays the same object.
static func registry() -> Registry:
	return _built()


## `table` into the registry (`held` false: out of it) - the game's tables first, then any other (a stand-in
## card's, a test's) after them.
static func register_table(table: CardTable, held: bool = true) -> void:
	_register_tables()
	if held and not _registered.has(table):
		_registered.append(table)
	elif not held:
		_registered.erase(table)
	_registry = null


## True for a card of the tables (a chamber not: ModuleDb's; a teacher's perk not).
static func has(id: StringName) -> bool:
	return _built().rows.has(id)


static func row(id: StringName) -> Dictionary:
	return _built().rows.get(id, {})


## Every id of the tables: the first step's cards in the catalog's order, then the rest in the tables' order (the
## rungs and the crossings too).
static func all_ids() -> Array[StringName]:
	return _built().ids.duplicate()


## The cards a choice may hold (Upgrades.pool), none shelved: the first step's (`step` 1), every one but a rung or a crossing
## (step 2; Styles.open_crossings brings those) - all_ids' order.
static func offered_ids(step: int) -> Array[StringName]:
	var built := _built()
	var out: Array[StringName] = []
	for id: StringName in built.ids:
		var each: Dictionary = built.rows[id]
		if each.get("shelved", false):
			continue
		if each.has("catalog") or (step >= 2 and not each.get("rung", false) and not each.has("pair")):
			out.append(id)
	return out


static func title(id: StringName) -> String:
	var word := Strings.word(Strings.key_of(CardTable.TEXTS, id, "TITLE"))
	return word if not word.is_empty() else String(id)


## A card's style (&"" neutral, a crossing, a rung's own style in `style`); a
## chamber's mark is run/card_marks.gd's.
static func style_of(id: StringName) -> StringName:
	if has(id):
		var each := row(id)
		return &"" if each.has("pair") else StringName(each.get("style", &""))
	return &""


## A style's verb (CardLevels.cap: open to 2 from the first run).
static func is_verb(id: StringName) -> bool:
	return bool(row(id).get("verb", false))


## A crossing's two styles, [] for any other card.
static func pair(id: StringName) -> Array:
	return row(id).get("pair", [])


## The crossings' ids.
static func crossings() -> Array[StringName]:
	var built := _built()
	var out: Array[StringName] = []
	for id: StringName in built.ids:
		if built.rows[id].has("pair"):
			out.append(id)
	return out


## `style`'s rung's id (&"" none).
static func rung_of(style: StringName) -> StringName:
	var built := _built()
	for id: StringName in built.ids:
		if built.rows[id].get("rung", false) and built.rows[id].get("style", &"") == style:
			return id
	return &""


static func is_rung(id: StringName) -> bool:
	return bool(row(id).get("rung", false))


## The card's line with its knobs at `level`; `from` - the level held, where it tells a rise.
static func line(id: StringName, level: int, from: int = 0) -> String:
	if not has(id):
		return ""
	return _built().table_of[id].line(id, {id: level}, {id: from} if from >= 1 and from < level else {})


## The numbers its line writes a rise of, from the level held, `from`, to `level`; {} of a new card.
static func rises(id: StringName, level: int, from: int) -> Array[Vector2]:
	var none: Array[Vector2] = []
	return _built().table_of[id].rises(id, {id: level}, {id: from}) if has(id) and from >= 1 and from < level else none


## Its tables' modifiers for `taken` (id -> level).
static func apply(taken: Dictionary, add: Callable) -> void:
	for table: CardTable in _built().tables:
		table.apply(taken, add)


## The cards held back from a choice of `run`: the ones that do not go with its chamber (a row's "no_flight",
## "overclocked_only"), the ones their tables hold back (CardTable.held_back).
static func held_back(run: RunState) -> Array[StringName]:
	var chamber := ModuleDb.get_def(run.chamber)
	var shut: Array[String] = []
	if chamber != null and chamber.flight:
		shut.append("no_flight")
	if not run.overclocked:
		shut.append("overclocked_only")
	var out := _built().ids.filter(func(id: StringName) -> bool:
		return shut.any(func(key: String) -> bool: return row(id).get(key, false)))
	for table: CardTable in _built().tables:
		out.append_array(table.held_back(run))
	return out


## The hero's numbers card `id` changes (its row's "says"), none for a card of new behaviour.
static func says(id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(row(id).get("says", []) as Array)
	return out


## Card `id` taken in `run`: its table's on_take.
static func on_take(run: RunState, id: StringName) -> void:
	if has(id):
		_built().table_of[id].on_take(run, id)


## Card `id` taken, `drum` the hero's (null none): its table's on_drum. The chamber overclocked, -1 none.
static func on_drum(id: StringName, drum: Drum) -> int:
	return _built().table_of[id].on_drum(id, drum) if has(id) and drum != null else -1


## A knob of the tables: its default (has_knob first).
static func has_knob(key: StringName) -> bool:
	for table: CardTable in _built().tables:
		if table.has_knob(key):
			return true
	return false


static func default_of(key: StringName) -> float:
	for table: CardTable in _built().tables:
		if table.has_knob(key):
			return table.knob_default(key)
	return 0.0


## A knob's trait (Knob.CARD_*: how upgrade/power grows it), Knob.NONE none (as it is tuned).
static func trait_of(key: StringName) -> StringName:
	for table: CardTable in _built().tables:
		var each := table.trait_of(key)
		if each != Knob.NONE:
			return each
	return Knob.NONE


## Every knob of the tables (Upgrades.register: F1 lists them).
static func knobs() -> Array[StringName]:
	var out: Array[StringName] = []
	for table: CardTable in _built().tables:
		out.append_array(table.knob_keys())
	return out
