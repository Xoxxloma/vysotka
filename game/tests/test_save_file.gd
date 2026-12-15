## Rules §8ы.1-3, 6 (task 21, idea 12, slice A; D-069): the save files written
## through a .tmp with one .bak, read from the copy when the main is broken (the
## menu's line once), a leftover .tmp never read, a version-1 file (the format up
## to now - this test builds its own sample, never the author's) brought to 2
## with every key as it was, a newer file never written over (the menu's line;
## «Новая игра» sets it aside), settings.cfg the same.
extends TestCase

## A version newer than the game's (§8яг.4 made the game's 3).
const NEWER := SaveFile.VERSION + 1

var _meta := ""
var _settings := ""


func cleanup() -> void:
	for path in [_meta, _settings]:
		if path != "":
			SaveFile.wipe(path)
			for aside in ["%s.v%d" % [path, NEWER], "%s.v%d.2" % [path, NEWER]]:
				if FileAccess.file_exists(aside):
					DirAccess.remove_absolute(ProjectSettings.globalize_path(aside))
	if _settings != "":
		Settings.path = ""
		Settings.reload()
	_meta = ""
	_settings = ""
	SaveFile.reset()
	super()


func _own_meta() -> String:
	_meta = "user://test_save_meta_%d.cfg" % OS.get_process_id()
	SaveFile.wipe(_meta)
	SaveFile.reset()
	MetaStore.path = _meta
	return _meta


func _raw(path: String) -> ConfigFile:
	var config := ConfigFile.new()
	config.load(path)
	return config


func _put(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _menu() -> MainMenu:
	var menu := MainMenu.new()
	add_node(menu)
	return menu


func test_a_write_goes_through_a_tmp_and_keeps_one_copy() -> bool:
	var path := _own_meta()
	MetaStore.add_scrap(5)
	check(FileAccess.file_exists(path), "control: written")
	check(not FileAccess.file_exists(path + SaveFile.TMP), "§8ы.1 no .tmp left")
	check(not FileAccess.file_exists(path + SaveFile.BAK), "the first write: no copy yet")
	check_eq(SaveFile.version_of(_raw(path)), SaveFile.VERSION, "§8ы.3 [save] version 2")
	MetaStore.add_scrap(7)
	check_eq(MetaStore.scrap(), 12, "control: the main")
	check_eq(int(_raw(path + SaveFile.BAK).get_value(MetaStore.SECTION, MetaStore.SCRAP_KEY, -1)), 5, "§8ы.1 the .bak: the state before the write")
	check(not FileAccess.file_exists(path + SaveFile.TMP), "no .tmp left")
	return true


func test_a_broken_main_read_from_its_copy_the_menu_s_line_once() -> bool:
	var path := _own_meta()
	MetaStore.add_scrap(5)
	MetaStore.add_scrap(7)
	_put(path, "[meta\nscrap=12 ]]] not a config")
	check_eq(MetaStore.scrap(), 5, "§8ы.2 a broken main: the .bak's")
	check_eq(SaveFile.status_of(path), SaveFile.Status.RESTORED, "its status")
	check_eq(int(_raw(path).get_value(MetaStore.SECTION, MetaStore.SCRAP_KEY, -1)), 5, "§8ы.5а written back as the main at once")
	var menu := _menu()
	check_eq(menu.save_note(), tr(&"SAVE_RESTORED"), "§8ы.2 the menu's line")
	check(not tr(&"SAVE_RESTORED").is_empty() and tr(&"SAVE_RESTORED") != "SAVE_RESTORED", "its words in the table")
	menu.show_menu()
	check_eq(menu.save_note(), "", "once")
	MetaStore.add_scrap(1)
	check_eq(MetaStore.scrap(), 6, "the next write from the copy's state")
	check_eq(SaveFile.status_of(path), SaveFile.Status.OK, "the main whole again")
	check_eq(int(_raw(path + SaveFile.BAK).get_value(MetaStore.SECTION, MetaStore.SCRAP_KEY, -1)), 5, "§8ы.1 the broken main never made the copy")
	_put(path, "")
	check_eq(MetaStore.scrap(), 5, "§8ы.2 an empty main with no version: the .bak's")
	return true


func test_a_leftover_tmp_never_read_no_main_a_new_game() -> bool:
	var path := _own_meta()
	MetaStore.add_scrap(5)
	MetaStore.add_scrap(7)
	_put(path + SaveFile.TMP, "[save]\nversion=2\n[meta]\nscrap=999\n")
	check_eq(MetaStore.scrap(), 12, "§8ы.6 a leftover .tmp ignored")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	check_eq(MetaStore.scrap(), 5, "no main with a .tmp there - a write cut short: the .bak's")
	check(FileAccess.file_exists(path), "§8ы.5а the copy written back as the main")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path + SaveFile.TMP))
	check_eq(MetaStore.scrap(), 0, "no main, no .tmp (removed on purpose): a new game, the copy not read")
	check_eq(SaveFile.status_of(path), SaveFile.Status.NONE, "its status")
	MetaStore.add_scrap(3)
	check(FileAccess.file_exists(path + SaveFile.BAK), "§8ы.5а a write never takes the copy away")
	return true


func test_two_failed_renames_keep_the_copy_then_the_tmp_is_read() -> bool:
	var path := _own_meta()
	MetaStore.add_scrap(5)
	MetaStore.add_scrap(7)
	var tries := [0]
	SaveFile._rename = func(_from: String, _to: String) -> Error:
		tries[0] += 1
		return ERR_BUSY
	# The .tmp held (an antivirus): the write's rename fails - the main gone, the copy and the .tmp kept.
	MetaStore.add_scrap(1)
	check_eq(int(tries[0]), SaveFile.RENAME_TRIES, "§8ы.5а the rename tried %d times" % SaveFile.RENAME_TRIES)
	check(not FileAccess.file_exists(path) and FileAccess.file_exists(path + SaveFile.TMP), "control: no main, the .tmp there")
	check(FileAccess.file_exists(path + SaveFile.BAK), "the copy kept")
	# A second write, its rename failing again: the copy still there.
	MetaStore.add_scrap(1)
	check(FileAccess.file_exists(path + SaveFile.BAK), "§8ы.5а two failed renames in a row: the copy still there")
	check_eq(int(_raw(path + SaveFile.BAK).get_value(MetaStore.SECTION, MetaStore.SCRAP_KEY, -1)), 12, "its state the one before the failed writes")
	# The copy unreadable too: the whole .tmp is read.
	_put(path + SaveFile.BAK, "]]] broken")
	SaveFile._rename = Callable()
	SaveFile.reset()
	check(MetaStore.scrap() >= 6, "§8ы.5а neither main nor copy: the .tmp read: %d" % MetaStore.scrap())
	check(FileAccess.file_exists(path), "and written back as the main")
	return true


## A version-1 meta.cfg as the author's is now: every section MetaStore keeps and
## a key of no one's (kept as well).
func _sample_v1(path: String) -> ConfigFile:
	var sample := ConfigFile.new()
	sample.set_value(MetaStore.SECTION, MetaStore.SCRAP_KEY, 140)
	sample.set_value(MetaStore.SECTION, MetaStore.BOSS_MET_KEY, true)
	sample.set_value(MetaStore.SECTION, MetaStore.BOSS_ATTEMPTS_KEY, 3)
	sample.set_value(MetaStore.STEPS_SECTION, "heal", 2)
	sample.set_value(MetaStore.SECTION, MetaStore.PAID_KEY, [["heal", 1, 40], ["heal", 2, 60]])
	sample.set_value(MetaStore.SECTION, MetaStore.TASKS_KEY, ["first_boss", "no_hit_room"])
	sample.set_value(MetaStore.SECTION, MetaStore.TIER_KEY, 2)
	sample.set_value(MetaStore.STORY_SECTION, MetaStore.RETURNS_KEY, 7)
	sample.set_value(MetaStore.STORY_SECTION, MetaStore.BREAKTHROUGHS_KEY, 2)
	sample.set_value(MetaStore.STORY_SECTION, MetaStore.PASSES_KEY, 1)
	sample.set_value(MetaStore.STORY_SECTION, MetaStore.ENDING_KEY, MetaStore.ENDING_WAKE)
	sample.set_value(MetaStore.HOUSE_SECTION, "runs", [{"paths": {"1": {"vent": 2}}, "shots": {"chain": 12}}])
	sample.set_value(MetaStore.HOUSE_SECTION, "trio_head", "cook")
	sample.set_value(MetaStore.TALKS_SECTION, "boss/short_last", 12)
	sample.set_value(MetaStore.LAST_RUN_SECTION, "outcome", "death")
	sample.set_value(MetaStore.LAST_RUN_SECTION, "rooms", 4)
	sample.set_value("someone_else", "kept", 7.5)
	sample.save(path)
	return sample


## `but`: "section/key" changed on purpose by a migration (§8яг.4: the breakthroughs).
func _every_key_as_it_was(sample: ConfigFile, config: ConfigFile, what: String, but: Array[String] = []) -> void:
	var lost: Array[String] = []
	for section in sample.get_sections():
		for key in sample.get_section_keys(section):
			if but.has("%s/%s" % [section, key]):
				continue
			if not config.has_section_key(section, key) or config.get_value(section, key) != sample.get_value(section, key):
				lost.append("%s/%s" % [section, key])
	check(lost.is_empty(), "§8ы.3 %s: every key as it was - lost or changed %s" % [what, lost])


func test_version_1_brought_to_2_every_key_as_it_was() -> bool:
	var path := _own_meta()
	var sample := _sample_v1(path)
	check(not _raw(path).has_section(SaveFile.SECTION), "control: the sample has no version")
	var bytes := FileAccess.get_file_as_string(path)
	check_eq(MetaStore.scrap(), 140, "§8ы.3 read as version 1: the scrap")
	check_eq(MetaStore.tier_reached(), 2, "the tier")
	# §8яг.4 (version 3): the breakthroughs recounted from the passes - 2 then, 1 pass: 1.
	var recounted: Array[String] = ["%s/%s" % [MetaStore.STORY_SECTION, MetaStore.BREAKTHROUGHS_KEY]]
	check_eq(MetaStore.breakthroughs(), 1, "§8яг.4 the breakthroughs recounted: min(passes 1, 4)")
	_every_key_as_it_was(sample, SaveFile.read(path), "read", recounted)
	check_eq(FileAccess.get_file_as_string(path), bytes, "a read writes nothing (the version with the next write)")
	MetaStore.set_house_value("probe", 1)
	var written := _raw(path)
	check_eq(SaveFile.version_of(written), SaveFile.VERSION, "§8ы.3 written as the version now")
	check_eq(int(written.get_value(MetaStore.STORY_SECTION, MetaStore.BREAKTHROUGHS_KEY, -1)), 1, "§8яг.4 written recounted")
	_every_key_as_it_was(sample, written, "written", recounted)
	check_eq(int(written.get_value(MetaStore.HOUSE_SECTION, "probe", 0)), 1, "control: the write's own key")
	return true


func test_a_newer_file_never_written_over_set_aside_by_a_new_game() -> bool:
	var path := _own_meta()
	var newer := ConfigFile.new()
	newer.set_value(SaveFile.SECTION, SaveFile.VERSION_KEY, NEWER)
	newer.set_value(MetaStore.SECTION, MetaStore.SCRAP_KEY, 50)
	newer.save(path)
	var bytes := FileAccess.get_file_as_string(path)
	check_eq(MetaStore.scrap(), 50, "§8ы.3 a newer file read as it is")
	MetaStore.add_scrap(5)
	check_eq(FileAccess.get_file_as_string(path), bytes, "§8ы.3 never written over")
	check(SaveFile.is_newer(path), "control: newer")
	var menu := _menu()
	check_eq(menu.save_note(), tr(&"SAVE_NEWER"), "§8ы.3 the menu's line")
	menu.show_menu()
	check_eq(menu.save_note(), tr(&"SAVE_NEWER"), "each time while so")
	MetaStore.new_game()
	var aside := "%s.v%d" % [path, NEWER]
	check(FileAccess.file_exists(aside) and FileAccess.get_file_as_string(aside) == bytes, "§8ы.3 «Новая игра» sets it aside whole: %s" % aside)
	check(not FileAccess.file_exists(path), "the main gone")
	MetaStore.add_scrap(3)
	check_eq(MetaStore.scrap(), 3, "a clean game written")
	menu.show_menu()
	check_eq(menu.save_note(), "", "the line gone")
	return true


func test_a_new_game_takes_its_copy_and_tmp_too() -> bool:
	var path := _own_meta()
	MetaStore.add_scrap(5)
	MetaStore.add_scrap(7)
	_put(path + SaveFile.TMP, "[meta]\nscrap=1\n")
	MetaStore.new_game()
	for target in [path, path + SaveFile.BAK, path + SaveFile.TMP]:
		check(not FileAccess.file_exists(target), "§8ы.1 «Новая игра»: %s gone" % target)
	check_eq(MetaStore.scrap(), 0, "a new game")
	return true


func test_settings_the_same() -> bool:
	_settings = "user://test_save_settings_%d.cfg" % OS.get_process_id()
	SaveFile.wipe(_settings)
	SaveFile.reset()
	Settings.path = _settings
	Settings.reload()
	Settings.set_fps_cap(30)
	check_eq(SaveFile.version_of(_raw(_settings)), SaveFile.VERSION, "§8ы.3 settings.cfg's version 2")
	Settings.set_fps_cap(45)
	check_eq(int(_raw(_settings + SaveFile.BAK).get_value("screen", "fps_cap", -1)), 30, "§8ы.1 its .bak")
	check(not FileAccess.file_exists(_settings + SaveFile.TMP), "no .tmp left")
	_put(_settings, "garbage ]]]")
	Settings.reload()
	check_eq(int(Settings.value(&"screen/fps_cap")), 30, "§8ы.2 a broken settings.cfg: its copy's")
	check_eq(SaveFile.status_of(_settings), SaveFile.Status.RESTORED, "its status")
	return true



## Rules §8яг.4 (225a740): a version 2 file (breakthrough 1 for the Trio's first
## fall, no pass yet) - read with its breakthroughs recounted from its passes:
## 0; one with 3 passes and 3 breakthroughs (the Trio's and two) - 3.
func test_version_2_recounts_the_breakthroughs_by_the_passes() -> bool:
	for row: Array in [[1, 0, 0], [3, 3, 3], [4, 6, 4]]:
		var path := _own_meta()
		var old := ConfigFile.new()
		old.set_value(SaveFile.SECTION, SaveFile.VERSION_KEY, 2)
		old.set_value(MetaStore.STORY_SECTION, MetaStore.BREAKTHROUGHS_KEY, row[0])
		old.set_value(MetaStore.STORY_SECTION, MetaStore.PASSES_KEY, row[1])
		old.save(path)
		check_eq(MetaStore.breakthroughs(), row[2], "§8яг.4 %d breakthroughs, %d passes: %d" % row)
		check_eq(MetaStore.passes(), row[1], "the passes as they were")
	return true
