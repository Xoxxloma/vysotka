## Acceptance, rules 8y with 8y.5a (task 21, idea 12, D-069; game-developer's 01e9f7a, 0054ae6,
## ccbc17f, 58131e7, f88235a): the save files that never lose the progress.
## 1: a write - `.tmp`, the main to `.bak`, the `.tmp` the main; one copy.
## 2: a broken main - its `.bak` read (and written back as the main); no main - a new game, even
##    with a `.bak` there (5a); a `.tmp` left beside a good main - ignored.
## 3: a file of version 1 read with every key; version 2 on the next write.
## 5a (the critic): two renames failed in a row never take the copy away - with no main a write
##    leaves the `.bak`; the next read gives the data of the copy.
## Mutation (the lead): the `.bak` deleted by a write when the main is missing.
## SaveFile on files of the test's own in user:// (its APPDATA the gate's); its rename's stand-in
## SaveFile._rename for a held file.
extends "res://tests/qa/qa_base.gd"

const MARK := "class_name SaveFile"


func _path() -> String:
	return "user://qa_save21_%d.cfg" % OS.get_process_id()


func _clean() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_path() + suffix))
	(SaveFile as Script).call(&"reset")


func _config(value: int) -> ConfigFile:
	var config := ConfigFile.new()
	config.set_value("meta", "scrap", value)
	return config


func _write(value: int) -> Error:
	return (SaveFile as Script).call(&"write", _config(value), _path())


func _read_scrap() -> int:
	var config: ConfigFile = (SaveFile as Script).call(&"read", _path())
	return int(config.get_value("meta", "scrap", -1))


static func _there(path: String) -> bool:
	return FileAccess.file_exists(path)


## 1, 2: two writes - the main the second, the .bak the first, no .tmp; the main broken - the
## .bak's data, the main written back from it; a .tmp beside a good main ignored.
func test_the_copy_reads_when_the_main_is_broken() -> bool:
	if not awaits_text(MARK, "rules 8y.1-2: the copy"):
		return true
	_clean()
	check_eq(_write(10), OK, "control: the first write")
	check_eq(_write(20), OK, "control: the second write")
	check(_there(_path()) and _there(_path() + ".bak") and not _there(_path() + ".tmp"), "§8ы.1 the main and its copy, no .tmp left")
	check_eq(_read_scrap(), 20, "§8ы.1 the main the last write")
	var copy := ConfigFile.new()
	check(copy.load(_path() + ".bak") == OK and int(copy.get_value("meta", "scrap", -1)) == 10, "§8ы.1 the copy the write before")
	# The main broken: empty, no version (§8ы.2; a garbled one logs the parser's ERROR, which the
	# gate counts against the step).
	var broken := FileAccess.open(_path(), FileAccess.WRITE)
	broken.close()
	(SaveFile as Script).call(&"reset")
	check_eq(_read_scrap(), 10, "§8ы.2 a broken main: the copy's data")
	var back := ConfigFile.new()
	check(back.load(_path()) == OK and int(back.get_value("meta", "scrap", -1)) == 10, "§8ы.5а the copy written back as the main at once")
	# A .tmp left beside a good main: ignored.
	var stray := _config(99)
	stray.save(_path() + ".tmp")
	(SaveFile as Script).call(&"reset")
	check_eq(_read_scrap(), 10, "§8ы.6 a .tmp left beside a good main is ignored")
	_clean()
	return true


## 2 with 5a: no main - a new game, even with a .bak there.
func test_no_main_is_a_new_game_even_with_a_copy() -> bool:
	if not awaits_text(MARK, "rules 8y.5a: no main"):
		return true
	_clean()
	_write(10)
	_write(20)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_path()))
	(SaveFile as Script).call(&"reset")
	check(_there(_path() + ".bak"), "control: the copy there")
	check_eq(_read_scrap(), -1, "§8ы.5а no main, no .tmp: a new game, the copy not read")
	_clean()
	return true


## 3: a file of version 1 (no [save] version) - every key read; the game's version after the next write.
func test_version_1_read_with_every_key() -> bool:
	if not awaits_text(MARK, "rules 8y.3: version 1"):
		return true
	_clean()
	var old := ConfigFile.new()
	old.set_value("meta", "scrap", 77)
	old.set_value("story", "returns", 3)
	old.set_value("perks", "health", 2)
	old.save(_path())
	var read: ConfigFile = (SaveFile as Script).call(&"read", _path())
	check_eq(int(read.get_value("meta", "scrap", -1)), 77, "§8ы.3 version 1: meta/scrap as it was")
	check_eq(int(read.get_value("story", "returns", -1)), 3, "§8ы.3 version 1: story/returns as it was")
	check_eq(int(read.get_value("perks", "health", -1)), 2, "§8ы.3 version 1: perks/health as it was")
	(SaveFile as Script).call(&"write", read, _path())
	var after := ConfigFile.new()
	after.load(_path())
	# The game's version (2 in §8ы.3; 3 since 8ya-g.4's recount of the breakthroughs, 5fef78b).
	check_eq(int(after.get_value("save", "version", 1)), SaveFile.VERSION, "§8ы.3, §8яг.4 the game's version (%d) on the next write" % SaveFile.VERSION)
	check(SaveFile.VERSION >= 2, "control: the version 2 or later: %d" % SaveFile.VERSION)
	check_eq(int(after.get_value("story", "returns", -1)), 3, "§8ы.3 the keys kept through it")
	_clean()
	return true


## 5a (the critic): the main's rename held twice in a row - the copy stays (with no main a
## write never takes it away), the next read gives the copy's data.
func test_two_held_renames_never_take_the_copy() -> bool:
	if not awaits_text(MARK, "rules 8y.5a: two held renames"):
		return true
	_clean()
	_write(10)
	_write(20)
	SaveFile._rename = func(_from: String, _to: String) -> Error: return ERR_BUSY
	check(_write(30) != OK, "control: the first held rename fails")
	check(not _there(_path()) and _there(_path() + ".bak") and _there(_path() + ".tmp"), "control: no main, its copy and the .tmp")
	check(_write(40) != OK, "control: the second held rename fails")
	check(_there(_path() + ".bak"), "§8ы.5а (M) with no main a write leaves the copy")
	(SaveFile as Script).call(&"reset")
	check_eq(_read_scrap(), 20, "§8ы.5а the next read: the copy's data (the main's before the first held write)")
	_clean()
	return true
