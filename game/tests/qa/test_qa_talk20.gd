## Acceptance, rules 8о.1-3 (task 20, D-057; 516785f, e8a5d30, dcf0230; docs/characters.md):
## the three's lines by the situation.
## 1: the lines of characters.md in the table of strings, keys TALK_<WHO>_<GROUP>_<N> (MEET,
##    HOUSE, TRIES, SHELTER, SHOP, RETURN, AFTER1) - the author edits them in the table: their
##    count and presence checked.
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

const META := "res://core/save/meta_store.gd"
const WHO: Array[String] = ["TEACHER", "ENGINEER", "DOCTOR"]
## docs/characters.md's lines of each of the three by group (its bold headings «Знакомство», «О доме», «О попытках»,
## «Убежище и вылазки», «…покупки», «Возвращение», «После первого прорыва»): how many.
const DRAFT := {
	"TEACHER": {"MEET": 3, "HOUSE": 4, "TRIES": 4, "SHELTER": 3, "SHOP": 3, "RETURN": 3, "AFTER1": 1},
	"ENGINEER": {"MEET": 2, "HOUSE": 4, "TRIES": 4, "SHELTER": 3, "SHOP": 3, "RETURN": 3, "AFTER1": 1},
	"DOCTOR": {"MEET": 3, "HOUSE": 3, "TRIES": 3, "SHELTER": 2, "SHOP": 3, "RETURN": 3, "AFTER1": 1},
}
const ROUND: Array[String] = ["HOUSE", "TRIES", "SHELTER"]
const SCHOOL: Array[String] = ["урок", "упражнени", "контрольн", "отметк", "сдач", "домашн"]
## The shelter with the three there (8н: story/intro 1 and a return in the save).
const SHELTER := {&"story/intro": 1.0, &"run/basement": 1.0}
const TRIO := preload("res://tests/qa/test_qa_trio15.gd")


func _meta() -> GDScript:
	return load(META) as GDScript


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
## draft's lines, none empty or [TODO] (their words the author's, edited in the table). The Trio's entry:
## BOSS_INTRO_<HEAD>_1..5.
func test_the_table_holds_the_lines() -> bool:
	for who: String in WHO:
		var groups: Dictionary = DRAFT[who]
		for group: String in groups:
			var count := groups[group] as int
			for n in count:
				var key := "TALK_%s_%s_%d" % [who, group, n + 1]
				var said := words(key)
				check(not said.is_empty() and said != key and not said.contains("[TODO]"), "§8о.1 %s in the table: «%s»" % [key, said])
			var extra := "TALK_%s_%s_%d" % [who, group, count + 1]
			var more := words(extra)
			check(more == extra or more.is_empty() or more.contains("[TODO]"), "§8о.1 %s: no more lines than the draft's %d: «%s»" % [extra, count, more])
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
	_meta_with(1)
	# Task 27 (slice 3): the hero's answers off here (talk/hero_answers 0) - the meeting's own lines.
	var knobs := SHELTER.duplicate()
	knobs[&"talk/hero_answers"] = 0.0
	await start_main(20101, knobs)
	await physics_frames(5)
	var first := await _lines_of_a_talk(&"teacher")
	# §8як.3: the meeting is the scriptwriter's talk «meet» (task 20's MEET lines in it, grown).
	var meet: Array[String] = _meet_of("teacher")
	check(not meet.is_empty(), "control: the teacher's talk «meet» in dialogues.json")
	check_eq(first, meet, "§8о.2 (e8a5d30), §8як.3 the first talk after the first death: the meeting whole, in a row")
	var again := await _lines_of_a_talk(&"teacher")
	# Task 27 §2, §8як.3 (game-developer's slice 3): «Поговорить» plays the talks in turn - a talk again in the
	# same return is the next talk, not the meeting again.
	check(not again.is_empty() and not again.any(func(k: String) -> bool: return _group_of(k) == "MEET"), "§8як.3 a talk again in the same return: the next talk, not the meeting: %s" % [again])
	await finish()
	# The next return.
	_another_return({"end": "death", "rooms": 2, "rooms_before": 2, "scrap": 0})
	await start_main(20102, SHELTER)
	await physics_frames(5)
	var second := await _lines_of_a_talk(&"teacher")
	check(not second.any(func(k: String) -> bool: return _group_of(k) == "MEET"), "§8о.2 (M1) the meeting once: not again: %s" % [second])
	# (M4) «the return» first in that talk - §8як.1 replaced it: the return's lines are the sets on coming in
	# (test_qa_talks27).
	await _done()
	return true


## 2: «after the first breakthrough» - in the first talk after breakthrough 1, once.
func test_after_the_first_breakthrough_once() -> bool:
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
	var engineer: Array[String] = []
	for n in DRAFT["ENGINEER"]["SHOP"] as int:
		engineer.append(words("TALK_ENGINEER_SHOP_%d" % (n + 1)))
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
