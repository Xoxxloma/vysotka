## The author's plan 26, step 2 (scriptwriter's c5fd196, wired after А9): the
## teacher's note on each of his six tasks (TASK_NOTE_<TASK>, §8н.3) shown over
## the task in his notebook, and the six pages of lore (LORE_<TASK>_TITLE and
## _TEXT) in place of TeacherTasks.LORE_STUB, open for a task done.
extends TestCase


func test_every_task_has_its_note_and_its_page() -> bool:
	var lore := TeacherTasks.lore()
	check_eq(lore.size(), TeacherTasks.TASKS.size(), "a page a task")
	for index in TeacherTasks.TASKS.size():
		var id: StringName = TeacherTasks.TASKS[index]["id"]
		var upper := String(id).to_upper()
		var note := TeacherTasks.note_of(id)
		check(not note.is_empty() and note == Strings.of(StringName("TASK_NOTE_" + upper)), "%s: its note in the strings table" % id)
		var page: Dictionary = lore[index]
		check_eq(String(page["title"]), Strings.of(StringName("LORE_%s_TITLE" % upper)), "%s: its page's title" % id)
		check_eq(String(page["text"]), Strings.of(StringName("LORE_%s_TEXT" % upper)), "%s: its page's words" % id)
		check(String(page["text"]) != TeacherTasks.LORE_STUB and not String(page["title"]).begins_with("Страница:"), "%s: no stand-in" % id)
	return true


func test_the_note_over_the_task_in_his_notebook() -> bool:
	MetaStore.set_steps(&"notebook", 2)
	var tasks := TeacherTasks.tasks()
	check(not tasks.is_empty() and str(tasks[0].get("note", "")) == TeacherTasks.note_of(tasks[0]["id"]), "tasks() carries the note")
	var screen := add_node(PerkShopScreen.new()) as PerkShopScreen
	await frames(1)
	screen.open(RunOverlay.ally_page(BasementAlly.TEACHER))
	await frames(3)
	var id: StringName = TeacherTasks.LESSON_ARMOR
	var row := screen.find_child("Task_%s" % id, true, false) as Control
	check(row != null, "control: its row")
	if row == null:
		screen.close()
		return true
	var seen := row.find_child("Observation", true, false) as Label
	var words := row.find_child("Text", true, false) as Label
	check(seen != null and seen.text == TeacherTasks.note_of(id), "his observation in the row")
	check(words != null and words.text == TeacherTasks.task(id)["text"], "the task's words kept")
	if seen != null and words != null:
		check(seen.is_visible_in_tree() and seen.get_global_rect().end.y <= words.get_global_rect().position.y + 1.0, "over the task: %s, %s" % [seen.get_global_rect(), words.get_global_rect()])
	# Plan 26 А8: an active task's only - the notebook fits the screen as written.
	var queued := screen.find_child("Task_%s" % TeacherTasks.TEST_BOSS70, true, false) as Control
	check(queued != null and queued.find_child("Observation", true, false) == null, "a task waiting its turn: its words alone")
	screen.close()
	return true


func test_a_task_done_opens_its_page() -> bool:
	MetaStore.set_steps(&"notebook", 2)
	MetaStore.add_task_done(TeacherTasks.DRILL_VENT)
	var screen := add_node(PerkShopScreen.new()) as PerkShopScreen
	await frames(1)
	screen.open(RunOverlay.ally_page(BasementAlly.TEACHER))
	await frames(2)
	var id: StringName = TeacherTasks.DRILL_VENT
	check(screen.page_button(id) != null, "its page in the notebook")
	check(screen.page_button(TeacherTasks.LESSON_ARMOR) == null, "not a page of a task not done")
	check(screen.open_page(id), "it opens")
	check_eq(screen.page_text(), Strings.of(&"LORE_DRILL_VENT_TEXT"), "its words, not the stand-in")
	screen.close()
	return true
