## Task 27 §2-3, slice 3: by one of the three a menu of two - «Поговорить» and
## his action (the teacher's «Тетрадь») - E picks the one marked, the arrows or
## the d-pad turn it, a click picks either (AllyMenu). «Поговорить»: his next
## talk (ShelterTalks.next_conv: the meeting first, then the open ones in turn).
## A line with the hero's answers waits for one (F1 «Рыжий отвечает» on): a
## button each in the window, E the one marked, a click either; his line next,
## the ally's reply (if any) in place of the line after. Off: no answers.
## Its own lines (Dialogues.use_data): the scriptwriter's live in the file.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const SOURCE := &"test_shelter_menu27"
const DATA := {
	"teacher": {
		"conv": [
			{"id": "meet", "lines": ["T_MEET_1"]},
			{"id": "c1", "lines": [
				"T_C1_1",
				{"text": "T_C1_2", "answers": [{"text": "H_YES", "reply": "T_C1_3B"}, {"text": "H_SILENCE"}]},
				"T_C1_3", "T_C1_4",
			]},
		],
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


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await physics_frames(2)
	Input.action_release(action)
	await physics_frames(1)


func _start() -> Array:
	Dialogues.use_data(DATA)
	MetaStore.add_scrap(50)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 2701)
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	await frames(5)
	return [scene, scene.get(&"director"), scene.get(&"overlay"), scene.get(&"player")]


func _ally(director: RunDirector, who: StringName) -> BasementAlly:
	for ally in director.get_allies():
		if ally.who == who:
			return ally
	return null


## Through the talk's lines to its choice (E on each).
func _to_the_choice(talk: BasementTalk) -> void:
	for i in 12:
		if talk.at_choice() or talk.answering():
			return
		await _tap(&"interact")
		await physics_frames(2)


func test_the_menu_talk_and_the_hero_s_answers() -> bool:
	var started: Array = await _start()
	var director: RunDirector = started[1]
	var overlay: RunOverlay = started[2]
	var player: Player = started[3]
	var teacher := _ally(director, &"teacher")
	player.call(&"teleport", teacher.talk_from() + Vector3(0.0, 0.0, 0.3))
	await physics_frames(3)
	await frames(1)
	var menu := overlay.ally_menu
	var shown := menu.shown()
	check_eq(shown.get("who"), &"teacher", "§2 by the teacher his menu")
	check_eq(shown.get("items"), [tr(&"ALLY_MENU_TALK"), tr(&"ALLY_MENU_ACT_TEACHER")], "§2 «Поговорить» and «Тетрадь»")
	check_eq(shown.get("focus"), BasementTalk.MENU_TALK, "E on «Поговорить» first")
	# E: his next talk - the meeting.
	await _tap(&"interact")
	var talk := director.basement_talk()
	check(talk.talking_ally() == teacher, "§2 «Поговорить»: the talk")
	check_eq(talk.lines().map(func(l: Dictionary) -> String: return String(l["text"])), ["T_MEET_1"], "his first talk the meeting")
	await frames(1)
	check(not menu.visible, "no menu in a talk")
	await _to_the_choice(talk)
	talk.end_talk()
	await physics_frames(3)
	# Again: his next talk (§2: not the choice at once now) - with the hero's answers.
	menu.choose(BasementTalk.MENU_TALK)
	check_eq(talk.lines().size(), 4, "§2 «Поговорить» again: his next talk (c1)")
	await _to_the_choice(talk)
	check(talk.answering(), "§2 line 2 waits for the hero's answer")
	await frames(1)
	var panel := overlay.talk_panel
	check_eq(panel.answer_texts(), ["H_YES", "H_SILENCE"], "§2 his two answers in the window")
	check(panel.keys_text().contains("ответить"), "«E — ответить»: %s" % panel.keys_text())
	check_eq(talk.answer_focus, 0, "the first one marked")
	await _tap(&"ui_down")
	check_eq(talk.answer_focus, 1, "the arrows or the d-pad turn it")
	await _tap(&"interact")
	check_eq(talk.line().get("who"), Dialogues.HERO, "§2 his answer: his line next")
	check_eq(talk.line().get("text"), &"H_SILENCE", "the one picked (silence)")
	await _to_the_choice(talk)
	var said: Array = talk.lines().map(func(l: Dictionary) -> String: return String(l["text"]))
	check_eq(said, ["T_C1_1", "T_C1_2", "H_SILENCE", "T_C1_3", "T_C1_4"], "§2 no reply to silence: the talk goes on as it was")
	talk.end_talk()
	await physics_frames(3)
	# The reply: c1 again (all open ones heard - round again), the first answer by a click.
	menu.choose(BasementTalk.MENU_TALK)
	await _to_the_choice(talk)
	check(talk.answering(), "control: the answer again")
	panel.click_answer(0)
	await _to_the_choice(talk)
	said = talk.lines().map(func(l: Dictionary) -> String: return String(l["text"]))
	check_eq(said, ["T_C1_1", "T_C1_2", "H_YES", "T_C1_3B", "T_C1_4"], "§2 a click: his «yes», her reply in place of the next line")
	talk.end_talk()
	return true


func test_answers_off_and_the_action() -> bool:
	Tuning.add_modifier(SOURCE, ShelterTalks.ANSWERS_KEY, Tuning.Op.SET, 0.0)
	var started: Array = await _start()
	var director: RunDirector = started[1]
	var overlay: RunOverlay = started[2]
	var player: Player = started[3]
	var teacher := _ally(director, &"teacher")
	MetaStore.set_talk_value(&"teacher", Dialogues.HEARD_MEET, 1)
	player.call(&"teleport", teacher.talk_from() + Vector3(0.0, 0.0, 0.3))
	await physics_frames(3)
	var talk := director.basement_talk()
	overlay.ally_menu.choose(BasementTalk.MENU_TALK)
	await _to_the_choice(talk)
	check(not talk.answering() and talk.at_choice(), "F1 «Рыжий отвечает: нет» - no answers")
	check_eq(talk.lines().map(func(l: Dictionary) -> String: return String(l["text"])), ["T_C1_1", "T_C1_2", "T_C1_3", "T_C1_4"], "the talk as written")
	talk.end_talk()
	await physics_frames(3)
	# The action: the arrows turn the menu to it, the hint says it, E opens his notebook.
	await _tap(&"ui_down")
	check_eq(talk.menu_focus, BasementTalk.MENU_ACT, "§2 the arrows: his action marked")
	check(teacher.hint_text().to_lower().contains(tr(&"ALLY_MENU_ACT_TEACHER").to_lower()), "the hint names it: %s" % teacher.hint_text())
	await _tap(&"interact")
	await frames(2)
	check(talk.talking_ally() == teacher and talk.at_choice(), "§2 his action: at the talk's choice")
	check(overlay.perk_shop.is_open(), "§2 «Тетрадь»: his screen")
	overlay.perk_shop.close()
	await frames(2)
	talk.end_talk()
	await physics_frames(3)
	# A click on «Тетрадь» (the button's pressed) - chosen &"act".
	var picked: Array[StringName] = []
	overlay.ally_menu.chosen.connect(func(what: StringName) -> void: picked.append(what))
	await frames(1)
	(overlay.ally_menu.find_child("Act", true, false) as Button).pressed.emit()
	await frames(2)
	check_eq(picked, [BasementTalk.MENU_ACT] as Array[StringName], "§2 a click on the action: chosen act")
	check(overlay.perk_shop.is_open(), "his screen again")
	overlay.perk_shop.close()
	return true


## Task 27 §2 (the author: «расширить окно»): the teacher's longest old lore lines
## (TALK_TEACHER_LORE_2, _3, _5, _6: 172-193 signs) whole in the window - every
## line of the label seen - with his answers' row under them, the window on the
## screen, at its bottom, in its middle.
func test_the_longest_lines_fit_the_window() -> bool:
	var data := DATA.duplicate(true)
	(data["teacher"] as Dictionary)["conv"] = [{"id": "meet", "lines": ["T_MEET_1"]}, {"id": "long", "lines": [
		"TALK_TEACHER_LORE_2", "TALK_TEACHER_LORE_3", "TALK_TEACHER_LORE_5",
		{"text": "TALK_TEACHER_LORE_6", "answers": [{"text": "H_YES"}, {"text": "H_SILENCE"}]},
	]}]
	var started: Array = await _start()
	Dialogues.use_data(data)
	var director: RunDirector = started[1]
	var overlay: RunOverlay = started[2]
	var player: Player = started[3]
	tree.root.size = Vector2i(1600, 900)
	MetaStore.set_talk_value(&"teacher", Dialogues.HEARD_MEET, 1)
	var teacher := _ally(director, &"teacher")
	player.call(&"teleport", teacher.talk_from() + Vector3(0.0, 0.0, 0.3))
	await physics_frames(3)
	overlay.ally_menu.choose(BasementTalk.MENU_TALK)
	var talk := director.basement_talk()
	var panel := overlay.talk_panel
	var line := panel.find_child("Line", true, false) as Label
	var screen := tree.root.get_visible_rect()
	for key: String in ["TALK_TEACHER_LORE_2", "TALK_TEACHER_LORE_3", "TALK_TEACHER_LORE_5", "TALK_TEACHER_LORE_6"]:
		check_eq(String(talk.line().get("text", &"")), key, "control: %s shown" % key)
		await _tap(&"interact")
		await frames(3)
		check(tr(key).length() >= 170, "control: %s is long (%d)" % [key, tr(key).length()])
		check(line.get_visible_line_count() >= line.get_line_count(), "the author: %s whole - %d of %d lines seen" % [key, line.get_visible_line_count(), line.get_line_count()])
		var box := panel.box_rect()
		check(box.position.y >= 0.0 and box.end.y <= screen.end.y and box.position.x >= 0.0 and box.end.x <= screen.end.x, "the window on the screen: %s" % box)
		check(box.position.y > screen.size.y * 0.5, "at its bottom: %s" % box)
		if key != "TALK_TEACHER_LORE_6":
			await _tap(&"interact")
	check(talk.answering() and not panel.answer_texts().is_empty(), "control: the answers under the longest one")
	talk.end_talk()
	return true
