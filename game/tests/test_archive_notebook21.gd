## Rules §8ч.3 (task 21, idea 9), slice B: the teacher's notebook reads the
## archive. Archive's pages for it (the notes found in their numbers' order, the
## cards open in the archive's, read or not; the stranger's read from the
## first); a read one tells meta_changed once; the teacher's «новое K» counts the
## unread. In the shelter: his talk line «E — тетрадь · лом N · новое K»; E opens
## his notebook; Tab to «Записки» - the first unread shown and read in the
## archive (the screen anew keeps its tab and focus); Esc back to the talk -
## «новое» one less.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")


func pinned() -> Dictionary:
	return {&"run/basement": 1.0}


func cleanup() -> void:
	super.cleanup()
	Input.action_release(&"interact")
	tree.paused = false
	Settings.last_device = &"keyboard"


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await physics_frames(2)
	Input.action_release(action)
	await physics_frames(1)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await frames(1)


func test_the_archive_s_pages_and_its_reads() -> bool:
	Archive.find_note(3)
	Archive.find_note(1)
	Archive.open_card(&"creep")
	check_eq(Archive.new_line(), "новое 3", "§8ч.3 two notes and a card unread")
	var notes := Archive.notes_page()
	check_eq(notes.map(func(note: Dictionary) -> String: return note["id"]), ["1", "3"], "§8ч.3 the notes in their numbers' order")
	check_eq(String(notes[0]["title"]), Archive.note_title(1), "its title")
	check_eq(String(notes[0]["text"]), Archive.note_text(1), "its text")
	check(not bool(notes[0]["read"]), "unread")
	# Task 27, §9: every card listed, the met ones by `met`.
	var cards := Archive.cards_page().filter(func(card: Dictionary) -> bool: return bool(card["met"]))
	check_eq(cards.map(func(card: Dictionary) -> String: return card["id"]), ["hero", "creep"], "§8ч.3 the cards open: the stranger's first")
	check(bool(cards[0]["read"]) and not bool(cards[1]["read"]), "the stranger's read from the first; the creep's not")
	check_eq(Archive.cards_page().size(), Archive.CARDS.size(), "§9 every card listed")
	var changed := [0]
	var count := func() -> void: changed[0] += 1
	Events.meta_changed.connect(count)
	Archive.read_note(3)
	Archive.read_note(3)
	Archive.read_card(&"hero")
	Events.meta_changed.disconnect(count)
	check_eq(changed[0], 1, "read once: one meta_changed (the teacher's line redrawn); the stranger's nothing")
	check(Archive.is_note_read(3) and not Archive.is_note_read(1), "that one read")
	check_eq(Archive.new_line(), "новое 2", "one less")
	Archive.read_note(1)
	Archive.read_card(&"creep")
	check_eq(Archive.new_line(), "", "all read: no «новое»")
	return true


func test_the_teacher_s_line_and_his_notebook_in_the_shelter() -> bool:
	MetaStore.add_scrap(145)
	Archive.find_note(2)
	Archive.find_note(5)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 7)
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	await frames(5)
	var director: RunDirector = scene.get(&"director")
	var overlay: RunOverlay = scene.get(&"overlay")
	var player: Player = scene.get(&"player")
	check(director.in_basement(), "control: the shelter")
	var teacher: BasementAlly = null
	for ally in director.get_allies():
		if ally.who == &"teacher":
			teacher = ally
	check(teacher != null, "control: the teacher")
	if teacher == null:
		return true
	player.call(&"teleport", teacher.talk_from() + Vector3(0.0, 0.0, 0.3))
	await physics_frames(3)
	check(teacher.is_hint_visible() and teacher.hint_text() == "E — поговорить · новое 2", "§8ч.6 his hint from afar: «E — поговорить · новое N»: %s" % teacher.hint_text())
	await _tap(&"interact")
	var talk := director.basement_talk()
	var panel := overlay.talk_panel
	# Task 27 §2: the meeting's talk longer, with the hero's answer (E picks it).
	for i in 24:
		if talk.at_choice():
			break
		await _tap(&"interact")
	await frames(1)
	check_eq(panel.offer_text(), "E — тетрадь · лом 145 · новое 2", "§8ч.3 his line: the new ones of the notebook")
	await _tap(&"interact")
	await frames(3)
	var screen := overlay.perk_shop
	check(screen.is_open() and screen.who() == &"teacher", "§8ч.3 E: his notebook")
	if not screen.is_open():
		return true
	check(screen.tab_has_new(PerkShopScreen.TAB_NOTES), "a dot on «Записки»")
	await _key(KEY_TAB)
	check_eq(screen.tab(), PerkShopScreen.TAB_NOTES, "§8ч.3 Tab: «Записки»")
	check_eq(screen.archive_ids(), PackedStringArray(["2", "5"]), "the two found")
	check(screen.archive_text().begins_with(Archive.note_title(2)), "the first unread shown: %s" % screen.archive_text())
	await frames(3)
	check(Archive.is_note_read(2) and not Archive.is_note_read(5), "§8ч.3 shown - read in the archive (that one only)")
	check(screen.is_open() and screen.tab() == PerkShopScreen.TAB_NOTES, "the screen anew keeps its tab")
	check(screen.archive_button("2") != null and screen.archive_button("2").has_focus(), "and its focus")
	check(not screen.is_unread("2") and screen.is_unread("5"), "its dot off, the other's on")
	await _key(KEY_ESCAPE)
	await physics_frames(3)
	check(not screen.is_open(), "Esc: back to the talk")
	check_eq(panel.offer_text(), "E — тетрадь · лом 145 · новое 1", "§8ч.3 one less")
	return true
