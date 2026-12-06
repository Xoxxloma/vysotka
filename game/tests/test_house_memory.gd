## Rules §8ц with the critic's §8ц.7 (task 21, idea 8, slice A; the author's task
## 9): the house remembers. Its window - the last house/window runs' counters
## (the forks' paths by tier, the chosen modules' shots, never «Импульс»), the
## last fights' flags; wiped by F1. A path at 60 %+ of its tier's choices (2 at
## least) answered: shut «НА ПРОФИЛАКТИКЕ» at the first fork it is offered at;
## a module at 40 %+ of the shots and 10. No more than house/max_answers, none
## without data or with the house off; the summary over room 1 and first on its
## boards; the record has them.
extends TestCase

const SOURCE := &"test_house_memory"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const MAIN_SCENE := preload("res://main.tscn")

var _scene: Node


class PlayerStub:
	extends CharacterBody3D

	var control_enabled: bool = true
	var health: Health

	func _init() -> void:
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100.0
		add_child(health)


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
	HouseMemory.keep_trio("cook")
	HouseMemory.wipe()
	check(HouseMemory.runs().is_empty() and HouseMemory.trio_head() == "", "§8ц.5 F1: wiped")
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
	check_eq(HouseMemory.closed_sign(&"vent", 1), Strings.of(&"HOUSE_PATH_VENT").split(" · ")[0], "the door's sign")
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
	check(HouseMemory.answers(2, true).is_empty(), "§8ц.6 no data: no answers")
	HouseMemory.keep_run(_run({"1": {"vent": 2}, "2": {"stairs": 2}}, {"chain": 20}))
	var answers := HouseMemory.answers(2, true)
	var kinds: Array = answers.map(func(answer: Dictionary) -> StringName: return answer["kind"])
	check(kinds.has(HouseMemory.PATH), "the paths answered: %s" % [kinds])
	check(answers.size() <= 3, "§8ц.2 no more than 3")
	_knob(&"house/max_answers", 1.0)
	check_eq(HouseMemory.answers(2, true).size(), 1, "house/max_answers 1")
	check_eq(int(HouseMemory.answers(2, true)[0].get("tier", 0)), 1, "§8ц.2 the order: tier 1's path first")
	_knob(&"house/enabled", 0.0)
	check(HouseMemory.answers(2, true).is_empty(), "§8ц.5 house/enabled 0: none")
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
	Events.drum_fired.emit({"module": &"chain", "outcome": Drum.OUT_MODULE})
	Events.drum_fired.emit({"module": &"wave", "outcome": Drum.OUT_MODULE})
	house.end_run()
	var last: Dictionary = HouseMemory.runs()[-1]
	check_eq(int(((last["paths"] as Dictionary)["1"] as Dictionary)["vent"]), 1, "§8ц.1 tier 1's choice")
	check_eq(int(((last["paths"] as Dictionary)["2"] as Dictionary)["flats"]), 1, "tier 2's")
	check_eq(int((last["shots"] as Dictionary).get("chain", 0)), 1, "a chosen module's shot")
	check(not (last["shots"] as Dictionary).has("wave"), "§8ц.6 «Импульс» not counted")
	return true


func test_the_favourite_path_shut_at_the_first_fork_it_is_offered_at() -> bool:
	_knob(&"house/enabled", 1.0)
	_knob(&"run/structure", 1.0)
	_knob(&"run/tiers", 1.0)
	_knob(&"meta/shop", 0.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"wave/clear_beat", 0.0)
	HouseMemory.wipe()
	var arena := Arena.new()
	add_node(arena)
	var player := PlayerStub.new()
	add_node(player)
	var waves := WaveDirector.new()
	add_node(waves)
	var director := RunDirector.new()
	add_node(director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", LevelTable.JUMPER, LevelTable.KAMIKAZE]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	director.setup(arena, player, waves, scenes)
	# Find the path the first fork offers on this seed and make it the favourite.
	var seed := 2801
	director.begin(seed)
	await physics_frames(3)
	var fork := 0
	for index in director.run.tier.size():
		if fork == 0 and director.run.tier.rooms[index]["fork_after"]:
			fork = index + 1
	check(fork > 0, "control: a fork")
	director.run.room = fork
	director.call(&"_start_tier_room")
	await physics_frames(2)
	for step in 600:
		if director.state != RunDirector.State.FIGHT:
			break
		for enemy in waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(9999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)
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
	director.call(&"_start_tier_room")
	await physics_frames(2)
	for step in 600:
		if director.state != RunDirector.State.FIGHT:
			break
		for enemy in waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(9999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)
	var shut := 0
	for door in arena.get_doors():
		if door.kind == favourite and door.is_locked():
			shut += 1
			check(not door.is_open(), "§8ц.7 its door shut")
			check_eq(door.get_label(), HouseMemory.closed_sign(favourite, 1), "«… НА ПРОФИЛАКТИКУ»")
		elif door.is_path():
			check(door.is_open(), "the other ways open")
	check_eq(shut, 1, "§8ц.7 the favourite shut at the first fork")
	return true


func test_the_summary_over_room_1_and_first_on_its_boards() -> bool:
	_knob(&"house/enabled", 1.0)
	_knob(&"run/tiers", 1.0)
	HouseMemory.wipe()
	HouseMemory.keep_run(_run({"1": {"vent": 3}}, {}))
	(load("res://main.gd") as GDScript).set(&"pending_seed", 2802)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	var overlay: RunOverlay = _scene.get(&"overlay")
	var line := Strings.of(&"HOUSE_PATH_VENT")
	check_eq(overlay.hud.shot_caption.shown_text(), line, "§8ц.4 the amber summary over room 1")
	check_eq(overlay.hud.shot_caption.shown_kind(), &"house", "the house's kind (amber)")
	check_near(overlay.hud.shot_caption.time_left(), 6.0, "6 s", 0.3)
	var boards := (_scene.get(&"arena") as Arena).find_children("*", "LedBoard", true, false)
	for board in boards:
		var queue := (board as LedBoard).queue
		check((not queue.is_empty() and queue[0] == line) or (board as LedBoard).shown == line, "§8ц.4 first on the room's board")
	var log: RunLog = _scene.get(&"run_log")
	check_eq((log.snapshot().get("header", {}) as Dictionary).get("house", []), ["path:vent"], "§8ц.5 the record: the answers")
	return true
