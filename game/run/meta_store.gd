## What lasts between launches of the game (rules §8а.14, task 6): the scrap,
## in user://meta.cfg. A death keeps it, a new run keeps it; there is nothing to
## spend it on yet. `path` is a static so a test can point it elsewhere and
## never touch the author's file.
class_name MetaStore
extends RefCounted

const DEFAULT_PATH := "user://meta.cfg"
## Without a window (the tests, the gate's smoke and soak) the scrap goes here:
## the game's user folder is the author's, and his file is never touched by them.
const HEADLESS_PATH := "user://meta_headless.cfg"
const SECTION := "meta"
const SCRAP_KEY := "scrap"
## Rules §8а.12: the player has met the boss (her lines on the install screen).
const BOSS_MET_KEY := "boss_met"
## Rules §7а.11: the boss fights so far, in every launch (the attempt she fell on).
const BOSS_ATTEMPTS_KEY := "boss_attempts"

## Where the meta lives; a test may set its own ("" means the default of this run).
static var path: String = ""


## The file used now.
static func file() -> String:
	if path != "":
		return path
	return HEADLESS_PATH if DisplayServer.get_name() == "headless" else DEFAULT_PATH


## The scrap saved; 0 when there is no file yet.
static func scrap() -> int:
	var config := ConfigFile.new()
	if config.load(file()) != OK:
		return 0
	return maxi(int(config.get_value(SECTION, SCRAP_KEY, 0)), 0)


## Adds `amount` (it may be negative, never under 0) and writes it. The scrap now.
static func add_scrap(amount: int) -> int:
	var config := ConfigFile.new()
	config.load(file())
	var now := maxi(int(config.get_value(SECTION, SCRAP_KEY, 0)) + amount, 0)
	config.set_value(SECTION, SCRAP_KEY, now)
	var error := config.save(file())
	if error != OK:
		push_error("MetaStore: cannot write %s (%s)" % [file(), error_string(error)])
	return now


## How many times the player has entered the boss's room, in every launch.
static func boss_attempts() -> int:
	var config := ConfigFile.new()
	if config.load(file()) != OK:
		return 0
	return int(config.get_value(SECTION, BOSS_ATTEMPTS_KEY, 0))


## One more fight with the boss: the count now.
static func add_boss_attempt() -> int:
	var config := ConfigFile.new()
	config.load(file())
	var now := int(config.get_value(SECTION, BOSS_ATTEMPTS_KEY, 0)) + 1
	config.set_value(SECTION, BOSS_ATTEMPTS_KEY, now)
	var error := config.save(file())
	if error != OK:
		push_error("MetaStore: cannot write %s (%s)" % [file(), error_string(error)])
	return now


## True once the player has met the boss of the tier, in any launch.
static func boss_met() -> bool:
	var config := ConfigFile.new()
	if config.load(file()) != OK:
		return false
	return bool(config.get_value(SECTION, BOSS_MET_KEY, false))


## The player has met the boss: kept between launches.
static func set_boss_met() -> void:
	var config := ConfigFile.new()
	config.load(file())
	if bool(config.get_value(SECTION, BOSS_MET_KEY, false)):
		return
	config.set_value(SECTION, BOSS_MET_KEY, true)
	var error := config.save(file())
	if error != OK:
		push_error("MetaStore: cannot write %s (%s)" % [file(), error_string(error)])
