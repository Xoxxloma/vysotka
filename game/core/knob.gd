## The balance knobs' owners and traits (docs/engineering.md §5, §14 П9). A knob lives in its owner's table (TABLES:
## `TUNING` and its kin, key -> default), its trait beside it (TRAIT_TABLES: `KNOB_TRAITS` and its heirs' kin, key ->
## trait), read by the systems that treat such knobs alike - a tier scales an enemy's health and blows, a card's level
## grows its numbers, the drum's reach widens a range - with no list of knob names of their own. One trait a knob.
## The owners are found with no register() call: every global class of the game (not SKIP's, not the root's) and every
## script their constants name, however deep - a preload, a script's path in a registry's row (Roles' scripts,
## ModuleDb's effects, TierDef's dress), a folder of a registry whose rows go by the file's name (FOLDERS); an owner the game names nowhere (a test's) joins by give() and leaves by take().
class_name Knob
extends RefCounted

## None: a knob with no trait.
const NONE := &""
## A tier scales it as an enemy's health / as an enemy's blow (§8с.6, §8ях.2): ×<tier>/enemy_hp, ×<tier>/enemy_dmg.
const TIER_HP := &"tier_hp"
const TIER_DAMAGE := &"tier_damage"
## A tier scales it as the health of a role a series of fists kills on every tier (§8с.12, §8ях.2, §8ях.9: the creep,
## the courier): ×<tier>/creep_hp.
const TIER_SERIES_HP := &"tier_series_hp"
## The health of a boss in a room of its tier that is no level's boss (§8ях.2, the chief): no tier scales it, it grows
## as the level's boss does (§8яю.2; a level's own boss - BossDef.hp_key).
const BOSS_HP := &"boss_hp"
## A module's metres - a reach, a range, a radius, a width (no angle): «Дальнобой» and an overclock lengthen it
## (drum/shot_size.gd).
const REACH := &"reach"
## The metres the hero himself flies by a module: an overclock lengthens them, «Дальнобой» not - he lands where he aimed.
const FLIGHT := &"flight"
## Seconds of the hero's attack: the attack's speed shortens them, all by the same share (AttackSpeed).
const ATTACK_SPEED := &"attack_speed"
## A card's level grows it (upgrade/power at 1.5): ADD the number × power; COUNT the same, rounded; WHOLE the same,
## whole ones only; UP a factor's part over 1 × power; DOWN a factor's part under 1 × power; RANGE the reach over the
## fists' base.
const CARD_ADD := &"card_add"
const CARD_COUNT := &"card_count"
const CARD_WHOLE := &"card_whole"
const CARD_UP := &"card_up"
const CARD_DOWN := &"card_down"
const CARD_RANGE := &"card_range"

## Every trait above but NONE, once.
const ALL: Array[StringName] = [
	TIER_HP, TIER_SERIES_HP, TIER_DAMAGE, BOSS_HP, REACH, FLIGHT, ATTACK_SPEED, CARD_ADD, CARD_COUNT, CARD_WHOLE, CARD_UP,
	CARD_DOWN, CARD_RANGE,
]
## The names of an owner's knob tables (an heir keeps its own under a name its base has not got: GDScript lets no
## constant shadow its base's).
const TABLES: Array[String] = [
	"TUNING", "DEFAULTS", "TUNING_DEFAULTS", "PRESET_TUNING", "TUNING_OWN", "BASE_TUNING", "PSYCHOSIS_TUNING",
]
## The names of an owner's trait tables, the same way.
const TRAIT_TABLES: Array[String] = ["KNOB_TRAITS", "KNOB_TRAITS_OWN", "KNOB_TRAITS_N", "KNOB_TRAITS_C"]
## The name of a constant that lists the folders whose scripts, those of the folders in them too, are owners.
const FOLDERS := "KNOB_FOLDERS"
## Not owners from the start: the tests' scripts and the art tests' (the root's are skipped besides: the playground's,
## the range's).
const SKIP: Array[String] = ["res://tests/", "res://art_test/"]

## The owners give() added (a test's), in the order given.
static var _given_registered: Array[Script] = []
## The knob tables of the game's owners (the global classes' reach), made on the first ask.
static var _tables_cache: Array[Dictionary] = []


## Owner `owner` (a script the game names nowhere) joins the owners: its tables and its traits are read as the game's
## (F1, the tiers' scale, default_of) until take().
static func give(owner: Script) -> void:
	if not _given_registered.has(owner):
		_given_registered.append(owner)


static func take(owner: Script) -> void:
	_given_registered.erase(owner)


## The owners give() added, in the order given.
static func given() -> Array[Script]:
	return _given_registered.duplicate()


## Every knob table of the owners: the game's (the global classes and every script they name), then the given ones'.
static func tables() -> Array[Dictionary]:
	if _tables_cache.is_empty():
		var roots: Array[Script] = []
		for entry: Dictionary in ProjectSettings.get_global_class_list():
			var path: String = entry.get("path", "")
			if path.is_empty() or path.get_base_dir() == "res://" or SKIP.any(func(skip: String) -> bool: return path.begins_with(skip)):
				continue
			var script := load(path) as Script
			if script != null:
				roots.append(script)
		_tables_cache = _reached(roots, TABLES)
	var out: Array[Dictionary] = _tables_cache.duplicate()
	if not _given_registered.is_empty():
		out.append_array(_reached(_given_registered, TABLES))
	return out


## The default of knob `key` its owner's table gives (the first table that has it); `fallback` for a key no owner has.
static func default_of(key: StringName, fallback: float = 0.0) -> float:
	for table: Dictionary in tables():
		if table.has(key):
			var value: float = table[key]
			return value
	return fallback


## Owner `owner`'s knobs whose trait is one of `wanted`, in its trait tables' order (its own: not its base's).
static func keys_with(owner: Script, wanted: Array[StringName]) -> Array[StringName]:
	var out: Array[StringName] = []
	for table: Dictionary in _reached([owner], TRAIT_TABLES, false):
		for key: StringName in table:
			var knob_trait: StringName = table[key]
			if wanted.has(knob_trait) and not out.has(key):
				out.append(key)
	return out


## The trait owner `owner` gives knob `key` (its own trait tables); NONE for none.
static func trait_in(owner: Script, key: StringName) -> StringName:
	for table: Dictionary in _reached([owner], TRAIT_TABLES, false):
		if table.has(key):
			var knob_trait: StringName = table[key]
			return knob_trait
	return NONE


## The tables named one of `names` of `roots` and - with `deep` - of every script they name, each script once.
static func _reached(roots: Array[Script], names: Array[String], deep: bool = true) -> Array[Dictionary]:
	var seen: Dictionary[Script, bool] = {}
	var out: Array[Dictionary] = []
	var next: Array[Script] = roots.duplicate()
	while not next.is_empty():
		var found: Array[Script] = []
		for each: Script in next:
			if seen.has(each):
				continue
			seen[each] = true
			var constants := each.get_script_constant_map()
			for table_name: String in names:
				var table: Variant = constants.get(table_name)
				if table is Dictionary:
					out.append(table)
			if deep:
				for value: Variant in constants.values():
					_scripts_named(value, found)
				for folder: String in constants.get(FOLDERS, []):
					_scripts_in(folder, found)
		next = found
	return out


## The scripts of `folder` (with its "/" at the end) and of those in it into `into`; an export's too.
static func _scripts_in(folder: String, into: Array[Script]) -> void:
	for entry in ResourceLoader.list_directory(folder):
		if entry.ends_with("/"):
			_scripts_in(folder + entry, into)
		else:
			_scripts_named(folder + entry, into)


## The scripts `value` names into `into`: a script, a res:// path of one, or those in an Array's items or a
## Dictionary's values.
static func _scripts_named(value: Variant, into: Array[Script]) -> void:
	if value is Script:
		into.append(value)
	elif value is String or value is StringName:
		var path := str(value)
		if path.begins_with("res://") and path.ends_with(".gd") and ResourceLoader.exists(path):
			var script := load(path) as Script
			if script != null:
				into.append(script)
	elif value is Array:
		for each: Variant in value:
			_scripts_named(each, into)
	elif value is Dictionary:
		for each: Variant in (value as Dictionary).values():
			_scripts_named(each, into)
