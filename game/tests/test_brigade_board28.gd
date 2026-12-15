## Task 28, §1 (the lead): the foreman's board - the House's amber text on its
## panel (BrigadeBoard on its model's BoardFace): «ПЛАН N %» as the boss bar has
## it, told as the plan moves, the whole panel; an event's slogan in its place a
## moment (the scriptwriter's BOARD_BRIGADE_*, BOARD_FAIL_*: one line each when
## the strings have its _SHORT, the lead's - else its two; in turn),
## then the plan again; «ПЛАН ВЫПОЛНЕН ДОСРОЧНО» when the plan is done, not cut by
## a slogan; the plan's failure at its fall, held. No board on a worker. The
## workshops' wall boards take the plan boards' lines (BOARD_PLAN_*) into T2's;
## the arena's wall board the same events in full, lines joined by « · », never
## over «досрочно».
extends TestCase


func _brigade() -> Brigade:
	var hero := Node3D.new()
	add_node(hero)
	hero.position = Vector3(5.0, 0.0, 2.0)
	var brigade := (load(Brigade.SCENE) as PackedScene).instantiate() as Brigade
	brigade.target = hero
	add_node(brigade)
	return brigade


func _board(brigade: Brigade) -> BrigadeBoard:
	var foreman := brigade.foreman()
	return foreman.board if foreman != null else null


func _plan(brigade: Brigade) -> String:
	return Strings.of(&"HUD_PLAN") % roundi(brigade.plan)


func _line(key: StringName) -> String:
	return BrigadeBoard.line_of(key)


func test_the_board_tells_the_plan() -> bool:
	var brigade := _brigade()
	await frames(2)
	var foreman := brigade.foreman()
	var look := foreman.get_node(^"Visual/Look") as BrigadeLook if foreman != null else null
	if look == null or not look.has_model():
		check(not ResourceLoader.exists(ArtModel.character_path(BrigadeLook.FOREMAN_MODEL)), "the foreman's model is there: it loads")
		return true
	var board := _board(brigade)
	check(board != null and board.get_parent() != null and board.get_parent().name == &"BoardFace", "§1 its text on its board's panel (BoardFace)")
	for worker in brigade.workers:
		if not worker.foreman:
			check(worker.board == null, "no board text on a worker")
	if board == null:
		return true
	check_eq(board.text(), _plan(brigade), "«ПЛАН 0 %» at its start (its first break, as it comes in, no slogan), the boss bar's text")
	check(board.label.billboard == BaseMaterial3D.BILLBOARD_ENABLED and board.label.position.y > 0.0, "the lead's choice: over the board, facing the camera")
	var amber := board.label.modulate
	check(amber.r > amber.b * 2.0 and amber.g > amber.b and amber.g < amber.r * 0.7, "amber, the House's (not red, not the allies' ochre): %s" % amber)
	brigade.add_plan(37.0)
	check_eq(board.text(), _plan(brigade), "told as the plan moves")
	var font: Font = board.label.font if board.label.font != null else ThemeDB.fallback_font
	var wide := board.label.pixel_size * font.get_string_size(board.label.text.split("
")[0], HORIZONTAL_ALIGNMENT_LEFT, -1, BrigadeBoard.FONT_SIZE).x
	check(wide <= BrigadeBoard.PANEL.x and wide >= BrigadeBoard.PANEL.x * 0.5, "the line fills the panel, inside it: %.3f of %.2f" % [wide, BrigadeBoard.PANEL.x])
	return true


func test_slogans_a_moment_in_turn() -> bool:
	var brigade := _brigade()
	await frames(2)
	var board := _board(brigade)
	if board == null:
		return true
	var lines := LedBoard.numbered("BOARD_BRIGADE_LINE_%d")
	var breaks := LedBoard.numbered(BrigadeBoard.BREAK_SLOGANS)
	brigade.formation_started.emit(Brigade.Form.LINE)
	if lines.is_empty():
		check_eq(board.text(), _plan(brigade), "no slogans in the strings: the plan alone")
		return true
	check_eq(board.text(), _line(lines[0]), "the line's start: its first slogan in the plan's place")
	var short := StringName(String(lines[0]) + BrigadeBoard.SHORT)
	if Strings.of(short) != String(short):
		check_eq(board.text(), Strings.of(short), "its one line (_SHORT, the lead's: the size of «ПЛАН N %»)")
		check(not board.text().contains("\n"), "one line")
	else:
		check(board.text().split("\n").size() == 2, "two lines (the scriptwriter's \\n)")
	board._process(BrigadeBoard.MOMENT_SEC + 0.1)
	check_eq(board.text(), _plan(brigade), "then the plan again")
	brigade.formation_started.emit(Brigade.Form.LINE)
	check_eq(board.text(), _line(lines[1 % lines.size()]), "the next line's start: the next one")
	if not breaks.is_empty():
		brigade.break_started.emit(2.0)
		check_eq(board.text(), _line(breaks[0]), "a break (not the first, as it comes in): its slogan")
	return true


func test_the_fails() -> bool:
	var brigade := _brigade()
	await frames(2)
	var board := _board(brigade)
	if board == null:
		return true
	var cuts := LedBoard.numbered(BrigadeBoard.PLAN_CUT)
	var downs := LedBoard.numbered(BrigadeBoard.FOREMAN_DOWN)
	brigade.add_plan(30.0)
	brigade.add_plan(-5.0)
	if not cuts.is_empty():
		check_eq(board.text(), _line(cuts[0]), "the plan cut by its hurt: its fail")
		brigade.formation_started.emit(Brigade.Form.RING)
		check_eq(board.text(), _line(cuts[0]), "a slogan never cuts a fail")
	board._process(BrigadeBoard.MOMENT_SEC + 0.1)
	var torn := _line(BrigadeBoard.LINE_TORN)
	if not torn.is_empty():
		brigade.formation_torn.emit()
		check_eq(board.text(), torn, "the formation torn: its own (LINK_2)")
	board._process(BrigadeBoard.MOMENT_SEC + 0.1)
	var lost := _line(BrigadeBoard.LINK_LOST)
	if not lost.is_empty():
		brigade.worker_stunned.emit(brigade.workers[0])
		check_eq(board.text(), lost % 100 if lost.contains("%d") else lost, "a worker stunned: a link lost (LINK_1; none stunned in fact: 100 %)")
	board._process(BrigadeBoard.MOMENT_SEC + 0.1)
	if not downs.is_empty():
		brigade.worker_stunned.emit(brigade.foreman())
		check_eq(board.text(), _line(downs[0]), "the foreman stunned: its own")
	return true


func test_done_and_failed() -> bool:
	var brigade := _brigade()
	await frames(2)
	var board := _board(brigade)
	if board == null:
		return true
	brigade.add_plan(100.0)
	check_eq(board.text(), Strings.of(&"LED_PLAN_DONE"), "«ПЛАН ВЫПОЛНЕН ДОСРОЧНО» when it is done (the drop to 40 % no fail)")
	brigade.formation_started.emit(Brigade.Form.STAR)
	check_eq(board.text(), Strings.of(&"LED_PLAN_DONE"), "not cut by a slogan")
	board._process(Brigade.PLAN_DONE_SHOWN + 0.1)
	check_eq(board.text(), _plan(brigade), "then the plan again (40 %)")
	check(board.label.visible, "shown after its blinking")
	brigade.health.apply_hit(HitInfo.make(brigade.health.max_hp * 2.0, HitInfo.KIND_MELEE, null, Vector3.ZERO, 0.0, &"swing"))
	check_eq(board.text(), Strings.of(BrigadeBoard.FAIL_TEXT), "the plan's failure at its fall")
	brigade.add_plan(5.0)
	brigade.formation_torn.emit()
	board._process(BrigadeBoard.MOMENT_SEC + 0.1)
	check_eq(board.text(), Strings.of(BrigadeBoard.FAIL_TEXT), "held")
	return true


func test_the_wall_boards_take_the_plan_boards() -> bool:
	var plans := LedBoard.numbered(LedBoard.T2_PLANS)
	var t2 := LedBoard.set_keys(LedBoard.T2)
	for key in plans:
		check(t2.has(key), "T2's boards take %s" % key)
	check(t2.size() >= LedBoard.numbered("LED_T2_%d").size() + plans.size(), "T2's own and the plan boards' (%d)" % t2.size())
	return true


func test_the_wall_board_the_full_one() -> bool:
	var wall := LedBoard.new()
	wall.breakthroughs = 0
	add_node(wall)
	var brigade := _brigade()
	await frames(2)
	var board := _board(brigade)
	if board == null:
		return true
	check(brigade.call(&"_board") == wall, "control: the arena's wall board")
	var lines := LedBoard.numbered("BOARD_BRIGADE_LINE_%d")
	if lines.is_empty():
		return true
	brigade.formation_started.emit(Brigade.Form.LINE)
	var full := BrigadeBoard.wall_of(lines[0])
	check(full.contains(BrigadeBoard.WALL_JOIN) and not full.contains("\n") and not full.contains("\\n"), "the full one's lines joined by « · »: %s" % full)
	check_eq(wall.shown, full, "the formation's start: the wall shows the full one")
	check(board.text() != full, "the back its one line")
	brigade.add_plan(100.0)
	check_eq(wall.shown, Strings.of(Brigade.PLAN_DONE_TEXT), "«досрочно» on the wall")
	brigade.formation_torn.emit()
	check_eq(wall.shown, Strings.of(Brigade.PLAN_DONE_TEXT), "an event never cuts it")
	return true


func test_on_the_wall_a_fail_cuts_a_slogan_not_a_slogan() -> bool:
	var wall := LedBoard.new()
	wall.breakthroughs = 0
	add_node(wall)
	var brigade := _brigade()
	await frames(2)
	var board := _board(brigade)
	var lines := LedBoard.numbered("BOARD_BRIGADE_LINE_%d")
	var rings := LedBoard.numbered("BOARD_BRIGADE_RING_%d")
	var torn := BrigadeBoard.wall_of(BrigadeBoard.LINE_TORN)
	if board == null or lines.is_empty() or rings.is_empty() or torn.is_empty():
		return true
	brigade.formation_started.emit(Brigade.Form.LINE)
	var first := wall.shown
	board._process(BrigadeBoard.MOMENT_SEC + 0.1)
	brigade.formation_started.emit(Brigade.Form.RING)
	check_eq(wall.shown, first, "a slogan never cuts another's on the wall (it runs through)")
	brigade.formation_torn.emit()
	check_eq(wall.shown, torn, "a fail does")
	return true
