## Acceptance, task 27 sections 2-3 and rules 8як.1-2 (fedfd02; the three in the shelter talk;
## game-developer's ShelterTalks): by the task's rules, not the code's.
##   - on a return 1-2 of the three say a line each, never all three; the line by the run's
##     condition, by priority (§8як.1): a breakthrough > the first meeting > a record > a streak
##     in one place > what killed him > a breakdown or psychosis' peak > how far he came > the
##     general ones; a death by any enemy of tier 2 one condition death_works (§8як.2);
##   - a line on a return never the same twice in a row;
##   - a talk («Поговорить») not again till every one open is heard;
##   - what is heard in the save; reset.
##   - the volume (task 27 §2's table; the scriptwriter: counted by game/text/dialogues.json): each
##     of the three 25-30 lines on a return (`<who>.in`, new, and `<who>.return`, task 20's), 6-8
##     talks (`<who>.conv`), one talk after each breakthrough 1-4 (`<who>.after_conv`), 2-3 scenes
##     of the three (`scenes`); every key in strings.csv with its Russian; the new lines' keys as
##     §8як.4 says (TALK_<WHO>_IN_<COND>_<N>, the line's cond in it). Each part PENDING till its
##     batch is in strings.csv.
## The class is loaded by its path (no name of it here: a test file must compile before it).
## PENDING till `class_name ShelterTalks` is in the code.
extends "res://tests/qa/qa_base.gd"

const MARK := "class_name ShelterTalks"
const TALKS := "res://story/shelter_talks.gd"
const META := "res://run/meta_store.gd"
const WHO: Array[StringName] = [&"teacher", &"engineer", &"doctor"]
## The order of the conditions by kind (the first kind wins); each kind's names.
const ORDER: Array = [
	["after1", "after2", "after3", "after4"],
	["first"],
	["record"],
	["streak"],
	["death_creep", "death_brute", "death_shooter", "death_trio", "death_breakdown", "death_fall", "death_works"],
	["psy_break", "psy_high", "psy_low"],
	["reach_t1", "reach_trio", "reach_t2"],
	["general"],
]
## A run that holds a condition of every kind at once.
const ALL_AT_ONCE := {"end": "death", "killer": "brute", "reach": "t2", "psy": "break", "record": true, "streak": 3, "after": 2, "first": true}
## Calls enough to go round every talk of one of the three (the task: 6-8 each, more opening later).
const ROUND := 30
const TABLE := "res://text/dialogues.json"
## A line of a scene of the three (game-developer's ShelterTalks.SCENE).
const SCENE := "scene"
## The scriptwriter's batches in strings.csv (their keys, §8як.4).
const BATCH_IN := "TALK_TEACHER_IN_"
const BATCH_CONV := "TALK_TEACHER_CONV_"
const BATCH_AFTER := "TALK_TEACHER_AFTERTALK"
const BATCH_SCENES := "TALK_TRIO_SCENE_"
## Task 27 §2's volume, each of the three.
const IN_LINES := Vector2i(25, 30)
const TALKS_EACH := Vector2i(6, 8)
const SCENES := Vector2i(2, 3)


func _talks() -> GDScript:
	return load(TALKS) as GDScript


static func _kind_of(condition: String) -> int:
	for i in ORDER.size():
		if (ORDER[i] as Array).has(condition):
			return i
	return -1


func _meta_fresh(tag: String) -> void:
	MetaStore.path = qa_meta_path(tag)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))


func _meta_done() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""


## The conditions of a run that holds one of every kind come in the rules' order.
func test_the_conditions_come_by_priority() -> bool:
	if not awaits_text(MARK, "task 27 §3: the conditions by priority (game-developer's ShelterTalks.conditions)"):
		return true
	var got: Array = _talks().call(&"conditions", ALL_AT_ONCE)
	var names: Array[String] = []
	for c: Variant in got:
		names.append(String(c))
	check(not names.is_empty() and names[0] == "after2", "§2-3 a breakthrough first (after2): %s" % [names])
	var last := -1
	for name in names:
		var kind := _kind_of(name)
		check(kind >= 0, "§2 a condition of the task's list: %s" % name)
		check(kind >= last, "§3 by priority - %s after a later kind: %s" % [name, names])
		last = maxi(last, kind)
	for want: String in ["after2", "first", "record", "streak", "death_brute", "psy_break", "reach_t2"]:
		check(names.has(want), "§2 the run holds %s: %s" % [want, names])
	return true


## Each condition alone (as F1 sets it, ShelterTalks.pose): on the return 1-2 of the three
## speak, each once, by the run's highest condition.
func test_one_or_two_speak_by_the_run_s_condition() -> bool:
	if not awaits_text(MARK, "task 27 §2-3: who speaks on a return (game-developer's ShelterTalks.entry)"):
		return true
	_meta_fresh("talks27_entry")
	var scenes_met := 0
	for kind: Array in ORDER:
		for condition: String in kind:
			_talks().call(&"pose", StringName(condition))
			var top: Array = _talks().call(&"conditions", _talks().call(&"facts"))
			check(not top.is_empty() and String(top[0]) == condition, "§3 F1's %s: the run's first condition %s" % [condition, top])
			var said: Array = _talks().call(&"entry")
			# Task 27 §2: the three among themselves - 2-3 scenes as one comes in (game-developer: in
			# place of a general or a how-far line, each once): all three may speak there.
			if said.any(func(line: Dictionary) -> bool: return String(line.get("cond", "")) == SCENE):
				check(condition == "general" or condition.begins_with("reach_"), "§2 a scene of the three only in place of a general or a how-far line, not after %s" % condition)
				scenes_met += 1
				continue
			check(said.size() >= 1 and said.size() <= 2, "§2 on a return after %s 1-2 of the three speak, not all: %d" % [condition, said.size()])
			var who_spoke: Array[StringName] = []
			for line: Dictionary in said:
				var who := StringName(line.get("who", &""))
				check(WHO.has(who), "§2 one of the three speaks: %s" % who)
				check(not who_spoke.has(who), "§2 each of them one line: %s twice" % who)
				who_spoke.append(who)
				check(not String(line.get("text", "")).strip_edges().is_empty(), "§2 a line said after %s" % condition)
				check(String(line.get("cond", "")) == condition, "§2-3 after %s the line by it: %s" % [condition, line.get("cond", "")])
	check(scenes_met <= SCENES.y, "§2 no more scenes of the three than there are: %d" % scenes_met)
	_meta_done()
	return true


## The same condition twice: no one says the same line on two returns in a row.
func test_a_return_s_line_never_twice_in_a_row() -> bool:
	if not awaits_text(MARK, "task 27 §2: no line on a return twice in a row (ShelterTalks.entry)"):
		return true
	_meta_fresh("talks27_row")
	var compared := 0
	for condition: String in ["general", "death_brute", "reach_t1", "first"]:
		var before := {}
		for i in 6:
			_talks().call(&"pose", StringName(condition))
			for line: Dictionary in _talks().call(&"entry"):
				var who := String(line.get("who", ""))
				var text := String(line.get("text", ""))
				if before.has(who):
					compared += 1
					check(text != before[who], "§2 after %s %s never the same line twice in a row: «%s»" % [condition, who, text])
				before[who] = text
	check(compared >= 4, "control: lines on returns in a row compared: %d" % compared)
	_meta_done()
	return true


## «Поговорить» round: a talk again only once every open one is heard - the first repeat
## comes after all the talks seen, and nothing new after it.
func test_a_talk_not_again_till_all_heard() -> bool:
	if not awaits_text(MARK, "task 27 §2: the talks round (ShelterTalks.next_conv)"):
		return true
	_meta_fresh("talks27_round")
	for who in WHO:
		var ids: Array[String] = []
		for i in ROUND:
			var talk: Dictionary = _talks().call(&"next_conv", who)
			if talk.is_empty():
				break
			ids.append(String(talk.get("id", str(talk.get("lines", talk)))))
		check(not ids.is_empty(), "§2 %s has a talk" % who)
		var first_again := -1
		for i in ids.size():
			if ids.slice(0, i).has(ids[i]):
				first_again = i
				break
		if first_again < 0:
			continue
		var round_of := ids.slice(0, first_again)
		for i in range(first_again, ids.size()):
			check(round_of.has(ids[i]), "§2 %s: after the first repeat no talk not heard before (all open ones go first): %s" % [who, ids[i]])
	_meta_done()
	return true


func _table() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
	return parsed if parsed is Dictionary else {}


## strings.csv's keys with their Russian (the first column after the key).
func _strings() -> Dictionary:
	var out := {}
	var file := FileAccess.open("res://text/strings.csv", FileAccess.READ)
	if file == null:
		return out
	file.get_csv_line()
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() >= 2 and not row[0].is_empty():
			out[row[0]] = row[1]
	return out


## Every TALK_ key under `value` (a key, a {text, ...} line, a list, a talk).
static func _keys_in(value: Variant, into: Array[String]) -> void:
	if value is String and String(value).begins_with("TALK_"):
		into.append(String(value))
	elif value is Array:
		for item: Variant in value:
			_keys_in(item, into)
	elif value is Dictionary:
		for k: Variant in value:
			_keys_in(value[k], into)


static func _count(value: Variant) -> int:
	return (value as Array).size() if value is Array else ((value as Dictionary).size() if value is Dictionary else 0)


## Task 27 §2's volume by the table, batch by batch; every key there with its Russian; the new
## lines on a return keyed as §8як.4 says, by their own condition.
func test_the_three_s_lines_in_the_volume_of_section_2() -> bool:
	var table := _table()
	check(not table.is_empty(), "control: dialogues.json read")
	var strings := _strings()
	var parts := 0
	if awaits_text(BATCH_IN, "task 27 §2: the lines on a return (the scriptwriter's batch `in`)"):
		parts += 1
		for who in WHO:
			var ally: Dictionary = table.get(String(who), {})
			var lines := _count(ally.get("in", [])) + _count(ally.get("return", []))
			check(lines >= IN_LINES.x and lines <= IN_LINES.y, "§2 %s: %d lines on a return (new and task 20's), 25-30" % [who, lines])
			for line: Variant in ally.get("in", []):
				var key := String((line as Dictionary).get("text", "")) if line is Dictionary else String(line)
				var cond := String((line as Dictionary).get("cond", "")) if line is Dictionary else ""
				check(not cond.is_empty() and _kind_of(cond) >= 0, "§2, §8як.1-2 %s: the line %s by a condition of the list: «%s»" % [who, key, cond])
				check(key.begins_with("TALK_%s_IN_%s_" % [String(who).to_upper(), cond.to_upper()]), "§8як.4 %s: the key %s as TALK_<WHO>_IN_<COND>_<N> (%s)" % [who, key, cond])
	if awaits_text(BATCH_CONV, "task 27 §2: the talks (the scriptwriter's batch `conv`)"):
		parts += 1
		for who in WHO:
			var talks := _count((table.get(String(who), {}) as Dictionary).get("conv", []))
			check(talks >= TALKS_EACH.x and talks <= TALKS_EACH.y, "§2 %s: %d talks «Поговорить», 6-8" % [who, talks])
	if awaits_text(BATCH_AFTER, "task 27 §2: the talks after the breakthroughs (batch `after_conv`)"):
		parts += 1
		for who in WHO:
			var after: Dictionary = (table.get(String(who), {}) as Dictionary).get("after_conv", {})
			for n: String in ["1", "2", "3", "4"]:
				check(after.has(n) and _count(after[n]) >= 1, "§2 %s: a talk after breakthrough %s" % [who, n])
	if awaits_text(BATCH_SCENES, "task 27 §2: the three's scenes (batch `scenes`)"):
		parts += 1
		var scenes := _count(table.get("scenes", []))
		check(scenes >= SCENES.x and scenes <= SCENES.y, "§2 the three among themselves: %d scenes, 2-3" % scenes)
	if parts > 0:
		var keys: Array[String] = []
		for who in WHO:
			_keys_in(table.get(String(who), {}), keys)
		_keys_in(table.get("scenes", []), keys)
		for key in keys:
			check(strings.has(key) and not String(strings[key]).strip_edges().is_empty(), "§2 the key %s in strings.csv with its Russian" % key)
	return true


## What is heard is in the save (MetaStore [talks]) and a reset empties it.
func test_what_is_heard_is_saved_and_reset() -> bool:
	if not awaits_text(MARK, "task 27 §3: heard in the save (MetaStore [talks], reset_talks)"):
		return true
	_meta_fresh("talks27_save")
	_talks().call(&"pose", &"general")
	_talks().call(&"entry")
	_talks().call(&"next_conv", WHO[0])
	var config := ConfigFile.new()
	check(config.load(MetaStore.file()) == OK, "control: the save written")
	check(config.has_section("talks") and not config.get_section_keys("talks").is_empty(), "§3 what was heard is in the save's [talks]")
	(load(META) as GDScript).call(&"reset_talks")
	var after := ConfigFile.new()
	after.load(MetaStore.file())
	check(not after.has_section("talks") or after.get_section_keys("talks").is_empty(), "§3 F1's reset empties what was heard")
	_meta_done()
	return true
