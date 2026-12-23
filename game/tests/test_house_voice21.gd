## Rules §8р: the Housekeeper's voice - the notices by place, the boards' lines of DOTS' signs, no
## [TODO]; a reaction first in a board's queue, one each led/react_cooldown, a
## newer one replacing the waiting one; the house's reactions, the leaks, the set by place.
extends TestCase

const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const Contracts := preload("res://tests/stubs/contracts.gd")
const SOURCE := &"test_house_voice21"
const MAX_SIGNS := 60
const HeroStub := preload("res://tests/stubs/hero_stub.gd")

var _director: RunDirector
var _arena: Arena
var _player: HeroStub


## The house's reactions off unless a test turns them on (led/reactions 0): test_reactions_0 checks the silence.
func pinned() -> Dictionary:
	return {&"led/reactions": 0.0}


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	tree.paused = false


func _board(board_seed: int = 5) -> LedBoard:
	var board := LedBoard.new()
	board.seed = board_seed
	board.breakthroughs = 0
	add_node(board)
	# Still: no message passes by itself (the tests call _next()).
	board.chars_per_sec = 0.0
	return board


func _next(board: LedBoard) -> String:
	board.call(&"_next")
	return board.shown


## The boards' sets: the house's, the menu's, every level's own (TierDef.board_*; the roof's too).
static func _sets() -> Array[StringName]:
	var out: Array[StringName] = [LedBoard.T1, LedBoard.MENU]
	var levels: Array[TierDef] = [TierDef.from_row(0, true, TierDef.ROOF)]
	for at in range(1, Tiers.MOST + 1):
		levels.append(Tiers.def(at))
	for def in levels:
		for set_name: StringName in [def.board_stairs, def.boss.board, def.board_rooms]:
			if set_name != &"" and not out.has(set_name):
				out.append(set_name)
	return out


## Every text of the boards' sets, reactions, leaks and the intruder's.
static func _all_lines() -> Dictionary:
	var out := {}
	for set_name in _sets():
		for key in LedBoard.set_keys(set_name):
			out[key] = Strings.of(key)
	for kind in LedBoard.REACTS:
		for key in LedBoard.react_keys(kind):
			out[key] = Strings.of(key)
	for key: StringName in LedBoard.LEAKS:
		out[key] = Strings.of(key)
	out[LedBoard.INTRUDER_RUN] = Strings.of(LedBoard.INTRUDER_RUN) % 41
	out[LedBoard.INTRUDER] = Strings.of(LedBoard.INTRUDER) % [2, 12]
	return out


# --- the texts -------------------------------------------------------------------

func test_the_sets_their_sizes_t1_with_the_authors_four() -> bool:
	var at_least := {LedBoard.T1: 12, &"T2": 12, &"STAIRS": 3, &"BOSS1": 3, &"BOSS2": 3, LedBoard.MENU: 5}
	for set_name: StringName in at_least:
		check(LedBoard.set_keys(set_name).size() >= int(at_least[set_name]), "§8р.1 %s: %d+ lines (%d)" % [set_name, at_least[set_name], LedBoard.set_keys(set_name).size()])
	var t1 := LedBoard.set_keys(LedBoard.T1)
	check_eq(t1.slice(0, LedBoard.NOTICES.size()), LedBoard.NOTICES, "§8р.1 the author's LED_NOTICE_1-4 in T1 as they are")
	check(t1.has(&"LED_T1_12"), "and scriptwriter's T1")
	check_eq(LedBoard.set_keys(LedBoard.MENU)[0], &"LED_MENU_1", "the menu's first")
	for kind in LedBoard.REACTS:
		check(LedBoard.react_keys(kind).size() >= 1, "§8р.2 %s has its lines" % kind)
	return true


func test_every_board_line_of_dots_60_at_most_no_todo() -> bool:
	var lines := _all_lines()
	check(lines.size() > 70, "control: %d lines" % lines.size())
	for key: StringName in lines:
		var text: String = lines[key]
		check(text != String(key) and not text.contains("[TODO]"), "§8р.6 %s in the table" % key)
		# The four fixed notices as they are (§8р.1; LED_NOTICE_1 has 61).
		if not LedBoard.NOTICES.has(key):
			check(text.length() <= MAX_SIGNS, "§8р.5 %s: %d signs" % [key, text.length()])
		for index in text.length():
			var sign := text.substr(index, 1)
			if not LedBoard.DOTS.has(sign):
				failures.append("§8р.4 %s: «%s» not of DOTS in «%s»" % [key, sign, text])
				break
		check(not text.to_upper().contains("ПСИХОЗ"), "§8р.2 never the word on a board: %s" % key)
	return true


func test_the_leaks_each_with_its_breakthrough() -> bool:
	for n in range(1, 12):
		check(LedBoard.LEAKS.has(StringName("LED_LEAK_%d" % n)), "§8р.3 LED_LEAK_%d has its breakthrough" % n)
	var by_text := {}
	for key: StringName in LedBoard.LEAKS:
		by_text[Strings.of(key)] = LedBoard.LEAKS[key]
	# The leaks' order: the scene the line gives away comes first.
	for pair: Array in [["ДВОР · НОЧЬ · МАШИНА", 1], ["ДЕНЬ 41", 1], ["ДЫШИ РОВНО", 1], ["ОБНАРУЖЕН ПОСТОРОННИЙ", 2], ["ПУЛЬС 52", 2], ["ЕЩЁ ДЕРЖИТСЯ", 3], ["ДЕНЬ 112 · ВСЕ НА МЕСТЕ", 4], ["АККУМУЛЯТОР 12 %", 4]]:
		check_eq(by_text.get(pair[0], -1), pair[1], "§8р.3 «%s» from breakthrough %d" % pair)
	check_eq(LedBoard.leaks_at(0).size(), 0, "none at 0")
	check_eq(LedBoard.leaks_at(4).size(), 11, "all at 4")
	return true


# --- a board ---------------------------------------------------------------------

func test_a_reaction_first_then_a_pause_a_newer_one_in_its_place() -> bool:
	var board := _board()
	board.use_set(LedBoard.T1)
	check_eq(board.notice_set, LedBoard.T1, "control: its set")
	board.intruder(1, 2)
	board.react("ПЕРВАЯ")
	check_eq(_next(board), "ПЕРВАЯ", "§8р.2 the reaction first, before the intruder's")
	check(_next(board).begins_with("ЗАФИКСИРОВАН"), "then the queue")
	board.react("ВТОРАЯ")
	board.react("ТРЕТЬЯ")
	check_eq(board.reaction_waiting(), "ТРЕТЬЯ", "§8р.2 a newer one takes the waiting one's place, not behind it")
	var cooldown := LedBoard.tuned(&"led/react_cooldown")
	check_eq(cooldown, 8.0, "§8р.2 led/react_cooldown 8 s")
	board.call(&"_process", cooldown - 0.2)
	check(_next(board) != "ТРЕТЬЯ", "§8р.2 not before %.0f s after the last" % cooldown)
	board.call(&"_process", 0.3)
	check_eq(_next(board), "ТРЕТЬЯ", "after them: it runs")
	check(board.set_text(LedBoard.T1).has(_next(board)), "then the notices of its set")
	return true


func test_no_leak_at_0_some_at_4_by_the_seed_with_a_glitch() -> bool:
	var none := _board(11)
	none.use_set(LedBoard.T1)
	var leaked := 0
	for i in 300:
		_next(none)
		leaked += 1 if none.leaking else 0
	check_eq(leaked, 0, "§8р.3 no leak at 0 breakthroughs")
	var counts: Array[int] = []
	var texts: Array[String] = []
	for take in 2:
		var board := _board(11)
		board.breakthroughs = 4
		board.use_set(LedBoard.T1)
		var count := 0
		var sequence := ""
		for i in 300:
			var shown := _next(board)
			if board.leaking:
				count += 1
				sequence += shown + "|"
				check(LedBoard.leaks_at(4).map(func(key: StringName) -> String: return Strings.of(key)).has(shown), "a leak's words: %s" % shown)
				check(float(board.get(&"_hero_glitch")) > 0.0, "§8р.3 the board glitching as a leak comes")
		counts.append(count)
		texts.append(sequence)
	check(counts[0] > 300 * 0.12 and counts[0] < 300 * 0.36, "§8р.3 at 4: about 24 %% of the notices (%d of 300)" % counts[0])
	check_eq(texts[1], texts[0], "the same by the same seed")
	var early := _board(13)
	early.breakthroughs = 1
	for i in 400:
		var shown := _next(early)
		if early.leaking:
			check(["ДВОР · НОЧЬ · МАШИНА", "ДЕНЬ 41", "ДЫШИ РОВНО"].has(shown), "§8р.3 at 1 only breakthrough 1's: %s" % shown)
	return true


# --- the house's reactions and the places ----------------------------------------

func _build() -> void:
	for key: StringName in TierPlan.TUNING:
		Tuning.set_value(key, TierPlan.TUNING[key])
	Tuning.add_modifier(SOURCE, &"meta/shop", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	_arena = Arena.new()
	add_node(_arena)
	_player = HeroStub.new()
	add_node(_player)
	var waves := WaveDirector.new()
	add_node(waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {
		&"creep": StubEnemy.make_scene(&"creep", "Крип"),
		&"brute": StubEnemy.make_scene(&"brute", "Громила"),
		&"support": StubEnemy.make_scene(&"support", "Поддержка"),
		&"shooter": StubEnemy.make_scene(&"shooter", "Стрелок"),
		RunDirector.BOSS: StubEnemy.make_scene(RunDirector.BOSS, "Трёхликая"),
	}
	_director.setup(_arena, _player, waves, scenes)
	_director.begin(5150)
	await RunSteps.out_of_basement(_director)


func test_the_house_answers_each_event_first_on_the_room_s_boards() -> bool:
	Tuning.set_value(&"led/reactions", 1.0)
	await _build()
	await physics_frames(3)
	var voice := _director.house_voice()
	check(voice != null, "§8р.2 the director's voice")
	if voice == null:
		return true
	var board := LedBoard.new()
	board.breakthroughs = 0
	_arena.add_child(board)
	var other := _board()
	voice.said.clear()
	for i in 2:
		Events.thing_broken.emit(null, &"crate", &"punch")
	check(voice.said.is_empty(), "two broken: nothing yet")
	Events.thing_broken.emit(null, &"crate", &"punch")
	check_eq(voice.said, [HouseVoice.DAMAGE] as Array[StringName], "§8р.2 the 3rd thing broken: «порча общего имущества»")
	check(LedBoard.react_keys(&"DAMAGE").map(func(key: StringName) -> String: return Strings.of(key)).has(board.reaction_waiting()), "first on the room's board: %s" % board.reaction_waiting())
	check(other.reaction_waiting().is_empty(), "not on a board out of the room")
	var stub: Node3D = StubEnemy.make_scene(&"brute", "Громила").instantiate()
	add_node(stub)
	stub.set(&"is_elite", true)
	Events.enemy_died.emit(stub, HitInfo.make(1.0, HitInfo.KIND_MELEE))
	check_eq(voice.said.back(), HouseVoice.ELITE, "§8р.2 an elite down: «передовик выбыл»")
	Events.psychosis_changed.emit(45.0, 0.0, 45.0)
	Events.psychosis_changed.emit(55.0, 0.0, 55.0)
	Events.psychosis_changed.emit(75.0, 0.0, 75.0)
	Events.psychosis_changed.emit(30.0, 0.0, 30.0)
	Events.psychosis_changed.emit(80.0, 0.0, 80.0)
	check_eq(voice.said.slice(2), [HouseVoice.UNSTABLE, HouseVoice.CRITICAL] as Array[StringName], "§8р.2 over 40 and over 70 the first time in the run only")
	voice.said.clear()
	Events.room_cleared.emit()
	check_eq(voice.said, [HouseVoice.CLEAN] as Array[StringName], "§8р.2 a room cleared, the hero not hurt: CLEAN")
	_director.room_started.emit(Contracts.room())
	_player.health.apply_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE))
	Events.room_cleared.emit()
	check_eq(voice.said, [HouseVoice.CLEAN] as Array[StringName], "hurt in the room: none")
	_player.health.apply_hit(HitInfo.make(70.0, HitInfo.KIND_MELEE))
	check_eq(voice.said.back(), HouseVoice.LOW, "§8р.2 down to 25 %%: LOW (%.0f hp)" % _player.health.hp)
	return true


func test_reactions_0_the_house_silent() -> bool:
	check_eq(LedBoard.tuned(&"led/reactions"), 0.0, "control: pinned() keeps led/reactions 0")
	await _build()
	await physics_frames(3)
	var board := LedBoard.new()
	_arena.add_child(board)
	for i in 3:
		Events.thing_broken.emit(null, &"crate", &"punch")
	Events.room_cleared.emit()
	check(board.reaction_waiting().is_empty() and _director.house_voice().said.is_empty(), "no reaction")
	return true


func test_the_place_s_set_and_the_attempt_in_room_1() -> bool:
	await _build()
	await physics_frames(3)
	var board := LedBoard.new()
	_arena.add_child(board)
	var run := _director.run
	check(_director.plan() != null and run.room == 1, "control: tier 1, room 1")
	_director.services.doors.announce_intruder()
	check_eq(board.notice_set, LedBoard.T1, "§8р.1 tier 1's rooms: T1")
	check_eq(board.queue[0] if not board.queue.is_empty() else "", Strings.of(LedBoard.INTRUDER_RUN) % (MetaStore.story_returns() + 1), "§8р.2 room 1: the attempt")
	run.room = 2
	board.queue.clear()
	_director.services.doors.announce_intruder()
	check(not board.queue.is_empty() and board.queue[0] == Strings.of(LedBoard.INTRUDER) % [1, 2], "the other rooms: as before")
	run.room = _director.plan().size()
	check_eq(_director.plan().type_of(run.room), Tiers.BOSS, "control: the last room the boss's")
	check_eq(_director.board_set(), &"BOSS1", "§8р.1 the Trio's room: BOSS1")
	run.level = 2
	check_eq(_director.board_set(), &"BOSS2", "tier 2's boss: BOSS2")
	run.room = 0
	check_eq(_director.board_set(), &"STAIRS", "§8р.1 the stairs: STAIRS")
	run.room = 2
	check_eq(_director.board_set(), &"T2", "§8р.1 tier 2's rooms: T2")
	return true
