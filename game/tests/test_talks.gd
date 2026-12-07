## Rules §8о.1-4 (task 20; the critic's review e8a5d30): the first talk with one
## of the three in a return - the meeting, all of it, the first time; after it
## «after the first breakthrough» once, or «the return» (true to the run that
## ended, at random, never the same twice running), and the next of the round
## house / tries / shelter; a talk again in the return - the choice (BasementTalk).
## What was heard kept in the save, a new game wipes it. The shop's lines on
## opening and after a purchase, the teacher's after a task done. The boss's
## heads: the line chosen, the first by default.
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


func test_the_meeting_then_the_return_and_the_round() -> bool:
	_story(1, 0)
	MetaStore.note_run_end("death", 2, 10)
	var first := Dialogues.opening(&"teacher")
	check_eq(_texts(first), [&"TALK_TEACHER_MEET_1", &"TALK_TEACHER_MEET_2", &"TALK_TEACHER_MEET_3"] as Array[StringName], "§8о.2 the meeting, all of it in order")
	check(first.all(func(line: Dictionary) -> bool: return line["who"] == &"teacher"), "his lines")
	var rounds: Array[StringName] = []
	for returns in range(2, 6):
		_story(returns, 0)
		MetaStore.note_run_end("death", 1, 0)
		var lines := _texts(Dialogues.opening(&"teacher"))
		check_eq(lines.size(), 2, "§8о.2 return %d: the return's line and the round's next" % returns)
		check(not lines.has(&"TALK_TEACHER_MEET_1"), "§8о.2 (M) the meeting once")
		if lines.size() == 2:
			check(String(lines[0]).begins_with("TALK_TEACHER_RETURN_"), "§8о.2 the return's line first: %s" % lines[0])
			rounds.append(lines[1])
	# Rules §8п.2 (task 21): from the 3rd return the lore the round's fourth.
	check_eq(rounds, [&"TALK_TEACHER_HOUSE_1", &"TALK_TEACHER_TRIES_1", &"TALK_TEACHER_SHELTER_1", &"TALK_TEACHER_LORE_1"] as Array[StringName], "§8о.2 the round in turn, §8п.2 the lore its fourth")
	return true


func test_the_return_true_at_random_never_twice_running() -> bool:
	_story(1, 0)
	Dialogues.opening(&"doctor")
	var said: Array[StringName] = []
	for returns in range(2, 26):
		_story(returns, 0)
		MetaStore.note_run_end("death", 1, 5)
		var lines := _texts(Dialogues.opening(&"doctor"))
		var back := lines.filter(func(key: StringName) -> bool: return String(key).contains("_RETURN_"))
		check_eq(back.size(), 1, "§8о.2 after a death: a return line")
		if back.size() == 1:
			if not said.is_empty():
				check(back[0] != said[-1], "§8о.2 (M) never the same twice running")
			said.append(back[0])
	var kinds := {}
	for key in said:
		kinds[key] = true
	check_eq(kinds.size(), 3, "§8о.2 at random: all three in 24 returns")
	return true


func test_the_return_s_line_true_to_the_run() -> bool:
	_story(1, 0)
	for who: StringName in [&"teacher", &"engineer", &"doctor"]:
		Dialogues.opening(who)
	MetaStore.note_run_end("death", 5, 0)
	for returns in range(2, 22):
		_story(returns, 0)
		# A victory, with scrap, fewer rooms than the run before.
		MetaStore.note_run_end("death", 9, 0)
		MetaStore.note_run_end("victory", 3, 30)
		for who: StringName in [&"teacher", &"engineer", &"doctor"]:
			var lines := _texts(Dialogues.opening(who))
			for bad: StringName in [&"TALK_ENGINEER_RETURN_1", &"TALK_ENGINEER_RETURN_2", &"TALK_TEACHER_RETURN_3", &"TALK_DOCTOR_RETURN_2", &"TALK_DOCTOR_RETURN_3"]:
				check(not lines.has(bad), "§8о.2 after a victory with scrap and fewer rooms no %s" % bad)
	check(Dialogues.fits({"end": "death"}, {"end": "death"}) and not Dialogues.fits({"end": "death"}, {"end": "victory"}), "the end")
	check(Dialogues.fits({"scrap": [0, 0]}, {"scrap": 0}) and not Dialogues.fits({"scrap": [0, 0]}, {"scrap": 30}), "the scrap")
	MetaStore.note_run_end("death", 4, 0)
	MetaStore.note_run_end("death", 6, 0)
	check(bool(Dialogues.facts()["more_rooms"]), "more rooms than the run before")
	return true


func test_after_the_first_breakthrough_once() -> bool:
	_story(1, 0)
	Dialogues.opening(&"doctor")
	_story(2, 1)
	var lines := _texts(Dialogues.opening(&"doctor"))
	check_eq(lines[0] if not lines.is_empty() else &"", &"TALK_DOCTOR_AFTER1_1", "§8о.2 after breakthrough 1: its line first")
	check(not lines.any(func(key: StringName) -> bool: return String(key).contains("_RETURN_")), "in the return's place")
	_story(3, 1)
	check(not _texts(Dialogues.opening(&"doctor")).has(&"TALK_DOCTOR_AFTER1_1"), "once")
	return true


func test_a_new_game_wipes_what_was_heard() -> bool:
	_story(1, 0)
	Dialogues.opening(&"engineer")
	check_eq(MetaStore.talk_value(&"engineer", Dialogues.HEARD_MEET), 1, "the meeting kept in the save")
	MetaStore.new_game()
	_story(1, 0)
	check_eq(_texts(Dialogues.opening(&"engineer"))[0], &"TALK_ENGINEER_MEET_1", "§8о.2 a new game: the meeting again")
	return true


func test_the_shop_s_lines_on_opening_and_after() -> bool:
	var tr_of := func(keys: Array) -> Array: return keys.map(func(key: String) -> String: return tr(key))
	var opening: Array = tr_of.call(["TALK_ENGINEER_SHOP_1", "TALK_ENGINEER_SHOP_2"])
	for i in 6:
		check(opening.has(Dialogues.shop_line(&"engineer", Dialogues.OPEN)), "§8о.2 his line on opening")
	check_eq(Dialogues.shop_line(&"engineer", Dialogues.BOUGHT), tr(&"TALK_ENGINEER_SHOP_3"), "§8о.2 after a purchase: «Подкрутил…»")
	check_eq(Dialogues.shop_line(&"doctor", Dialogues.BOUGHT), tr(&"TALK_DOCTOR_SHOP_3"), "§8о.2 the doctor's: «Держишься…»")
	# The teacher: «Узнали? Прекрасно…» after a task done since his notebook was open.
	check(Dialogues.shop_line(&"teacher", Dialogues.OPEN) != tr(&"TALK_TEACHER_SHOP_3"), "no task done: not «Узнали?»")
	MetaStore.add_task_done(&"lesson_armor")
	check_eq(Dialogues.shop_line(&"teacher", Dialogues.OPEN), tr(&"TALK_TEACHER_SHOP_3"), "§8о.2 a task done: «Узнали? Прекрасно…»")
	check(Dialogues.shop_line(&"teacher", Dialogues.OPEN) != tr(&"TALK_TEACHER_SHOP_3"), "once: seen")
	return true


func test_the_boss_heads() -> bool:
	for head: StringName in Dialogues.HEADS:
		check_eq(Dialogues.boss_lines(head).size(), 5, "§8о.4 %s: the author's five" % head)
		# The author's 7а: at random of its five, never the one said last.
		var said := {}
		var last := &""
		for i in 60:
			var line := Dialogues.boss_line(head)
			check(Dialogues.boss_lines(head).has(line), "7а %s: one of its five: %s" % [head, line])
			check(line != last, "7а %s: never the one it said last: %s" % [head, line])
			last = line
			said[line] = true
		check_eq(said.size(), 5, "7а %s: all five come up" % head)
	check_eq(tr(&"BOSS_INTRO_WARDEN_1"), "Вы к кому?", "§8о.4 word for word")
	return true
