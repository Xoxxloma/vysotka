## Acceptance, rules 8p (task 21, idea 1, D-058; game-developer2's ce4f6e2, the scriptwriter's
## 6912401, 61c02f8): the three's lore in their talks.
## 2: the group lore (6 lines a character, TALK_<WHO>_LORE_<N>) from story/returns 3 the
##    round's fourth (house, tries, shelter, lore, house...), in order, once each.
## 3: after the breakthroughs 2-4 - their groups as after1's, the whole group in a row in the
##    first talk after; of several reached at once only the highest, the lower never later.
## 4: a line's condition `when` {"breakthroughs": [min, max]}: the recognition lines (the
##    scriptwriter's: TALK_TEACHER/ENGINEER_HOUSE_4, TRIES_4, SHELTER_3, TALK_DOCTOR_HOUSE_3,
##    TRIES_3, SHELTER_2) only at 3-4; the doctor's «...и это кресло» (TALK_DOCTOR_TRIES_2)
##    only at 0-2.
## 5: Рыжий silent - no line of his in a talk.
## The talks as the game opens them, a first talk each return: Dialogues.opening(who) (the
## code's, by name) on a meta file of this test's own; the returns and breakthroughs counted
## by MetaStore as a run's end and a scene do.
## Mutation (the lead): a lore line out of order.
extends "res://tests/qa/qa_base.gd"

const MARK := "const LORE_FROM := 3"
const WHO: Array[StringName] = [&"teacher", &"engineer", &"doctor"]
const LORE_LINES := 6
const LORE_FROM := 3
const RECOGNITION: Dictionary[StringName, Array] = {
	&"teacher": ["TALK_TEACHER_HOUSE_4", "TALK_TEACHER_TRIES_4", "TALK_TEACHER_SHELTER_3"],
	&"engineer": ["TALK_ENGINEER_HOUSE_4", "TALK_ENGINEER_TRIES_4", "TALK_ENGINEER_SHELTER_3"],
	&"doctor": ["TALK_DOCTOR_HOUSE_3", "TALK_DOCTOR_TRIES_3", "TALK_DOCTOR_SHELTER_2"],
}
const FALSE_AFTER_3 := "TALK_DOCTOR_TRIES_2"
const RETURNS := 40


func _fresh(breakthroughs: int = 0) -> void:
	MetaStore.path = qa_meta_path("lore21")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	if breakthroughs > 0:
		MetaStore.set_breakthroughs(breakthroughs)


func _done() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""


## The first talk with `who` in each of `returns` returns: [[returns, [keys…], [whos…]]].
func _talks(who: StringName, returns: int) -> Array:
	var out: Array = []
	for i in returns:
		MetaStore.add_story_return()
		var keys: Array[String] = []
		var whos: Array[String] = []
		for line: Dictionary in Dialogues.opening(who):
			keys.append(String(line.get("text", "")))
			whos.append(String(line.get("who", "")))
		out.append([MetaStore.story_returns(), keys, whos])
	return out


static func _group(key: String) -> String:
	var parts := key.split("_")
	return parts[2] if parts.size() >= 4 else ""


## 2, 5: the lore from the 3rd return, in order 1-6, each once; none before; Рыжий silent.
func test_the_lore_from_the_3rd_return_in_order() -> bool:
	if not awaits_text(MARK, "rules 8p.2: the lore in the round"):
		return true
	for who in WHO:
		_fresh()
		var talks := _talks(who, RETURNS)
		var lore: Array[String] = []
		var early: Array[String] = []
		var heroes: Array[String] = []
		for talk: Array in talks:
			for key: String in talk[1]:
				if _group(key) == "LORE":
					lore.append(key)
					if int(talk[0]) < LORE_FROM:
						early.append("%s at return %d" % [key, int(talk[0])])
			for line_who: String in talk[2]:
				if line_who == "hero":
					heroes.append(line_who)
		var tag := String(who).to_upper()
		var wanted: Array[String] = []
		for n in LORE_LINES:
			wanted.append("TALK_%s_LORE_%d" % [tag, n + 1])
		check(early.is_empty(), "§8п.2 %s: no lore before the 3rd return: %s" % [who, early])
		check_eq(lore, wanted, "§8п.2 %s: the lore in order 1-6, each once, in %d returns" % [who, RETURNS])
		check(heroes.is_empty(), "§8п.5 %s: Рыжий silent in the talks" % who)
		_done()
	return true


## 3: breakthroughs 2, then 3 - after2's group whole in the first talk after, then after3's;
## a jump from 0 to 4 - after4's whole, after1-3 never.
func test_after_n_the_whole_group_the_highest_only() -> bool:
	if not awaits_text(MARK, "rules 8p.3: after the breakthroughs"):
		return true
	for who in WHO:
		var tag := String(who).to_upper()
		_fresh()
		_talks(who, 2)
		MetaStore.set_breakthroughs(2)
		var at_2: Array[String] = (_talks(who, 1)[0] as Array)[1]
		var after_2 := _keys_of_group(tag, "AFTER2")
		check(not after_2.is_empty(), "control: %s has after2's lines" % who)
		check_eq(at_2.slice(0, after_2.size()), after_2, "§8п.3 %s: at breakthrough 2 after2's group whole, in a row: %s" % [who, at_2])
		check(not at_2.any(func(k: String) -> bool: return _group(k) in ["AFTER1", "AFTER3", "AFTER4"]), "§8п.3 %s: no other after at 2: %s" % [who, at_2])
		MetaStore.set_breakthroughs(3)
		var at_3: Array[String] = (_talks(who, 1)[0] as Array)[1]
		var after_3 := _keys_of_group(tag, "AFTER3")
		check_eq(at_3.slice(0, after_3.size()), after_3, "§8п.3 %s: then at 3 after3's: %s" % [who, at_3])
		_done()
		# 0 to 4 at once.
		_fresh()
		_talks(who, 2)
		MetaStore.set_breakthroughs(4)
		var talks := _talks(who, 12)
		var first: Array[String] = (talks[0] as Array)[1]
		var after_4 := _keys_of_group(tag, "AFTER4")
		check_eq(first.slice(0, after_4.size()), after_4, "§8п.3 %s: a jump to 4 - after4's whole: %s" % [who, first])
		var lower: Array[String] = []
		for talk: Array in talks:
			for key: String in talk[1]:
				if _group(key) in ["AFTER1", "AFTER2", "AFTER3"]:
					lower.append(key)
		check(lower.is_empty(), "§8п.3 %s: after a jump to 4 the lower afters never: %s" % [who, lower])
		_done()
	return true


## The keys TALK_<WHO>_<GROUP>_1.. in the table, in order.
func _keys_of_group(tag: String, group: String) -> Array[String]:
	var out: Array[String] = []
	for n in range(1, 20):
		var key := "TALK_%s_%s_%d" % [tag, group, n]
		var said := ui_text(StringName(key))
		if said.is_empty() or said == key:
			break
		out.append(key)
	return out


## 4: the recognition lines only at breakthroughs 3-4, the doctor's chair line only at 0-2.
func test_the_lines_by_the_breakthroughs() -> bool:
	if not awaits_text(MARK, "rules 8p.4: the lines by the breakthroughs"):
		return true
	for who in WHO:
		for breakthroughs: int in [0, 3]:
			_fresh(breakthroughs)
			var said: Array[String] = []
			for talk: Array in _talks(who, RETURNS):
				said.append_array(talk[1] as Array)
			for key: String in RECOGNITION[who]:
				if breakthroughs < 3:
					check(not said.has(key), "§8п.4 %s at breakthroughs %d: no recognition line %s" % [who, breakthroughs, key])
				else:
					check(said.has(key), "§8п.4 %s at breakthroughs %d: the recognition line %s in %d returns" % [who, breakthroughs, key, RETURNS])
			if who == &"doctor":
				if breakthroughs < 3:
					check(said.has(FALSE_AFTER_3), "§8п.4 control: the doctor's chair line at %d" % breakthroughs)
				else:
					check(not said.has(FALSE_AFTER_3), "§8п.4 the doctor's chair line never at breakthroughs %d" % breakthroughs)
			_done()
	return true
