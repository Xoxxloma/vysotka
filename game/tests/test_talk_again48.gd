## Rules §8ш.8: out of any talk and back in it - a neighbour (a greeting and his deals again; after a deal his
## short line, nothing given twice), the stray thing, the foreman after his man's fight, the three (a talk
## left before its end opens again from its start). The E that shut a talk opens no other.
extends TestCase

const SOURCE := &"test_talk_again48"
const NOTE_OFFER := preload("res://run/director/note_offer.gd")
const MAIN_SCENE := preload("res://main.tscn")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const EVENT_OFFER := preload("res://run/director/event_offer.gd")

var _scene: Node
var _director: RunDirector
var _breakthroughs: int = -1


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	for action: StringName in [&"interact", &"ui_cancel", &"pause"]:
		Input.action_release(action)
	if _breakthroughs >= 0:
		MetaStore.set_breakthroughs(_breakthroughs)
	_breakthroughs = -1
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The real scene in the event room of tier `tier` with `event`.
func _in_the_event(event: StringName, tier: int, seed: int) -> Resident:
	_knob(&"tier/event_rooms", 1.0)
	_knob(&"run/tiers", float(tier))
	_knob(&"run/start_tier", float(tier))
	_knob(&"wave/spawn_telegraph", 0.0)
	MetaPerks.open_tier(tier)
	var found := seed
	for tried in range(seed, seed + 60):
		var plan := TierPlan.build(tried, tier)
		var has := false
		for index in plan.size():
			has = has or plan.type_of(index + 1) == Tiers.EVENT
		if has:
			found = tried
			break
	(load("res://main.gd") as GDScript).set(&"pending_seed", found)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	_director = _scene.get(&"director")
	# §8н.7, §8як.10: a new game's intro comic over the shelter first - skipped as the player skips it.
	await RunSteps.past_the_intro(_director)
	if _director.on_stairs():
		RunSteps.answer_finds(_director)
		_director.basement_talk().exit_asked.emit()
		await RunSteps.room_built(_director)
	var room := 0
	for index in _director.plan().size():
		if _director.plan().type_of(index + 1) == Tiers.EVENT:
			room = index + 1
	check(room >= 4, "control: tier %d's event room: %d" % [tier, room])
	_director.run.room = room
	_director.next_event = event
	_director.start_room()
	await physics_frames(3)
	var who := _director.resident()
	if who != null:
		var player: Player = _scene.get(&"player")
		player.teleport(who.global_position + Vector3(0.0, 0.0, 1.4))
		await physics_frames(3)
	return who


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await physics_frames(1)
	Input.action_release(action)
	await physics_frames(2)


func _screen() -> EventChoiceScreen:
	return ((_scene.get(&"overlay") as RunOverlay).screen(EVENT_OFFER.KIND) as EventChoiceScreen)


## E by him, then E through his lines till his deals' screen opens (true) or the
## talk ends with none (false).
func _talk_to_deals() -> bool:
	await _tap(&"interact")
	for step in 40:
		if _screen().is_open():
			return true
		var talk := _resident_talk()
		if talk == null:
			return false
		await physics_frames(6)
		if _screen().is_open():
			return true
		await _tap(&"interact")
	return _screen().is_open()


## His short line after the deal: E by him opens a talk that is no deal - its line
## shown, E shuts it, no deals' screen. Returns the line said ("" none).
func _again() -> String:
	await _tap(&"interact")
	var talk := _resident_talk()
	check(talk != null, "§48.8 E by him again: a talk")
	if talk == null:
		return ""
	var said := talk.line()
	check(not talk.is_waiting(), "no deals after his deal")
	await _typed(talk)
	await _tap(&"interact")
	await physics_frames(4)
	check(_resident_talk() == null, "E shut it - and opened no other")
	check(not _screen().is_open(), "no deals' screen")
	return said


## Till `talk`'s line is typed whole (its E then shuts a line after a deal).
func _typed(talk: ResidentTalk) -> void:
	for wait in 60:
		if not is_instance_valid(talk) or not talk.is_running() or not talk.is_typing():
			return
		await physics_frames(3)


## A key pressed and let go through the viewport, as the player does it (the
## note's window reads events, not the polled state).
func _event(action: StringName) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await frames(2)


func _esc_on_the_screen() -> void:
	var cancel := InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	_screen().get_viewport().push_input(cancel)
	await physics_frames(2)
	cancel = InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = false
	_screen().get_viewport().push_input(cancel)
	await physics_frames(3)


func test_a_neighbour_left_at_his_deals_is_talked_to_again_and_gives_once() -> bool:
	# His meeting talk the first time (the pin's 0 is a greeting at once).
	_knob(&"event/meeting_talks", 1.0)
	var who := await _in_the_event(ResidentEvents.MOONSHINE, 1, 4801)
	check(who != null, "control: the moonshiner")
	if who == null:
		return true
	var health: Health = (_scene.get(&"player") as Node).get(&"health")
	health.apply_hit(HitInfo.make(60.0, HitInfo.KIND_AREA))
	var hp := health.hp
	check(await _talk_to_deals(), "control: E - his talk, then his deals")
	await _esc_on_the_screen()
	check(not _screen().is_open() and _resident_talk() == null, "control: «Уйти» (Esc) - out of the talk")
	await physics_frames(3)
	var hint := who.get_node_or_null(^"Hint") as Label3D
	check(hint != null and hint.visible, "§48.8 «E — поговорить» over him still")
	check(who.can_talk(), "§48.8 he can be talked to again")
	check_near(health.hp, hp, "control: «Уйти» took nothing", 0.01)
	# Back to him: a greeting and his deal (LINE_2), not the meeting talk again.
	await _tap(&"interact")
	var talk := _resident_talk()
	check(talk != null, "§48.8 E by him again: his talk opens")
	if talk != null:
		check(not talk.lines.has(Strings.of(&"EVENT_MOONSHINE_TALK_1")), "not his meeting talk again: %s" % [talk.lines])
		check(talk.lines.size() <= 2, "a greeting and his deal: %d lines" % talk.lines.size())
		for line in 4:
			if _screen().is_open():
				break
			await physics_frames(6)
			await _tap(&"interact")
	check(_screen().is_open(), "§48.8 his deals again")
	check(_screen().row(&"opt_1") != null and not _screen().row(&"opt_1").disabled, "the deal open")
	check(_screen().choose(&"opt_1"), "drink")
	await physics_frames(3)
	check_near(health.hp - hp, 40.0, "§8ш.3 +40 health", 0.01)
	check_eq(who.deal, &"opt_1", "his deal given")
	# His line after the deal - E shuts it; the same E opens no other talk.
	check(_resident_talk() != null, "control: his line after the deal")
	await _typed(_resident_talk())
	await _tap(&"interact")
	await physics_frames(4)
	check(_resident_talk() == null, "§48.8 the E that shut his line opened no other talk")
	# Back again: his short line, no deals; nothing given twice.
	var said := await _again()
	check(not said.is_empty() and said != Strings.of(&"EVENT_MOONSHINE_LINE_2"), "§48.8 his short line, not his deal: %s" % said)
	check_near(health.hp - hp, 40.0, "§48.8 the drink given once", 0.01)
	check(not _director.services.events.choose_event(&"opt_1"), "§48.8 his deal never twice")
	said = await _again()
	check(not said.is_empty(), "§48.8 and again")
	var log: RunLog = _scene.get(&"run_log")
	var drinks := (log.snapshot().get("events", []) as Array).filter(func(event: Dictionary) -> bool: return event.get("type", "") == "resident" and event.get("choice", "") == "opt_1")
	check_eq(drinks.size(), 1, "§8ш.4 the record: one drink")
	return true


func test_the_stray_thing_examined_again_gives_no_second_note() -> bool:
	_breakthroughs = MetaStore.breakthroughs()
	MetaStore.set_breakthroughs(2)
	var thing := await _in_the_event(ResidentEvents.STRAY_THING, 1, 4802)
	check(thing != null, "control: the thing")
	if thing == null:
		return true
	var drum := _scene.get(&"drum") as DrumController
	check(await _talk_to_deals(), "control: E - its lines, then «коснуться»")
	var psychosis := drum.psychosis_accumulated()
	check(_screen().choose(&"opt_1"), "touched")
	await physics_frames(3)
	var real := func() -> Array: return tree.get_nodes_in_group(Groups.NOTE_PICKUPS).filter(func(node: Node) -> bool: return Archive.is_real((node as NotePickup).note))
	var first: Array = real.call()
	check_eq(first.size(), 1, "control: a note from reality, once")
	var ids := first.map(func(node: Node) -> int: return node.get_instance_id())
	# Its deal its thing's own (the jacket's psychosis, the drip's, the notebook's gift).
	check(thing.deal == &"opt_1", "control: its deal taken")
	# Its line after the touch (it waits for the leak), shut; then the thing again.
	await seconds(ResidentTalk.AFTER_SEC + 0.8)
	check(_resident_talk() == null, "control: its line over")
	var hint := thing.get_node_or_null(^"Hint") as Label3D
	# The note at its foot answers E first: taken, no talk.
	var player: Player = _scene.get(&"player")
	var note: NotePickup = first[0] as NotePickup if not first.is_empty() else null
	if note != null:
		player.teleport(note.global_position + Vector3(0.0, 0.0, 0.3))
		await physics_frames(3)
		check(note.is_hint_visible(), "control: the note's hint")
		check(hint != null and not hint.visible, "§48.8 one hint at a time: the note's")
		await _tap(&"interact")
		check(not is_instance_valid(note) or note.is_queued_for_deletion() or not note.is_inside_tree(), "control: E took the note")
		check(_resident_talk() == null, "§48.8 E by the note: the note, no talk")
		# §8ч.1: the note opens at once, the world still; E shuts it after its
		# first moment - and that E opens no talk either.
		var reader := (_scene.get(&"overlay") as RunOverlay).screen(NOTE_OFFER.KIND)
		check(reader != null and reader.is_open(), "control: the note open (48.6)")
		await seconds(0.4)
		await _event(&"interact")
		await physics_frames(4)
		check(reader == null or not reader.is_open(), "control: E shut the note")
		check(not tree.paused, "control: the world goes on")
		check(_resident_talk() == null, "§48.8 the E that shut the note opened no talk")
		player.teleport(thing.global_position + Vector3(0.0, 0.0, 1.4))
		await physics_frames(3)
	check(hint != null and hint.visible and hint.text.contains("осмотреть"), "§48.8 «E — осмотреть» over it still")
	var said := await _again()
	check(not said.is_empty(), "§48.8 examined again: its line: %s" % said)
	var others: Array = (real.call() as Array).filter(func(node: Node) -> bool: return not ids.has(node.get_instance_id()))
	check_eq(others.size(), 0, "§48.8 no second note")
	check_near(drum.psychosis_accumulated() - psychosis, 10.0, "§48.8 no second psychosis", 0.01)
	return true


func test_no_talk_with_the_foreman_while_his_man_fights() -> bool:
	var who := await _in_the_event(ResidentEvents.FOREMAN, 2, 4803)
	check(who != null, "control: the foreman")
	if who == null:
		return true
	check(await _talk_to_deals(), "control: his deals")
	check(_screen().choose(&"opt_1"), "the competition")
	var talk := _resident_talk()
	if talk != null:
		talk.end()
	await physics_frames(3)
	check_eq(_director.state, RunDirector.State.FIGHT, "control: the fight")
	check(not who.can_talk() and not who.seen(), "§48.8 no talk, no hint while his man fights")
	await _tap(&"interact")
	check(_resident_talk() == null, "§48.8 E by him in the fight: nothing")
	var offered: Array[StringName] = []
	_director.offer_due.connect(func(offer: Offer) -> void:
		if offer.opens == Offer.UPGRADE_CHOICE:
			offered.assign(offer.options()))
	var waves := _scene.get(&"waves") as WaveDirector
	for step in 200:
		await physics_frames(2)
		var rival: Enemy = null
		for enemy in waves.get_enemies():
			if enemy is Shock:
				rival = enemy
		if rival != null and rival.is_active():
			var blow := HitInfo.make(99999.0, HitInfo.KIND_MELEE, _scene.get(&"player"))
			blow.true_damage = true
			rival.health.apply_hit(blow)
			break
	for step in 120:
		await physics_frames(2)
		if _director.state != RunDirector.State.FIGHT:
			break
	check_eq(_director.state, RunDirector.State.CHOOSE, "control: won, the choice")
	if not offered.is_empty():
		_director.services.rewards.take_upgrade(offered[0])
	tree.paused = false
	await physics_frames(3)
	var player: Player = _scene.get(&"player")
	player.teleport(who.global_position + Vector3(0.0, 0.0, 1.4))
	await physics_frames(3)
	check(who.can_talk(), "§48.8 after the fight he can be talked to again")
	var said := await _again()
	check(said != Strings.of(&"EVENT_FOREMAN_AFTER_1"), "§48.8 not «Начали!» again: %s" % said)
	await physics_frames(10)
	check_eq(_director.state, RunDirector.State.CLEARED, "§48.8 no second competition")
	return true


# --- the three in the shelter ----------------------------------------------------

## A real Esc (the talk takes it before the pause).
func _esc() -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = &"pause"
		event.pressed = pressed
		Input.parse_input_event(event)
		await physics_frames(2)


func test_a_talk_of_the_three_left_before_its_end_opens_again() -> bool:
	_knob(&"run/basement", 1.0)
	# §8н.9: the three are in the shelter after the first return - a save with one.
	MetaStore.add_story_return()
	(load("res://main.gd") as GDScript).set(&"pending_seed", 4804)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await frames(5)
	_director = _scene.get(&"director")
	# §8н.7, §8як.10: a new game's intro comic over the shelter first - skipped as the player skips it.
	await RunSteps.past_the_intro(_director)
	check(_director.in_basement(), "control: the basement")
	var teacher: BasementAlly = null
	for ally in _director.get_allies():
		if ally.who == BasementAlly.TEACHER:
			teacher = ally
	check(teacher != null, "control: the teacher")
	if teacher == null:
		return true
	var talk := _director.basement_talk()
	var player: Player = _scene.get(&"player")
	player.teleport(teacher.talk_from() + Vector3(0.0, 0.0, 0.3))
	await physics_frames(3)
	check(talk.hint_ally() == teacher, "control: his hint")
	await _tap(&"interact")
	check(_director.talking_ally() == teacher, "control: E - the talk")
	var first := talk.lines().duplicate()
	check(first.size() >= 2, "control: his meeting, %d lines" % first.size())
	await physics_frames(4)
	await _tap(&"interact")
	await _tap(&"interact")
	check(talk.line_index() >= 1 and not talk.at_choice(), "control: in its middle")
	# Esc in the middle: out.
	await _esc()
	check(_director.talking_ally() == null, "control: Esc - out of the talk")
	check(not tree.paused, "control: no pause")
	await physics_frames(3)
	await _tap(&"interact")
	check(_director.talking_ally() == teacher, "§48.8 E by him again: a talk")
	check_eq(_keys(talk.lines()), _keys(first), "§48.8 the talk left in the middle again, from its start")
	check_eq(talk.line_index(), 0, "from its first line")
	for step in 30:
		if talk.at_choice():
			break
		await _tap(&"interact")
	check(talk.at_choice(), "control: heard to its end")
	await _esc()
	check(_director.talking_ally() == null, "control: out at its choice")
	await physics_frames(3)
	await _tap(&"interact")
	check(_director.talking_ally() == teacher, "§48.8 and again")
	check(_keys(talk.lines()) != _keys(first), "heard to its end: the next talk, %s" % [_keys(talk.lines())])
	return true


## A talk left in the middle, each kind (ShelterTalks.next_conv's marks taken back
## by unhear): the meeting, the talk after a breakthrough, an open one.
func test_unhear_gives_the_same_talk_next() -> bool:
	var meet := ShelterTalks.next_conv(BasementAlly.TEACHER)
	check_eq(String(meet.get("id", "")), ShelterTalks.MEET_ID, "control: the meeting first")
	ShelterTalks.unhear(BasementAlly.TEACHER, String(meet["id"]))
	check_eq(String(ShelterTalks.next_conv(BasementAlly.TEACHER).get("id", "")), ShelterTalks.MEET_ID, "§48.8 the meeting left: the meeting again")
	var open := ShelterTalks.next_conv(BasementAlly.TEACHER)
	check(not String(open.get("id", "")).is_empty() and String(open["id"]) != ShelterTalks.MEET_ID, "control: an open talk: %s" % open.get("id"))
	ShelterTalks.unhear(BasementAlly.TEACHER, String(open["id"]))
	check_eq(String(ShelterTalks.next_conv(BasementAlly.TEACHER).get("id", "")), String(open["id"]), "§48.8 an open one left: it again")
	check(String(ShelterTalks.next_conv(BasementAlly.TEACHER).get("id", "")) != String(open["id"]), "heard: the next")
	_breakthroughs = MetaStore.breakthroughs()
	MetaStore.set_breakthroughs(1)
	var after := ShelterTalks.next_conv(BasementAlly.TEACHER)
	check_eq(String(after.get("id", "")), "after1", "control: after breakthrough 1")
	ShelterTalks.unhear(BasementAlly.TEACHER, String(after["id"]))
	check_eq(String(ShelterTalks.next_conv(BasementAlly.TEACHER).get("id", "")), "after1", "§48.8 the talk after the breakthrough left: it again")
	check(String(ShelterTalks.next_conv(BasementAlly.TEACHER).get("id", "")) != "after1", "heard: never again")
	return true


func _keys(lines: Array) -> Array[String]:
	var out: Array[String] = []
	for line: Dictionary in lines:
		out.append(String(line.get("text", "")))
	return out


## The resident's talk going on (the stage's; null outside it).
func _resident_talk() -> ResidentTalk:
	var shows := STAGE_SHOWS.of(tree)
	return shows.resident_talk() if shows != null else null


## The run's calls for the stage played (the entrances, the resident's talk).
const STAGE_SHOWS := preload("res://story/stage_shows.gd")
