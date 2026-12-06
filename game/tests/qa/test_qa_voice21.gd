## Acceptance, rules 8r (task 21, idea 2, D-059; game-developer2's 9e2f5d6, the scriptwriter's
## 88b8d09, the critic's 9c48ba6): the Housekeeper's voice on the LED boards.
## 1: the sets by place, keys LED_<SET>_<N>: T1 12+ (the author's LED_NOTICE_1..4 in it), T2 12+,
##    STAIRS 3+, BOSS1 3+, BOSS2 3+, MENU 5+; each board takes its place's set.
## 2: the reactions (led/reactions 1; TestCase pins 0): each event its line LED_REACT_<KIND>_<N>
##    first in the queue of every board of the room; one a board each led/react_cooldown 8 s;
##    a newer one in the meantime takes the waiting one's place. The word «психоз» never.
## 3: the leaks LED_LEAK_<N> (8+) in place of a notice, led/leak_chance 0.06 a breakthrough
##    (4 - 24 %), each with the board's violet ripple, each from its own breakthrough (the
##    critic's table) - none at 0.
## 4-5: the boards' signs only of LedBoard.DOTS, a line at most 60 signs.
## Mutations (the lead): a reaction not first / the 8 s cooldown broken; a leak below its
## breakthrough.
extends "res://tests/qa/qa_base.gd"

const MARK := "const INTRUDER_RUN := &\"LED_INTRUDER_RUN\""
const BOARD := "res://art/led_board.gd"
## §8р.1: the sets and the fewest lines of each (T1 with the author's four).
const SET_MIN: Dictionary[String, int] = {"T1": 12, "T2": 12, "STAIRS": 3, "BOSS1": 3, "BOSS2": 3, "MENU": 5}
const REACTS: Array[String] = ["DAMAGE", "ELITE", "UNSTABLE", "CRITICAL", "CLEAN", "LOW"]
## §8р.3 (the critic's review): each leak from its breakthrough, by its words' head.
const LEAK_FROM: Dictionary[String, int] = {
	"ДВОР · НОЧЬ · МАШИНА": 1, "ДЕНЬ 41": 1, "ДЫШИ РОВНО": 1,
	"ОБНАРУЖЕН ПОСТОРОННИЙ": 2, "ПУЛЬС 52": 2,
	"КАПЕЛЬНИЦА": 3, "ЕЩЁ ДЕРЖИТСЯ": 3, "ДАВЛЕНИЕ": 3, "ТЕМПЕРАТУРА": 3,
	"ДЕНЬ 112 · ВСЕ НА МЕСТЕ": 4, "АККУМУЛЯТОР 12 %": 4,
}
const LEAK_SHARE := 0.06
const COOLDOWN := 8.0
const MAX_SIGNS := 60
const FAST := 400.0
## The author's four notices (LED_NOTICE_1..4) as the table has them.
var AUTHORS: Array[String] = []
const TIER := {
	&"run/structure": 1.0, &"wave/spawn_telegraph": 0.0, &"creep/damage": 0.0, &"shooter/rivet_damage": 0.0,
	&"brute/damage": 0.0, &"player/max_hp": 400.0, &"psychosis/bonus_max": 0.0,
}


func _board_script() -> GDScript:
	return load(BOARD) as GDScript


## The words of key `key` as the table has them ("" when it has none).
static func _words(key: String) -> String:
	var said := ui_text(StringName(key))
	return "" if said == key else said


## LED_<pattern>_1, 2... as the table has them.
static func _numbered(head: String) -> Array[String]:
	var out: Array[String] = []
	for n in range(1, 100):
		var said := _words("%s_%d" % [head, n])
		if said.is_empty():
			break
		out.append(said)
	return out


static func _leak_from(text: String) -> int:
	for head: String in LEAK_FROM:
		if text.begins_with(head):
			return LEAK_FROM[head]
	return -1


## 1, 2, 3, 4, 5: the table - the sets, the reactions, the leaks; no [TODO]; the signs of DOTS;
## at most 60 signs; no «психоз».
func test_the_table_of_the_board_s_lines() -> bool:
	if not awaits_text(MARK, "rules 8r: the Housekeeper's voice"):
		return true
	var dots: Dictionary = _board_script().get_script_constant_map().get("DOTS", {})
	check(dots.size() > 40, "control: LedBoard.DOTS read: %d signs" % dots.size())
	var lines: Dictionary[String, Array] = {}
	AUTHORS.clear()
	for n in range(1, 5):
		AUTHORS.append(_words("LED_NOTICE_%d" % n))
	for set_name: String in SET_MIN:
		var own := _numbered("LED_%s" % set_name)
		if set_name == "T1":
			for n in range(1, 5):
				own.push_front(_words("LED_NOTICE_%d" % (5 - n)))
		lines["set " + set_name] = own
		check(own.size() >= int(SET_MIN[set_name]), "§8р.1 the set %s: %d+ lines: %d" % [set_name, SET_MIN[set_name], own.size()])
	for kind: String in REACTS:
		var own := _numbered("LED_REACT_%s" % kind)
		lines["reaction " + kind] = own
		check(not own.is_empty(), "§8р.2 the reaction %s has its lines" % kind)
	var leaks := _numbered("LED_LEAK")
	lines["leaks"] = leaks
	check(leaks.size() >= 8, "§8р.3 8+ leaks: %d" % leaks.size())
	for leak: String in leaks:
		check(_leak_from(leak) > 0, "§8р.3 the leak «%s» has its breakthrough in the rules' table" % leak)
	var run_line := _words("LED_INTRUDER_RUN")
	check(run_line.begins_with("ПОСТОРОННИЙ · ПОПЫТКА №"), "§8р.2 «ПОСТОРОННИЙ · ПОПЫТКА №N»: «%s»" % run_line)
	lines["intruder"] = [run_line.replace("%d", "12"), _words("LED_INTRUDER").replace("%d", "12")]
	var bad_signs: Array[String] = []
	var long: Array[String] = []
	var todo: Array[String] = []
	var psychosis: Array[String] = []
	for what: String in lines:
		for text: String in lines[what]:
			if text.contains("[TODO]") or text.is_empty():
				todo.append("%s «%s»" % [what, text])
			if text.length() > MAX_SIGNS:
				# §8р.1: the author's four «без изменений» - one of them is 61 (NOTE, told the lead).
				if what == "set T1" and AUTHORS.has(text):
					print("NOTE §8р.5 the author's notice «%s» is %d signs, over 60 - kept as it is (§8р.1)" % [text, text.length()])
				else:
					long.append("%s «%s» %d" % [what, text, text.length()])
			if text.to_upper().contains("ПСИХОЗ"):
				psychosis.append("%s «%s»" % [what, text])
			for i in text.length():
				var sign := text[i]
				if sign != " " and not dots.has(sign) and bad_signs.size() < 10:
					bad_signs.append("%s «%s»: «%s»" % [what, text, sign])
	check(todo.is_empty(), "§8р.6 no [TODO] or empty line: %s" % [todo])
	check(bad_signs.is_empty(), "§8р.4 the signs only of LedBoard.DOTS: %s" % [bad_signs])
	check(long.is_empty(), "§8р.5 at most 60 signs: %s" % [long])
	check(psychosis.is_empty(), "§8р.2 the word «психоз» never on a board: %s" % [psychosis])
	return true


## A board on its own (the room's kind), its line run FAST signs a second; its shown lines
## kept with their time (game seconds).
func _a_board(board_seed: int, breakthroughs: int) -> Node3D:
	var board: Node3D = _board_script().new()
	board.set(&"seed", board_seed)
	board.set(&"breakthroughs", breakthroughs)
	board.call(&"use_set", &"T1")
	board.set(&"chars_per_sec", FAST)
	add_node(board)
	return board


## 3: leaks by the breakthroughs - none at 0; at 1-4 each from its own breakthrough only, about
## 0.06 a breakthrough of the lines, each with the board's ripple.
func test_the_leaks_by_the_breakthroughs() -> bool:
	if not awaits_text(MARK, "rules 8r.3: the leaks"):
		return true
	var boards: Array[Node3D] = []
	var passed: Array[Array] = [[], [], [], [], []]
	for n in 5:
		var board := _a_board(2100 + n, n)
		board.connect(&"message_passed", func(text: String) -> void: (passed[n] as Array).append(text))
		boards.append(board)
	var unrippled: Array[String] = []
	var last: Array[String] = ["", "", "", "", ""]
	var frames_left := 60 * 150
	var fewest := 0
	while frames_left > 0 and fewest < 600:
		await frames(1)
		frames_left -= 1
		fewest = 1 << 30
		for n in 5:
			fewest = mini(fewest, (passed[n] as Array).size())
			var shown := String(boards[n].get(&"shown"))
			if shown == last[n]:
				continue
			last[n] = shown
			# A leak just come in: the board ripples with it.
			if _leak_from(shown) > 0 and (not bool(boards[n].get(&"leaking")) or not bool(boards[n].call(&"is_glitching"))):
				if unrippled.size() < 5:
					unrippled.append("%d «%s»" % [n, shown])
	var seen: Array[Array] = [[], [], [], [], []]
	var lines: Array[int] = [0, 0, 0, 0, 0]
	for n in 5:
		lines[n] = (passed[n] as Array).size()
		for text: String in passed[n]:
			if _leak_from(text) > 0:
				(seen[n] as Array).append(text)
	check(lines.min() >= 300, "control: the boards' lines run: %s" % [lines])
	check((seen[0] as Array).is_empty(), "§8р.3 no leak at breakthroughs 0: %s" % [seen[0]])
	for n in range(1, 5):
		var early: Array[String] = []
		for text: String in seen[n]:
			if _leak_from(text) > n and not early.has(text):
				early.append(text)
		check(early.is_empty(), "§8р.3 (the critic) at breakthrough %d no leak of a later one: %s" % [n, early])
		var share := float((seen[n] as Array).size()) / float(maxi(lines[n], 1))
		check(absf(share - LEAK_SHARE * n) <= 0.05,"§8р.3 at breakthrough %d about %.0f %% leaks: %.1f %% of %d" % [n, LEAK_SHARE * n * 100.0, share * 100.0, lines[n]])
	check(unrippled.is_empty(), "§8р.3 each leak with the board's ripple: %s" % [unrippled])
	return true


## 2: a reaction first in the board's queue (before what waits in it); the next not before
## 8 s after it; a newer one in the meantime takes the waiting one's place.
func test_a_reaction_first_then_8_s_a_newer_in_its_place() -> bool:
	if not awaits_text(MARK, "rules 8r.2: the reactions"):
		return true
	var board := _a_board(2110, 0)
	await frames(5)
	(board.get(&"queue") as Array).append("ОЧЕРЕДЬ")
	board.call(&"react", "РЕАКЦИЯ ОДИН")
	var shown_at: Dictionary[String, float] = {}
	var order: Array[String] = []
	var last := String(board.get(&"shown"))
	var t := 0.0
	var second_sent := false
	while t < COOLDOWN + 4.0:
		await frames(1)
		t += TICK
		var shown := String(board.get(&"shown"))
		if shown != last:
			last = shown
			order.append(shown)
			if not shown_at.has(shown):
				shown_at[shown] = t
		# Once the first is on: two more at once - the second takes the first's place.
		if not second_sent and shown_at.has("РЕАКЦИЯ ОДИН"):
			second_sent = true
			board.call(&"react", "РЕАКЦИЯ ДВА")
			board.call(&"react", "РЕАКЦИЯ ТРИ")
	check(not order.is_empty(), "control: the board's lines run: %s" % [order])
	var first_at := order.find("РЕАКЦИЯ ОДИН")
	var queued_at := order.find("ОЧЕРЕДЬ")
	check(first_at >= 0 and (queued_at < 0 or first_at < queued_at), "§8р.2 the reaction first, before what waits in the queue: %s" % [order.slice(0, 6)])
	check(not order.has("РЕАКЦИЯ ДВА"), "§8р.2 a newer reaction takes the waiting one's place: %s" % [order.slice(0, 12)])
	check(shown_at.has("РЕАКЦИЯ ТРИ"), "§8р.2 the newer reaction runs: %s" % [order.slice(0, 12)])
	if shown_at.has("РЕАКЦИЯ ОДИН") and shown_at.has("РЕАКЦИЯ ТРИ"):
		var gap := shown_at["РЕАКЦИЯ ТРИ"] - shown_at["РЕАКЦИЯ ОДИН"]
		check(gap >= COOLDOWN - TICK, "§8р.2 one reaction a board each 8 s: %.2f s" % gap)
		check(gap <= COOLDOWN + 1.0, "§8р.2 and then at once (the line it waited behind passed): %.2f s" % gap)
	return true


## The room's boards.
func _boards() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node in tree.get_nodes_in_group(&"led_boards"):
		if node is Node3D and arena.is_ancestor_of(node):
			out.append(node)
	return out


## 2: each event's reaction first on every board of the room (led/reactions 1): a room
## cleared unhurt, an elite down, psychosis over 40 and over 70 the first time in the run
## (not again), the hero to 25 %, three things broken.
func test_each_event_its_reaction_on_every_board() -> bool:
	if not awaits_text(MARK, "rules 8r.2: the house's reactions"):
		return true
	var knobs := TIER.duplicate()
	knobs[&"led/reactions"] = 1.0
	await start_main(21601, knobs)
	no_hit_stop()
	var with_boards := await _to_a_room_with_boards()
	check(with_boards, "control: a room with boards")
	if not with_boards:
		await finish()
		return true
	player.health.invulnerable = true
	# CLEAN: the room cleared, the hero unhurt.
	await clear_room(60.0)
	await physics_frames(3)
	_waiting("CLEAN")
	# ELITE: an elite down.
	var elite := spawn(&"creep", player.global_position + Vector3(3.0, 0.0, 0.0), false, true)
	await physics_frames(3)
	kill(elite)
	await physics_frames(3)
	_waiting("ELITE")
	# UNSTABLE, CRITICAL: psychosis over 40, over 70.
	drum.call(&"set_psychosis_total", 45.0)
	await physics_frames(3)
	_waiting("UNSTABLE")
	drum.call(&"set_psychosis_total", 75.0)
	await physics_frames(3)
	_waiting("CRITICAL")
	# Down and over 40 again: not again in the run.
	drum.call(&"set_psychosis_total", 20.0)
	await physics_frames(3)
	drum.call(&"set_psychosis_total", 45.0)
	await physics_frames(3)
	var voice: Object = director.call(&"house_voice") if director.has_method(&"house_voice") else null
	if voice != null:
		var said: Array = voice.get(&"said")
		check_eq(said.count(&"UNSTABLE"), 1, "§8р.2 psychosis over 40 the first time in the run only: %s" % [said])
	# LOW: the hero down to 25 %.
	player.health.invulnerable = false
	player.set_casing(0)
	player.health.apply_hit(HitInfo.make(player.health.hp - player.health.max_hp * 0.2, HitInfo.KIND_AREA))
	await physics_frames(3)
	_waiting("LOW")
	# DAMAGE: the third thing broken in the room (the game's event of a break).
	for i in 3:
		Events.thing_broken.emit(arena, &"small", &"test")
		await physics_frames(1)
	await physics_frames(2)
	_waiting("DAMAGE")
	await finish()
	return true


## On through the tier's rooms (each cleared) till one with boards: true when in it.
func _to_a_room_with_boards() -> bool:
	for room in 6:
		await physics_frames(3)
		if not _boards().is_empty():
			return true
		await clear_room(60.0)
		await physics_frames(5)
		var kind := &""
		for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_VENT]:
			if door_of(k) != null:
				kind = k
				break
		if kind == &"" or not await walk_through(kind):
			return false
	return not _boards().is_empty()


## Every board of the room has a reaction of `kind` waiting or on now.
func _waiting(kind: String) -> void:
	var texts := _numbered("LED_REACT_%s" % kind)
	var off: Array[String] = []
	for board in _boards():
		var waiting := String(board.call(&"reaction_waiting"))
		var shown := String(board.get(&"shown"))
		if not texts.has(waiting) and not texts.has(shown):
			off.append("%s: waits «%s», shows «%s»" % [board.name, waiting, shown])
	check(off.is_empty(), "§8р.2 %s: its reaction first on every board of the room: %s" % [kind, off])


## 1: the boards take their place's set - tier 1's rooms T1, the Trio's room BOSS1, tier 2's
## rooms T2, its boss's room BOSS2, the menu MENU.
func test_the_boards_take_their_place_s_set() -> bool:
	if not awaits_text(MARK, "rules 8r.1: the sets by place"):
		return true
	MetaStore.reach_tier(2)
	var places := [
		["T1", {}],
		["BOSS1", {&"run/start_at_boss": 1.0}],
		["T2", {&"run/tiers": 2.0, &"run/start_tier": 2.0}],
		["BOSS2", {&"run/tiers": 2.0, &"run/start_tier": 2.0, &"run/start_at_boss": 1.0}],
	]
	for place: Array in places:
		var knobs := TIER.duplicate()
		knobs.merge(place[1], true)
		await start_main(21610, knobs)
		await physics_frames(5)
		if place[0] == "T1":
			check(await _to_a_room_with_boards(), "control: a room of tier 1 with boards")
		if place[0] == "T2":
			# From the stairs up by E (the stairs' own set: STAIRS).
			_set_of_boards("STAIRS", true)
			check(await _up_the_stairs(), "control: up the stairs to tier 2's room 1")
		_set_of_boards(String(place[0]), false)
		await finish()
	var boot: Dictionary = (load("res://boot.gd") as GDScript).get_script_constant_map()
	check_eq(String(boot.get("BOARD_SET", "")), "MENU", "§8р.1 the menu's board the MENU set")
	return true


func _set_of_boards(set_name: String, may_be_none: bool) -> void:
	var boards := _boards()
	if boards.is_empty():
		if not may_be_none:
			print("NOTE §8р.1 %s: no board in this room" % set_name)
		return
	var texts: Array = _board_script().call(&"set_text", StringName(set_name))
	check(not texts.is_empty(), "control: the set %s has lines" % set_name)
	for board in boards:
		var notices: Array = board.get(&"notices")
		check(JSON.stringify(notices) == JSON.stringify(texts), "§8р.1 %s's board takes the set %s: %s" % [board.name, set_name, notices.slice(0, 2)])


## E at the stairs' way up (BasementExit, as the shelter's door): true in tier 2's room 1.
func _up_the_stairs() -> bool:
	var exit: Node3D = director.call(&"basement_exit")
	if exit == null:
		return false
	var nearest: Door = null
	for door in arena.get_doors():
		if nearest == null or door.global_position.distance_to(exit.global_position) < nearest.global_position.distance_to(exit.global_position):
			nearest = door
	var stand := exit.global_position
	if nearest != null:
		stand = nearest.get_entry_point() + nearest.global_basis.z * 0.8
	place_player(Vector3(stand.x, 0.0, stand.z))
	await physics_frames(3)
	await tap(&"interact")
	var until := clock.now + 3.0
	while int(director.run.room) == 0 and clock.now < until:
		await physics_frames(1)
	await physics_frames(3)
	return int(director.run.room) == 1
