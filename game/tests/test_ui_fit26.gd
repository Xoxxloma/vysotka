## The screens hold their strings as written and 40 % longer (StringsStretch): the teacher's notebook, the
## engineer's seventeen rows, the settings keep within the screen; a list taller than it scrolls, by the right
## stick too.
extends TestCase

const ALLY_OFFER := preload("res://run/director/ally_offer.gd")
const KIT := preload("res://ui/perk_shop_kit.gd")


var _size_was: Vector2i = Vector2i.ZERO


## The screen of the game's own shape (the runner's is square): 1600 x 900.
func pin() -> void:
	super.pin()
	_size_was = tree.root.size
	tree.root.size = Vector2i(1600, 900)


func cleanup() -> void:
	if _size_was != Vector2i.ZERO:
		tree.root.size = _size_was
	StringsStretch.apply(StringsStretch.NONE)
	Input.action_release(&"aim_down")
	tree.paused = false
	super.cleanup()


## The texts under `holder` shown and off the screen: "path «text»" each.
func _off_screen(holder: Node) -> Array[String]:
	var out: Array[String] = []
	var view := holder.get_viewport().get_visible_rect().grow(1.0)
	for node in holder.find_children("*", "Control", true, false):
		var control := node as Control
		if control == null or not control.is_visible_in_tree():
			continue
		var text := ""
		if control is Label:
			text = (control as Label).text
		elif control is Button:
			text = (control as Button).text
		if text.strip_edges().is_empty():
			continue
		var rect := control.get_global_rect()
		# In a scroll what is out of its sight is not shown: the scroll itself within the screen.
		var scroll := _scroll_of(control)
		if scroll != null:
			rect = scroll.get_global_rect()
		if rect.size.x > 1.0 and not view.encloses(rect):
			out.append("%s «%s» %s" % [control.name, text.left(30), rect])
	return out


func _scroll_of(control: Control) -> ScrollContainer:
	var up := control.get_parent()
	while up != null and up is Control:
		if up is ScrollContainer:
			return up as ScrollContainer
		up = up.get_parent()
	return null


func _ally(who: StringName) -> PerkShopScreen:
	MetaStore.add_scrap(2000)
	MetaStore.set_steps(&"notebook", 2)
	MetaStore.add_task_done(TeacherTasks.LESSON_CURSED)
	var screen := add_node(PerkShopScreen.new()) as PerkShopScreen
	screen.show_offer(ALLY_OFFER.of(who))
	return screen


func test_the_teacher_s_notebook_within_the_screen() -> bool:
	for p_mode: int in [StringsStretch.NONE, StringsStretch.LONG]:
		StringsStretch.apply(p_mode)
		var screen := _ally(BasementAlly.TEACHER)
		await frames(3)
		var off := _off_screen(screen)
		check(off.is_empty(), "mode %d: nothing off the screen: %s" % [p_mode, off.slice(0, 3)])
		if p_mode == StringsStretch.NONE:
			check(not screen.list_scrolls(), "as written: his notebook fits, no scroll (the lead)")
		screen.close()
		screen.queue_free()
		await frames(1)
	return true


func test_the_engineer_s_rows_and_the_settings_hold_longer_words() -> bool:
	StringsStretch.apply(StringsStretch.LONG)
	var screen := _ally(BasementAlly.ENGINEER)
	await frames(3)
	var off := _off_screen(screen)
	check(off.is_empty(), "the engineer's rows: nothing off the screen: %s" % [off.slice(0, 3)])
	screen.close()
	var settings := add_node(SettingsScreen.new()) as SettingsScreen
	settings.open(SettingsScreen.CONTROLS)
	await frames(3)
	off = _off_screen(settings)
	check(off.is_empty(), "the settings' controls: nothing off the screen: %s" % [off.slice(0, 3)])
	return true


func test_a_short_list_does_not_scroll() -> bool:
	var screen := _ally(BasementAlly.DOCTOR)
	await frames(3)
	check(not screen.list_scrolls(), "the doctor's rows fit: no scroll")
	check(_off_screen(screen).is_empty(), "nothing off the screen")
	screen.close()
	return true


## A still line wider than its board runs (round and round); a still
## one stands only where it fits; a line shown again while one runs runs on.
func test_a_still_line_wider_than_its_board_runs() -> bool:
	var board := LedBoard.new()
	board.length = 1.5
	add_node(board)
	await frames(1)
	check_eq(board.columns, 60, "control: a 1.5 m board, 60 dots")
	board.show_still("ОПЫТ УЧТЁН")
	check(board.fits("ОПЫТ УЧТЁН") and not board.still_runs(), "10 signs (60 dots): it stands")
	board.show_still("ПЛАН ВЫПОЛНЕН ДОСРОЧНО")
	check(not board.fits("ПЛАН ВЫПОЛНЕН ДОСРОЧНО") and board.still_runs(), "22 signs (132 dots): it runs")
	var at := float(board.get(&"_scroll"))
	await seconds(0.5)
	var later := float(board.get(&"_scroll"))
	check(later > at, "running: %.1f -> %.1f" % [at, later])
	board.show_still("ПЛАН СМЕНЫ: 51 %")
	check(board.still_runs() and float(board.get(&"_scroll")) >= later, "another wide line runs on from where it was")
	board.show_still("ПЛАН")
	check(not board.still_runs(), "a short one stands again")
	return true


## A list taller than the screen (thirty rows): the panel within the screen,
## the list scrolls - the focus followed, the right stick too.
func test_a_list_taller_than_the_screen_scrolls() -> bool:
	var rows: Array = []
	for index in 30:
		rows.append({"id": StringName("row_%d" % index), "title": "Строка %d" % index, "line": "эффект ступени",
			"bought": 0, "steps": 1, "price": 10, "state": KIT.STATE_BUY, "tier": 0, "kind": &"power"})
	var screen := add_node(PerkShopScreen.new()) as PerkShopScreen
	screen.show_offer(ALLY_OFFER.new({"who": PerkShopScreen.DOCTOR, "title": "Врач", "scrap": 999, "rows": rows}))
	await frames(3)
	check_eq(screen.get_viewport().get_visible_rect().size, Vector2(1600.0, 900.0), "control: the screen 1600 x 900")
	check(screen.list_scrolls(), "thirty rows: the list scrolls")
	var panel := screen.find_child("Panel", true, false) as Control
	check(panel.get_viewport().get_visible_rect().grow(1.0).encloses(panel.get_global_rect()), "the panel within the screen: %s" % panel.get_global_rect())
	check(_off_screen(screen).is_empty(), "nothing off the screen")
	var scroll := screen.find_child("Scroll", true, false) as ScrollContainer
	Input.action_press(&"aim_down")
	await frames(10)
	Input.action_release(&"aim_down")
	check(scroll.scroll_vertical > 0, "the right stick scrolls it: %d" % scroll.scroll_vertical)
	screen.close()
	return true
