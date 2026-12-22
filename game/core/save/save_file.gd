## Rules §8ы (task 21, idea 12, D-069): the save files (meta.cfg, settings.cfg)
## written and read so that a crash or a broken file never loses the progress.
## - Write: the config into `<name>.tmp`; the main file, when it reads whole, copied
##   to `<name>.bak` (one copy: the main's state before this write); the .tmp then
##   takes the main's place (RENAME_TRIES tries RENAME_WAIT_MS apart: an antivirus
##   or an indexer may hold the fresh .tmp). A broken main never becomes the copy,
##   and the copy is never taken away by a write (§8ы.5а, the critic: two renames
##   failed in a row once left neither main nor copy).
## - Read: the main; it there but unreadable, or empty with no version - its .bak
##   (a warning once, `restored` for the menu's line), written back as the main at
##   once (§8ы.5а: the line once, not every launch); no main - none (a new game: it
##   was removed on purpose - «Новая игра», a test), unless a .tmp lies there (a
##   write cut short: then the .bak). The .tmp read only when neither the main nor
##   the .bak reads and it is whole.
## - Version: [save] version, VERSION now. A file with none is version 1 (the
##   format up to task 21) and migrate() brings it up in memory, every key as it
##   was; the version is written with the next write. A file of a newer version
##   than the game is read as it is and never written over (refused, a warning
##   once); is_newer() for the menu's line; set_aside() keeps it as `<name>.v<N>`.
## No autoload here: MetaStore (compiled with the tests' runner) and Settings use it.
class_name SaveFile
extends RefCounted

enum Status { NONE, OK, RESTORED, NEWER }

## 3: §8яг.4 (225a740) - the breakthroughs the passes of the whole game.
const VERSION := 3
const SECTION := "save"
const VERSION_KEY := "version"
const TMP := ".tmp"
const BAK := ".bak"
## §8ы.5а: the .tmp's rename into the main tried this often, this far apart.
const RENAME_TRIES := 3
const RENAME_WAIT_MS := 50

## Set when a file was read from its copy; the menu shows its line once (take_restored()).
static var restored: bool = false
## The paths warned about this launch (one warning each: "<path>:<what>").
static var _warned: Dictionary = {}
## The last read's status by path.
static var _status: Dictionary = {}
## The tests' stand-in for the rename (a held file): (from, to) -> Error; none, the real one.
static var _rename: Callable = Callable()


## The version of `config`: 1 with none (the format before §8ы).
static func version_of(config: ConfigFile) -> int:
	return int(config.get_value(SECTION, VERSION_KEY, 1))


## Reads `path` (see above): the config, empty with none.
static func read(path: String) -> ConfigFile:
	var config := _sound(path)
	var status := Status.OK
	if config == null:
		var cut_short := FileAccess.file_exists(path + TMP)
		var from := path + BAK
		if FileAccess.file_exists(path) or cut_short:
			config = _sound(from)
			if config == null:
				# §8ы.5а: neither the main nor the copy - the .tmp, whole.
				from = path + TMP
				config = _sound(from)
		if config == null:
			_status[path] = Status.NONE
			return ConfigFile.new()
		status = Status.RESTORED
		if _warn(path, "restored", "SaveFile: %s %s - read from %s" % [path, "cut short" if cut_short and not FileAccess.file_exists(path) else "unreadable", from]):
			restored = true
		# §8ы.5а: written back as the main at once (the menu's line once).
		if version_of(config) <= VERSION:
			var copy := ConfigFile.new()
			copy.parse(config.encode_to_text())
			write(copy, path)
	var version := version_of(config)
	if version > VERSION:
		status = Status.NEWER
		_warn(path, "newer", "SaveFile: %s is of version %d, newer than the game's %d - read, never written over" % [path, version, VERSION])
	elif version < VERSION:
		migrate(config, version)
	_status[path] = status
	return config


## The status of the last read of `path` (NONE before one).
static func status_of(path: String) -> Status:
	return _status.get(path, Status.NONE)


## Rules §8ы.3: `config` of version `from` brought to VERSION, every key as it
## was. 1 -> 2: the keys stay as they are (version 1 is the format up to now).
## 2 -> 3 (§8яг.4, the author: «прорыв это ПРОХОД ВСЕЙ ИГРЫ»): a meta file's
## breakthroughs recounted from its passes, min(passes, MetaStore.BREAKTHROUGHS_MAX)
## - the Trio's taken back; the rest as it was.
static func migrate(config: ConfigFile, from: int) -> void:
	if from <= 2 and config.has_section_key(MetaStore.STORY_SECTION, MetaStore.BREAKTHROUGHS_KEY):
		var passes := maxi(int(config.get_value(MetaStore.STORY_SECTION, MetaStore.PASSES_KEY, 0)), 0)
		config.set_value(MetaStore.STORY_SECTION, MetaStore.BREAKTHROUGHS_KEY, mini(passes, MetaStore.BREAKTHROUGHS_MAX))
	config.set_value(SECTION, VERSION_KEY, VERSION)


## Writes `config` to `path` (see above); refused over a newer file. OK or the error.
static func write(config: ConfigFile, path: String) -> Error:
	var on_disk := _sound(path)
	if on_disk != null and version_of(on_disk) > VERSION:
		_warn(path, "refused", "SaveFile: %s is of a newer version - not written" % path)
		return ERR_UNAUTHORIZED
	config.set_value(SECTION, VERSION_KEY, VERSION)
	var tmp := path + TMP
	var error := config.save(tmp)
	if error != OK:
		return error
	var bak := path + BAK
	if on_disk != null:
		error = DirAccess.copy_absolute(_global(path), _global(bak))
		if error != OK:
			return error
	# §8ы.5а: the copy never taken away here - with no main it may be all there is.
	if FileAccess.file_exists(path):
		error = DirAccess.remove_absolute(_global(path))
		if error != OK:
			return error
	for attempt in RENAME_TRIES:
		error = _move(tmp, path)
		if error == OK:
			return OK
		if attempt + 1 < RENAME_TRIES:
			OS.delay_msec(RENAME_WAIT_MS)
	push_warning("SaveFile: %s not renamed into %s (%s) - its copy and the .tmp kept" % [tmp, path, error_string(error)])
	# Warned here: the callers say nothing more of it.
	return ERR_BUSY


static func _move(from: String, to: String) -> Error:
	if _rename.is_valid():
		return _rename.call(from, to)
	return DirAccess.rename_absolute(_global(from), _global(to))


## True when the file at `path` is of a newer version than the game.
static func is_newer(path: String) -> bool:
	if path.is_empty():
		return false
	var config := _sound(path)
	return config != null and version_of(config) > VERSION


## The file, its copy and a .tmp gone (a new game). A newer file is set aside
## first (set_aside()): never lost.
static func wipe(path: String) -> void:
	if is_newer(path):
		set_aside(path)
	for target in [path, path + BAK, path + TMP]:
		if FileAccess.file_exists(target):
			var error := DirAccess.remove_absolute(_global(target))
			if error != OK:
				push_error("SaveFile: cannot remove %s (%s)" % [target, error_string(error)])
	_status.erase(path)


## Rules §8ы.3 (the lead's (a)): a newer file kept as `<path>.v<N>` (`.v<N>.2`
## and on when that is taken). The new name, "" when there was none.
static func set_aside(path: String) -> String:
	var config := _sound(path)
	if config == null:
		return ""
	var aside := "%s.v%d" % [path, version_of(config)]
	var at := 2
	while FileAccess.file_exists(aside):
		aside = "%s.v%d.%d" % [path, version_of(config), at]
		at += 1
	var error := DirAccess.rename_absolute(_global(path), _global(aside))
	if error != OK:
		push_error("SaveFile: cannot set %s aside (%s)" % [path, error_string(error)])
		return ""
	return aside


## Forgets this launch's warnings, statuses and the restored mark (the tests).
static func reset() -> void:
	restored = false
	_warned.clear()
	_status.clear()
	_rename = Callable()


## True once after a file was read from its copy (the menu's line), then false.
static func take_restored() -> bool:
	var was := restored
	restored = false
	return was


## `path` read whole: there, parsed, not empty (an empty file with no version is broken).
static func _sound(path: String) -> ConfigFile:
	if path.is_empty() or not FileAccess.file_exists(path):
		return null
	var config := ConfigFile.new()
	if config.load(path) != OK or config.get_sections().is_empty():
		return null
	return config


static func _warn(path: String, what: String, text: String) -> bool:
	var key := "%s:%s" % [path, what]
	if _warned.has(key):
		return false
	_warned[key] = true
	push_warning(text)
	return true


static func _global(path: String) -> String:
	return ProjectSettings.globalize_path(path)
