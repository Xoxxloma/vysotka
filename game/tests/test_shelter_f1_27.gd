## Task 27 §3, slice 4: F1 «Разговоры» - every condition of the three's entry
## lines to pick (TalkCondition), «в убежище с условием» poses it (the last
## run's facts: it ranks first) and a return if none, then a new run (into the
## shelter); «сбросить услышанное» forgets what they said; «Рыжий отвечает
## (1 да, 0 нет)» - talk/hero_answers among «ГЛАВНОЕ».
extends TestCase


func test_f1_talks() -> bool:
	var hud := DebugHud.new()
	add_node(hud)
	await frames(2)
	var listed: Array[StringName] = []
	for pair: Array in DebugHud.TALK_CONDITIONS:
		listed.append(pair[0])
	for level: Array in ShelterTalks.LEVELS:
		for cond: StringName in level:
			check(listed.has(cond), "§3 F1: «%s» to pick" % cond)
	var picker := hud.find_child("TalkCondition", true, false) as OptionButton
	check(picker != null and picker.item_count == listed.size(), "the conditions in F1's list")
	var restarted := [0]
	hud.shelter_restart = func() -> void: restarted[0] += 1
	check(not MetaStore.has_returned(), "control: a save with no return")
	picker.select(listed.find(&"death_brute"))
	(hud.find_child("EnterShelter", true, false) as Button).pressed.emit()
	check_eq(restarted[0], 1, "§3 «в убежище с условием»: a new run")
	check_eq(ShelterTalks.conditions(ShelterTalks.facts())[0], &"death_brute", "§3 the condition posed ranks first")
	check(MetaStore.has_returned(), "a return counted: the three there")
	hud.enter_shelter_with(&"after3")
	check_eq(ShelterTalks.conditions(ShelterTalks.facts())[0], &"after3", "after breakthrough 3 posed")
	MetaStore.set_talk_value(&"teacher", "conv_c1", 1)
	var reset: Button = null
	for node in hud.find_children("*", "Button", true, false):
		if (node as Button).text == DebugHud.TALK_RESET_TEXT:
			reset = node
	check(reset != null, "§3 «сбросить услышанное» in F1")
	if reset != null:
		reset.pressed.emit()
	check_eq(MetaStore.talk_value(&"teacher", "conv_c1"), 0, "§3 what they said forgotten")
	var answers_in_main := false
	for group: Array in DebugHud.MAIN_KEYS:
		for row: Array in group[1]:
			if row[0] == ShelterTalks.ANSWERS_KEY:
				answers_in_main = true
	check(answers_in_main, "§3 «Рыжий отвечает» among «ГЛАВНОЕ»")
	return true
