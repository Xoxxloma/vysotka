## What lasts between launches of the game (rules §8а.14, task 6; §8л, task 17):
## the scrap, the steps bought from the three in the shelter and the scrap paid
## for each, the teacher's tasks done, the tier reached - in user://meta.cfg. A
## death keeps it, a new run keeps it. `path` is a static so a test can point it
## elsewhere and never touch the author's file (TestCase.pin gives every test an
## empty one of its own, §8л.7). No autoload here: test_case.gd compiles before
## the autoloads exist and calls this.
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
## Rules §8л.7: the steps bought (id -> steps), the scrap paid for each step
## (a list of [id, step, price], the reset gives back just that), the teacher's
## tasks done (ids) and the tier the player has reached (1 till the first win
## over the boss of tier 1, §8л.3).
const STEPS_SECTION := "steps"
const PAID_KEY := "paid"
const TASKS_KEY := "tasks_done"
const TIER_KEY := "tier_reached"
## Rules §8н.9, §8н.11: the story's counters (game-developer's keys) live here.
const STORY_SECTION := "story"

## Where the meta lives; a test may set its own ("" means the default of this run).
static var path: String = ""
## Polish backlog 29 (task 46): the file read once while a holder keeps it (hold():
## the run's director in a fight and its cleared room) - every kill read it from
## the disk (Archive.open_for, «Подпитка», «Шлейф» on each dash), 1.5-8 ms each.
## Gone with any write of MetaStore's, a new file, the holder's end or its leaving
## the tree, and when the file on the disk is not the one read (gone, or changed
## since: its time - a test deletes or writes it past MetaStore, QA's warning);
## with no holder every read is the disk's.
static var _cache: ConfigFile = null
static var _cache_file: String = ""
static var _cache_stamp: int = -1
static var _holder: WeakRef = null
## Rules §8яс.24 (task 63.2б): a run of one style - its purchases a preset's (id ->
## steps), not the file's, while that run lives (lay_preset; the file untouched).
static var _preset_steps: Dictionary = {}
static var _preset_run: WeakRef = null


## The file used now.
static func file() -> String:
	if path != "":
		return path
	return HEADLESS_PATH if DisplayServer.get_name() == "headless" else DEFAULT_PATH


## Rules §8ы (task 21): read and written through SaveFile - a .tmp, one .bak,
## the version; a newer file never written over.
static func _read() -> ConfigFile:
	if not _held():
		_cache = null
		return SaveFile.read(file())
	if _cache == null or _cache_file != file() or _cache_stamp != _stamp(file()):
		_cache = SaveFile.read(file())
		_cache_file = file()
		_cache_stamp = _stamp(file())
	return _cache


## The file's mark on the disk for the cache: its time changed, -1 with none.
static func _stamp(at: String) -> int:
	return FileAccess.get_modified_time(at) if FileAccess.file_exists(at) else -1


## Backlog 29: reads kept in memory while `holder` stands in the tree (null: none,
## every read the disk's); a new holder starts afresh.
static func hold(holder: Node) -> void:
	var now: Node = _holder.get_ref() as Node if _holder != null else null
	if now == holder:
		return
	_holder = weakref(holder) if holder != null else null
	_cache = null


## Backlog 29: the file changed past MetaStore (MetaPresets.restore's bytes): read afresh.
static func forget() -> void:
	_cache = null


static func _held() -> bool:
	var node: Node = _holder.get_ref() as Node if _holder != null else null
	return node != null and node.is_inside_tree()


static func _write(config: ConfigFile) -> void:
	_cache = null
	var error := SaveFile.write(config, file())
	# A newer file's refusal and a held .tmp (ERR_BUSY) are SaveFile's warnings.
	if error != OK and error != ERR_UNAUTHORIZED and error != ERR_BUSY:
		push_error("MetaStore: cannot write %s (%s)" % [file(), error_string(error)])


## The scrap saved; 0 when there is no file yet.
static func scrap() -> int:
	return maxi(int(_read().get_value(SECTION, SCRAP_KEY, 0)), 0)


## Adds `amount` (it may be negative, never under 0) and writes it. The scrap now.
static func add_scrap(amount: int) -> int:
	var config := _read()
	var now := maxi(int(config.get_value(SECTION, SCRAP_KEY, 0)) + amount, 0)
	config.set_value(SECTION, SCRAP_KEY, now)
	_write(config)
	return now


## How many times the player has entered the boss's room, in every launch.
static func boss_attempts() -> int:
	return int(_read().get_value(SECTION, BOSS_ATTEMPTS_KEY, 0))


## One more fight with the boss: the count now.
static func add_boss_attempt() -> int:
	var config := _read()
	var now := int(config.get_value(SECTION, BOSS_ATTEMPTS_KEY, 0)) + 1
	config.set_value(SECTION, BOSS_ATTEMPTS_KEY, now)
	_write(config)
	return now


## True once the player has met the boss of the tier, in any launch.
static func boss_met() -> bool:
	return bool(_read().get_value(SECTION, BOSS_MET_KEY, false))


## The player has met the boss: kept between launches.
static func set_boss_met() -> void:
	var config := _read()
	if bool(config.get_value(SECTION, BOSS_MET_KEY, false)):
		return
	config.set_value(SECTION, BOSS_MET_KEY, true)
	_write(config)


## Task 67 (run/card_levels.gd): a counter of [meta] - the runs begun, the wins over
## a tier's boss (CardLevels' keys); 0 with none.
static func count(key: String) -> int:
	return maxi(int(_read().get_value(SECTION, key, 0)), 0)


## One more of counter `key`; the count now.
static func add_count(key: String) -> int:
	var config := _read()
	var now := maxi(int(config.get_value(SECTION, key, 0)), 0) + 1
	config.set_value(SECTION, key, now)
	_write(config)
	return now


## True when the save has any of counters `keys` at all (a save of before task 67 none).
static func has_any_count(keys: Array) -> bool:
	var config := _read()
	for key: String in keys:
		if config.has_section_key(SECTION, key):
			return true
	return false


## Counters `values` (key -> count) set in one write.
static func set_counts(values: Dictionary) -> void:
	var config := _read()
	for key: String in values:
		config.set_value(SECTION, key, maxi(int(values[key]), 0))
	_write(config)


# --- §8л: the steps, the scrap paid, the tasks, the tier ----------------------------

## The steps of `id` bought (0 none); in a run of one style the preset's (§8яс.24).
static func steps(id: StringName) -> int:
	if preset_on():
		return maxi(int(_preset_steps.get(id, 0)), 0)
	return maxi(int(_read().get_value(STEPS_SECTION, String(id), 0)), 0)


## Rules §8яс.24 (task 63.2б): `run`'s purchases are `preset`'s (id -> steps) while
## it lives - the shelter's screens, the buys and the file stay the save's; null off.
static func lay_preset(run: RefCounted, preset: Dictionary) -> void:
	_preset_run = weakref(run) if run != null else null
	_preset_steps = preset.duplicate() if run != null else {}


## True while a run's purchases are a preset's (lay_preset).
static func preset_on() -> bool:
	return _preset_run != null and _preset_run.get_ref() != null


## Every purchase's steps now: id -> steps (those above 0); the preset's while on.
static func all_steps() -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	if preset_on():
		for id: StringName in _preset_steps:
			if int(_preset_steps[id]) > 0:
				out[id] = int(_preset_steps[id])
		return out
	var config := _read()
	if config.has_section(STEPS_SECTION):
		for key in config.get_section_keys(STEPS_SECTION):
			var count := int(config.get_value(STEPS_SECTION, key, 0))
			if count > 0:
				out[StringName(key)] = count
	return out


## Sets the steps of `id` with no scrap paid (a test's start, F1); 0 takes it away.
static func set_steps(id: StringName, count: int) -> void:
	var config := _read()
	if count > 0:
		config.set_value(STEPS_SECTION, String(id), count)
	elif config.has_section_key(STEPS_SECTION, String(id)):
		config.erase_section_key(STEPS_SECTION, String(id))
	_write(config)


## A step of `id` bought for `price`: the steps one more, the scrap taken, the
## price remembered for the reset. The scrap now.
static func buy_step(id: StringName, price: int) -> int:
	var config := _read()
	var step := maxi(int(config.get_value(STEPS_SECTION, String(id), 0)), 0) + 1
	config.set_value(STEPS_SECTION, String(id), step)
	var paid: Array = config.get_value(SECTION, PAID_KEY, [])
	paid.append([String(id), step, price])
	config.set_value(SECTION, PAID_KEY, paid)
	var now := maxi(int(config.get_value(SECTION, SCRAP_KEY, 0)) - price, 0)
	config.set_value(SECTION, SCRAP_KEY, now)
	_write(config)
	return now


## The scrap paid for every step bought so far (what the reset gives back).
static func spent() -> int:
	var total := 0
	for entry: Array in _read().get_value(SECTION, PAID_KEY, []):
		total += int(entry[2])
	return total


## The purchases so far, in order: each [id, step, price].
static func paid() -> Array:
	return _read().get_value(SECTION, PAID_KEY, [])


## The scrap paid for the steps of every purchase but those in `keep`.
static func spent_but(keep: Array[StringName]) -> int:
	var total := 0
	for entry: Array in _read().get_value(SECTION, PAID_KEY, []):
		if not keep.has(StringName(entry[0])):
			total += int(entry[2])
	return total


## Rules §8л.6: every step gone but those of `keep` (the notebook's pages stay
## open), the scrap paid for them back; the tasks done and the tier stay. The
## scrap given back.
static func refund_all(keep: Array[StringName] = []) -> int:
	var config := _read()
	var back := 0
	var kept: Array = []
	for entry: Array in config.get_value(SECTION, PAID_KEY, []):
		if keep.has(StringName(entry[0])):
			kept.append(entry)
		else:
			back += int(entry[2])
	if config.has_section(STEPS_SECTION):
		for key in config.get_section_keys(STEPS_SECTION):
			if not keep.has(StringName(key)):
				config.erase_section_key(STEPS_SECTION, key)
	if kept.is_empty():
		if config.has_section_key(SECTION, PAID_KEY):
			config.erase_section_key(SECTION, PAID_KEY)
	else:
		config.set_value(SECTION, PAID_KEY, kept)
	config.set_value(SECTION, SCRAP_KEY, maxi(int(config.get_value(SECTION, SCRAP_KEY, 0)), 0) + back)
	_write(config)
	return back


## The teacher's tasks done, in the order they were done.
static func tasks_done() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in _read().get_value(SECTION, TASKS_KEY, []):
		out.append(StringName(id))
	return out


## `id` done: kept for ever. False when it was done before.
static func add_task_done(id: StringName) -> bool:
	var config := _read()
	var done: Array = config.get_value(SECTION, TASKS_KEY, [])
	if done.has(String(id)):
		return false
	done.append(String(id))
	config.set_value(SECTION, TASKS_KEY, done)
	_write(config)
	return true


## The tier the player has reached (§8л.3): 1 at first, 2 after the first win
## over the boss of tier 1.
static func tier_reached() -> int:
	return maxi(int(_read().get_value(SECTION, TIER_KEY, 1)), 1)


## The player has reached `tier` (never down).
static func reach_tier(tier: int) -> void:
	var config := _read()
	if int(config.get_value(SECTION, TIER_KEY, 1)) >= tier:
		return
	config.set_value(SECTION, TIER_KEY, tier)
	_write(config)


## F1 «сбросить мету» (§8л.8): the steps, the scrap paid for them, the tasks and
## the tier wiped; the scrap kept as it is.
static func wipe_progress() -> void:
	var config := _read()
	if config.has_section(STEPS_SECTION):
		config.erase_section(STEPS_SECTION)
	for key: String in [PAID_KEY, TASKS_KEY, TIER_KEY]:
		if config.has_section_key(SECTION, key):
			config.erase_section_key(SECTION, key)
	_write(config)


# --- §8н.2: the save (task 19) ------------------------------------------------

## Rules §8н.2: a game has begun - scrap, a purchase, a task done, a tier past the
## first, the boss met or a story counter (the section `story`, game-developer's)
## not 0. The main menu's «Продолжить» stands on it.
static func has_progress() -> bool:
	var config := _read()
	if int(config.get_value(SECTION, SCRAP_KEY, 0)) > 0 or not all_steps().is_empty():
		return true
	if not (config.get_value(SECTION, TASKS_KEY, []) as Array).is_empty() or int(config.get_value(SECTION, TIER_KEY, 1)) > 1:
		return true
	if bool(config.get_value(SECTION, BOSS_MET_KEY, false)):
		return true
	if config.has_section(STORY_SECTION):
		for key in config.get_section_keys(STORY_SECTION):
			var value: Variant = config.get_value(STORY_SECTION, key)
			if (value is int or value is float or value is bool) and float(value) != 0.0:
				return true
	return false


## Rules §8н.2, §8н.15б: «Новая игра» - the whole file gone (the scrap, the
## purchases, the tasks, the tier, the boss's keys, the story's counters and any
## key to come); the settings live elsewhere and stay. §8ы: its copy and a .tmp
## too (no «restored» of the old game); a newer file set aside, never lost.
static func new_game() -> void:
	_cache = null
	SaveFile.wipe(file())


# --- the story (task 19, rules §8н.9, 11) -----------------------------------------

## Rules §8н.9: the returns to the shelter from a run (a death, a victory, the
## menu mid-run); §8н.11: the breakthroughs, 0-4.
const RETURNS_KEY := "returns"
const BREAKTHROUGHS_KEY := "breakthroughs"
## Rules §8ф.4 (task 21, idea 6): the passes - runs won on the roof (story/passes).
const PASSES_KEY := "passes"
const BREAKTHROUGHS_MAX := 4


## Rules §8н.9: how many times the hero has come back to the shelter from a run.
## Rules §8ц (task 21, idea 8): the house's memory - its section of the save.
const HOUSE_SECTION := "house"


static func house_value(key: String, fallback: Variant) -> Variant:
	return _read().get_value(HOUSE_SECTION, key, fallback)


static func set_house_value(key: String, value: Variant) -> void:
	var config := _read()
	config.set_value(HOUSE_SECTION, key, value)
	_write(config)


## F1 «сбросить память дома»: the section gone.
static func house_wipe() -> void:
	var config := _read()
	if config.has_section(HOUSE_SECTION):
		config.erase_section(HOUSE_SECTION)
		_write(config)


## Task 27 §3: a mark of the story's (the save's [story] <key>, true or false):
## the intro comic seen (StoryDirector.INTRO_SEEN).
static func story_flag(key: String) -> bool:
	return bool(_read().get_value(STORY_SECTION, key, false))


static func set_story_flag(key: String, on: bool) -> void:
	var config := _read()
	config.set_value(STORY_SECTION, key, on)
	_write(config)


static func story_returns() -> int:
	return maxi(int(_read().get_value(STORY_SECTION, RETURNS_KEY, 0)), 0)


## One more return to the shelter; the count now.
static func add_story_return() -> int:
	var config := _read()
	var now := maxi(int(config.get_value(STORY_SECTION, RETURNS_KEY, 0)), 0) + 1
	config.set_value(STORY_SECTION, RETURNS_KEY, now)
	_write(config)
	return now


## Rules §8н.9 and R-88: the save has come back from a run - a return counted, or
## progress from before §8н (scrap, a purchase): the three there, no hall. A clean
## file (a new game) has not.
static func has_returned() -> bool:
	return story_returns() > 0 or scrap() > 0 or not all_steps().is_empty()


## Rules §8ф.4: the passes so far - the core's falls.
static func passes() -> int:
	return maxi(int(_read().get_value(STORY_SECTION, PASSES_KEY, 0)), 0)


## One more pass (the core fell); the count now.
static func add_pass() -> int:
	var config := _read()
	var now := maxi(int(config.get_value(STORY_SECTION, PASSES_KEY, 0)), 0) + 1
	config.set_value(STORY_SECTION, PASSES_KEY, now)
	_write(config)
	return now


## Rules §8н.11: the breakthroughs so far (0-4) - §8яг.1: the passes of the
## whole game (a save of before recounted by SaveFile.migrate, version 3).
static func breakthroughs() -> int:
	return clampi(int(_read().get_value(STORY_SECTION, BREAKTHROUGHS_KEY, 0)), 0, BREAKTHROUGHS_MAX)


static func set_breakthroughs(count: int) -> void:
	var config := _read()
	config.set_value(STORY_SECTION, BREAKTHROUGHS_KEY, clampi(count, 0, BREAKTHROUGHS_MAX))
	_write(config)


## Rules §8х.5-6 (task 21, idea 7): the ending chosen on the roof - "" none yet,
## ENDING_WAKE («очнуться»: the game ends, only «Новая игра»), ENDING_STAY
## («остаться»: runs with no end, no light, no breakthroughs, no leaks).
const ENDING_KEY := "ending"
const ENDING_WAKE := "wake"
const ENDING_STAY := "stay"


static func ending() -> String:
	return str(_read().get_value(STORY_SECTION, ENDING_KEY, ""))


## `end` one of ENDING_WAKE, ENDING_STAY, or "" (F1 «сбросить концовку»).
static func set_ending(end: String) -> void:
	var config := _read()
	config.set_value(STORY_SECTION, ENDING_KEY, end)
	_write(config)


# --- the first meeting's hints (the author's plan 26, А9) -------------------------

## FirstHints' ids shown in this save: [hints] <id> = true. «Новая игра» wipes it
## with the rest; F1 «сбросить подсказки» (hints_wipe) alone. No progress of the
## game (has_progress does not read it).
const HINTS_SECTION := "hints"


static func hint_seen(id: StringName) -> bool:
	return bool(_read().get_value(HINTS_SECTION, String(id), false))


static func set_hint_seen(id: StringName) -> void:
	var config := _read()
	config.set_value(HINTS_SECTION, String(id), true)
	_write(config)


static func hints_wipe() -> void:
	var config := _read()
	if config.has_section(HINTS_SECTION):
		config.erase_section(HINTS_SECTION)
		_write(config)


# --- the teacher's archive (task 21, idea 9, rules §8ч) ---------------------------

## Rules §8ч: what the archive holds - [archive] "notes" (the notes found, their
## numbers), "notes_read", "cards" (the roles whose cards are open), "cards_read".
## Archive is its reader; «Новая игра» wipes it with the rest of meta.cfg.
const ARCHIVE_SECTION := "archive"
const ARCHIVE_LISTS: Array[String] = ["notes", "notes_read", "cards", "cards_read"]


## The list `key` of the archive (one of ARCHIVE_LISTS): its items as strings.
static func archive_list(key: String) -> PackedStringArray:
	return PackedStringArray(_read().get_value(ARCHIVE_SECTION, key, PackedStringArray()))


## `item` added to the archive's list `key` (once); false when it was there.
static func archive_add(key: String, item: String) -> bool:
	var config := _read()
	var list := PackedStringArray(config.get_value(ARCHIVE_SECTION, key, PackedStringArray()))
	if list.has(item):
		return false
	list.append(item)
	config.set_value(ARCHIVE_SECTION, key, list)
	_write(config)
	return true


# --- the talks (task 20, rules §8о.2) ---------------------------------------------

## What the three have said (Dialogues.opening): [talks] <who>/<key> -> int.
const TALKS_SECTION := "talks"


static func talk_value(who: StringName, key: String, fallback: int = 0) -> int:
	return int(_read().get_value(TALKS_SECTION, "%s/%s" % [who, key], fallback))


static func set_talk_value(who: StringName, key: String, value: int) -> void:
	var config := _read()
	config.set_value(TALKS_SECTION, "%s/%s" % [who, key], value)
	_write(config)


## Rules §8о.2 (the critic's review): the run that ended last - how ("death",
## "victory"), its rooms done, the rooms of the run before it, its scrap - for
## the lines that must be true ([last_run]).
const LAST_RUN_SECTION := "last_run"


static func last_run() -> Dictionary:
	var config := _read()
	var out := {}
	if config.has_section(LAST_RUN_SECTION):
		for key in config.get_section_keys(LAST_RUN_SECTION):
			out[key] = config.get_value(LAST_RUN_SECTION, key)
	return out


## A run ended `end` with `rooms` done and `scrap` brought: the run before's rooms kept.
# --- the run on now (rules §8ы.5, task 21) ---------------------------------------------

## Rules §8ы.5: the mark of a run on now (run/in_progress) and what it has done
## so far - {rooms, scrap, house: the house's count of it}; set as it leaves the
## shelter, kept after each room cleared, gone as it ends. {} with none.
const RUN_SECTION := "run"
const IN_PROGRESS_KEY := "in_progress"


static func run_in_progress() -> Dictionary:
	var info: Variant = _read().get_value(RUN_SECTION, IN_PROGRESS_KEY, {})
	return info if info is Dictionary else {}


static func set_run_in_progress(info: Dictionary) -> void:
	var config := _read()
	config.set_value(RUN_SECTION, IN_PROGRESS_KEY, info)
	_write(config)


static func clear_run_in_progress() -> void:
	var config := _read()
	if not config.has_section_key(RUN_SECTION, IN_PROGRESS_KEY):
		return
	config.erase_section_key(RUN_SECTION, IN_PROGRESS_KEY)
	_write(config)


## Task 27 §3 (ShelterTalks, the three's lines as the hero comes back): with
## `facts` the run's own - killer (what killed him: a role, "works" on tier 2,
## "breakdown", "fall"; "" none), reach ("t1", "trio", "t2"), psy ("low",
## "high", "break"; "" between), place (where he died: "<tier>:<room>") - and
## what follows from the save: record (more rooms than the best of all runs
## before, a run before there), best_rooms, streak (deaths in a row at one
## place; a victory or another place starts it over), reach_best (the furthest
## of all: "t1" < "trio" < "t2").
static func note_run_end(end: String, rooms: int, scrap: int, facts: Dictionary = {}) -> void:
	var config := _read()
	config.set_value(LAST_RUN_SECTION, "rooms_before", int(config.get_value(LAST_RUN_SECTION, "rooms", 0)))
	config.set_value(LAST_RUN_SECTION, "end", end)
	config.set_value(LAST_RUN_SECTION, "rooms", rooms)
	config.set_value(LAST_RUN_SECTION, "scrap", scrap)
	var best := int(config.get_value(LAST_RUN_SECTION, "best_rooms", -1))
	config.set_value(LAST_RUN_SECTION, "record", best >= 0 and rooms > best)
	config.set_value(LAST_RUN_SECTION, "best_rooms", maxi(best, rooms))
	var place := str(facts.get("place", ""))
	var before := str(config.get_value(LAST_RUN_SECTION, "place", ""))
	var streak := int(config.get_value(LAST_RUN_SECTION, "streak", 0))
	if end != "death" or place.is_empty():
		streak = 0
	elif place == before and streak > 0:
		streak += 1
	else:
		streak = 1
	config.set_value(LAST_RUN_SECTION, "streak", streak)
	config.set_value(LAST_RUN_SECTION, "place", place if end == "death" else "")
	for key: String in ["killer", "reach", "psy"]:
		config.set_value(LAST_RUN_SECTION, key, str(facts.get(key, "")))
	var reach := str(facts.get("reach", ""))
	if REACHES.find(reach) > REACHES.find(str(config.get_value(LAST_RUN_SECTION, "reach_best", ""))):
		config.set_value(LAST_RUN_SECTION, "reach_best", reach)
	_write(config)


## How far a run went, the nearer first (note_run_end's reach_best).
const REACHES: Array[String] = ["t1", "trio", "t2", "t3", "t4"]


## Task 27 §3: F1 «сбросить услышанное» - what the three have said forgotten
## (the section [talks]: the first meeting, the lines and talks heard); task 37.1:
## the neighbours' meeting talks and greetings too (NeighbourTalks).
static func reset_talks() -> void:
	var config := _read()
	if config.has_section(TALKS_SECTION):
		config.erase_section(TALKS_SECTION)
		_write(config)


## Task 27 §3: one fact of the last run set as if a run had ended so
## (ShelterTalks.pose: F1 and the tests).
static func set_last_run_fact(key: String, value: Variant) -> void:
	var config := _read()
	config.set_value(LAST_RUN_SECTION, key, value)
	_write(config)


## Task 36.1а (F1's presets, run/meta_presets.gd): the purchases set to `entries`
## ([id, step, price] each) with no scrap paid - each id at its last step, every
## other purchase gone; nothing kept as paid (the engineer's reset gives back no
## scrap that was never paid). The scrap, the tasks, the tier as they were.
static func set_purchases(entries: Array) -> void:
	var config := _read()
	if config.has_section(STEPS_SECTION):
		config.erase_section(STEPS_SECTION)
	for entry: Array in entries:
		config.set_value(STEPS_SECTION, String(entry[0]), int(entry[1]))
	if config.has_section_key(SECTION, PAID_KEY):
		config.erase_section_key(SECTION, PAID_KEY)
	_write(config)
