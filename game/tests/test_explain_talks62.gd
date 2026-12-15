## Task 62.3 (the author, 15 Dec 2026: «кажется всю эту механику должны рассказывать в
## убежище»; on the drafts: «объяснение один раз но если нужно - можно наверное их
## спросить отдельной репликой»): the three's explanations (how_*) are talks said
## once - `"once": true`: never in the round again, their mark kept as the round begins
## anew; «Напомни» in the menu once one was heard - his question, the hero's answers
## (one a talk heard, «Ничего.») shown with «Рыжий отвечает» off too, the talk picked
## said again with no answers in it. A reply of an explanation comes between its
## line and the next ("insert"), the next kept. The file: how_* right after the
## meeting, each once; the entry lines in 86 signs.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const SOURCE := &"test_explain_talks62"
const DATA := {
	"teacher": {
		"conv": [
			{"id": "meet", "lines": ["T_MEET_1"]},
			{"id": "how_a", "once": true, "lines": [
				"T_HA_1",
				{"text": "T_HA_2", "answers": [{"text": "H_SHORT", "reply": "T_HA_2B", "insert": true}, {"text": "H_SILENCE"}]},
				"T_HA_3",
			]},
			{"id": "how_b", "once": true, "open": {"returns": [2, -1]}, "lines": ["T_HB_1"]},
			{"id": "c1", "lines": ["T_C1_1"]},
			{"id": "c2", "lines": ["T_C2_1"]},
		],
		"remind": {"ask": "T_ASK", "items": [{"text": "H_A", "conv": "how_a"}, {"text": "H_B", "conv": "how_b"}], "leave": "H_NONE"},
	},
	"engineer": {"conv": [{"id": "meet", "lines": ["E_MEET_1"]}]},
	"doctor": {"conv": [{"id": "meet", "lines": ["D_MEET_1"]}]},
}


func pinned() -> Dictionary:
	return {&"run/basement": 1.0, &"meta/perks": 1.0, &"meta/shop": 0.0}


func cleanup() -> void:
	for action: StringName in [&"interact", &"ui_down", &"ui_up"]:
		Input.action_release(action)
	tree.paused = false
	Tuning.remove_modifiers(SOURCE)
	Dialogues.reload()
	super.cleanup()


func _texts(lines: Array) -> Array[String]:
	var out: Array[String] = []
	for line: Dictionary in lines:
		out.append(String(line["text"]))
	return out


func test_once_never_in_the_round_again() -> bool:
	Dialogues.use_data(DATA)
	MetaStore.set_breakthroughs(0)
	check_eq(ShelterTalks.next_conv(&"teacher")["id"], "meet", "the meeting first")
	check_eq(ShelterTalks.next_conv(&"teacher")["id"], "how_a", "the explanation right after it")
	check_eq(ShelterTalks.next_conv(&"teacher")["id"], "c1", "how_b not open yet (returns 2): the talks")
	check_eq(ShelterTalks.next_conv(&"teacher")["id"], "c2", "then the next")
	check_eq(ShelterTalks.next_conv(&"teacher")["id"], "c1", "the round again: the explanation not in it")
	check(ShelterTalks.heard_conv(&"teacher", "how_a"), "its mark kept as the round began anew")
	check(not ShelterTalks.heard_conv(&"teacher", "c2"), "control: a talk of the round unmarked")
	return true


func test_remind_the_heard_ones() -> bool:
	Dialogues.use_data(DATA)
	check(ShelterTalks.remind(&"teacher").is_empty(), "nothing heard: no «Напомни»")
	MetaStore.set_talk_value(&"teacher", ShelterTalks.CONV_HEARD + "how_a", 1)
	var items := ShelterTalks.remind_items(&"teacher")
	check_eq(items.size(), 1, "one heard: one item")
	var remind := ShelterTalks.remind(&"teacher")
	var ask: Dictionary = (remind["lines"] as Array)[0]
	check_eq(ask["text"], &"T_ASK", "his question")
	check(bool(ask.get("remind", false)), "a menu: shown with the answers off too")
	check_eq((ask["answers"] as Array).map(func(a: Dictionary) -> String: return String(a["text"])), ["H_A", "H_NONE"], "the heard one and «Ничего.»")
	var again := ShelterTalks.conv_again(&"teacher", "how_a")
	check_eq(_texts(again), ["T_HA_1", "T_HA_2", "T_HA_3"] as Array[String], "said again whole")
	check(again.all(func(line: Dictionary) -> bool: return (line["answers"] as Array).is_empty()), "no answers in it")
	return true


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await physics_frames(2)
	Input.action_release(action)
	await physics_frames(1)


func _to_the_choice(talk: BasementTalk) -> void:
	for i in 12:
		if talk.at_choice() or talk.answering():
			return
		await _tap(&"interact")
		await physics_frames(2)


func test_remind_in_the_shelter_and_the_reply_between() -> bool:
	Dialogues.use_data(DATA)
	MetaStore.add_scrap(50)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 6202)
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	await frames(5)
	var director: RunDirector = scene.get(&"director")
	var overlay: RunOverlay = scene.get(&"overlay")
	var player: Player = scene.get(&"player")
	var teacher: BasementAlly = null
	for ally in director.get_allies():
		if ally.who == &"teacher":
			teacher = ally
	MetaStore.set_talk_value(&"teacher", Dialogues.HEARD_MEET, 1)
	player.call(&"teleport", teacher.talk_from() + Vector3(0.0, 0.0, 0.3))
	await physics_frames(3)
	await frames(1)
	var menu := overlay.ally_menu
	check(not (menu.shown().get("items", []) as Array).has(tr(&"ALLY_MENU_REMIND")), "nothing heard: no «Напомни»")
	# The explanation: the reply between its line and the next.
	menu.choose(BasementTalk.MENU_TALK)
	var talk := director.basement_talk()
	await _to_the_choice(talk)
	check(talk.answering(), "control: the hero's answer asked")
	overlay.talk_panel.click_answer(0)
	await _to_the_choice(talk)
	check_eq(_texts(talk.lines()), ["T_HA_1", "T_HA_2", "H_SHORT", "T_HA_2B", "T_HA_3"] as Array[String], "the reply between, the next line kept")
	talk.end_talk()
	await physics_frames(3)
	await frames(1)
	check_eq(menu.shown().get("items"), [tr(&"ALLY_MENU_TALK"), tr(&"ALLY_MENU_REMIND"), tr(&"ALLY_MENU_ACT_TEACHER")], "«Напомни» between «Поговорить» and his action")
	# «Напомни» with the hero's answers off: still his menu of answers.
	Tuning.add_modifier(SOURCE, ShelterTalks.ANSWERS_KEY, Tuning.Op.SET, 0.0)
	menu.choose(BasementTalk.MENU_REMIND)
	await _to_the_choice(talk)
	check(talk.answering(), "«Напомни»: his question waits for the answer, answers off too")
	await frames(1)
	check_eq(overlay.talk_panel.answer_texts(), ["H_A", "H_NONE"], "the heard one and «Ничего.» in the window")
	await _tap(&"interact")
	await _to_the_choice(talk)
	check_eq(_texts(talk.lines()), ["T_ASK", "H_A", "T_HA_1", "T_HA_2", "T_HA_3"] as Array[String], "the talk said again, no answers in it")
	check(talk.at_choice(), "then the choice")
	talk.end_talk()
	await physics_frames(3)
	check(ShelterTalks.heard_conv(&"teacher", "how_a"), "still heard")
	menu.choose(BasementTalk.MENU_REMIND)
	await _to_the_choice(talk)
	overlay.talk_panel.click_answer(1)
	await _to_the_choice(talk)
	check_eq(_texts(talk.lines()), ["T_ASK", "H_NONE"] as Array[String], "«Ничего.»: nothing said")
	talk.end_talk()
	return true


## The scriptwriter's file (task 62.2, the author's «да фразы лучше»).
func test_the_file_s_explanations() -> bool:
	Dialogues.reload()
	var hows := {
		&"teacher": ["how_drum", "how_chambers", "how_cards", "how_ladder"],
		&"engineer": ["how_modules", "how_overclock", "how_armor", "how_trophy"],
		&"doctor": ["how_head", "how_floor", "how_ampoule", "how_break"],
	}
	for who: StringName in hows:
		var convs: Array = Dialogues.raw(String(who), "conv")
		var ids: Array = convs.map(func(c: Dictionary) -> String: return str(c.get("id", "")))
		check_eq(ids.slice(0, 5), ["meet"] + hows[who], "%s: the explanations right after the meeting" % who)
		for conv: Dictionary in convs:
			var id := str(conv["id"])
			check_eq(ShelterTalks.once(conv), id.begins_with("how_"), "%s %s: once only the explanations" % [who, id])
			for line: Variant in conv.get("lines", []):
				var key := StringName(str((line as Dictionary).get("text", "")) if line is Dictionary else str(line))
				if id.begins_with("how_"):
					check(tr(key) != String(key) and tr(key).length() <= 200, "%s: %s in the table, in the window (%d)" % [who, key, tr(key).length()])
		var remind: Dictionary = Dialogues.raw(String(who), "remind")
		check(tr(StringName(remind["ask"])) != String(remind["ask"]) and tr(StringName(remind["leave"])) == "Ничего.", "%s: «Напомни»'s question and «Ничего.»" % who)
		for item: Dictionary in remind["items"]:
			check(ids.has(item["conv"]) and tr(StringName(item["text"])) != String(item["text"]), "%s: «%s» asks for %s" % [who, tr(StringName(item["text"])), item["conv"]])
		for entry: Dictionary in Dialogues.raw(String(who), "in"):
			for key: Variant in entry.get("lines", []):
				check(tr(StringName(str(key))).length() <= 86, "%s %s: an entry line in 86 signs (%d)" % [who, key, tr(StringName(str(key))).length()])
	check(tr(&"ALLY_MENU_REMIND") == "Напомни", "the menu's word")
	return true
