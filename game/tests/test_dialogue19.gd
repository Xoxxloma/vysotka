## Rules §8н.14-15, 15б (task 19), game-developer2's part D: the talks of the
## three as a dialogue window - the data (game/text/dialogues.json, its texts
## from the strings table, a group by the story's counters), the portraits
## (512 px copies in res://art/portraits, the expression by the line, talk while
## typing and calm after, the hero's calm for one he has not), the typing (60 a
## second), E (the rest of a line, the next), the choice (the purchase, Esc away),
## the world standing (the hero held), the lines once a return.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const META := "user://test_dialogue19_meta.cfg"
const OLD_LINES := {
	&"teacher": "Береги себя там, наверху. Мы будем ждать.",
	&"engineer": "Принёс лом? Поставлю тебе модуль.",
	&"doctor": "Садись. Посмотрю, что с тобой.",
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
	for who: StringName in OLD_LINES:
		var lines := Dialogues.pick(who)
		check(lines.size() >= 2, "§8н.14 %s: lines" % who)
		if lines.is_empty():
			continue
		check_eq(tr(lines[0]["text"]), OLD_LINES[who], "§8н.13 %s's line as it was, ni a letter changed" % who)
		var speakers := lines.map(func(line: Dictionary) -> StringName: return line["who"])
		check(speakers.has(Dialogues.HERO) and speakers.has(who), "§8н.14 two speak: %s and the hero" % who)
		for line: Dictionary in lines:
			check(tr(line["text"]) != String(line["text"]), "%s's key %s in the table" % [who, line["text"]])
	return true


func test_a_group_by_the_story_s_counters() -> bool:
	check(Dialogues.fits({}, {}), "no `when`: always")
	check(Dialogues.fits({"returns": [1, -1]}, {"returns": 3}), "after the first return")
	check(not Dialogues.fits({"returns": [1, -1]}, {"returns": 0}), "not before it")
	check(not Dialogues.fits({"returns": [0, 0], "breakthroughs": [0, 0]}, {"returns": 0, "breakthroughs": 1}), "every counter asked")
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	var config := ConfigFile.new()
	config.set_value(MetaStore.STORY_SECTION, "returns", 2)
	config.set_value(MetaStore.STORY_SECTION, "breakthroughs", 1)
	config.save(META)
	check_eq(Dialogues.facts(), {"returns": 2, "breakthroughs": 1}, "the save's [story] counters")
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
	check_eq(panel.speaker(), &"hero", "the hero answers")
	check_eq(panel.name_text(), "Рыжий", "his name")
	portraits = panel.portraits()
	check(portraits["hero_bright"] and not portraits["ally_bright"], "now he is bright")
	check_eq(portraits["hero"], Dialogues.PORTRAIT % [&"hero", &"hard"], "§8н.15 the line's own: hard")
	check(panel.line_text().begins_with("[TODO]"), "§8н.13 a stub, seen")
	for i in 6:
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
	# §8н.15б: once a return - the talk again opens at the choice.
	await _tap(&"interact")
	check(talk.talking_ally() == engineer and talk.at_choice(), "§8н.15б the lines once a return: straight to the choice")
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
	check_eq(panel.line_text(), OLD_LINES[&"teacher"], "§8н.13 his line as it was")
	var box := panel.box_rect()
	var screen := tree.root.get_visible_rect()
	check(box.end.y <= screen.end.y and box.position.y > screen.size.y * 0.5, "§8н.14 at the bottom: %s in %s" % [box, screen.size])
	check(absf(box.get_center().x - screen.get_center().x) < 2.0, "in the middle")
	var ally_frame := panel.find_child("AllyFrame", true, false) as Control
	var hero_frame := panel.find_child("HeroFrame", true, false) as Control
	check(ally_frame.get_global_rect().position.x < hero_frame.get_global_rect().position.x, "§8н.14 the ally left, the hero right")
	check_near(ally_frame.get_global_rect().size.y, 256.0 + 6.0, "§8н.15 about 256 px high", 1.0)
	for i in 8:
		if talk.at_choice():
			break
		await _tap(&"interact")
	await frames(1)
	check_eq(panel.offer_text(), "E — тетрадь · лом 145", "§8н.14 the teacher's «E — тетрадь · лом N»")
	await _cancel()
	return true
