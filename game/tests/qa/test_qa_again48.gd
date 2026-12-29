## Acceptance, rules §8ш.8: any talk can be entered again (leaving a talk never shuts the way back into it).
## - «E — поговорить» and the name over a resident stay after a talk.
## - Left by «Уйти», E again: one greeting of his (not the meeting talk again) and his deals again; every
##   choice in the run's record.
## - His deal taken, E again: his short line with no deals (EVENT_<ID>_AGAIN; with no key yet one of his
##   greetings); a gift never twice.
## - The foreman's competition: while it is fought, no hint and no talk; after it, as above.
## - The E that shut a talk (a line or the deals' screen) opens no new one.
## - The three: a topic left before its end (Esc) is not heard - the next «Поговорить» starts it from
##   its first line; heard to its choice line, the next one.
## Real keys: E (interact), Esc (a key event), the deals' screen by its own keys.
## The code by name: RunDirector next_event, resident(), basement_talk(), StoryDirector resident_talk(),
## talking_ally(); Resident "Hint"/"Name" (Label3D), can_talk(); ResidentTalk lines, line(),
## is_running(), is_typing(); RunOverlay's deals' screen (EventChoiceScreen is_open(), choose(id)).
extends "res://tests/qa/qa_base.gd"

const EVENT_ROOM := {&"tier/event_rooms": 1.0, &"wave/spawn_telegraph": 0.0, &"event/meeting_talks": 1.0}
## The snitch's second deal: scrap now (a gift to count), a wave more in the next fight.
const GIFT := &"opt_2"
const EVENT_OFFER := preload("res://run/director/event_offer.gd")


func _done() -> void:
	await finish()
	if not MetaStore.path.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""


func _screen() -> EventChoiceScreen:
	return (overlay.screen(EVENT_OFFER.KIND) as EventChoiceScreen)


## A run of tier `tier` in its event room with `event` (through the director, 8ш).
func _in_the_event(event: StringName, tier: int, first_seed: int) -> Resident:
	MetaStore.path = qa_meta_path("again48")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	var knobs := EVENT_ROOM.duplicate()
	knobs[&"run/tiers"] = float(tier)
	knobs[&"run/start_tier"] = float(tier)
	MetaPerks.open_tier(tier)
	var found := first_seed
	for tried in range(first_seed, first_seed + 60):
		var plan := TierPlan.build(tried, tier)
		var has := false
		for index in plan.size():
			has = has or plan.type_of(index + 1) == Tiers.EVENT
		if has:
			found = tried
			break
	await start_main(found, knobs)
	no_hit_stop()
	await physics_frames(4)
	if director.on_stairs():
		RunSteps.answer_finds(director)
		director.basement_talk().exit_asked.emit()
		await room_built()
	var room := 0
	for index in director.plan().size():
		if director.plan().type_of(index + 1) == Tiers.EVENT:
			room = index + 1
	check(room >= 4, "control: tier %d's event room: %d" % [tier, room])
	director.run.room = room
	director.next_event = event
	director.start_room()
	await physics_frames(3)
	var who := director.resident()
	if who != null:
		place_player(who.global_position + Vector3(0.0, 0.0, 1.4))
		await physics_frames(3)
	return who


## E by him, then E through his lines till his deals' screen opens (true) or the talk ends (false).
func _to_his_deals(first_tap: bool = true) -> bool:
	if first_tap:
		await tap(&"interact")
		await physics_frames(2)
	for step in 40:
		if _screen().is_open():
			return true
		if _resident_talk() == null:
			return false
		await physics_frames(6)
		if _screen().is_open():
			return true
		await tap(&"interact")
		await physics_frames(2)
	return _screen().is_open()


static func _labels_shown(who: Resident) -> Array[bool]:
	var hint := who.get_node_or_null(^"Hint") as Label3D
	var name_label := who.get_node_or_null(^"Name") as Label3D
	return [hint != null and hint.visible, name_label != null and name_label.visible]


func _resident_choices() -> Array:
	var log_node: RunLog = main.get(&"run_log")
	var events: Array = log_node.snapshot().get("events", [])
	return events.filter(func(event: Dictionary) -> bool: return event.get("type", "") == "resident").map(func(event: Dictionary) -> String: return String(event.get("choice", "")))


## One press of E shuts the talk, held down a few frames: that press opens no new talk.
func _shut_opens_no_new(what: String) -> void:
	hold(&"interact")
	await physics_frames(2)
	check(_resident_talk() == null, "control: E shut %s" % what)
	for frame in 8:
		await physics_frames(1)
		check(_resident_talk() == null and not _screen().is_open(), "§8ш.8 the E that shut %s opens no new talk (frame %d)" % [what, frame])
		if _resident_talk() != null:
			break
	release(&"interact")


static func _greetings(id: StringName) -> Array[String]:
	var out: Array[String] = []
	for n in range(1, 9):
		var key := "EVENT_%s_GREET_%d" % [String(id).to_upper(), n]
		if Strings.of(StringName(key)) != key:
			out.append(Strings.of(StringName(key)))
	return out


## The snitch: left by «Уйти» (Esc) twice and back; his gift (scrap) taken once; after it his short line,
## no deals, no second gift; the hint and the name over him all along; every choice in the record.
func test_a_neighbour_left_and_back_then_his_gift_once() -> bool:
	var who := await _in_the_event(ResidentEvents.SNITCH, 1, 4881)
	check(who != null, "control: the snitch")
	if who == null:
		await _done()
		return true
	var meeting := Strings.of(&"EVENT_SNITCH_TALK_1")
	var greets := _greetings(ResidentEvents.SNITCH)
	check(not greets.is_empty(), "control: his greetings in the strings")
	# Three times by him: the meeting, then after each «Уйти» a greeting and his deals again.
	for turn in 3:
		await tap(&"interact")
		await physics_frames(2)
		var talk := _resident_talk()
		check(talk != null, "§8ш.8 E by him: his talk opens (%d)" % (turn + 1))
		if talk != null and turn > 0:
			check(not talk.lines.has(meeting), "§8ш.8 not his meeting talk again: %s" % [talk.lines])
			var greeted := 0
			for line in talk.lines:
				if greets.has(String(line)):
					greeted += 1
			check_eq(greeted, 1, "§8ш.8 one greeting of his: %s" % [talk.lines])
		check(await _to_his_deals(false), "§8ш.8 his deals (%d)" % (turn + 1))
		if turn == 2:
			break
		await press_key(KEY_ESCAPE)
		await physics_frames(3)
		check(not _screen().is_open() and _resident_talk() == null, "control: «Уйти» (Esc on his deals) - out of the talk (%d)" % (turn + 1))
		check(not tree.paused, "control: Esc on his deals opens no pause")
		check_eq(_labels_shown(who), [true, true], "§8ш.8 «E — поговорить» and his name over him after «Уйти» (%d)" % (turn + 1))
		await physics_frames(3)
	var leaves := _resident_choices().filter(func(choice: String) -> bool: return choice == String(ResidentEvents.LEAVE))
	check(leaves.size() >= 2, "§8ш.8 every «Уйти» in the run's record: %s" % [_resident_choices()])
	# His deals open again: the gift taken.
	check(_screen().is_open(), "§8ш.8 his deals again after «Уйти»")
	var scrap := director.run.scrap
	check(_screen().choose(GIFT), "control: «Пусть донесёт» taken")
	await physics_frames(3)
	var gift := director.run.scrap - scrap
	check(gift > 0, "control: his gift, +%d scrap" % gift)
	# Till his line after the deal is typed (60 signs a second).
	for step in 100:
		var talk := _resident_talk()
		if talk == null:
			break
		if not talk.is_typing():
			await _shut_opens_no_new("his line after the deal")
			break
		await physics_frames(3)
	check_eq(_labels_shown(who), [true, true], "§8ш.8 the hint and the name over him after his deal")
	for again in 2:
		await tap(&"interact")
		await physics_frames(3)
		var talk := _resident_talk()
		check(talk != null, "§8ш.8 his deal taken, E again: his short line (%d)" % (again + 1))
		if talk != null:
			var short := String(talk.line())
			var again_key := Strings.of(&"EVENT_SNITCH_AGAIN")
			check(short == again_key or greets.has(short), "§8ш.8 EVENT_SNITCH_AGAIN or, till it is written, a greeting: «%s»" % short)
			check(talk.lines.size() == 1, "§8ш.8 his short line alone: %s" % [talk.lines])
			for step in 30:
				if not talk.is_running() or not talk.is_typing():
					break
				await physics_frames(3)
			await tap(&"interact")
			await physics_frames(3)
		check(not _screen().is_open(), "§8ш.8 no deals after his deal (%d)" % (again + 1))
		check_eq(director.run.scrap - scrap, gift, "§8ш.8 the gift never twice (%d)" % (again + 1))
	check(not director.services.events.choose_event(GIFT), "§8ш.8 his deal never twice")
	var gifts := _resident_choices().filter(func(choice: String) -> bool: return choice == String(GIFT))
	check_eq(gifts.size(), 1, "§8ш.4 the record: his deal once")
	await _done()
	return true


## The foreman (tier 2): while his man is fought, no hint and no talk; after the
## win, his short line and no second competition.
func test_the_foreman_quiet_while_his_man_fights() -> bool:
	var who := await _in_the_event(ResidentEvents.FOREMAN, 2, 4883)
	check(who != null, "control: the foreman")
	if who == null:
		await _done()
		return true
	check(await _to_his_deals(), "control: his deals")
	check(_screen().choose(&"opt_1"), "control: the competition")
	for step in 60:
		if _resident_talk() == null or director.state == RunDirector.State.FIGHT:
			break
		await tap(&"interact")
		await physics_frames(3)
	var until := clock.now + 3.0
	while clock.now < until and director.state != RunDirector.State.FIGHT:
		await physics_frames(1)
	check_eq(director.state, RunDirector.State.FIGHT, "control: the competition's fight")
	place_player(who.global_position + Vector3(0.0, 0.0, 1.4))
	await physics_frames(3)
	check(not _labels_shown(who)[0], "§8ш.8 no «E — поговорить» over him while his man fights")
	await tap(&"interact")
	await physics_frames(3)
	check(_resident_talk() == null, "§8ш.8 E by him in the fight: no talk")
	# §8яц.3 («Норма»): his man's shield in front always stands again - clear_room's blow from the
	# front takes nothing; his man is felled past it (true damage), the subject here is the talk after.
	var until_down := clock.now + 40.0
	while director.state == RunDirector.State.FIGHT and clock.now < until_down:
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and enemy is Enemy and (enemy as Enemy).is_active():
				var blow := HitInfo.make((enemy as Enemy).health.hp + 10000.0, HitInfo.KIND_MELEE, player)
				blow.true_damage = true
				(enemy as Enemy).health.apply_hit(blow)
		await physics_frames(1)
	until = clock.now + 6.0
	while clock.now < until and director.state == RunDirector.State.FIGHT:
		await physics_frames(1)
	if director.state == RunDirector.State.CHOOSE:
		var offered: Array = director.services.rewards.offered_upgrades()
		if not offered.is_empty():
			director.services.rewards.take_upgrade(offered[0])
	tree.paused = false
	await physics_frames(3)
	place_player(who.global_position + Vector3(0.0, 0.0, 1.4))
	await physics_frames(3)
	check(_labels_shown(who)[0], "§8ш.8 after the fight his hint again")
	await tap(&"interact")
	await physics_frames(3)
	var talk := _resident_talk()
	check(talk != null, "§8ш.8 after the fight E talks to him again")
	if talk != null:
		check(String(talk.line()) != Strings.of(&"EVENT_FOREMAN_AFTER_1"), "§8ш.8 his short line, not the competition's start again: «%s»" % talk.line())
		await press_key(KEY_ESCAPE)
	await physics_frames(10)
	check(director.state != RunDirector.State.FIGHT, "§8ш.8 no second competition")
	await _done()
	return true


## The three: the teacher's meeting left before its end (a real Esc) is not heard - the next
## «Поговорить» starts it from its first line; heard to its choice line, the next topic.
func test_a_topic_of_the_three_left_before_its_end_starts_over() -> bool:
	MetaStore.path = qa_meta_path("again48")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.add_scrap(30)
	MetaStore.add_story_return()
	await start_shelter(4884, {&"run/basement": 1.0, &"story/intro": 0.0})
	await physics_frames(5)
	var teacher: BasementAlly = null
	for ally in director.get_allies():
		if ally.who == BasementAlly.TEACHER:
			teacher = ally
	check(teacher != null, "control: the teacher")
	var talk := director.basement_talk()
	if teacher != null:
		place_player(teacher.talk_from() + Vector3(0.0, 0.0, 0.3))
		await physics_frames(3)
		await tap(&"interact")
		await physics_frames(3)
		check(director.talking_ally() == teacher, "control: E - «Поговорить»")
		var first := talk.lines().map(func(line: Dictionary) -> String: return String(line.get("text", "")))
		check(first.size() >= 3, "control: his first topic, %d lines" % first.size())
		await tap(&"interact")
		await physics_frames(4)
		await tap(&"interact")
		await physics_frames(4)
		check(talk.line_index() >= 1 and not talk.at_choice(), "control: in its middle")
		await press_key(KEY_ESCAPE)
		await physics_frames(3)
		check(director.talking_ally() == null and not tree.paused, "control: Esc - out of the talk, no pause")
		await tap(&"interact")
		await physics_frames(3)
		check(director.talking_ally() == teacher, "§8ш.8 E by him again: a talk")
		var again := talk.lines().map(func(line: Dictionary) -> String: return String(line.get("text", "")))
		check_eq(again, first, "§8ш.8 the topic left before its end - again")
		check_eq(talk.line_index(), 0, "§8ш.8 from its first line")
		check(await to_the_choice(30), "control: heard to its choice line")
		await press_key(KEY_ESCAPE)
		await physics_frames(3)
		await tap(&"interact")
		await physics_frames(3)
		var next := talk.lines().map(func(line: Dictionary) -> String: return String(line.get("text", "")))
		check(director.talking_ally() == teacher and next != first, "§8ш.8 heard to its choice line - the next topic: %s" % [next.slice(0, 1)])
		await press_key(KEY_ESCAPE)
	await _done()
	return true


## The resident's talk going on (the stage's; null outside it).
func _resident_talk() -> ResidentTalk:
	var shows := STAGE_SHOWS.of(tree)
	return shows.resident_talk() if shows != null else null


## The run's calls for the stage played (the entrances, the resident's talk).
const STAGE_SHOWS := preload("res://story/stage_shows.gd")
