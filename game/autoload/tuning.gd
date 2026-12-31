## Live-tunable gameplay numbers (autoload `Tuning`): read where used, every time -
## `Tuning.f(&"player/speed", 7.0)`; the first read registers the key with its default. Never cache it.
## Base values are the F1 panel's (kept in `tuning.cfg`); systems of the run change numbers by modifiers.
extends Node

signal registered(key: StringName)
## The effective value of `key` changed (base edit or modifier change).
signal value_changed(key: StringName, value: float)
## The base value of a registered `key` was edited (the HUD, a session key, the
## config file). Modifiers do not send it.
signal base_changed(key: StringName, value: float)

enum Op { ADD, MUL, SET }

const CONFIG_FILE := "tuning.cfg"
const CONFIG_SECTION := "tuning"
## The balance of the build for people: a [tuning] section as in tuning.cfg.
const PUBLIC_CONFIG := "res://public/tuning.cfg"

## The build for people: the export's feature `public` (tools\build.ps1 -Public,
## -Mac). No host's keys or F1 panel, the balance from PUBLIC_CONFIG, the files
## in the user folder. A test may set it.
static var public_build: bool = OS.has_feature("public")

## The file save_config() writes and reset_config() removes. Empty: no file
## (headless runs). Set at start; a test may point it at a temporary folder.
var config_path: String = ""

var _values: Dictionary[StringName, float] = {}
var _defaults: Dictionary[StringName, float] = {}
## key -> Array of {source: StringName, op: Op, value: float}, in the order they were added.
var _modifiers: Dictionary[StringName, Array] = {}
var _effective: Dictionary[StringName, float] = {}
## Base values waiting for their key to be read for the first time.
var _pending: Dictionary[StringName, float] = {}
## hold_changes() depth, and each key changed while held -> its value before.
var _hold := 0
var _held_from: Dictionary[StringName, float] = {}


func _ready() -> void:
	if public_build:
		load_public()
	elif DisplayServer.get_name() != "headless":
		config_path = default_config_path()
		load_config(config_path)


## The build for people: PUBLIC_CONFIG's balance, and no file to write. Its line
## in the log names what was taken and the user folder (the build's check reads it).
func load_public() -> int:
	config_path = ""
	var taken := load_config(PUBLIC_CONFIG)
	print("public build: %d values of %s, user folder %s" % [taken, PUBLIC_CONFIG, storage_dir().get_file()])
	return taken


## Effective value: the base (default or HUD edit) with modifiers applied.
func f(key: StringName, default: float) -> float:
	if not _values.has(key):
		_defaults[key] = default
		_values[key] = _pending.get(key, default)
		_pending.erase(key)
		_effective[key] = _compute(key)
		registered.emit(key)
	return _effective[key]


## What `count` () -> float comes to while `source`'s modifiers are `laid` (key -> [{op, value}]) in place of its own: a
## number before the change is made (a card's, not taken yet), by the very functions the fight counts it by. `count` only
## reads; after it every value is as it was, and nobody is told.
func supposing(source: StringName, laid: Dictionary, count: Callable) -> float:
	var before: Dictionary[StringName, Array] = {}
	for key: StringName in _modifiers:
		if laid.has(key) or _modifiers[key].any(func(modifier: Dictionary) -> bool: return modifier["source"] == source):
			before[key] = _modifiers[key]
	for key: StringName in laid:
		if not before.has(key):
			before[key] = []
	for key in before:
		var kept: Array = before[key].filter(func(modifier: Dictionary) -> bool: return modifier["source"] != source)
		for modifier: Dictionary in laid.get(key, []):
			kept.append({"source": source, "op": modifier["op"], "value": modifier["value"]})
		_put(key, kept)
	var out: float = count.call()
	for key in before:
		_put(key, before[key])
	return out


## `key`'s modifiers are `laid` from now on, no one told.
func _put(key: StringName, laid: Array) -> void:
	if laid.is_empty():
		_modifiers.erase(key)
	else:
		_modifiers[key] = laid
	if _values.has(key):
		_effective[key] = _compute(key)


## Base value, without modifiers. This is what the debug HUD shows and edits.
func base(key: StringName, default: float) -> float:
	f(key, default)
	return _values[key]


## Sets the base value. A key nobody has read yet keeps the value pending until its
## first read: the reader's default stays the default.
func set_value(key: StringName, value: float) -> void:
	if not _values.has(key):
		_pending[key] = value
		return
	if is_equal_approx(_values[key], value):
		return
	_values[key] = value
	_refresh(key)
	base_changed.emit(key, value)


func has_key(key: StringName) -> bool:
	return _values.has(key)


func default_of(key: StringName) -> float:
	return _defaults.get(key, 0.0)


## Registered keys in alphabetical order, so the HUD keeps every group together.
func keys() -> Array[StringName]:
	var out: Array[StringName] = _values.keys()
	out.sort_custom(_by_text)
	return out


## StringNames do not compare as text by themselves.
static func _by_text(a: StringName, b: StringName) -> bool:
	return String(a) < String(b)


## Puts every base value back to its default, except the keys in `keep`.
## Modifiers stay.
func reset_all(keep: Array[StringName] = []) -> void:
	for key: StringName in _pending.keys():
		if not keep.has(key):
			_pending.erase(key)
	for key: StringName in _values.keys():
		if not keep.has(key):
			set_value(key, _defaults[key])


## Registered keys whose base value differs from the default, sorted by key:
## each is {key, value, default}.
func changed_values() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key in keys():
		if not is_equal_approx(_values[key], _defaults[key]):
			out.append({"key": key, "value": _values[key], "default": _defaults[key]})
	return out


## Where the settings live: next to the exe in a built game, in the repository's
## .logs folder when the game runs from its sources.
static func default_config_path() -> String:
	return storage_dir().path_join(CONFIG_FILE)


## The folder of the files the game writes by itself (settings, run logs). The
## build for people: the user folder (a Mac app's own folder is no place to write).
static func storage_dir() -> String:
	if public_build:
		return OS.get_user_data_dir()
	if OS.has_feature("template"):
		return OS.get_executable_path().get_base_dir()
	return ProjectSettings.globalize_path("res://").path_join("../.logs").simplify_path()


## Reads base values from `path` (at start; headless runs read no file unless given a path).
## A value of a registered key is set at once; any other waits for its key. Returns how many values were taken; a missing file
## is zero values and no error.
func load_config(path: String) -> int:
	if path.is_empty() or not FileAccess.file_exists(path):
		return 0
	var file := ConfigFile.new()
	var error := file.load(path)
	if error != OK:
		push_warning("Tuning: cannot read %s (%s)" % [path, error_string(error)])
		return 0
	if not file.has_section(CONFIG_SECTION):
		return 0
	var taken := 0
	for entry_name in file.get_section_keys(CONFIG_SECTION):
		var raw: Variant = file.get_value(CONFIG_SECTION, entry_name)
		# The file is edited by hand: anything that is not a number is skipped.
		if raw is not float and raw is not int:
			push_warning("Tuning: `%s` in %s is not a number" % [entry_name, path])
			continue
		var value: float = raw
		set_value(StringName(entry_name), value)
		taken += 1
	return taken


## Writes every base value that differs from its default (and the values still
## waiting for their keys) to `path`; empty: to `config_path`. The keys in
## `exclude` are never written.
func save_config(path: String = "", exclude: Array[StringName] = []) -> Error:
	var target := path if not path.is_empty() else config_path
	if target.is_empty():
		return ERR_UNCONFIGURED
	var file := ConfigFile.new()
	var waiting: Array[StringName] = _pending.keys()
	waiting.sort_custom(_by_text)
	for key in waiting:
		if not exclude.has(key):
			file.set_value(CONFIG_SECTION, String(key), _pending[key])
	for entry in changed_values():
		var key: StringName = entry["key"]
		if not exclude.has(key):
			file.set_value(CONFIG_SECTION, String(key), entry["value"])
	var error := DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	if error != OK:
		return error
	return file.save(target)


## Every base value back to its default except the keys in `keep`, and the
## settings file removed (`path` empty: `config_path`).
func reset_config(path: String = "", keep: Array[StringName] = []) -> void:
	reset_all(keep)
	var target := path if not path.is_empty() else config_path
	if not target.is_empty() and FileAccess.file_exists(target):
		DirAccess.remove_absolute(target)


## Adds a modifier owned by `source` (the id of whoever added it). The key does not have to be
## registered yet: the modifier applies as soon as somebody reads it. Effective value:
## (base + sum of ADD) * product of MUL, or the last SET when one exists. Removing by source
## lets a new run start clean without touching the base values tuned in F1.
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


## value_changed waits until release_changes(), then goes once for a key whose value
## ended up other than it was: a swap of modifiers (Upgrades.apply: off, then on again)
## sends no dip (a max_hp dip and back would heal the hero). Reads stay live while held.
func hold_changes() -> void:
	_hold += 1


func release_changes() -> void:
	_hold = maxi(_hold - 1, 0)
	if _hold > 0:
		return
	var from := _held_from
	_held_from = {}
	for key: StringName in from:
		if _effective.has(key) and not is_equal_approx(from[key], _effective[key]):
			value_changed.emit(key, _effective[key])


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
	if _hold > 0:
		if not _held_from.has(key):
			_held_from[key] = _effective.get(key, INF)
		_effective[key] = value
		return
	_effective[key] = value
	value_changed.emit(key, value)


func _compute(key: StringName) -> float:
	var laid: Array = _modifiers.get(key, [])
	return _with(_values[key], laid)


## `value` with `modifiers` on it, as add_modifier says.
func _with(value: float, modifiers: Array) -> float:
	var add := 0.0
	var mul := 1.0
	var has_set := false
	var set_to := 0.0
	for modifier: Dictionary in modifiers:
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
