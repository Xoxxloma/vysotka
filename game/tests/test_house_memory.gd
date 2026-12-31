## Rules §8ц, §8ц.7: the house remembers its last house/window runs (paths by tier, the chosen modules' shots); a path
## at 60 %+ of its tier's choices is shut «НА ПРОФИЛАКТИКЕ» at its first fork, a module at 40 %+ answered; no more than
## house/max_answers, none without data or with the house off; the summary over room 1, the record has them.
extends TestCase

const SOURCE := &"test_house_memory"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const MAIN_SCENE := preload("res://main.tscn")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const Contracts := preload("res://tests/stubs/contracts.gd")

var _scene: Node


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Tuning.remove_modifiers(SOURCE)
	HouseMemory.wipe()
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _run(paths: Dictionary, shots: Dictionary) -> Dictionary:
	return {"paths": paths, "shots": shots}


func test_the_window_keeps_the_last_runs_and_f1_wipes_it() -> bool:
	_knob(&"house/enabled", 1.0)
	HouseMemory.wipe()
	for index in 5:
		HouseMemory.keep_run(_run({"1": {"vent": index}}, {}))
	var all := HouseMemory.runs()
	check_eq(all.size(), 3, "§8ц.1 the window: the last 3")
	check_eq(int(((all[0]["paths"] as Dictionary)["1"] as Dictionary)["vent"]), 2, "the oldest dropped")
	HouseMemory.keep_boss(TierDef.boss_def(TierDef.BRIGADE).house_key, "ring")
	HouseMemory.wipe()
	check(HouseMemory.runs().is_empty() and HouseMemory.boss_flag(TierDef.boss_def(TierDef.BRIGADE).house_key) == "", "§8ц.5 F1: wiped")
	return true


func test_a_path_answered_at_60_percent_of_its_tier_s_choices() -> bool:
	_knob(&"house/enabled", 1.0)
	HouseMemory.wipe()
	check_eq(HouseMemory.path_answer(1), &"", "§8ц.6 no data: none")
	HouseMemory.keep_run(_run({"1": {"vent": 1}}, {}))
	check_eq(HouseMemory.path_answer(1), &"", "one choice: none (2 at least)")
	HouseMemory.keep_run(_run({"1": {"vent": 2, "stairs": 1}}, {}))
	check_eq(HouseMemory.path_answer(1), &"vent", "§8ц.7 3 of 4: the vent")
	HouseMemory.keep_run(_run({"1": {"stairs": 3}}, {}))
	check_eq(HouseMemory.path_answer(1), &"", "§8ц.7 3 of 7: the habit changed, none")
	check_eq(HouseMemory.path_answer(2), &"", "tier 2's apart")
	HouseMemory.keep_run(_run({"2": {"flats": 2}}, {}))
	check_eq(HouseMemory.path_answer(2), &"flats", "tier 2's own")
	check_eq(HouseMemory.path_line(&"flats", 2), &"HOUSE_PATH_T2_STORE", "its line by tier 2's name")
	check_eq(HouseMemory.closed_sign(&"vent", 1), Strings.of(&"HOUSE_DOOR_VENT"), "§8ц.8 the door's sign, short")
	check_eq(HouseMemory.closed_sign(&"flats", 2), Strings.of(&"HOUSE_DOOR_T2_STORE"), "tier 2's by its name")
	return true


func test_a_module_answered_at_40_percent_and_10_never_the_impulse() -> bool:
	_knob(&"house/enabled", 1.0)
	HouseMemory.wipe()
	HouseMemory.keep_run(_run({}, {"wave": 100, "chain": 9}))
	check_eq(HouseMemory.module_answer(), &"", "§8ц.6 «Импульс» never counts; 9: under 10")
	HouseMemory.keep_run(_run({}, {"chain": 2, "stun": 10}))
	check_eq(HouseMemory.module_answer(), &"chain", "§8ц.7 chain 11 of 21: 52 %")
	HouseMemory.keep_run(_run({}, {"stun": 20}))
	check_eq(HouseMemory.module_answer(), &"stun", "the habit changed: stun 30 of 41")
	return true


func test_the_answers_in_order_no_more_than_the_cap_none_with_the_house_off() -> bool:
	_knob(&"house/enabled", 1.0)
	HouseMemory.wipe()
	check(HouseMemory.answers(2, TierDef.boss_within(HouseMemory.last_boss(), 2)).is_empty(), "§8ц.6 no data: no answers")
	HouseMemory.keep_run(_run({"1": {"vent": 2}, "2": {"stairs": 2}}, {"chain": 20}))
	var answers := HouseMemory.answers(2, TierDef.boss_within(HouseMemory.last_boss(), 2))
	var kinds: Array = answers.map(func(answer: Dictionary) -> StringName: return answer["kind"])
	check(kinds.has(HouseMemory.PATH), "the paths answered: %s" % [kinds])
	check(answers.size() <= 3, "§8ц.2 no more than 3")
	_knob(&"house/max_answers", 1.0)
	check_eq(HouseMemory.answers(2, TierDef.boss_within(HouseMemory.last_boss(), 2)).size(), 1, "house/max_answers 1")
	check_eq(int(HouseMemory.answers(2, TierDef.boss_within(HouseMemory.last_boss(), 2))[0].get("tier", 0)), 1, "§8ц.2 the order: tier 1's path first")
	_knob(&"house/enabled", 0.0)
	check(HouseMemory.answers(2, TierDef.boss_within(HouseMemory.last_boss(), 2)).is_empty(), "§8ц.5 house/enabled 0: none")
	return true


func test_the_run_counts_its_paths_and_shots() -> bool:
	_knob(&"house/enabled", 1.0)
	HouseMemory.wipe()
	var house := HouseMemory.new()
	add_node(house)
	house.begin_run()
	house.tier_now = 1
	Events.path_chosen.emit(&"vent")
	house.tier_now = 2
	Events.path_chosen.emit(&"flats")
	Events.drum_fired.emit(Contracts.shot({"module": &"chain", "outcome": Drum.OUT_MODULE}))
	Events.drum_fired.emit(Contracts.shot({"module": &"wave", "outcome": Drum.OUT_MODULE}))
	house.end_run()
	var last: Dictionary = HouseMemory.runs()[-1]
	check_eq(int(((last["paths"] as Dictionary)["1"] as Dictionary)["vent"]), 1, "§8ц.1 tier 1's choice")
	check_eq(int(((last["paths"] as Dictionary)["2"] as Dictionary)["flats"]), 1, "tier 2's")
	check_eq(int((last["shots"] as Dictionary).get("chain", 0)), 1, "a chosen module's shot")
	check(not (last["shots"] as Dictionary).has("wave"), "§8ц.6 «Импульс» not counted")
	return true


func test_the_favourite_path_shut_at_the_first_fork_it_is_offered_at() -> bool:
	_knob(&"house/enabled", 1.0)
	_knob(&"run/tiers", 1.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"wave/clear_beat", 0.0)
	HouseMemory.wipe()
	var arena := Arena.new()
	add_node(arena)
	var player := HeroStub.new()
	add_node(player)
	var waves := WaveDirector.new()
	add_node(waves)
	var director := RunDirector.new()
	add_node(director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", Roles.JUMPER, Roles.KAMIKAZE]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	director.setup(arena, player, waves, scenes)
	# Find the path the first fork offers on this seed and make it the favourite.
	var seed := 2801
	director.begin(seed)
	await physics_frames(3)
	var fork := 0
	for index in director.plan().size():
		if fork == 0 and director.plan().rooms[index]["fork_after"]:
			fork = index + 1
	check(fork > 0, "control: a fork")
	director.run.room = fork
	director.start_room()
	await physics_frames(2)
	for step in 600:
		if director.state != RunDirector.State.FIGHT:
			break
		for enemy in waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(9999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)
	RunSteps.answer_finds(director)
	var offered: Array[StringName] = []
	for door in arena.get_doors():
		if door.is_open() and door.is_path():
			offered.append(door.kind)
	check(offered.size() >= 2, "control: the fork's paths: %s" % [offered])
	if offered.is_empty():
		return true
	var favourite := offered[0]
	HouseMemory.keep_run(_run({"1": {String(favourite): 3}}, {}))
	director.begin(seed)
	check_eq(director.run.house_answers.size(), 1, "§8ц.7 the path answered")
	check_eq(director.house_lines(), [Strings.of(HouseMemory.path_line(favourite, 1))] as Array[String], "§8ц.4 its line")
	director.run.room = fork
	director.start_room()
	await physics_frames(2)
	for step in 600:
		if director.state != RunDirector.State.FIGHT:
			break
		for enemy in waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(9999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)
	RunSteps.answer_finds(director)
	var shut := 0
	var open_paths: Array[StringName] = []
	for door in arena.get_doors():
		if door.kind == favourite and door.is_locked():
			shut += 1
			check(not door.is_open(), "§8ц.7 its door shut")
			check_eq(door.get_label(), Strings.of(&"HOUSE_DOOR_" + String(favourite).to_upper()), "§8ц.8 «ЛЕСТНИЦА: НА ПРОФИЛАКТИКЕ», short")
		elif door.is_path() and door.is_open():
			open_paths.append(door.kind)
	check(not open_paths.has(favourite), "§8ц.7 the favourite not open: %s" % [open_paths])
	check(open_paths.size() >= 2, "§8ц.8 the choice stays - two ways open: %s" % [open_paths])
	if offered.size() == 2:
		check_eq(shut, 0, "§8ц.8 a fork of two: no door shut, both the other paths")
	else:
		check_eq(shut, 1, "§8ц.7 a fork of three: the favourite's door shut")
	var line := Strings.of(HouseMemory.path_line(favourite, 1))
	var boards := arena.find_children("*", "LedBoard", true, false)
	for board in boards:
		check((board as LedBoard).queue.has(line) or (board as LedBoard).shown == line, "§8ц.8 «… ЗАКРЫТА НА ПРОФИЛАКТИКУ» on the room's board")
	check(director.run.house_closed.has(1), "once a tier")
	return true


func test_a_fork_of_two_gives_both_doors_to_the_other_paths() -> bool:
	_knob(&"house/enabled", 1.0)
	_knob(&"run/tiers", 1.0)
	var arena := Arena.new()
	add_node(arena)
	var player := HeroStub.new()
	add_node(player)
	var waves := WaveDirector.new()
	add_node(waves)
	var director := RunDirector.new()
	add_node(director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", Roles.JUMPER, Roles.KAMIKAZE]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	director.setup(arena, player, waves, scenes)
	director.begin(2803)
	await physics_frames(2)
	for favourite: StringName in Tiers.PATHS:
		var paths := director.fork_paths(2, favourite)
		if director.fork_paths(3).size() == 3:
			check(not paths.has(favourite) and paths.size() == 2, "§8ц.8 a fork of two without %s: %s" % [favourite, paths])
		check(director.fork_paths(3, favourite).has(favourite) or director.fork_paths(3).size() < 3, "a fork of three keeps it (its door shut)")
	return true


func test_the_summary_over_room_1_and_first_on_its_boards() -> bool:
	_knob(&"house/enabled", 1.0)
	_knob(&"run/tiers", 1.0)
	# §8ц.8 a run without the shelter (its door's summary: test_the_summary_at_the_shelter_s_door).
	_knob(&"run/basement", 0.0)
	HouseMemory.wipe()
	HouseMemory.keep_run(_run({"1": {"vent": 3}}, {}))
	(load("res://main.gd") as GDScript).set(&"pending_seed", 2802)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	var overlay: RunOverlay = _scene.get(&"overlay")
	var line := Strings.of(&"HOUSE_PATH_VENT")
	# §8ц.8: its own plate (no shelter here: over room 1 for 6 s), no caption.
	check_eq(overlay.hud.house_text(), line, "§8ц.8 the summary on its plate over room 1")
	check(overlay.hud.shot_caption.shown_kind() != &"house", "no shot caption of it")
	var plate := overlay.hud.house_plate()
	check(plate.position.y >= 40.0 and plate.position.y < 140.0, "§8ц.8 at the top under the room's line: %.0f" % plate.position.y)
	Events.caption_requested_for.emit("ИМПУЛЬС", &"module", 1.0)
	await physics_frames(2)
	check_eq(overlay.hud.house_text(), line, "§8ц.8 a shot's caption never puts it out")
	await seconds(6.5)
	check_eq(overlay.hud.house_text(), "", "§8ц.4 gone after 6 s")
	var boards := (_scene.get(&"arena") as Arena).find_children("*", "LedBoard", true, false)
	for board in boards:
		var queue := (board as LedBoard).queue
		check((not queue.is_empty() and queue[0] == line) or (board as LedBoard).shown == line, "§8ц.4 first on the room's board")
	var log: RunLog = _scene.get(&"run_log")
	check_eq((log.snapshot().get("header", {}) as Dictionary).get("house", []), ["path:vent"], "§8ц.5 the record: the answers")
	return true


func test_the_summary_at_the_shelter_s_door() -> bool:
	_knob(&"house/enabled", 1.0)
	_knob(&"run/tiers", 1.0)
	_knob(&"run/basement", 1.0)
	HouseMemory.wipe()
	HouseMemory.keep_run(_run({"1": {"vent": 3}}, {}))
	(load("res://main.gd") as GDScript).set(&"pending_seed", 2804)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	var director: RunDirector = _scene.get(&"director")
	var overlay: RunOverlay = _scene.get(&"overlay")
	check_eq(director.state, RunDirector.State.BASEMENT, "control: the shelter")
	# §8н.7, §8як.10: a new game's intro comic over the shelter first - skipped as the player skips it.
	await RunSteps.past_the_intro(director)
	check_eq(overlay.hud.house_text(), "", "away from the door: no plate")
	var way := director.basement_talk().exit() if director.basement_talk() != null else null
	if way == null:
		check(false, "control: the shelter's way out")
		return true
	var player: Player = _scene.get(&"player")
	var start := player.global_position
	player.teleport(way.exit_from())
	await physics_frames(4)
	check(director.basement_talk().is_exit_hinted(), "control: «E — выйти» lit")
	check_eq(overlay.hud.house_text(), Strings.of(&"HOUSE_PATH_VENT"), "§8ц.8 the summary at the shelter's door")
	var plate := overlay.hud.house_plate()
	var height := overlay.hud.get_viewport_rect().size.y
	check(plate.position.y > height * 0.5, "§8ц.8 in the shelter below the middle (not on the door): %.0f of %.0f" % [plate.position.y, height])
	player.teleport(start)
	await physics_frames(4)
	check(not director.basement_talk().is_exit_hinted(), "control: away from the door")
	check_eq(overlay.hud.house_text(), Strings.of(&"HOUSE_PATH_VENT"), "§8ц.8 once lit it holds")
	await seconds(6.5)
	check_eq(overlay.hud.house_text(), "", "§8ц.8 gone HOUSE_SUMMARY_SEC after the door")
	return true

