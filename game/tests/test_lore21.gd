## Rules §8п (task 21, idea 1; scriptwriter's texts 6912401, the lead's wiring):
## the lore of the three - the round's fourth from the 3rd return, in order, not
## before; «after the breakthrough N» 2-4 as after1, the whole group, only the
## highest reached, the lower marked heard; a line's `when` "breakthroughs" - the
## lines of recognition at the round's groups' ends after breakthrough 3, those
## that ring false after it before; a line skipped by its `when` is not heard and
## comes later; a save of task 20's round read into the new marks.
extends TestCase


func _story(returns: int, breakthroughs: int) -> void:
	var config := ConfigFile.new()
	config.load(MetaStore.file())
	config.set_value(MetaStore.STORY_SECTION, "returns", returns)
	config.set_value(MetaStore.STORY_SECTION, "breakthroughs", breakthroughs)
	config.save(MetaStore.file())


static func _texts(lines: Array[Dictionary]) -> Array[StringName]:
	var out: Array[StringName] = []
	for line in lines:
		out.append(line["text"])
	return out


## The round's lines of `who` over the returns `from`..`to` (the meeting heard
## first, one talk a return), with `breakthroughs` (its after-groups marked heard).
func _rounds(who: StringName, from: int, to: int, breakthroughs: int = 0) -> Array[StringName]:
	_story(1, breakthroughs)
	Dialogues.opening(who)
	for group in Dialogues.AFTERS:
		MetaStore.set_talk_value(who, group, 1)
	var out: Array[StringName] = []
	for returns in range(from, to + 1):
		_story(returns, breakthroughs)
		for key in _texts(Dialogues.opening(who)):
			if not String(key).contains("_RETURN_"):
				out.append(key)
	return out


func test_the_lore_comes_fourth_from_the_third_return_in_order() -> bool:
	var said := _rounds(&"teacher", 2, 11)
	check_eq(said.slice(0, 3), [&"TALK_TEACHER_HOUSE_1", &"TALK_TEACHER_TRIES_1", &"TALK_TEACHER_SHELTER_1"] as Array[StringName], "§8о.2 the round as before")
	var lore: Array[StringName] = []
	for key in said:
		if String(key).contains("_LORE_"):
			lore.append(key)
	check_eq(lore, [&"TALK_TEACHER_LORE_1", &"TALK_TEACHER_LORE_2"] as Array[StringName], "§8п.2 the lore in order, a fourth of the round: %s" % [said])
	check_eq(said[3], &"TALK_TEACHER_LORE_1", "§8п.2 house, tries, shelter, lore")
	check_eq(said[4], &"TALK_TEACHER_HOUSE_2", "and house again")
	return true


func test_no_lore_before_the_third_return() -> bool:
	# The returns stay at 2: the round of task 20, never the lore.
	_story(1, 0)
	Dialogues.opening(&"engineer")
	var said: Array[StringName] = []
	for talk in 12:
		_story(2, 0)
		MetaStore.set_talk_value(&"engineer", Dialogues.RETURN_AT, 0)
		said.append_array(_texts(Dialogues.opening(&"engineer")))
	check(not said.any(func(key: StringName) -> bool: return String(key).contains("_LORE_")), "§8п.2 no lore before the 3rd return: %s" % [said])
	check(said.has(&"TALK_ENGINEER_HOUSE_2"), "control: the round went on")
	return true


func test_when_the_round_is_out_the_lore_goes_on_alone_then_the_choice() -> bool:
	var said := _rounds(&"doctor", 3, 30)
	var lore := said.filter(func(key: StringName) -> bool: return String(key).contains("_LORE_"))
	check_eq(lore.size(), 6, "§8п.2 all six of the lore: %s" % [said])
	for n in lore.size():
		check_eq(lore[n], StringName("TALK_DOCTOR_LORE_%d" % (n + 1)), "in order")
	check(not said.has(&"TALK_DOCTOR_HOUSE_3"), "§8п.4 the recognition not before breakthrough 3")
	_story(31, 0)
	check(_texts(Dialogues.opening(&"doctor")).filter(func(key: StringName) -> bool: return not String(key).contains("_RETURN_")).is_empty(), "all said: the choice")
	return true


func test_after_n_the_highest_reached_whole_the_lower_marked() -> bool:
	_story(1, 0)
	Dialogues.opening(&"teacher")
	_story(2, 3)
	var lines := _texts(Dialogues.opening(&"teacher"))
	check(lines.size() >= 2 and lines[0] == &"TALK_TEACHER_AFTER3_1" and lines[1] == &"TALK_TEACHER_AFTER3_2", "§8п.3 a jump to 3: after3 only, the whole group in a row: %s" % [lines])
	check(not lines.has(&"TALK_TEACHER_AFTER1_1") and not lines.has(&"TALK_TEACHER_AFTER2_1"), "the lower not said")
	for group in [Dialogues.AFTER1, Dialogues.AFTER2, Dialogues.AFTER3]:
		check_eq(MetaStore.talk_value(&"teacher", group), 1, "§8п.3 %s marked heard" % group)
	check(not lines.any(func(key: StringName) -> bool: return String(key).contains("_RETURN_")), "§8о.2 after-N over the return's line")
	_story(3, 3)
	check(not _texts(Dialogues.opening(&"teacher")).any(func(key: StringName) -> bool: return String(key).contains("_AFTER")), "once")
	_story(4, 4)
	check_eq(_texts(Dialogues.opening(&"teacher")).slice(0, 2), [&"TALK_TEACHER_AFTER4_1", &"TALK_TEACHER_AFTER4_2"] as Array[StringName], "§8п.3 breakthrough 4: after4")
	_story(1, 0)
	Dialogues.opening(&"doctor")
	_story(2, 2)
	check_eq(_texts(Dialogues.opening(&"doctor"))[0], &"TALK_DOCTOR_AFTER2_1", "the doctor's after2 of one line")
	return true


func test_after1_still_first_after_breakthrough_1() -> bool:
	_story(1, 0)
	Dialogues.opening(&"engineer")
	_story(2, 1)
	check_eq(_texts(Dialogues.opening(&"engineer"))[0], &"TALK_ENGINEER_AFTER1_1", "§8о.2 after1 as before")
	_story(3, 2)
	check_eq(_texts(Dialogues.opening(&"engineer")).slice(0, 2), [&"TALK_ENGINEER_AFTER2_1", &"TALK_ENGINEER_AFTER2_2"] as Array[StringName], "§8п.3 then after2")
	return true


func test_recognition_waits_for_breakthrough_3_and_false_lines_go() -> bool:
	# The doctor's round heard through at breakthrough 0: tries 2 said, house 3 not.
	var said := _rounds(&"doctor", 2, 20, 0)
	check(said.has(&"TALK_DOCTOR_TRIES_2"), "§8п.4 tries 2 at breakthroughs [0, 2]")
	for key: StringName in [&"TALK_DOCTOR_HOUSE_3", &"TALK_DOCTOR_TRIES_3", &"TALK_DOCTOR_SHELTER_2"]:
		check(not said.has(key), "§8п.4 %s not before breakthrough 3" % key)
		check(not Dialogues.heard(&"doctor", String(key).get_slice("_", 2).to_lower(), String(key).get_slice("_", 3).to_int() - 1), "skipped, not heard: %s" % key)
	# Breakthrough 3: the lines of recognition passed come now.
	var later: Array[StringName] = []
	for returns in range(21, 26):
		_story(returns, 3)
		for key in _texts(Dialogues.opening(&"doctor")):
			if String(key).contains("_HOUSE_") or String(key).contains("_TRIES_") or String(key).contains("_SHELTER_"):
				later.append(key)
	check_eq(later, [&"TALK_DOCTOR_HOUSE_3", &"TALK_DOCTOR_TRIES_3", &"TALK_DOCTOR_SHELTER_2"] as Array[StringName], "§8п.4 after breakthrough 3, in the round's turn: %s" % [later])
	return true


func test_a_line_false_after_breakthrough_3_never_comes() -> bool:
	var said := _rounds(&"doctor", 2, 20, 3)
	check(not said.has(&"TALK_DOCTOR_TRIES_2"), "§8п.4 tries 2 [0, 2] not after breakthrough 3: %s" % [said])
	check(said.has(&"TALK_DOCTOR_TRIES_3"), "the recognition instead")
	return true


func test_a_task_20_save_read_into_the_marks() -> bool:
	_story(1, 0)
	Dialogues.opening(&"teacher")
	# Task 20's save: four of the round said (house 1, tries 1, shelter 1, house 2).
	MetaStore.set_talk_value(&"teacher", Dialogues.ROUND_AT, 4)
	_story(2, 0)
	var lines := _texts(Dialogues.opening(&"teacher"))
	check_eq(lines.back() if not lines.is_empty() else &"", &"TALK_TEACHER_TRIES_2", "the round goes on where it was: %s" % [lines])
	for at: Array in [["house", 0], ["tries", 0], ["shelter", 0], ["house", 1], ["tries", 1]]:
		check(Dialogues.heard(&"teacher", at[0], at[1]), "%s %d heard" % at)
	check_eq(MetaStore.talk_value(&"teacher", Dialogues.ROUND_AT), 0, "read once")
	return true
