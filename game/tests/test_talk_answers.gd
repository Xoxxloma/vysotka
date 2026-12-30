## Rules §8яз.5: the hero's answers of «Напомни» in the talk's window, on the game's own lines - every one of them
## seen, a second row where one does not hold them, and each picked by the mouse, the arrows, the digits and the pad.
extends TestCase

const MAIN := preload("res://main.gd")
const MAIN_SCENE := preload("res://main.tscn")
const SCREEN := Vector2i(1600, 900)
const RUN_SEED := 1372
const PRESSED: Array[StringName] = [&"interact", &"ui_down", &"ui_up"]

var _screen_before: Vector2i


## The basement's talks: the run starts there.
func pinned() -> Dictionary:
	return {&"run/basement": 1.0}


func pin() -> void:
	super()
	_screen_before = tree.root.size
	Dialogues.reload()


func cleanup() -> void:
	for action in PRESSED:
		Input.action_release(action)
	tree.paused = false
	tree.root.size = _screen_before
	super()


## `who`'s explanations heard, all of them.
func _hear_all(who: StringName) -> void:
	MetaStore.set_talk_value(who, Dialogues.HEARD_MEET, 1)
	var remind: Dictionary = Dialogues.raw(String(who), "remind")
	for item: Dictionary in remind["items"]:
		MetaStore.set_talk_value(who, ShelterTalks.CONV_HEARD + str(item["conv"]), 1)


func _scene() -> MAIN:
	tree.root.size = SCREEN
	# A save already played: no prologue film over the basement.
	MetaStore.add_scrap(50)
	MAIN.pending_seed = RUN_SEED
	var scene := MAIN_SCENE.instantiate() as MAIN
	add_node(scene)
	await frames(5)
	return scene


## `who`'s «Напомни» up to the hero's answers.
func _ask(scene: MAIN, who: StringName) -> BasementTalk:
	var talk := scene.director.basement_talk()
	talk.end_talk()
	for ally in scene.director.get_allies():
		if ally.who == who:
			scene.player.teleport(ally.talk_from() + Vector3(0.0, 0.0, 0.3))
	await physics_frames(3)
	await frames(1)
	scene.overlay.ally_menu.choose(BasementTalk.MENU_REMIND)
	await physics_frames(2)
	talk.next()
	await frames(3)
	check(talk.answering(), "control: %s's question waits for an answer" % who)
	return talk


func _buttons(panel: TalkPanel) -> Array[Button]:
	var out: Array[Button] = []
	for node: Button in panel.find_child("Answers", true, false).get_children():
		if node.is_visible_in_tree():
			out.append(node)
	return out


## The keys of the answers asked for.
func _answers(talk: BasementTalk) -> Array[StringName]:
	var out: Array[StringName] = []
	for given: Dictionary in talk.answers():
		out.append(StringName(str(given["text"])))
	return out


func _rows(buttons: Array[Button]) -> Array[float]:
	var out: Array[float] = []
	for button in buttons:
		if not out.has(button.global_position.y):
			out.append(button.global_position.y)
	return out


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _click(button: Button) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = button.get_global_rect().get_center()
		event.global_position = event.position
		event.pressed = pressed
		tree.root.push_input(event, true)
	await physics_frames(1)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		_send(event)
		await physics_frames(2)


func _pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		_send(event)
		await physics_frames(2)


## The answer `index` was given: his line is on.
func _check_given(talk: BasementTalk, wants: StringName, by: String) -> void:
	check_eq(talk.line().get("text"), wants, "%s: %s" % [by, wants])


func test_six_answers_all_seen_in_the_window() -> bool:
	_hear_all(Dialogues.TEACHER)
	var scene := await _scene()
	var talk := await _ask(scene, Dialogues.TEACHER)
	var panel := scene.overlay.talk_panel
	var buttons := _buttons(panel)
	check_eq(talk.answers().size(), 6, "control: five explanations and «Ничего.»")
	check_eq(panel.answer_texts(), _answers(talk).map(func(key: StringName) -> String: return tr(key)), "every one in the window")
	check_eq(_rows(buttons).size(), 2, "in two rows")
	var box := panel.box_rect()
	var line := panel.find_child("Line", true, false) as Label
	check(Rect2(Vector2.ZERO, SCREEN).encloses(box), "the window on the screen: %s" % box)
	check(line.get_visible_line_count() == line.get_line_count(), "his question whole")
	var hero := (panel.find_child("HeroFrame", true, false) as Control).get_global_rect()
	for at in buttons.size():
		var rect := buttons[at].get_global_rect()
		check(box.encloses(rect) and not rect.intersects(hero) and not rect.intersects(line.get_global_rect()), "answer %d on its own place: %s" % [at + 1, rect])
		for other in at:
			check(not rect.intersects(buttons[other].get_global_rect()), "%d not over %d" % [at + 1, other + 1])
	return true


func test_the_rows_stand_as_the_mark_goes() -> bool:
	_hear_all(Dialogues.TEACHER)
	var scene := await _scene()
	var talk := await _ask(scene, Dialogues.TEACHER)
	var panel := scene.overlay.talk_panel
	var box := panel.box_rect()
	var rows := _buttons(panel).map(func(button: Button) -> float: return button.global_position.y)
	for step in talk.answers().size():
		await _key(KEY_DOWN)
		await frames(2)
		check_eq(_buttons(panel).map(func(button: Button) -> float: return button.global_position.y), rows, "each in its row, the mark on %d" % talk.answer_focus)
		check_eq(panel.box_rect(), box, "the window too")
	return true


func test_five_answers_in_one_row_the_window_no_taller() -> bool:
	_hear_all(&"engineer")
	var scene := await _scene()
	var talk := await _ask(scene, &"engineer")
	var panel := scene.overlay.talk_panel
	var buttons := _buttons(panel)
	check_eq(buttons.size(), 5, "control: four explanations and «Ничего.»")
	check_eq(_rows(buttons).size(), 1, "one row")
	for at in range(1, buttons.size()):
		check_near(buttons[at].global_position.x - buttons[at - 1].get_global_rect().end.x, float(TalkPanel.ANSWER_GAP), "%d right after %d" % [at + 1, at], 0.5)
	var asked := panel.box_rect()
	talk.answer(talk.answers().size() - 1)
	await frames(3)
	var said := panel.box_rect()
	check_eq(Vector2(asked.position.y, asked.size.y), Vector2(said.position.y, said.size.y), "the window as with a line and no answers")
	return true


func test_each_control_reaches_each_answer() -> bool:
	_hear_all(Dialogues.TEACHER)
	var scene := await _scene()
	var panel := scene.overlay.talk_panel
	for index in 6:
		var talk := await _ask(scene, Dialogues.TEACHER)
		var wants := _answers(talk)[index]
		await _click(_buttons(panel)[index])
		_check_given(talk, wants, "a click")
		for first: Key in [KEY_1, KEY_KP_1]:
			await _ask(scene, Dialogues.TEACHER)
			await _key((first + index) as Key)
			_check_given(talk, wants, "its digit")
		await _ask(scene, Dialogues.TEACHER)
		for step in index:
			await _key(KEY_DOWN)
		await _key(KEY_E)
		_check_given(talk, wants, "the arrow down, E")
		await _ask(scene, Dialogues.TEACHER)
		for step in 6 - index:
			await _key(KEY_UP)
		await _key(KEY_E)
		_check_given(talk, wants, "the arrow up, E")
		await _ask(scene, Dialogues.TEACHER)
		for step in index:
			await _pad(JOY_BUTTON_DPAD_DOWN)
		check_eq(talk.answer_focus, index, "the d-pad")
		talk.end_talk()
	return true


func test_a_digit_past_the_answers_gives_none() -> bool:
	_hear_all(&"engineer")
	var scene := await _scene()
	var talk := await _ask(scene, &"engineer")
	await _key(KEY_6)
	check(talk.answering(), "five answers: 6 is none")
	return true
