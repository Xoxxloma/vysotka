## Acceptance, autonomous run 2, A11 (rules design.md §8ящ.4), carried into the game's rule by task 65
## (`[АВТОР]` 16.12: «удар точно должен быть отдельно»; game-developer: the probe's words of mode 1 are the keys'
## own now, no `_SPLIT` / `_HOLD`, no `strike/mode`): in the real game (main.tscn) the archive's cards «Рыжий»,
## «Громила», «Элита», «Наладчик» and the teacher's drum talk say the strong strike does not shoot - the drum
## shoots on its own command, a passive misfire is no shot (no word of a weak strike).
## Read by the code's names: Archive.card_text(role), the shelter's BasementTalk (line_text, line_index, next,
## answers, answer), ShelterTalks / Dialogues, MetaStore.
extends "res://tests/qa/qa_base.gd"

## §8ящ.4: the cards' keys and what each says now (the probe's words of mode 1, A11).
const CARDS := {&"hero": "CARD_HERO_TEXT", &"brute": "CARD_BRUTE_TEXT", &"elite": "CARD_ELITE_TEXT", &"fixer": "CARD_FIXER_TEXT"}
const CARD_WORDS := {
	&"hero": "стреляет заряженный барабан отдельно", &"brute": "один сильный удар",
	&"elite": "Щит ломают выстрел барабана, сильный удар", &"fixer": "вместо выстрела выходит осечка",
}
## The teacher's lines and their words of the rule.
const TALK_WORDS := {"TALK_TEACHER_HOW_1_2": "по вашей команде", "TALK_TEACHER_HOW_1_3B": "спускаете курок"}
const LOOP := {
	&"drum/preset": 7.0, &"grab/enabled": 0.0, &"psychosis/bonus_max": 0.0, &"env/count_max": 0.0,
	&"brute/hp": 5000.0, &"brute/damage": 0.0, &"brute/piston_range_max": 0.0, &"brute/charge_length": 0.0,
	&"creep/damage": 0.0, &"player/max_hp": 100000.0, &"shooter/rivet_damage": 0.0,
}
var META_PATH: String = qa_meta_path("words_a11")


func _meta_fresh() -> void:
	MetaStore.path = META_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))


func _meta_done() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	MetaStore.path = ""


## The archive's cards (the loop, a fight): the strike does not shoot; no word of a mode left in the table.
func test_the_cards_say_the_strike_does_not_shoot() -> bool:
	await start_main(65101, LOOP)
	await physics_frames(3)
	for role: StringName in CARDS:
		var text := Archive.card_text(role)
		check(text.contains(String(CARD_WORDS[role])), "§8ящ.4 the card of %s: «%s» in «%s»" % [role, CARD_WORDS[role], text])
		check(not text.contains("сильный удар при заряженном барабане стреляет"), "§8ящ.4 the card of %s: no strike that shoots" % role)
		for suffix: String in ["_SPLIT", "_HOLD"]:
			var key := String(CARDS[role]) + suffix
			check_eq(Strings.of(StringName(key)), key, "§8ящ.4 no %s in the table" % key)
	await finish()
	return true


## The teacher's «how_drum» in the shelter (his first explanation on the first return, §8яч.4): its second line
## and the reply inserted by the hero's first answer: the shot is a command of its own, not the strike's.
func test_the_teacher_s_drum_talk_says_the_shot_is_apart() -> bool:
	for _once in 1:
		_meta_fresh()
		Dialogues.reload()
		MetaStore.add_story_return()
		MetaStore.set_talk_value(&"teacher", Dialogues.HEARD_MEET, 1)
		await start_main(65112, {&"run/basement": 1.0, &"run/structure": 1.0, &"meta/perks": 1.0, &"drum/preset": 7.0})
		var teacher: BasementAlly = null
		for wait in 120:
			await physics_frames(1)
			for ally in director.get_allies():
				if ally.who == &"teacher":
					teacher = ally
			if teacher != null:
				break
		check(teacher != null, "control: the teacher in the shelter")
		var talk: BasementTalk = director.basement_talk() if teacher != null else null
		if talk != null:
			player.call(&"teleport", teacher.talk_from() + Vector3(0.0, 0.0, 0.3))
			await physics_frames(3)
			await tap(&"interact")
			await physics_frames(3)
			if director.talking_ally() != teacher:
				talk.choose(BasementTalk.MENU_TALK)
				await physics_frames(3)
			check(director.talking_ally() == teacher, "control: talking to the teacher")
			var lines := talk.lines()
			check(not lines.is_empty() and str(lines[0].get("text", "")) == "TALK_TEACHER_HOW_1_1", "control: his talk is «how_drum»: %s" % [lines.slice(0, 1)])
			var seen := {}
			var answered := false
			for step in 16:
				var text := str(talk.line().get("text", ""))
				if not text.is_empty():
					seen[text] = talk.line_text()
				if text == "TALK_TEACHER_HOW_1_3B" or talk.line().is_empty() and answered:
					break
				if not answered and not talk.answers().is_empty():
					answered = true
					talk.answer(0)
				else:
					talk.next()
				await physics_frames(2)
			for base: String in TALK_WORDS:
				check(seen.has(base), "control: the line %s said: %s" % [base, seen.keys()])
				if seen.has(base):
					check(String(seen[base]).contains(String(TALK_WORDS[base])), "§8ящ.4 the teacher's %s: «%s» in «%s»" % [base, TALK_WORDS[base], seen[base]])
		await finish()
		_meta_done()
	return true
