## Every card a run may bring, read as the player reads it: at each of its levels, new and as a rise - no empty place, no
## word he is not to meet, a number for each place and a place for each number. Its room on the card: test_card_words.gd.
extends TestCase

const LINES := preload("res://drum/module_lines.gd")
const REWARD_CARDS := preload("res://run/director/reward_cards.gd")
const WORD_FORMS := "[а-яё]"
## Each as a whole word, its start given where its endings go on.
const NOT_SAID: Array[String] = ["ты\\b", "тебе\\b", "тебя\\b", "успе(й|ть)\\b", "кобальт", "ослабленн", "полос(а|у|ы|е|ой)\\b", "уже есть"]


func cleanup() -> void:
	Upgrades.clear()
	super()


## What of NOT_SAID `line` says, an empty place too. The engine's `\b` knows no Cyrillic: a letter stands in its place.
func _wrong(line: String) -> PackedStringArray:
	var out := PackedStringArray()
	var said := line.to_lower()
	for word in NOT_SAID:
		var pattern := "(?<!%s)%s" % [WORD_FORMS, word.replace("\\b", "(?!%s)" % WORD_FORMS)]
		if RegEx.create_from_string(pattern).search(said) != null:
			out.append(word)
	if line.strip_edges().is_empty() or line.contains("{") or line.contains("}") or line.contains("%s") or line.contains("  "):
		out.append("an empty place")
	return out


## Metres are said by the tenths.
func _reads(line: String, about: String) -> void:
	check(RegEx.create_from_string("\\d,\\d\\d м(?!%s)" % WORD_FORMS).search(line) == null, "%s: metres by the hundredths: «%s»" % [about, line])
	check_eq(_wrong(line), PackedStringArray(), "%s: «%s»" % [about, line])


func _on_offer() -> Array[StringName]:
	return StyleCards.all_ids().filter(func(id: StringName) -> bool: return not StyleCards.row(id).get("shelved", false))


func test_the_words_not_said_are_found() -> bool:
	for line: String in ["Успей за 3 с.", "Когда ты бьёшь.", "Над кобальтом.", "По ослабленному.", "Полоса горит.", "Урон {n}.", ""]:
		check_eq(_wrong(line).size(), 1, "control: «%s»" % line)
	check(_wrong("Разряд бьёт троих, пятый — вдвое. Полный отброс.").is_empty(), "control: a part of a word is no word")
	return true


func test_every_hero_s_card_reads_whole() -> bool:
	for id in _on_offer():
		for level: int in [1, 2, 3] if Upgrades.LEVELS.has_levels(id) else [1]:
			_reads(Upgrades.line(id, level), "%s at %d" % [id, level])
			if level > 1:
				_reads(Upgrades.line(id, level, level - 1), "%s to %d" % [id, level])
	for id in TeacherTasks.PERKS:
		_reads(TeacherTasks.perk_line(id), id)
	return true


func test_every_module_s_card_reads_whole() -> bool:
	for chamber in ModuleDb.start_chambers():
		_reads(ModuleDb.get_def(chamber).play, "%s before a run" % chamber)
		for level: int in [1, 2, 3]:
			_reads(LINES.augment_line(chamber, level), "%s at %d" % [chamber, level])
		for id in ModuleDb.own_passives(chamber):
			for level: int in [1, 2, 3]:
				_reads(LINES.augment_line(id, level), "%s at %d" % [id, level])
				if level > 1:
					_reads(LINES.augment_line(id, level, null, level - 1), "%s to %d" % [id, level])
	for id in ModuleDb.all_trophies():
		if not ModuleDb.get_def(id).shelved:
			_reads(LINES.augment_line(id), id)
	return true


## A row's number no word holds is counted for nobody; a place no number fills is caught above.
func test_every_number_of_a_row_has_its_place() -> bool:
	for id in ModuleDb.module_ids() + ModuleDb.passive_ids() + ModuleDb.own_passives():
		var def := ModuleDb.get_def(id)
		var parts := {"TEXT": def.numbers}
		for level: int in def.extras:
			parts["LEVEL%d" % level] = def.extras[level]
		for part: String in parts:
			var words := Strings.word(def.text_key(part))
			for number: String in parts[part]:
				check(words.contains("{%s}" % number) or words.contains("{%s:" % number), "%s: {%s} in «%s»" % [id, number, words])
	return true


## «Конденсатор» and «Дублёр» say the step to level 2 in words of its own, no arrow in them; the card held and the other
## steps say their line.
func test_a_step_with_words_of_its_own_says_them_alone() -> bool:
	for id: StringName in [&"clip", &"doubler"]:
		var step := Upgrades.line(id, 2, 1)
		check(not step.contains(Strings.ARROW), "%s to 2: «%s»" % [id, step])
		check(step != Upgrades.line(id, 1) and step != Upgrades.line(id, 2), "%s to 2 says what is new: «%s»" % [id, step])
		for from: int in [1, 2]:
			check(Upgrades.line(id, 3, from).contains(Strings.ARROW), "%s from %d to 3: «%s»" % [id, from, Upgrades.line(id, 3, from)])
	return true


## What a level brings is on its card: an arrow, a new sentence, or a line of the hero's own number under it.
func test_every_rise_says_what_it_brings() -> bool:
	for chamber in ModuleDb.start_chambers():
		for id in ModuleDb.own_passives(chamber):
			for level: int in [2, 3]:
				check(LINES.augment_line(id, level, null, level - 1).contains(Strings.ARROW), "%s to %d" % [id, level])
	var drum := Drum.new()
	drum.setup_augments([&"wave", Drum.EMPTY] as Array[StringName])
	for id in _on_offer():
		for level: int in [2, 3] if Upgrades.LEVELS.has_levels(id) and id != Upgrades.PSYCH_CARDS.OVERLOAD else []:
			var run := RunState.new()
			run.upgrades[id] = level - 1
			Upgrades.apply(run.upgrades)
			Upgrades.offer_levels(run, {id: level})
			var card: Dictionary = REWARD_CARDS.upgrades(run, drum, [id] as Array[StringName], 0).cards[0]
			var before := Upgrades.line(id, level - 1)
			check(str(card["line"]) != before or card.has("now_then"), "%s to %d: «%s»" % [id, level, card["line"]])
	return true
