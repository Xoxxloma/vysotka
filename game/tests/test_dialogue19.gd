## Rules §8н.14-15, 15б (task 19), game-developer2's part D: the talks of the
## three as a dialogue window - the data (game/text/dialogues.json, its texts
## from the strings table, a group by the story's counters), the portraits
## (512 px copies in res://art/portraits, the expression by the line, talk while
## typing and calm after, the hero's calm for one he has not), the typing (60 a
## second), E (the rest of a line, the next), the choice (the purchase, Esc away),
## the world standing (the hero held); task 20 (§8о): the author's lines, one
## opening each talk by seniority.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const META := "user://test_dialogue19_meta.cfg"
## Rules §8о.1 (task 20): how many lines docs/characters.md gives each group;
## §8п (task 21): the lore, after2-4 and the lines of recognition at the round's
## groups' ends.
const COUNTS := {
	&"teacher": {"meet": 3, "after1": 1, "after2": 2, "after3": 2, "after4": 2, "return": 3, "house": 4, "tries": 4, "shelter": 3, "lore": 6, "stay": 1, "shop": 3},
	&"engineer": {"meet": 2, "after1": 1, "after2": 2, "after3": 2, "after4": 2, "return": 3, "house": 4, "tries": 4, "shelter": 3, "lore": 6, "stay": 1, "shop": 3},
	&"doctor": {"meet": 3, "after1": 1, "after2": 1, "after3": 1, "after4": 2, "return": 3, "house": 3, "tries": 3, "shelter": 2, "lore": 6, "stay": 1, "shop": 3},
}


func pinned() -> Dictionary:
	return {&"run/basement": 1.0}


func cleanup() -> void:
	super.cleanup()
	for action: StringName in [&"interact", &"move_up", &"move_right"]:
		Input.action_release(action)
	tree.paused = false
	DirAccess.remove_absolute(META)
	MetaStore.path = ""


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await physics_frames(2)
	Input.action_release(action)
	await physics_frames(1)


func _cancel() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = &"pause"
		event.pressed = pressed
		Input.parse_input_event(event)
		await physics_frames(2)


# --- the data and the portraits ---------------------------------------------------

func test_the_data_a_group_each_its_lines_from_the_table() -> bool:
	# Rules §8о.1 (task 20): the author's lines of docs/characters.md, by group.
	for who: StringName in COUNTS:
		for group: String in Dialogues.GROUPS:
			var lines := Dialogues.keys(who, group)
			check_eq(lines.size(), int(COUNTS[who][group]), "§8о.1 %s's %s: as many as characters.md has" % [who, group])
			for line: Dictionary in lines:
				var key := String(line["text"])
				check(key.begins_with("TALK_%s_%s_" % [String(who).to_upper(), group.to_upper()]), "§8о.1 %s: its key %s" % [who, key])
				check(tr(key) != key and not tr(key).contains("[TODO]"), "%s's key %s in the table" % [who, key])
	check_eq(tr(&"TALK_DOCTOR_MEET_1"), "Сядь, не вставай пока. Голова будет кружиться минуту-другую, у всех так.", "§8о.1 word for word")
	return true


func test_a_group_by_the_story_s_counters() -> bool:
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	var config := ConfigFile.new()
	# A save of the game's version (an older one counts its breakthroughs again
	# from its passes, §8яг.4: none here - 0).
	config.set_value(SaveFile.SECTION, SaveFile.VERSION_KEY, SaveFile.VERSION)
	config.set_value(MetaStore.STORY_SECTION, "returns", 2)
	config.set_value(MetaStore.STORY_SECTION, "breakthroughs", 1)
	config.save(META)
	var story := Dialogues.facts()
	check_eq([story.get("returns"), story.get("breakthroughs")], [2, 1], "the save's [story] counters")
	return true


func test_the_expression_by_the_line_and_the_portraits() -> bool:
	check_eq(Dialogues.expression_of({"who": &"engineer"}, true), &"talk", "§8н.15 none: talk while it types")
	check_eq(Dialogues.expression_of({"who": &"engineer"}, false), &"calm", "calm after")
	check_eq(Dialogues.expression_of({"who": &"engineer", "expression": &"displeased"}, true), &"displeased", "the line's own")
	check_eq(Dialogues.expression_of({"who": &"teacher", "expression": &"second"}, false), &"ironic", "«second» his own")
	for who: StringName in [&"doctor", &"engineer", &"teacher"]:
		for expression: StringName in [&"calm", Dialogues.SECOND[who], &"talk", &"surprised"]:
			var path := Dialogues.PORTRAIT % [who, expression]
			check(ResourceLoader.exists(path), "§8н.15 %s %s: %s" % [who, expression, path])
			var picture := Dialogues.portrait(who, expression)
			check(picture != null and picture.get_width() == 512, "512 px, about 256 on the screen")
	check(Dialogues.portrait(&"hero", &"hard") != null, "the hero's hard")
	check_eq(Dialogues.portrait_path(&"hero", &"talk"), Dialogues.PORTRAIT % [&"hero", &"calm"], "§8н.15 the hero's talk: his calm")
	check_eq(Dialogues.portrait_path(&"hero", &"surprised"), Dialogues.PORTRAIT % [&"hero", &"calm"], "his surprised: calm")
	return true


# --- the talk -----------------------------------------------------------------------

func _start() -> Array:
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	MetaStore.add_scrap(145)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 7)
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	await frames(5)
	return [scene, scene.get(&"director"), scene.get(&"overlay"), scene.get(&"player")]


func _ally(director: RunDirector, who: StringName) -> BasementAlly:
	for ally in director.get_allies():
		if ally.who == who:
			return ally
	return null


func test_the_window_types_e_shows_whole_then_next_then_the_choice() -> bool:
	var started: Array = await _start()
	var director: RunDirector = started[1]
	var overlay: RunOverlay = started[2]
	var player: Player = started[3]
	check(director.in_basement(), "control: the basement")
	var engineer := _ally(director, &"engineer")
	player.call(&"teleport", engineer.talk_from() + Vector3(0.0, 0.0, 0.3))
	await physics_frames(3)
	await _tap(&"interact")
	var talk := director.basement_talk()
	var panel := overlay.talk_panel
	check(talk.talking_ally() == engineer and panel.is_shown(), "§8н.14 E: the window")
	await frames(1)
	check_eq(panel.name_text(), "Инженер", "the plate: his name")
	check_eq(panel.speaker(), &"engineer", "he speaks first")
	check(talk.is_typing(), "§8н.14 typing")
	var portraits := panel.portraits()
	check(portraits["ally_bright"] and not portraits["hero_bright"], "§8н.14 the speaker bright, the other dimmed")
	check_eq(portraits["ally"], Dialogues.PORTRAIT % [&"engineer", &"talk"], "§8н.15 talk while it types")
	check_eq(portraits["hero"], Dialogues.PORTRAIT % [&"hero", &"calm"], "the hero listening: calm")
	var before := talk.typed()
	await physics_frames(15)
	var typed := talk.typed() - before
	check(typed >= 13 and typed <= 17, "§8н.14 60 signs a second: %d in 15 ticks" % typed)
	# The hero stands, whatever is pressed (§8н.14: the world stands).
	var at := player.global_position
	Input.action_press(&"move_right")
	await physics_frames(10)
	Input.action_release(&"move_right")
	check(player.global_position.distance_to(at) < 0.05 and talk.talking_ally() == engineer, "§8н.14 a move does nothing, the talk goes on")
	await _tap(&"interact")
	check(not talk.is_typing() and talk.line_index() == 0, "§8н.14 E while typing: the line whole")
	await frames(1)
	check_eq(panel.shown_characters(), -1, "all of it shown")
	await physics_frames(30)
	check_eq(Dialogues.portrait_path(&"engineer", &"calm"), panel.portraits()["ally"], "§8н.15 calm after")
	await _tap(&"interact")
	await frames(1)
	check_eq(talk.line_index(), 1, "§8н.14 E: the next line")
	# §8о.2 (task 20): his meeting, its lines in order, all his.
	check_eq(panel.speaker(), &"engineer", "§8о.2 the meeting: his second line")
	check_eq(panel.line_text(), tr(&"TALK_ENGINEER_MEET_2"), "§8о.1 the author's line")
	# Task 27 §2: the meeting's talk longer, with the hero's answer (E picks it).
	for i in 24:
		if talk.at_choice():
			break
		await _tap(&"interact")
	await frames(1)
	check(talk.at_choice(), "§8н.14 after the lines the choice")
	check_eq(panel.offer_text(), "E — улучшения · лом 145", "§8н.14 «E — улучшения · лом N»")
	check(panel.keys_text().contains("Esc — уйти"), "«Esc — уйти»")
	await _tap(&"interact")
	await frames(2)
	check(overlay.perk_shop.is_open(), "§8н.14 E: his screen of purchases")
	overlay.perk_shop.close()
	await frames(2)
	check(talk.talking_ally() == engineer and talk.at_choice(), "§8н.14 after it the choice again")
	await _cancel()
	check(talk.talking_ally() == null and not panel.is_shown(), "Esc: away")
	check(not PauseOverlay.is_menu_open(tree), "no pause")
	await physics_frames(2)
	check(player.has_control(), "the hero free again")
	# Task 27 §2 (in place of §8н.15б, §8о.2's «once a return»): the talk again -
	# his next one, not the meeting again.
	await _tap(&"interact")
	check(talk.talking_ally() == engineer and not talk.lines().is_empty(), "task 27 §2: again, his next talk")
	check(talk.lines()[0].get("text") != &"TALK_ENGINEER_MEET_1" if not talk.lines().is_empty() else true, "not the meeting again")
	check(talk.heard(&"engineer") and not talk.heard(&"doctor"), "the doctor's not heard yet")
	await _cancel()
	return true


func test_the_teacher_s_notebook_and_the_window_s_place() -> bool:
	var started: Array = await _start()
	var director: RunDirector = started[1]
	var overlay: RunOverlay = started[2]
	var player: Player = started[3]
	var teacher := _ally(director, &"teacher")
	player.call(&"teleport", teacher.talk_from() + Vector3(0.0, 0.0, 0.3))
	await physics_frames(3)
	await _tap(&"interact")
	var talk := director.basement_talk()
	var panel := overlay.talk_panel
	await frames(1)
	check_eq(panel.line_text(), tr(&"TALK_TEACHER_MEET_1"), "§8о.1 his first line: the meeting's")
	var box := panel.box_rect()
	var screen := tree.root.get_visible_rect()
	check(box.end.y <= screen.end.y and box.position.y > screen.size.y * 0.5, "§8н.14 at the bottom: %s in %s" % [box, screen.size])
	check(absf(box.get_center().x - screen.get_center().x) < 2.0, "in the middle")
	var ally_frame := panel.find_child("AllyFrame", true, false) as Control
	var hero_frame := panel.find_child("HeroFrame", true, false) as Control
	check(ally_frame.get_global_rect().position.x < hero_frame.get_global_rect().position.x, "§8н.14 the ally left, the hero right")
	check_near(ally_frame.get_global_rect().size.y, 256.0 + 6.0, "§8н.15 about 256 px high", 1.0)
	# Task 27 §2: the meeting's talk longer, with the hero's answer (E picks it).
	for i in 24:
		if talk.at_choice():
			break
		await _tap(&"interact")
	await frames(1)
	check_eq(panel.offer_text(), "E — тетрадь · лом 145", "§8н.14 the teacher's «E — тетрадь · лом N»")
	await _cancel()
	return true
