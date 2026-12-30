## Rules §8яю.2, §8як.1: what the three say of the tiers' alarms as he comes back, on the game's own lines - the first
## time the teacher calls him to his talk of it (heard once, then «Напомни»'s), a later rise is the engineer's or the
## doctor's, the cap and a fall the teacher's; each told once, one of them a return.
extends TestCase

const ALARM := preload("res://run/alarm.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const MAIN := preload("res://main.gd")
const MAIN_SCENE := preload("res://main.tscn")
const CALL := &"TALK_TEACHER_IN_ALARM_CALL_1"
const FULL := &"TALK_TEACHER_IN_ALARM_FULL_1"
const FELL := &"TALK_TEACHER_IN_ALARM_FELL_1"
const QUESTION := &"TALK_TEACHER_HOW_5_1"
const RUN_SEED := 1371

var _scene: MAIN


## A save past the first meeting with the three, the first tier's boss won once.
func pin() -> void:
	super()
	Dialogues.reload()
	MetaStore.set_talk_value(ShelterTalks.ROOM, ShelterTalks.SAID_FIRST, 1)
	MetaStore.set_talk_value(Dialogues.TEACHER, Dialogues.HEARD_MEET, 1)
	_win(1)


func cleanup() -> void:
	Input.action_release(&"interact")
	if is_instance_valid(_scene):
		_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	tree.paused = false
	Tiers.clear_numbers()
	super()


func _run(tier: int) -> RunState:
	var run := RunState.new()
	run.level = tier
	run.writes_progress = true
	return run


func _win(tier: int) -> void:
	ALARM.new().win(_run(tier))


## Wins over tier `tier`'s boss till its alarm is a level up.
func _rise(tier: int) -> void:
	for win in ALARM.saved(tier).to_next:
		_win(tier)


func _fall(tier: int) -> void:
	for death in roundi(ALARM.tuned(&"alarm/decay_deaths")):
		ALARM.new().death(_run(tier))


## The first line of the alarm he hears coming back; &"" none of it. Whoever says it, says all of the entry.
func _back() -> StringName:
	MetaStore.add_story_return()
	var said := ShelterTalks.entry()
	check(not said.is_empty(), "control: somebody speaks")
	if said.is_empty() or said[0]["cond"] != ShelterTalks.RISEN:
		return &""
	check(said.all(func(line: Dictionary) -> bool: return line["who"] == said[0]["who"]), "one of them speaks: %s" % [said])
	return said[0]["text"]


func _check_rose(line: StringName, told: String) -> void:
	check(line in [&"TALK_ENGINEER_IN_ALARM_1", &"TALK_DOCTOR_IN_ALARM_1"], "%s: the engineer or the doctor (%s)" % [told, line])


func _next_talk() -> String:
	return str(ShelterTalks.next_conv(Dialogues.TEACHER).get("id", ""))


func test_no_word_before_the_first_rise() -> bool:
	check_eq(ALARM.saved(1).level, 0, "control: one win raises nothing")
	check_eq(_back(), &"", "no line of it")
	check(_next_talk() != ShelterTalks.ALARM_CONV, "no talk of it")
	return true


func test_the_first_rise_calls_to_the_teacher_s_talk() -> bool:
	for before in 4:
		MetaStore.add_story_return()
	_rise(1)
	check_eq(_back(), CALL, "the teacher calls")
	check(ShelterTalks.remind_items(Dialogues.TEACHER).is_empty(), "not to be reminded of yet")
	check_eq(_next_talk(), ShelterTalks.ALARM_CONV, "his talk before every other explanation, open too")
	check(ShelterTalks.remind_items(Dialogues.TEACHER).any(func(item: Dictionary) -> bool: return item["conv"] == ShelterTalks.ALARM_CONV), "«Напомни» has it")
	for talk in 30:
		check(_next_talk() != ShelterTalks.ALARM_CONV, "said once")
	check_eq(_back(), &"", "come back again: nothing new")
	return true


func test_the_call_is_once_and_the_talk_waits() -> bool:
	_rise(1)
	check_eq(_back(), CALL, "control: called")
	check_eq(_back(), &"", "he did not go: not called again")
	check_eq(_next_talk(), ShelterTalks.ALARM_CONV, "the talk is there")
	ShelterTalks.unhear(Dialogues.TEACHER, ShelterTalks.ALARM_CONV)
	check_eq(_next_talk(), ShelterTalks.ALARM_CONV, "left in its middle: again")
	return true


func test_a_talk_heard_before_the_call_needs_none() -> bool:
	_rise(1)
	MetaStore.set_breakthroughs(1)
	check_eq(_back(), &"", "control: the breakthrough's lines first")
	MetaStore.set_talk_value(Dialogues.TEACHER, ShelterTalks.CONV_HEARD + ShelterTalks.ALARM_CONV, 1)
	check(_back() != CALL, "he was there already")
	return true


func test_the_call_waits_for_a_greater_news() -> bool:
	_rise(1)
	MetaStore.set_breakthroughs(1)
	check_eq(_back(), &"", "the breakthrough first")
	check_eq(_back(), CALL, "the next return")
	return true


func test_a_later_rise_is_told_once_by_another() -> bool:
	_rise(1)
	check_eq(_back(), CALL, "control: the first")
	_rise(2)
	_check_rose(_back(), "another tier's")
	check_eq(_back(), &"", "once")
	return true


func test_the_cap_is_told_once() -> bool:
	_rise(1)
	check_eq(_back(), CALL, "control: the first")
	while ALARM.saved(1).level < ALARM.cap():
		_rise(1)
	check_eq(_back(), FULL, "at the cap")
	check_eq(_back(), &"", "once")
	_win(1)
	check_eq(_back(), &"", "a win at the cap changes nothing")
	return true


func test_a_fall_is_told_once_and_a_rise_after_it_again() -> bool:
	_rise(1)
	check_eq(_back(), CALL, "control: the first")
	_fall(1)
	check_eq(ALARM.saved(1).level, 0, "control: it fell")
	check_eq(_back(), FELL, "the fall")
	check_eq(_back(), &"", "once")
	_rise(1)
	_check_rose(_back(), "a rise again")
	return true


## With no alarm left his talk (of a lamp that burns) is shut till the next one.
func test_the_talk_is_shut_with_no_alarm() -> bool:
	_rise(1)
	_fall(1)
	check_eq(_back(), &"", "risen and fallen untold: nothing")
	check(_next_talk() != ShelterTalks.ALARM_CONV, "no talk")
	_rise(1)
	check_eq(_back(), CALL, "the next rise calls")
	return true


func test_two_news_take_two_returns() -> bool:
	_rise(1)
	_rise(2)
	check_eq(_back(), CALL, "the first two at once")
	check_eq(_back(), &"", "both told by the call")
	while ALARM.saved(1).level < ALARM.cap():
		_rise(1)
	_fall(2)
	check_eq(_back(), FULL, "one speaks of the cap")
	# The teacher's set said last is not his next one: the fall is another.
	check_eq(_back(), FELL, "the fall the next time")
	check_eq(_back(), &"", "all told")
	return true


## A save of before the talk: its alarm risen and spoken of by the lines of then.
func test_an_old_save_on_alarm_hears_it() -> bool:
	for level in range(1, ALARM.cap() + 1):
		for tier: int in [1, 2]:
			MetaStore.reset_talks()
			MetaStore.wipe_section(ALARM.SECTION)
			MetaStore.set_talk_value(ShelterTalks.ROOM, ShelterTalks.SAID_FIRST, 1)
			MetaStore.set_talk_value(Dialogues.TEACHER, Dialogues.HEARD_MEET, 1)
			_win(1)
			while ALARM.saved(tier).level < level:
				_rise(tier)
			MetaStore.set_talk_value(ShelterTalks.ROOM, ShelterTalks.SAID_ALARM + str(tier), level)
			check_eq(_back(), CALL, "tier %d at %d: called at the first return" % [tier, level])
			check_eq(_next_talk(), ShelterTalks.ALARM_CONV, "his talk is open")
			check_eq(_back(), &"", "then nothing of the levels told before")
	return true


func test_an_old_save_with_no_alarm_now_hears_nothing() -> bool:
	_rise(1)
	_fall(1)
	MetaStore.set_talk_value(ShelterTalks.ROOM, ShelterTalks.SAID_ALARM + "1", 0)
	check_eq(_back(), &"", "no line")
	check(_next_talk() != ShelterTalks.ALARM_CONV, "no talk")
	return true


## F1 wipes the alarms, not what was said: the levels spoken of are no fall.
func test_wiped_alarms_are_no_fall() -> bool:
	_rise(1)
	check_eq(_back(), CALL, "control: told")
	MetaStore.wipe_section(ALARM.SECTION)
	check_eq(_back(), &"", "nothing known")
	_win(1)
	check_eq(_back(), &"", "nor after the next first win")
	return true


func _tap() -> void:
	Input.action_press(&"interact")
	await physics_frames(2)
	Input.action_release(&"interact")
	await physics_frames(2)


## The game's own shelter: the call over his head, then the talk by him to its end - with a word and in silence.
func test_the_talk_in_the_shelter() -> bool:
	_rise(1)
	MetaStore.add_story_return()
	MAIN.pending_seed = RUN_SEED
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	await RunSteps.past_the_intro(_scene.director)
	var talk := _scene.director.basement_talk()
	check_eq(talk.entry_lines().map(func(line: Dictionary) -> StringName: return line["text"]), [CALL, &"TALK_TEACHER_IN_ALARM_CALL_2"], "the call")
	var teacher: BasementAlly = null
	for ally in _scene.director.get_allies():
		if ally.who == Dialogues.TEACHER:
			teacher = ally
	_scene.player.teleport(teacher.talk_from() + Vector3(0.0, 0.0, 0.3))
	await physics_frames(3)
	for given in 2:
		talk.choose(BasementTalk.MENU_TALK)
		check_eq(talk.line().get("text"), QUESTION, "his question")
		talk.next()
		check(talk.answering(), "waits for the hero")
		talk.answer(given)
		for step in 20:
			if talk.at_choice():
				break
			await _tap()
		check(talk.at_choice(), "answer %d: to its end" % given)
		check_eq(talk.lines().size(), 4, "his answer among the teacher's three lines")
		talk.end_talk()
		check(ShelterTalks.heard_conv(Dialogues.TEACHER, ShelterTalks.ALARM_CONV), "heard")
		ShelterTalks.unhear(Dialogues.TEACHER, ShelterTalks.ALARM_CONV)
		await physics_frames(3)
	return true
