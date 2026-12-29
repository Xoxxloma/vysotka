## ShelterTalks, §8як.1: the conditions' order (breakthrough > first meeting > record > streak > killer >
## psychosis > reach > nothing special); one speaker's set whole, never the set said last; the talks - meeting
## first, then the open ones in turn; scenes once; run facts in the save; F1's pose() and reset. Own lines.
extends TestCase

const DATA := {
	"teacher": {
		"in": [
			{"text": "T_FIRST", "cond": "first"}, {"text": "T_AFTER2", "cond": "after2"},
			{"text": "T_RECORD", "cond": "record"}, {"text": "T_STREAK", "cond": "streak"},
			{"id": "brute_1", "cond": "death_brute", "lines": ["T_BRUTE", "T_BRUTE_2", "T_BRUTE_3"]},
			{"text": "T_PSY", "cond": "psy_break"},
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
			{"id": "brute_1", "cond": "death_brute", "lines": ["E_BRUTE", "E_BRUTE_2"]}, {"text": "E_RECORD", "cond": "record"},
			{"id": "gen_1", "cond": "general", "lines": ["E_GEN_1"], "when": {"end": "death"}},
			{"id": "gen_2", "cond": "general", "lines": ["E_GEN_2"], "when": {"end": "victory"}},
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


## The director's rooms the kills are judged in.
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const KADR_STAMP := preload("res://enemies/kadr_stamp.gd")
const KADR_SHEET := preload("res://enemies/kadr_sheet.gd")
const SOURCE := &"test_shelter_talks27"
## The hero: the stand-in of his contract, 100 health.
const PlayerStub := preload("res://tests/stubs/hero_stub.gd")


var _loose: Array[Node] = []


func cleanup() -> void:
	for node in _loose:
		if is_instance_valid(node):
			node.free()
	_loose.clear()
	Dialogues.reload()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	KadrSeal.clear()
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
	check_eq(ShelterTalks.conditions({"end": "death", "killer": "brigade"}), [&"death_brigade", &"death_works", &"general"] as Array[StringName], "the author: the Brigade its own, then the works'")
	check_eq(ShelterTalks.conditions({"end": "death", "killer": "kadrovik"}), [&"death_kadrovik", &"general"] as Array[StringName], "task 100: the Kadrovik his own, never the works' (tier 2's)")
	check_eq(ShelterTalks.rank_of(&"death_kadrovik"), ShelterTalks.rank_of(&"death_brigade"), "task 100: of the deaths' rank")
	check_eq(ShelterTalks.conditions({"streak": 2}), [&"general"] as Array[StringName], "two in a row is no streak (from %d)" % ShelterTalks.STREAK_FROM)
	check_eq(Psychosis.peak_word(100.0), "break", "the breakdown at 100")
	check_eq(Psychosis.peak_word(75.0), "high", "high from 70")
	check_eq(Psychosis.peak_word(50.0), "", "between: none")
	check_eq(Psychosis.peak_word(10.0), "low", "low under 40")
	return true


## The conditions come from the levels' rows: every tier's boss and every reach is one, in its own rank.
func test_every_boss_and_every_tier_is_a_condition() -> bool:
	for tier in range(1, Tiers.MOST + 1):
		var def := Tiers.def(tier)
		var got := ShelterTalks.conditions({"end": "death", "killer": String(def.boss.id), "reach": def.reach})
		check_eq(got[0], StringName("death_%s" % def.boss.id), "tier %d: killed by its boss" % tier)
		check_eq(ShelterTalks.rank_of(got[0]), ShelterTalks.rank_of(&"death_fall"), "of the deaths' rank")
		check(got.has(StringName("reach_" + def.reach)), "tier %d: how far he went: %s" % [tier, got])
		check_eq(ShelterTalks.rank_of(StringName("reach_" + def.reach)), ShelterTalks.rank_of(&"reach_t1"), "of the reaches' rank")
	return true


## A condition with no lines yet is as if it were not true: a scene or a common line, never silence.
func test_a_condition_with_no_lines_yet_leaves_the_common_ones() -> bool:
	Dialogues.use_data(DATA)
	ShelterTalks.seed_with(5)
	for cond: StringName in [&"death_conductor", &"reach_t3", &"reach_t4"]:
		MetaStore.reset_talks()
		ShelterTalks.pose(cond)
		check_eq(ShelterTalks.conditions(ShelterTalks.facts())[0], cond, "control: %s posed" % cond)
		check_eq(ShelterTalks.entry()[0]["cond"], ShelterTalks.SCENE, "%s: the three's scene, as with nothing to say of" % cond)
		check_eq(ShelterTalks.entry()[0]["cond"], ShelterTalks.GENERAL, "%s: the scenes heard - a common line" % cond)
	return true


## Killed by the Conductor again and again: each of the three still says a line of his, shown in words, and none of them
## tells of the duel that is no more (his glowing sticks, his wave, a blow a pair of hands).
func test_after_the_conductor_nobody_tells_of_the_old_duel() -> bool:
	Dialogues.reload()
	ShelterTalks.seed_with(3)
	var old: Array[StringName] = []
	for number: int in [2, 3]:
		for part: String in ["A", "B"]:
			for who: String in ["TEACHER", "ENGINEER"]:
				old.append(StringName("TALK_%s_IN_DEATH_CONDUCTOR_%d%s" % [who, number, part]))
	MetaStore.reset_talks()
	var said_of_him := 0
	for _death in 12:
		ShelterTalks.pose(&"death_conductor")
		var said := ShelterTalks.entry()
		check(not said.is_empty(), "never silence")
		for line in said:
			var key: StringName = line["text"]
			check(not old.has(key), "the old duel: %s" % key)
			check(Strings.of(key) != String(key), "words, not a key: %s" % key)
			said_of_him += int(line["cond"] == &"death_conductor")
	check(said_of_him > 0, "control: they do speak of him")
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


func test_one_speaks_a_set_whole_never_the_same_set_twice_running() -> bool:
	Dialogues.use_data(DATA)
	ShelterTalks.seed_with(11)
	# A death by the brute: all three have a set of it - one of them, his set whole.
	var whos := {}
	for i in 30:
		MetaStore.reset_talks()
		ShelterTalks.pose(&"death_brute")
		var said := ShelterTalks.entry()
		check(not said.is_empty() and said.all(func(l: Dictionary) -> bool: return l["who"] == said[0]["who"]), "§8як.1 one of the three speaks: %s" % [said])
		var who: StringName = said[0]["who"]
		whos[who] = true
		var want: Array = {&"teacher": ["T_BRUTE", "T_BRUTE_2", "T_BRUTE_3"], &"engineer": ["E_BRUTE", "E_BRUTE_2"], &"doctor": ["D_BRUTE"]}[who]
		check_eq(Array(_texts(said)), want, "§8як.1 %s's set whole, in its order" % who)
		check(said.all(func(l: Dictionary) -> bool: return l["set"] == said[0]["set"]), "one set")
	check(whos.size() >= 2, "control: the speaker by chance among those with a set: %s" % [whos.keys()])
	# Nothing special again and again: never the same set twice running, another speaker when there is one.
	MetaStore.reset_talks()
	ShelterTalks.pose(&"general")
	for scene in ["s1", "s2"]:
		MetaStore.set_talk_value(ShelterTalks.ROOM, ShelterTalks.SCENE_HEARD + scene, 1)
	var last := ""
	var last_who := &""
	for i in 20:
		var said := ShelterTalks.entry()
		check(not said.is_empty(), "a set each time")
		if said.is_empty():
			continue
		var this := "%s:%s" % [said[0]["who"], said[0]["set"]]
		check(this != last, "§8як.1 never the same set twice running: %s" % this)
		check(said[0]["who"] != last_who, "another speaker than the last (each has a set of it): %s" % said[0]["who"])
		last = this
		last_who = said[0]["who"]
	# A set's `when`: the engineer's gen_2 only after a victory.
	MetaStore.reset_talks()
	ShelterTalks.pose(&"general")
	var sets := ShelterTalks.entry_sets(&"engineer", &"general", ShelterTalks.facts())
	check_eq(sets.map(func(e: Dictionary) -> String: return e["id"]), ["gen_1"], "a set's `when` (end death): gen_1 only")
	# Only the set said last of its condition: the next condition's.
	MetaStore.reset_talks()
	ShelterTalks.pose(&"psy_break")
	MetaStore.set_talk_value(ShelterTalks.ROOM, ShelterTalks.IN_SET_LAST, ShelterTalks._hash(&"teacher:T_PSY"))
	var said := ShelterTalks.entry()
	check(not said.is_empty() and said[0]["cond"] != &"psy_break", "its only set said last: the next condition's: %s" % [said])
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
	# The meeting a conv of its own ("meet") - first, once, never in the round.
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


## A run begun on tier `tier` (at its boss's room with `boss`) through the director.
func _director_at(tier: int, boss: bool) -> RunDirector:
	for pair: Array in [[&"run/tiers", 3.0], [&"run/roof", 1.0], [&"run/start_tier", float(tier)],
			[&"run/start_at_boss", 1.0 if boss else 0.0], [&"wave/spawn_telegraph", 0.0]]:
		Tuning.add_modifier(SOURCE, pair[0], Tuning.Op.SET, pair[1])
	var arena := Arena.new()
	add_node(arena)
	var stub := PlayerStub.new()
	add_node(stub)
	var waves := WaveDirector.new()
	add_node(waves)
	var director := RunDirector.new()
	add_node(director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [Roles.CREEP, Roles.BRUTE, Roles.SUPPORT, Roles.SHOOTER, Roles.JUMPER, Roles.KAMIKAZE,
			Roles.SHOCK, Roles.LOADER, Roles.WELDER, Roles.INSPECTOR, Roles.FIXER, Roles.FUSED]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	director.setup(arena, stub, waves, scenes)
	director.begin(10000 + tier)
	await physics_frames(3)
	return director


## An enemy (out of the tree: only its being an enemy counts); `scene` a real one, else a bare Enemy.
func _an_enemy(scene: String = "") -> Enemy:
	var enemy := (load(scene) as PackedScene).instantiate() as Enemy if scene != "" else Enemy.new()
	_loose.append(enemy)
	return enemy


## A death by the Kadrovik - his own blow, an attack of his that outlived him, his called clerks' in his hall,
## a sheet whose thrower is gone - is "kadrovik"; the three answer with their set death_kadrovik_1, never the
## works' («цеха», tier 2's). Red on the old code: every enemy of tier 2 and on gave "works".
func test_a_death_by_the_kadrovik_his_own_set() -> bool:
	var director := await _director_at(3, true)
	check_eq(director.tier_number(), 3, "control: tier 3")
	check_eq(director.room_type(), Tiers.BOSS, "control: its boss's room, his hall")
	var kadr: Kadrovik = null
	for node in tree.get_nodes_in_group(Groups.ENEMIES):
		if node is Kadrovik:
			kadr = node as Kadrovik
	check(kadr != null, "control: the Kadrovik came")
	var endings := director.services.endings
	if kadr != null:
		check_eq(endings.kind_of_killer(HitInfo.make(10.0, HitInfo.KIND_MELEE, kadr)), "kadrovik", "his own blow")
	# Out of the tree: only its being his kind of attack counts.
	var stamp := KADR_STAMP.new() as Node3D
	check_eq(endings.kind_of_killer(HitInfo.make(10.0, HitInfo.KIND_AREA, stamp, Vector3.ZERO, 0.0, KADR_STAMP.TAG)), "kadrovik", "his stamp that outlived him (its source itself)")
	stamp.free()
	var clerk := _an_enemy("res://enemies/department.tscn")
	check_eq(endings.kind_of_killer(HitInfo.make(10.0, HitInfo.KIND_MELEE, clerk)), "kadrovik", "the lead: a clerk of his call in his hall")
	check_eq(endings.kind_of_killer(HitInfo.make(10.0, HitInfo.KIND_CONTACT, null, Vector3.ZERO, 0.0, KADR_SHEET.SHEET_TAG)), "kadrovik", "a sheet whose thrower is gone")
	check_eq(endings.kind_of_killer(HitInfo.make(10.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, Player.FALL_TAG)), "fall", "a pit is a pit")
	# The whole way: his clerk kills the hero, the three come with their set of him.
	Events.player_died.emit(HitInfo.make(999.0, HitInfo.KIND_MELEE, clerk))
	await physics_frames(2)
	var conditions := ShelterTalks.conditions(ShelterTalks.facts())
	check(conditions.has(&"death_kadrovik") and not conditions.has(&"death_works"), "task 100: death_kadrovik, no works': %s" % [conditions])
	# Their set in the file: each of the three has death_kadrovik_1.
	Dialogues.reload()
	for who: StringName in ShelterTalks.WHO:
		var sets := ShelterTalks.entry_sets(who, &"death_kadrovik", {"end": "death", "killer": "kadrovik"})
		check_eq(sets.map(func(e: Dictionary) -> String: return e["id"]), ["death_kadrovik_1"], "task 100: %s's set of him" % who)
		for n in [1, 2]:
			var key := "TALK_%s_IN_DEATH_KADROVIK_%d" % [String(who).to_upper(), n]
			check(Strings.of(StringName(key)) != key, "its line %s in the table" % key)
	return true


## «Цеха» are tier 2's - an enemy's death there "works"; on tier 3 and on, out of his hall, none (no set:
## the entry goes on down the order). Red on the old code: tier 3 gave "works".
func test_the_works_are_tier_2_s_only() -> bool:
	var director := await _director_at(2, false)
	check_eq(director.tier_number(), 2, "control: tier 2")
	var endings := director.services.endings
	check_eq(endings.kind_of_killer(HitInfo.make(10.0, HitInfo.KIND_MELEE, _an_enemy())), "works", "tier 2's enemy: «цеха»")
	return true


func test_no_works_above_tier_2() -> bool:
	var director := await _director_at(3, false)
	check(director.tier_number() == 3 and director.room_type() != Tiers.BOSS, "control: tier 3, not his hall: %s" % director.room_type())
	var endings := director.services.endings
	check_eq(endings.kind_of_killer(HitInfo.make(10.0, HitInfo.KIND_MELEE, _an_enemy())), "", "task 100: tier 3's enemy - no set of his death")
	check_eq(endings.kind_of_killer(HitInfo.make(10.0, HitInfo.KIND_CONTACT, null, Vector3.ZERO, 0.0, Rivet.TAG)), "", "a shot whose shooter is gone, out of his hall: nobody")
	return true
