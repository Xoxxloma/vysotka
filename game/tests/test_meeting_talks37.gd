## A neighbour's meeting talk once of all the runs, a greeting at every meeting after (never the same twice running);
## F1 «сбросить услышанное» brings it back; each line on its speaker's plate. event/meeting_talks 0 is the greeting at
## once; each test names its value.
extends TestCase

const SOURCE := &"test_meeting_talks37"
const MAIN_SCENE := preload("res://main.tscn")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
## The name on the granny's cat's plate.
const CAT := "Капча"

var _scene: Node
var _director: RunDirector


func cleanup() -> void:
	_close()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	Input.action_release(&"interact")
	if tree != null:
		tree.paused = false
	super()


func _close() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	_director = null


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The real scene in the event room of tier 1 with `event` (a run of `seed`).
func _in_the_event(event: StringName, seed: int) -> Resident:
	_close()
	_knob(&"tier/event_rooms", 1.0)
	_knob(&"run/tiers", 1.0)
	_knob(&"event/meeting_talks", 1.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", seed)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	# §8н.7, §8як.10: a new game's intro comic over the shelter first - skipped as the player skips it.
	await RunSteps.past_the_intro(_director)
	var room := 0
	for index in _director.plan().size():
		if _director.plan().type_of(index + 1) == Tiers.EVENT:
			room = index + 1
	_director.run.room = room
	_director.next_event = event
	_director.start_room()
	await physics_frames(3)
	return _director.resident()


## E by him: the talk begun (its lines, their speakers as said).
func _open(who: Resident) -> ResidentTalk:
	var player: Player = _scene.get(&"player")
	player.teleport(who.global_position + Vector3(0.0, 0.0, 1.4))
	await physics_frames(3)
	who.talk_asked.emit()
	# Past the talk's first 0.12 s (the E that began it is not its first).
	await physics_frames(10)
	return _resident_talk()


## E through the lines up to `upto` (all with -1): each line's [speaker, text,
## the plate's colour] as the panel shows it.
func _through(talk: ResidentTalk, upto: int = -1) -> Array[Array]:
	var seen: Array[Array] = []
	var panel := tree.get_first_node_in_group(TalkPanel.GROUP) as TalkPanel
	for step in 40:
		if talk == null or not talk.is_running() or talk.is_waiting() or (upto >= 0 and seen.size() >= upto):
			break
		await _press()
		var plate := panel.get(&"_name") as Label if panel != null else null
		seen.append([panel.name_text() if panel != null else "", panel.line_text() if panel != null else "", plate.get_theme_color(&"font_color") if plate != null else Color.BLACK])
		await _press()
	return seen


func _press() -> void:
	Input.action_press(&"interact")
	await physics_frames(1)
	Input.action_release(&"interact")
	await physics_frames(1)


static func _text(id: StringName, part: String) -> String:
	return Strings.of(ResidentEvents.key(id, part))


func test_the_first_meeting_his_talk_then_greetings() -> bool:
	for id in NeighbourTour.stops(1) + NeighbourTour.stops(2):
		check_eq(NeighbourTalks.is_neighbour(id), id != ResidentEvents.STRAY_THING, "37.1 %s has his talk (a thing none)" % id)
	check(Strings.of(&"EVENT_MOONSHINE_TALK_1") != "EVENT_MOONSHINE_TALK_1", "control: the scriptwriter's lines in the table")
	var who := await _in_the_event(ResidentEvents.MOONSHINE, 3701)
	check(who != null, "control: the moonshiner")
	if who == null:
		return true
	check(not NeighbourTalks.heard(ResidentEvents.MOONSHINE), "control: a new save")
	var talk := await _open(who)
	check(talk != null, "control: the talk")
	if talk == null:
		return true
	var want: Array[String] = []
	for k in 5:
		want.append(_text(ResidentEvents.MOONSHINE, "TALK_%d" % (k + 1)))
	want.append(_text(ResidentEvents.MOONSHINE, "LINE_2_MAX"))
	check_eq(talk.lines, want, "37.1 the first meeting: TALK_1..5, then his deal's LINE_2")
	var seen := await _through(talk)
	check(talk.is_waiting(), "37.1 the deals after the talk")
	check(NeighbourTalks.heard(ResidentEvents.MOONSHINE), "37.1 the talk heard: in the save")
	check_eq(seen.size(), 6, "control: six lines through")
	if seen.size() == 6:
		check_eq(String(seen[1][0]), Strings.of(&"NAME_HERO"), "37.1 TALK_2 the hero's: «Рыжий»")
		check(Color(seen[1][2]).is_equal_approx(Palette.HERO), "37.1 the hero's plate his teal")
		check_eq(String(seen[1][1]), _text(ResidentEvents.MOONSHINE, "TALK_2"), "37.1 his line")
		check_eq(String(seen[2][0]), _text(ResidentEvents.MOONSHINE, "NAME"), "37.1 TALK_3 the moonshiner's")
		check(not Color(seen[2][2]).is_equal_approx(Palette.HERO), "37.1 no teal on the neighbour's plate")
	# The next run: a greeting, then his deal.
	var greets: Array[String] = []
	for n in 4:
		greets.append(_text(ResidentEvents.MOONSHINE, "GREET_%d" % (n + 1)))
	var said: Array[String] = []
	for run_seed in [3702, 3703, 3704, 3705]:
		who = await _in_the_event(ResidentEvents.MOONSHINE, run_seed)
		talk = await _open(who) if who != null else null
		check(talk != null and talk.lines.size() == 2, "37.1 a meeting after: two lines (%s)" % [talk.lines if talk != null else []])
		if talk == null or talk.lines.size() != 2:
			continue
		check(greets.has(talk.lines[0]), "37.1 a greeting of his: «%s»" % talk.lines[0])
		check_eq(talk.lines[1], _text(ResidentEvents.MOONSHINE, "LINE_2_MAX"), "37.1 then his deal")
		said.append(talk.lines[0])
	for k in range(1, said.size()):
		check(said[k] != said[k - 1], "37.1 no greeting twice running (%d)" % k)
	# F1 «сбросить услышанное»: the talk again.
	MetaStore.reset_talks()
	who = await _in_the_event(ResidentEvents.MOONSHINE, 3706)
	talk = await _open(who) if who != null else null
	check(talk != null and talk.lines.size() == 6, "37.1 after F1's reset: his talk again")
	return true


func test_left_in_the_middle_the_talk_starts_over() -> bool:
	var who := await _in_the_event(ResidentEvents.SNITCH, 3713)
	var talk := await _open(who) if who != null else null
	check(talk != null and talk.lines.size() == 4, "control: the snitch's talk (3) and his deal")
	if talk == null:
		return true
	await _through(talk, 2)
	check(not talk.is_waiting() and talk.index < 3, "control: stopped in the middle (line %d)" % talk.index)
	check(not NeighbourTalks.heard(ResidentEvents.SNITCH), "37.1 not heard in the middle (the critic)")
	who = await _in_the_event(ResidentEvents.SNITCH, 3714)
	talk = await _open(who) if who != null else null
	check(talk != null and talk.lines.size() == 4 and talk.lines[0] == _text(ResidentEvents.SNITCH, "TALK_1"), "37.1 next time from its start")
	return true


func test_the_hero_s_answers_off_his_lines_skipped() -> bool:
	_knob(ShelterTalks.ANSWERS_KEY, 0.0)
	var who := await _in_the_event(ResidentEvents.GRANNY, 3721)
	var talk := await _open(who) if who != null else null
	check(talk != null, "control: the granny's talk")
	if talk == null:
		return true
	var want: Array[String] = []
	for part: String in ["TALK_1", "TALK_3", "TALK_4", "CAPTCHA_TALK_1", "TALK_6", "TALK_7", "CAPTCHA_TALK_2", "LINE_2", "CAPTCHA_DEAL"]:
		want.append(_text(ResidentEvents.GRANNY, part))
	check_eq(talk.lines, want, "37.1 the hero's TALK_2 and TALK_5 skipped, hers read on")
	check(not talk.heroes.has(true), "37.1 no line of his")
	await _through(talk)
	check(NeighbourTalks.heard(ResidentEvents.GRANNY), "37.1 heard all the same")
	check(_text(ResidentEvents.GRANNY, "OPT_1").begins_with("Подержать Капчу"), "37.1 her deal «Подержать Капчу» (the scriptwriter's line)")
	return true


## The granny's cat (rules §8ш): his chip talks, on his own plate beside her - after her word of the lights, last in
## the meeting talk, before the choice, as the deal is taken before her line, at every return, after the deal.
func test_the_granny_s_cat_speaks_on_his_own_plate() -> bool:
	var granny := _text(ResidentEvents.GRANNY, "NAME")
	var hero := Strings.of(&"NAME_HERO")
	var who := await _in_the_event(ResidentEvents.GRANNY, 3761)
	var talk := await _open(who) if who != null else null
	check(talk != null, "control: the granny's talk")
	if talk == null:
		return true
	var seen := await _through(talk)
	var said: Array[Array] = []
	for line in seen:
		said.append([line[0], line[1]])
	var want: Array[Array] = []
	for row: Array in [[granny, "TALK_1"], [hero, "TALK_2"], [granny, "TALK_3"], [granny, "TALK_4"], [CAT, "CAPTCHA_TALK_1"],
			[hero, "TALK_5"], [granny, "TALK_6"], [granny, "TALK_7"], [CAT, "CAPTCHA_TALK_2"], [granny, "LINE_2"], [CAT, "CAPTCHA_DEAL"]]:
		var part: String = row[1]
		want.append([row[0], _text(ResidentEvents.GRANNY, part)])
	check_eq(said, want, "the meeting: each line on its speaker's plate, the cat before the choice")
	check(talk.is_waiting() and NeighbourTalks.heard(ResidentEvents.GRANNY), "the choice after him, the talk heard")
	# The deal: his word, then hers.
	check(_director.services.events.choose_event(&"opt_1"), "control: held")
	check_eq(talk.lines, [_text(ResidentEvents.GRANNY, "CAPTCHA_TAKEN"), _text(ResidentEvents.GRANNY, "AFTER_1")] as Array[String], "as he is held: his word, then hers")
	check_eq(talk.names, [CAT, granny] as Array[String], "by their plates")
	talk.end()
	tree.paused = false
	await physics_frames(3)
	# Back after the deal: her short line, then his.
	talk = await _open(who)
	check(talk != null, "control: back after the deal")
	if talk != null:
		check_eq(talk.lines, [_text(ResidentEvents.GRANNY, "AGAIN"), _text(ResidentEvents.GRANNY, "CAPTCHA_AGAIN")] as Array[String], "after the deal: her short line, then his")
		check_eq(talk.names, [granny, CAT] as Array[String], "by their plates")
	return true


## At every return after the meeting one line of the cat's by her greeting, none twice till all five are said.
func test_the_cat_s_five_at_the_returns() -> bool:
	MetaStore.reset_talks()
	NeighbourTalks.set_heard(ResidentEvents.GRANNY)
	var five: Array[String] = []
	for n in 5:
		five.append(_text(ResidentEvents.GRANNY, "CAPTCHA_GREET_%d" % (n + 1)))
	var greets: Array[String] = []
	for n in 4:
		greets.append(_text(ResidentEvents.GRANNY, "GREET_%d" % (n + 1)))
	var heard: Array[String] = []
	for run_seed: int in [3771, 3772, 3773, 3774, 3775]:
		var who := await _in_the_event(ResidentEvents.GRANNY, run_seed)
		var talk := await _open(who) if who != null else null
		check(talk != null and talk.lines.size() == 4, "a return: her greeting, his line, her deal, his word on it")
		if talk == null or talk.lines.size() != 4:
			continue
		check(greets.has(talk.lines[0]), "her greeting: %s" % talk.lines[0])
		check(five.has(talk.lines[1]) and not heard.has(talk.lines[1]), "one of his five not said yet: %s" % talk.lines[1])
		check_eq(talk.names[1], CAT, "on his plate")
		heard.append(talk.lines[1])
	check_eq(heard.size(), five.size(), "all five in five returns")
	return true


func test_the_queue_three_by_their_plates() -> bool:
	var who := await _in_the_event(ResidentEvents.QUEUE, 3731)
	check(who != null, "control: the queue")
	if who == null:
		return true
	var old_man := who.get_node_or_null(^"With_queue_oldman") as Node3D
	var plate := who.get_node_or_null(^"Name") as Label3D
	check(old_man != null and plate != null and Vector2(plate.position.x - old_man.position.x, plate.position.z - old_man.position.z).length() < 0.01, "37.1 «Крайний» over the old man with the can")
	var talk := await _open(who)
	check(talk != null and talk.lines.size() == 8, "control: the queue's talk (7) and the deal")
	if talk == null or talk.lines.size() != 8:
		return true
	var woman := _text(ResidentEvents.QUEUE, "NAME_WOMAN")
	var man := _text(ResidentEvents.QUEUE, "NAME_MAN")
	var last := _text(ResidentEvents.QUEUE, "NAME")
	var hero := Strings.of(&"NAME_HERO")
	check_eq(talk.names, [woman, hero, last, man, woman, hero, last, last] as Array[String], "37.1 the three by turns, the deal «Крайний»'s")
	check(woman != "EVENT_QUEUE_NAME_WOMAN" and man != "EVENT_QUEUE_NAME_MAN", "control: their plates in the table")
	await _through(talk)
	for run_seed in [3732, 3734, 3735]:
		who = await _in_the_event(ResidentEvents.QUEUE, run_seed)
		talk = await _open(who) if who != null else null
		if talk == null or talk.lines.size() != 2:
			check(false, "37.1 the queue's greeting and deal")
			continue
		var n := MetaStore.talk_value(NeighbourTalks.who(ResidentEvents.QUEUE), NeighbourTalks.GREET_KEY)
		check(n >= 1 and n <= 6 and talk.lines[0] == _text(ResidentEvents.QUEUE, "GREET_%d" % n), "37.1 one of the six greetings (%d)" % n)
		check_eq(talk.names[0], [last, last, woman, woman, man, man][n - 1] if n >= 1 and n <= 6 else "", "37.1 greeting %d by its speaker" % n)
	return true


func test_the_stray_thing_s_board_line_as_entered() -> bool:
	var who := await _in_the_event(ResidentEvents.STRAY_THING, 3741)
	check(who != null, "control: the stray thing")
	var lines: Array[String] = []
	for n in 4:
		lines.append(Strings.of(StringName("EVENT_STRAY_BOARD_%d" % (n + 1))))
	var said := String(_director.room_info().stray_board)
	check(lines.has(said), "37.1 one of the four board lines: «%s»" % said)
	var boards := 0
	for board in tree.get_nodes_in_group(LedBoard.GROUP):
		if (_scene.get(&"arena") as Node).is_ancestor_of(board):
			boards += 1
			var led := board as LedBoard
			check(led.queue.has(said) or led.shown == said, "37.1 on the room's board")
	check(boards > 0, "control: the room's boards")
	return true


## The knob 0 (event/meeting_talks): his greeting at once, the talk not heard.
func test_the_pin_greets_at_once() -> bool:
	var who := await _in_the_event(ResidentEvents.FOREMAN, 3751)
	Tuning.remove_modifiers(SOURCE)
	_knob(&"event/meeting_talks", 0.0)
	_knob(&"tier/event_rooms", 1.0)
	_knob(&"run/tiers", 1.0)
	var talk := await _open(who) if who != null else null
	check(talk != null and talk.lines.size() == 2, "37.1 pinned: a greeting and his deal")
	if talk != null and talk.lines.size() == 2:
		var greets: Array[String] = []
		for n in 4:
			greets.append(_text(ResidentEvents.FOREMAN, "GREET_%d" % (n + 1)))
		check(greets.has(talk.lines[0]), "37.1 pinned: one of his greetings")
	check(not NeighbourTalks.heard(ResidentEvents.FOREMAN), "37.1 pinned: no talk heard")
	return true


## The resident's talk going on (the stage's; null outside it).
func _resident_talk() -> ResidentTalk:
	var shows := STAGE_SHOWS.of(tree)
	return shows.resident_talk() if shows != null else null


## The run's calls for the stage played (the entrances, the resident's talk).
const STAGE_SHOWS := preload("res://story/stage_shows.gd")
