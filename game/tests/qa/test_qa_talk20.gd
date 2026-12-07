## Acceptance, rules 8о.1-3 (task 20, D-057; 516785f, e8a5d30, dcf0230; docs/characters.md):
## the three's lines by the situation.
## 1: the lines of characters.md in the table of strings, keys TALK_<WHO>_<GROUP>_<N> (MEET,
##    HOUSE, TRIES, SHELTER, SHOP, RETURN, AFTER1) - the author edits them in the table: their
##    words against characters.md a NOTE, their count and presence checked.
## 2: a talk opens by seniority - the meeting (once, the whole group in a row), «after the
##    first breakthrough» (once), «the return» (the first talk with him after a return:
##    random, not the same twice in a row) and then the next of the round house / tries /
##    shelter; a talk again in the same return - at the choice at once. A line true to the
##    run (`when`: death or victory, more rooms than last time, the run's scrap, the
##    teacher's task). The shop's line over its list: at its opening one of the group's, after
##    a purchase the one «after»; the teacher's «Узнали? Прекрасно…» after a task done.
## 3: no school labels the player sees in the teacher's notebook and the pause.
##
## The code (game-developer, his names of 5 December): MetaStore.talk_value(who, key),
## last_run() ([talks], [last_run]); BasementTalk (group &"basement_talk") line() {who, text
## (the key), expression}, at_choice(), heard(who); Dialogues (game/text/dialogues.json:
## keys(who, group) {text, expression, when}); PerkShopScreen.said_text(). By name only:
## PENDING till `static func talk_value(` is in the code.
extends "res://tests/qa/qa_base.gd"

const MARK := "static func talk_value("
## Task 27 §2-3, rules 8як.1-3 (game-developer's slice 3: the menu by the three, «Поговорить» plays
## ShelterTalks.next_conv): the return's lines become the sets on coming in, the round the talks in
## turn - those parts of §8о.2 replaced (test_qa_talks27 holds them now).
const SLICE3 := "func menu_ally("
const META := "res://run/meta_store.gd"
const CHARACTERS := "../docs/characters.md"
const WHO: Array[String] = ["TEACHER", "ENGINEER", "DOCTOR"]
const WHO_NODE := {"TEACHER": &"teacher", "ENGINEER": &"engineer", "DOCTOR": &"doctor"}
## characters.md's headings by group, each character's own words for them.
const HEADINGS := {
	"MEET": ["Знакомство"], "HOUSE": ["О доме"], "TRIES": ["О попытках"], "SHELTER": ["Убежище и вылазки"],
	"SHOP": ["Задания и покупки", "Покупки", "Лечение и покупки"], "RETURN": ["Возвращение"], "AFTER1": ["После первого прорыва"],
}
const ROUND: Array[String] = ["HOUSE", "TRIES", "SHELTER"]
## Rules 8п.2 (task 21; game-developer2's line in game/text/dialogues.gd): from story/returns 3
## the lore enters the round fourth.
const LORE_MARK := "const LORE_FROM := 3"
const SCHOOL: Array[String] = ["урок", "упражнени", "контрольн", "отметк", "сдач", "домашн"]
## The shelter with the three there (8н: story/intro 1 and a return in the save).
const SHELTER := {&"story/intro": 1.0, &"run/basement": 1.0, &"run/structure": 1.0, &"run/end_screen": 0.0}
const TRIO := preload("res://tests/qa/test_qa_trio15.gd")


func _meta() -> GDScript:
	return load(META) as GDScript


## characters.md: {"TEACHER": {"MEET": [lines…], …}, …} - its «- » lines under the bold
## heading of each group, in each character's section.
static func characters_md() -> Dictionary:
	var out := {}
	var text := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join(CHARACTERS))
	var section := ""
	var group := ""
	for raw in text.split("\n"):
		var line := raw.strip_edges()
		if line.begins_with("## "):
			section = {"## Учитель": "TEACHER", "## Инженер": "ENGINEER", "## Врач": "DOCTOR"}.get(line.split(" —")[0], "")
			group = ""
			continue
		if section.is_empty():
			continue
		if line.begins_with("**") and line.count("**") >= 2:
			var heading := line.split("**")[1].strip_edges()
			group = ""
			for key: String in HEADINGS:
				for word: String in HEADINGS[key]:
					if heading.begins_with(word):
						group = key
			continue
		if not group.is_empty() and line.begins_with("- "):
			if not out.has(section):
				out[section] = {}
			if not (out[section] as Dictionary).has(group):
				out[section][group] = []
			(out[section][group] as Array).append(line.substr(2).strip_edges())
	return out


## A key's words as the screen shows them (the table of strings).
static func words(key: String) -> String:
	return ui_text(StringName(key))


## This test's own meta.cfg: a game begun with `returns` returns, the last run's facts.
func _meta_with(returns: int, last_run: Dictionary = {"end": "death", "rooms": 2, "rooms_before": 1, "scrap": 0}, scrap: int = 0) -> void:
	MetaStore.path = qa_meta_path("talk20")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	for i in returns:
		_meta().call(&"add_story_return")
	if scrap > 0:
		MetaStore.add_scrap(scrap)
	var config := ConfigFile.new()
	config.load(MetaStore.file())
	for key: String in last_run:
		config.set_value("last_run", key, last_run[key])
	config.save(MetaStore.file())


## One more return (as a run's end counts it) with the last run's facts.
func _another_return(last_run: Dictionary) -> void:
	_meta().call(&"add_story_return")
	var config := ConfigFile.new()
	config.load(MetaStore.file())
	for key: String in last_run:
		config.set_value("last_run", key, last_run[key])
	config.save(MetaStore.file())


func _done() -> void:
	await finish()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""


func _talk() -> Node:
	return tree.get_first_node_in_group(&"basement_talk")


func _place(who: StringName) -> Node:
	for group: StringName in TRIO.PLACE_GROUPS:
		for node in tree.get_nodes_in_group(group):
			if main.is_ancestor_of(node) and node.get(&"who") != null and StringName(node.get(&"who")) == who:
				return node
	return null


## A talk with `who`: E by him, then E through its lines to the choice; the keys of the
## lines shown, in order; at the choice, Esc ends it. [] when no line came.
func _lines_of_a_talk(who: StringName) -> Array[String]:
	var out: Array[String] = []
	var place := _place(who)
	if place == null:
		return out
	place_player(TRIO._ask(place, &"talk_from"))
	await physics_frames(5)
	await tap(&"interact")
	await game_seconds(0.3)
	for i in 20:
		var talk := _talk()
		if talk == null or bool(talk.call(&"at_choice")):
			break
		var line: Variant = talk.call(&"line")
		if line is Dictionary and not String((line as Dictionary).get("text", "")).is_empty():
			var key := String((line as Dictionary)["text"])
			if out.is_empty() or out[out.size() - 1] != key:
				out.append(key)
		await tap(&"interact")
		await game_seconds(0.2)
	await press_key(KEY_ESCAPE)
	await game_seconds(0.3)
	if tree.paused:
		await press_key(KEY_ESCAPE)
	return out


## The keys of `who`'s talk «meet» in game/text/dialogues.json (a line a key or {text, answers}).
static func _meet_of(who: String) -> Array[String]:
	var out: Array[String] = []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://text/dialogues.json"))
	if not (parsed is Dictionary):
		return out
	for talk: Variant in ((parsed as Dictionary).get(who, {}) as Dictionary).get("conv", []):
		if talk is Dictionary and String((talk as Dictionary).get("id", "")) == "meet":
			for line: Variant in (talk as Dictionary).get("lines", []):
				out.append(String((line as Dictionary).get("text", "")) if line is Dictionary else String(line))
	return out


static func _group_of(key: String) -> String:
	var parts := key.split("_")
	return parts[2] if parts.size() >= 4 else ""


## 1: the table holds characters.md's lines - every group's keys there, as many as the
## draft's lines, none empty or [TODO]; the words against the draft a NOTE (the author edits
## the table). The Trio's entry: BOSS_INTRO_<HEAD>_1..5.
func test_the_table_holds_the_lines() -> bool:
	if not awaits_text(MARK, "rules 8o.1: the three's lines in the table"):
		return true
	var draft := characters_md()
	check(draft.size() == 3, "control: characters.md's three read: %s" % [draft.keys()])
	for who: String in WHO:
		var groups: Dictionary = draft.get(who, {})
		for group: String in HEADINGS:
			var lines: Array = groups.get(group, [])
			check(not lines.is_empty(), "control: characters.md - %s %s" % [who, group])
			for n in lines.size():
				var key := "TALK_%s_%s_%d" % [who, group, n + 1]
				var said := words(key)
				check(not said.is_empty() and said != key and not said.contains("[TODO]"), "§8о.1 %s in the table: «%s»" % [key, said])
				if said != String(lines[n]):
					print("NOTE §8о.1 %s differs from characters.md: «%s» / «%s»" % [key, said, lines[n]])
			var extra := "TALK_%s_%s_%d" % [who, group, lines.size() + 1]
			var more := words(extra)
			check(more == extra or more.is_empty() or more.contains("[TODO]"), "§8о.1 %s: no more lines than the draft's %d: «%s»" % [extra, lines.size(), more])
	for head: String in ["COOK", "CLEANER", "WARDEN"]:
		for n in 5:
			var key := "BOSS_INTRO_%s_%d" % [head, n + 1]
			var said := words(key)
			check(not said.is_empty() and said != key and not said.contains("[TODO]"), "§8о.4 %s in the table: «%s»" % [key, said])
	return true


## 2: the first talk after the first death - the meeting whole, in a row, then the choice;
## a talk again - at the choice at once; the next return - no meeting again (M1), the
## return's line and the round's next (M4).
func test_the_meeting_once_whole_then_the_return_and_the_round() -> bool:
	if not awaits_text(MARK, "rules 8o.2: the meeting"):
		return true
	_meta_with(1)
	var talks27 := code_holds(SLICE3)
	# Task 27 (slice 3): the hero's answers off here (talk/hero_answers 0) - the meeting's own lines.
	var knobs := SHELTER.duplicate()
	if talks27:
		knobs[&"talk/hero_answers"] = 0.0
	await start_main(20101, knobs)
	await physics_frames(5)
	var first := await _lines_of_a_talk(&"teacher")
	var meet: Array[String] = []
	if talks27:
		# §8як.3: the meeting is the scriptwriter's talk «meet» (task 20's MEET lines in it, grown).
		meet = _meet_of("teacher")
		check(not meet.is_empty(), "control: the teacher's talk «meet» in dialogues.json")
	else:
		for n in (characters_md()["TEACHER"]["MEET"] as Array).size():
			meet.append("TALK_TEACHER_MEET_%d" % (n + 1))
	check_eq(first, meet, "§8о.2 (e8a5d30), §8як.3 the first talk after the first death: the meeting whole, in a row")
	var again := await _lines_of_a_talk(&"teacher")
	if talks27:
		# Task 27 §2, §8як.3 (game-developer's slice 3): «Поговорить» plays the talks in turn - a talk
		# again in the same return is the next talk, not the meeting again.
		check(not again.is_empty() and not again.any(func(k: String) -> bool: return _group_of(k) == "MEET"), "§8як.3 a talk again in the same return: the next talk, not the meeting: %s" % [again])
	else:
		check(again.is_empty(), "§8о.2 a talk again in the same return: at the choice at once: %s" % [again])
	await finish()
	# The next return.
	_another_return({"end": "death", "rooms": 2, "rooms_before": 2, "scrap": 0})
	await start_main(20102, SHELTER)
	await physics_frames(5)
	var second := await _lines_of_a_talk(&"teacher")
	check(not second.any(func(k: String) -> bool: return _group_of(k) == "MEET"), "§8о.2 (M1) the meeting once: not again: %s" % [second])
	if talks27:
		pending("§8о.2 (M4) «the return» first in the first talk after a return - replaced by §8як.1: the return's lines are the sets on coming in (test_qa_talks27)")
	else:
		check(second.size() == 2 and _group_of(second[0]) == "RETURN" and _group_of(second[1]) == "HOUSE", "§8о.2 (M4, e8a5d30) the first talk after a return: «the return», then the round's next (house 1): %s" % [second])
		if second.size() == 2:
			check_eq(second[1], "TALK_TEACHER_HOUSE_1", "§8о.2 the round opens on «о доме» 1")
	await _done()
	return true


## 2: the round house / tries / shelter in turn, a return each: house 1, tries 1, shelter 1,
## house 2; each first talk «the return» first. Rules 8п.2 (task 21): from the 3rd return the
## lore fourth in the round, in order - on returns 2-6: house 1, tries 1, shelter 1, lore 1,
## house 2 (once game-developer2's line LORE_MARK is in the code).
func test_the_round_goes_house_tries_shelter() -> bool:
	if not awaits_text(MARK, "rules 8o.2: the round"):
		return true
	if code_holds(SLICE3):
		pending("§8о.2 the round house / tries / shelter - replaced by §8як.3 and task 27 §2: the talks in turn, task 20's lines one-line talks among them (test_qa_talks27.test_a_talk_not_again_till_all_heard)")
		return true
	var lore := code_holds(LORE_MARK)
	var groups: Array[String] = ROUND.duplicate()
	var wanted: Array[String] = ["TALK_ENGINEER_HOUSE_1", "TALK_ENGINEER_TRIES_1", "TALK_ENGINEER_SHELTER_1", "TALK_ENGINEER_HOUSE_2"]
	var rule := "§8о.2 the round: house 1, tries 1, shelter 1, house 2"
	if lore:
		groups.append("LORE")
		wanted = ["TALK_ENGINEER_HOUSE_1", "TALK_ENGINEER_TRIES_1", "TALK_ENGINEER_SHELTER_1", "TALK_ENGINEER_LORE_1", "TALK_ENGINEER_HOUSE_2"]
		rule = "§8о.2, §8п.2 the round from the 3rd return with the lore fourth: house 1, tries 1, shelter 1, lore 1, house 2"
	_meta_with(1)
	await start_main(20111, SHELTER)
	await physics_frames(5)
	await _lines_of_a_talk(&"engineer")
	await finish()
	var round_seen: Array[String] = []
	for i in wanted.size():
		_another_return({"end": "death", "rooms": 1, "rooms_before": 1, "scrap": 0})
		await start_main(20112 + i, SHELTER)
		await physics_frames(5)
		var said := await _lines_of_a_talk(&"engineer")
		for key in said:
			if groups.has(_group_of(key)):
				round_seen.append(key)
		await finish()
	check_eq(round_seen, wanted, rule)
	await _done()
	return true


## 2: «the return» random of the group, never the same twice in a row (M2); not one line
## always.
func test_the_return_never_the_same_twice_in_a_row() -> bool:
	if not awaits_text(MARK, "rules 8o.2: the return's line"):
		return true
	if code_holds(SLICE3):
		pending("§8о.2 (M2) «the return» not twice in a row - replaced by §8як.1: the return's lines in the sets on coming in, two returns two sets (test_qa_talks27.test_a_return_s_line_never_twice_in_a_row)")
		return true
	_meta_with(1)
	await start_main(20121, SHELTER)
	await physics_frames(5)
	await _lines_of_a_talk(&"doctor")
	await finish()
	var returns: Array[String] = []
	for i in 8:
		_another_return({"end": "death", "rooms": 1, "rooms_before": 1, "scrap": 0})
		await start_main(20122 + i, SHELTER)
		await physics_frames(5)
		var said := await _lines_of_a_talk(&"doctor")
		var line := said.filter(func(k: String) -> bool: return _group_of(k) == "RETURN")
		if not line.is_empty():
			returns.append(line[0])
		await finish()
	check(returns.size() >= 6, "control: the doctor's «return» heard: %s" % [returns])
	var twice := false
	for i in range(1, returns.size()):
		twice = twice or returns[i] == returns[i - 1]
	check(not twice, "§8о.2 (M2) «the return» not the same twice in a row: %s" % [returns])
	var kinds := {}
	for key in returns:
		kinds[key] = true
	check(kinds.size() >= 2, "§8о.2 «the return» random of the group: %s" % [kinds.keys()])
	await _done()
	return true


## 2 (e8a5d30): a line true to the run - after a victory none about a death («Опять в
## хлам»); «Принёс что-нибудь? Нет?» only with no scrap from the run; «Вы держались дольше»
## only with more rooms cleared than the time before.
func test_the_return_s_line_is_true() -> bool:
	if not awaits_text(MARK, "rules 8o.2: a true line"):
		return true
	if code_holds(SLICE3):
		pending("§8о.2 (e8a5d30) a return's line true to the run - carried into the sets (§8як.3: their `when`; test_qa_talks27.test_a_set_said_only_when_its_when_holds)")
		return true
	var draft := characters_md()
	var engineer: Array = draft["ENGINEER"]["RETURN"]
	var teacher: Array = draft["TEACHER"]["RETURN"]
	var death_line := "TALK_ENGINEER_RETURN_%d" % (engineer.find("Опять в хлам. Ты им гвозди забиваешь, что ли?") + 1)
	var no_scrap := "TALK_ENGINEER_RETURN_%d" % (engineer.find("Принёс что-нибудь? Нет? Ну хоть сам вернулся.") + 1)
	var longer := "TALK_TEACHER_RETURN_%d" % (teacher.find("Вы держались дольше, чем в прошлый раз. Это прогресс. Или привычка.") + 1)
	_meta_with(1)
	await start_main(20131, SHELTER)
	await physics_frames(5)
	await _lines_of_a_talk(&"engineer")
	await _lines_of_a_talk(&"teacher")
	await finish()
	var heard: Array[String] = []
	for i in 6:
		# A victory with scrap, fewer rooms than before: none of the three may be said.
		_another_return({"end": "victory", "rooms": 2, "rooms_before": 4, "scrap": 30})
		await start_main(20132 + i, SHELTER)
		await physics_frames(5)
		heard.append_array(await _lines_of_a_talk(&"engineer"))
		heard.append_array(await _lines_of_a_talk(&"teacher"))
		await finish()
	check(not heard.has(death_line), "§8о.2 (e8a5d30) after a victory no line of a death («Опять в хлам»): %s" % [heard])
	check(not heard.has(no_scrap), "§8о.2 «Принёс что-нибудь? Нет?» not with the run's scrap: %s" % [heard])
	check(not heard.has(longer), "§8о.2 «Вы держались дольше» not with fewer rooms than before: %s" % [heard])
	await _done()
	return true


## 2: «after the first breakthrough» - in the first talk after breakthrough 1, once.
func test_after_the_first_breakthrough_once() -> bool:
	if not awaits_text(MARK, "rules 8o.2: after the first breakthrough"):
		return true
	_meta_with(1)
	await start_main(20141, SHELTER)
	await physics_frames(5)
	await _lines_of_a_talk(&"doctor")
	await finish()
	_meta().call(&"set_breakthroughs", 1)
	_another_return({"end": "victory", "rooms": 6, "rooms_before": 3, "scrap": 40})
	await start_main(20142, SHELTER)
	await physics_frames(5)
	var said := await _lines_of_a_talk(&"doctor")
	check(not said.is_empty() and said[0] == "TALK_DOCTOR_AFTER1_1", "§8о.2 after breakthrough 1 the first line «после первого прорыва»: %s" % [said])
	await finish()
	_another_return({"end": "death", "rooms": 3, "rooms_before": 6, "scrap": 0})
	await start_main(20143, SHELTER)
	await physics_frames(5)
	said = await _lines_of_a_talk(&"doctor")
	check(not said.has("TALK_DOCTOR_AFTER1_1"), "§8о.2 «после первого прорыва» once: %s" % [said])
	await _done()
	return true


## 2 (e8a5d30): the shop's line over its list - at its opening one of the group's lines
## «at the opening», after a purchase the one «after» in its place.
func test_the_shop_s_line_at_opening_and_after_a_purchase() -> bool:
	if not awaits_text(MARK, "rules 8o.2: the shop's line"):
		return true
	var draft := characters_md()
	var engineer: Array = draft["ENGINEER"]["SHOP"]
	var after := String(engineer.filter(func(l: String) -> bool: return l.begins_with("Подкрутил"))[0])
	var opening := engineer.filter(func(l: String) -> bool: return l != after)
	_meta_with(1, {"end": "death", "rooms": 1, "rooms_before": 1, "scrap": 0}, 500)
	await start_main(20151, SHELTER)
	await physics_frames(5)
	var place := _place(&"engineer")
	place_player(TRIO._ask(place, &"talk_from"))
	await physics_frames(5)
	await tap(&"interact")
	await game_seconds(0.3)
	await to_the_choice()
	await tap(&"interact")
	await frames(3)
	var shop: Node = overlay.get(&"perk_shop")
	check(shop != null and bool(shop.call(&"is_open")), "control: the engineer's screen")
	if shop != null and bool(shop.call(&"is_open")):
		var said := String(shop.call(&"said_text"))
		check(opening.has(said), "§8о.2 the engineer's screen opens with one of his «at the opening» lines: «%s»" % said)
		check(" ".join(visible_texts(shop)).contains(said), "§8о.2 the line over the list on the screen")
		var bought := false
		for row: Variant in ["armor", "fists", "drive", "cock"]:
			if not bought and bool(shop.call(&"buy", StringName(row))):
				bought = true
		check(bought, "control: a purchase made")
		await frames(3)
		check_eq(String(shop.call(&"said_text")), after, "§8о.2 (e8a5d30) after a purchase the line «after» in its place")
	await _done()
	return true


## 3: no school labels the player sees - in the teacher's notebook and the pause's tasks.
func test_no_school_words_for_the_teacher_s_tasks() -> bool:
	if not awaits_text(MARK, "rules 8o.3: the teacher's words"):
		return true
	_meta_with(1, {"end": "death", "rooms": 1, "rooms_before": 1, "scrap": 0}, 500)
	await start_main(20161, SHELTER)
	await physics_frames(5)
	var place := _place(&"teacher")
	place_player(TRIO._ask(place, &"talk_from"))
	await physics_frames(5)
	await tap(&"interact")
	await game_seconds(0.3)
	await to_the_choice()
	await tap(&"interact")
	await frames(3)
	var shop: Node = overlay.get(&"perk_shop")
	if shop != null and bool(shop.call(&"is_open")):
		shop.call(&"buy", &"notebook")
		await frames(3)
		var shown := " ".join(visible_texts(shop)).to_lower()
		for word in SCHOOL:
			check(not shown.contains(word), "§8о.3 no «%s…» in the teacher's notebook: %s" % [word, shown.left(200)])
		await press_key(KEY_ESCAPE)
		await game_seconds(0.3)
	if tree.paused:
		await press_key(KEY_ESCAPE)
	await _done()
	return true
