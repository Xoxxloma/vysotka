## Task 27 §2-3 (ShelterTalks): what the three say as the hero comes back - the
## lead's order of the conditions (a breakthrough > the first meeting > a record
## > a streak at one place > what killed him > the psychosis > how far he went >
## nothing special), 1-2 speakers never all three, an entry line never twice
## running; the talks («Поговорить») - the meeting first, after a breakthrough
## its talk, then the open ones in order, none again till all open are heard;
## the scenes of the three once each; the run's facts kept in the save
## (MetaStore.note_run_end: record, streak, reach_best); F1's pose() and reset.
## Its own lines (Dialogues.use_data): the scriptwriter's live in the file.
extends TestCase

const DATA := {
	"teacher": {
		"in": [
			{"text": "T_FIRST", "cond": "first"}, {"text": "T_AFTER2", "cond": "after2"},
			{"text": "T_RECORD", "cond": "record"}, {"text": "T_STREAK", "cond": "streak"},
			{"text": "T_BRUTE", "cond": "death_brute"}, {"text": "T_PSY", "cond": "psy_break"},
			{"text": "T_REACH", "cond": "reach_trio"}, {"text": "T_GEN_1", "cond": "general"}, {"text": "T_GEN_2", "cond": "general"},
		],
		"meet": ["T_MEET_1", "T_MEET_2"],
		"conv": [
			{"id": "c1", "lines": ["T_C1_1", {"text": "T_C1_2", "answers": [{"text": "H_C1_2_1", "reply": "T_C1_3B"}, {"text": "H_C1_2_2"}]}, "T_C1_3"]},
			{"id": "c2", "lines": ["T_C2_1", "T_C2_2"]},
			{"id": "c3", "open": {"reach": "t2"}, "lines": ["T_C3_1", "T_C3_2"]},
		],
		"after_conv": {"1": {"lines": ["T_A1_1", "T_A1_2"]}},
	},
	"engineer": {
		"in": [
			{"text": "E_BRUTE", "cond": "death_brute"}, {"text": "E_RECORD", "cond": "record"},
			{"text": "E_GEN_1", "cond": "general"}, {"text": "E_GEN_2", "cond": "general"},
		],
	},
	"doctor": {
		"in": [
			{"text": "D_BRUTE", "cond": "death_brute"}, {"text": "D_GEN", "cond": "general"},
		],
	},
	"scenes": [
		{"id": "s1", "lines": [{"who": "teacher", "text": "S1_1"}, {"who": "doctor", "text": "S1_2"}]},
		{"id": "s2", "open": {"breakthroughs": [2, -1]}, "lines": [{"who": "engineer", "text": "S2_1"}]},
	],
}


func cleanup() -> void:
	Dialogues.reload()
	super()


func _texts(lines: Array) -> Array[String]:
	var out: Array[String] = []
	for line: Dictionary in lines:
		out.append(String(line["text"]))
	return out


func test_the_conditions_in_the_lead_s_order() -> bool:
	var story := {"after": 3, "first": true, "record": true, "streak": 3, "end": "death", "killer": "brute", "psy": "break", "reach": "trio"}
	var want: Array[StringName] = [&"after3", &"first", &"record", &"streak", &"death_brute", &"psy_break", &"reach_trio", &"general"]
	check_eq(ShelterTalks.conditions(story), want, "§2 the order: breakthrough > first > record > streak > death > psychosis > reach > general")
	check_eq(ShelterTalks.conditions({"end": "victory", "killer": "brute"}), [&"general"] as Array[StringName], "a victory names no killer")
	check_eq(ShelterTalks.conditions({"end": "death", "killer": "works"}), [&"death_works", &"general"] as Array[StringName], "the lead: tier 2's enemies «цеха»")
	check_eq(ShelterTalks.conditions({"streak": 2}), [&"general"] as Array[StringName], "two in a row is no streak (from %d)" % ShelterTalks.STREAK_FROM)
	check_eq(ShelterTalks.psy_of(100.0), "break", "the breakdown at 100")
	check_eq(ShelterTalks.psy_of(75.0), "high", "high from 70")
	check_eq(ShelterTalks.psy_of(50.0), "", "between: none")
	check_eq(ShelterTalks.psy_of(10.0), "low", "low under 40")
	return true


func test_each_condition_s_line_wins_by_the_order() -> bool:
	Dialogues.use_data(DATA)
	ShelterTalks.seed_with(7)
	# Each condition posed (F1's way): the teacher's line of it, the first speaker's.
	var wants := {&"after2": "T_AFTER2", &"first": "T_FIRST", &"record": "T_RECORD", &"streak": "T_STREAK", &"death_brute": "T_BRUTE", &"psy_break": "T_PSY", &"reach_trio": "T_REACH"}
	for cond: StringName in wants:
		MetaStore.reset_talks()
		ShelterTalks.pose(cond)
		# The scenes heard: they would take «how far he went» (and nothing special).
		for scene in ["s1", "s2"]:
			MetaStore.set_talk_value(ShelterTalks.ROOM, ShelterTalks.SCENE_HEARD + scene, 1)
		check(ShelterTalks.conditions(ShelterTalks.facts())[0] == cond, "F1 pose %s: it ranks first (%s)" % [cond, ShelterTalks.conditions(ShelterTalks.facts())])
		var said := ShelterTalks.entry()
		check(not said.is_empty() and said[0]["cond"] == cond, "§2 %s: the first speaker's line is of it: %s" % [cond, said])
		check(said[0]["who"] != &"teacher" or said[0]["text"] == StringName(wants[cond]), "the teacher's line of it: %s" % [said])
		check(rank_ok(said), "the second speaker's ranks no higher: %s" % [said])
	# A record over a death: both true, the record's lines are said.
	MetaStore.reset_talks()
	ShelterTalks.pose(&"death_brute")
	MetaStore.set_last_run_fact("record", true)
	var said := ShelterTalks.entry()
	check(said[0]["cond"] == &"record", "§2 a record > a death: %s" % [said])
	return true


static func rank_ok(said: Array[Dictionary]) -> bool:
	return said.size() < 2 or ShelterTalks.rank_of(said[0]["cond"]) <= ShelterTalks.rank_of(said[1]["cond"])


func test_one_or_two_speak_never_all_three_never_the_same_line_twice_running() -> bool:
	Dialogues.use_data(DATA)
	ShelterTalks.seed_with(11)
	MetaStore.set_talk_value(ShelterTalks.ROOM, ShelterTalks.SAID_FIRST, 1)
	# A death by the brute: all three have its line - one or two of them speak.
	var sizes := {}
	for i in 40:
		MetaStore.reset_talks()
		ShelterTalks.pose(&"death_brute")
		var said := ShelterTalks.entry()
		sizes[said.size()] = true
		check(said.size() >= 1 and said.size() <= 2, "§2 1-2 of the three speak: %d" % said.size())
	check(sizes.has(2), "control: two speak at times (all three have the brute's line)")
	# Nothing special, again and again: no one says his line twice running.
	MetaStore.reset_talks()
	ShelterTalks.pose(&"general")
	# The scenes heard (they come first when nothing special).
	for scene in ["s1", "s2"]:
		MetaStore.set_talk_value(ShelterTalks.ROOM, ShelterTalks.SCENE_HEARD + scene, 1)
	var last := {}
	for i in 30:
		for line in ShelterTalks.entry():
			var who: StringName = line["who"]
			check(last.get(who, &"") != line["text"], "§2 %s never says %s twice running" % [who, line["text"]])
			last[who] = line["text"]
		# The other speakers' lines «said last» stay theirs.
	# The doctor has one general line: said, then not again next time.
	MetaStore.reset_talks()
	MetaStore.set_talk_value(ShelterTalks.ROOM, ShelterTalks.SAID_FIRST, 1)
	MetaStore.set_talk_value(&"doctor", ShelterTalks.IN_LAST, ShelterTalks._hash(&"D_GEN"))
	check(ShelterTalks.entry_lines(&"doctor", &"general", ShelterTalks.facts()).is_empty(), "his only line said last: none now")
	return true


func test_a_scene_when_nothing_special_once_each() -> bool:
	Dialogues.use_data(DATA)
	ShelterTalks.seed_with(3)
	ShelterTalks.pose(&"general")
	var said := ShelterTalks.entry()
	check_eq(_texts(said), ["S1_1", "S1_2"] as Array[String], "§2 nothing special: the three's scene")
	check(said.all(func(l: Dictionary) -> bool: return l["cond"] == ShelterTalks.SCENE), "its lines marked scene")
	said = ShelterTalks.entry()
	check(said.all(func(l: Dictionary) -> bool: return l["cond"] != ShelterTalks.SCENE), "once: s2 not open (breakthroughs 2), entry lines now: %s" % [said])
	MetaStore.set_breakthroughs(2)
	MetaStore.set_talk_value(ShelterTalks.ROOM, ShelterTalks.SAID_AFTER, 2)
	check_eq(_texts(ShelterTalks.entry()), ["S2_1"] as Array[String], "s2 opens after breakthrough 2")
	# Something special (a death by the brute): its lines, not a scene.
	MetaStore.reset_talks()
	ShelterTalks.pose(&"death_brute")
	check(ShelterTalks.entry()[0]["cond"] == &"death_brute", "a death's lines over a scene")
	return true


func test_talks_meeting_then_after_then_open_ones_round_again() -> bool:
	Dialogues.use_data(DATA)
	MetaStore.set_breakthroughs(0)
	check_eq(_texts(ShelterTalks.next_conv(&"teacher")["lines"]), ["T_MEET_1", "T_MEET_2"] as Array[String], "§2 the first talk the meeting")
	check_eq(ShelterTalks.next_conv(&"teacher")["id"], "c1", "then the first open talk")
	check_eq(ShelterTalks.next_conv(&"teacher")["id"], "c2", "then the next")
	check_eq(ShelterTalks.next_conv(&"teacher")["id"], "c1", "§2 c3 not open (reach t2): all open heard - round again")
	MetaStore.set_breakthroughs(1)
	var after := ShelterTalks.next_conv(&"teacher")
	check_eq(after["id"], "after1", "§2 after breakthrough 1 its talk")
	check_eq(_texts(after["lines"]), ["T_A1_1", "T_A1_2"] as Array[String], "its lines")
	MetaStore.note_run_end("death", 3, 0, {"reach": "t2", "place": "2:1"})
	check_eq(ShelterTalks.next_conv(&"teacher")["id"], "c2", "c1 heard: c2")
	check_eq(ShelterTalks.next_conv(&"teacher")["id"], "c3", "§2 reached tier 2 once: c3 opens")
	# The hero's answers: kept in the line.
	MetaStore.reset_talks()
	MetaStore.set_talk_value(&"teacher", Dialogues.HEARD_MEET, 1)
	MetaStore.set_talk_value(&"teacher", ShelterTalks.AFTER_TALK, 1)
	var c1: Array = ShelterTalks.next_conv(&"teacher")["lines"]
	check_eq((c1[1]["answers"] as Array).size(), 2, "§2 the hero's two answers after line 2")
	check_eq(c1[1]["answers"][0]["reply"], &"T_C1_3B", "the first one's reply")
	check(ShelterTalks.answers_on(), "F1 «Рыжий отвечает» on by default")
	# The scriptwriter's way: the meeting a conv of its own ("meet") - first, once, never in the round.
	var data := DATA.duplicate(true)
	(data["engineer"] as Dictionary)["conv"] = [{"id": "meet", "lines": ["E_MEET_1"]}, {"id": "c1", "lines": ["E_C1_1"]}]
	Dialogues.use_data(data)
	check_eq(ShelterTalks.next_conv(&"engineer")["id"], "meet", "the conv «meet» first")
	check_eq(ShelterTalks.next_conv(&"engineer")["id"], "c1", "then the rest")
	check_eq(ShelterTalks.next_conv(&"engineer")["id"], "c1", "the meeting never in the round")
	return true


func test_the_run_s_facts_in_the_save() -> bool:
	MetaStore.note_run_end("death", 3, 0, {"killer": "brute", "reach": "t1", "psy": "low", "place": "1:3"})
	var run := MetaStore.last_run()
	check_eq(run.get("record"), false, "the first run is no record")
	check_eq(run.get("streak"), 1, "a death: a streak of one")
	MetaStore.note_run_end("death", 3, 0, {"killer": "creep", "reach": "t1", "place": "1:3"})
	MetaStore.note_run_end("death", 5, 0, {"killer": "creep", "reach": "trio", "place": "1:3"})
	run = MetaStore.last_run()
	check_eq(run.get("streak"), 3, "§2 three deaths at 1:3 in a row")
	check_eq(run.get("record"), true, "§2 5 rooms past the best 3: a record")
	check_eq(run.get("reach_best"), "trio", "the furthest of all")
	check_eq(ShelterTalks.conditions(ShelterTalks.facts()).slice(0, 4), [&"first", &"record", &"streak", &"death_creep"] as Array[StringName], "they make the conditions")
	MetaStore.note_run_end("victory", 4, 0, {"reach": "t1", "place": "1:6"})
	run = MetaStore.last_run()
	check_eq(run.get("streak"), 0, "a victory ends the streak")
	check_eq(run.get("record"), false, "4 is under the best 5")
	check_eq(run.get("reach_best"), "trio", "the best kept")
	MetaStore.set_talk_value(&"teacher", "x", 1)
	MetaStore.reset_talks()
	check_eq(MetaStore.talk_value(&"teacher", "x"), 0, "F1 «сбросить услышанное»")
	return true
