## Task 73.4 (the author on task-72: «мини-босс сейчас мертворожденный … 1 атака и
## УЛЬТРА медленная / ускорить его разгон чтобы он реально был как шарик в
## пейнболле прям летал отскакивал от стен - потом кружилась голова на пару секунд /
## добавить ему еще 3-4 атаки»; the lead's 73.4: 2-4 bounces a series, then 2 s of
## dizziness - the window, seen over his head; chains with no pause, the
## Kadrovik's way). «Начальник отдела»: his pinball, his window, his chains, his
## folders and his reprimand; his meeting hall's open floor.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CHIEF_SCENE := preload("res://enemies/chief.tscn")
const SOURCE := &"test_chief73"

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	AttackTokens.clear()
	DepartmentSquad.clear()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A bare 24 x 24 room, the hero still at (0, -8), the chief `away` metres south of him.
func _begin(away: float) -> ChiefOfDepartment:
	_knob(&"player/max_hp", 100000.0)
	_knob(&"chief/intro_sec", 0.0)
	var layout := RoomLayout.new()
	layout.id = &"chief_room"
	layout.size = Vector2(24.0, 24.0)
	layout.player_spawn = Vector2(0.0, -8.0)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3(0.0, 0.0, -8.0)
	add_node(_player)
	_player.control_enabled = false
	var chief := CHIEF_SCENE.instantiate() as ChiefOfDepartment
	chief.setup(_player, _arena.nav)
	chief.position = Vector3(0.0, 0.0, -8.0 + away)
	_arena.add_child(chief)
	return chief


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += 1.0 / 60.0
	return condition.call()


func test_his_numbers() -> bool:
	var own := ChiefOfDepartment.TUNING_C
	check_near(own[&"chief/bounces_min"], 2.0, "73.4: from 2 bounces a series")
	check_near(own[&"chief/bounces_max"], 4.0, "73.4: up to 4")
	check_near(own[&"chief/dizzy"], 2.0, "73.4: dizzy 2 s after a series")
	check(own[&"chief/spin"] < 1.0, "73.4: a short aim (was the Nomenklatura's 1 s): %.2f" % own[&"chief/spin"])
	check(own[&"chief/roll_speed"] > Nomenklatura.TUNING_N[&"nomen/roll_speed"], "73.4: a fast roll")
	check(own[&"chief/ram_damage"] > Nomenklatura.TUNING_N[&"nomen/damage"] * Tiers.TUNING[&"t3/enemy_dmg"], "73.4: his ram hurts more than a Nomenklatura man's on tier 3")
	# 3-4 more attacks: the slam, the folders, the reprimand past his pinball and his calls.
	var named: Dictionary = {}
	for chain: StringName in ChiefOfDepartment.CHAINS:
		var steps: Array = ChiefOfDepartment.CHAINS[chain]
		check_eq(steps.back(), ChiefOfDepartment.PINBALL, "%s: a chain ends in his pinball (then his window)" % chain)
		for step: StringName in steps:
			named[step] = true
	check_eq(named.size(), 4, "his pinball and three more: %s" % [named.keys()])
	return true


func test_his_pinball_bounces_then_his_window() -> bool:
	var chief := _begin(14.0)
	check(await _until(func() -> bool: return chief.state == Brute.State.CHARGE, 8.0), "his pinball comes")
	var fastest := 0.0
	while chief.state == Brute.State.CHARGE:
		fastest = maxf(fastest, Enemy.flat(chief.velocity).length())
		await physics_frames(1)
	check(fastest >= 18.0, "73.4: he flies (%.1f m/s)" % fastest)
	check(chief.bounces_done >= 1, "73.4: off the walls: %d bounces" % chief.bounces_done)
	check(chief.bounces_done <= 4, "73.4: no more than 4 a series: %d" % chief.bounces_done)
	await physics_frames(2)
	check(chief.is_open(), "73.4: his window after the series")
	check(chief.dizzy_shown(), "73.4: his dizziness over his head")
	await seconds(1.7)
	check(chief.is_open() and chief.dizzy_shown(), "the window lasts chief/dizzy 2 s")
	await seconds(0.6)
	check(not chief.is_open() and not chief.dizzy_shown(), "and is over after it")
	return true


func test_his_near_chain_has_no_pause() -> bool:
	var chief := _begin(2.6)
	var begun: Array[float] = []
	var clock := 0.0
	while chief.state != Brute.State.CHARGE_WINDUP and clock < 6.0:
		if chief.steps.size() > begun.size():
			begun.append(clock)
		await physics_frames(1)
		clock += 1.0 / 60.0
	if chief.steps.size() > begun.size():
		begun.append(clock)
	check_eq(chief.chains.front() if not chief.chains.is_empty() else &"", &"near", "the hero in his circle: the near chain")
	check_eq(chief.steps.slice(0, 3), [ChiefOfDepartment.SLAM, ChiefOfDepartment.FOLDERS, ChiefOfDepartment.PINBALL] as Array[StringName], "the slam, the folders, the pinball")
	var moves: RefCounted = chief.moves
	check_eq(int(moves.get(&"fans")), 2, "two fans of folders")
	check_eq(int(moves.get(&"folders")), 14, "7 folders a fan")
	if begun.size() >= 3:
		var slam_to_folders := begun[1] - begun[0]
		var folders_to_pinball := begun[2] - begun[1]
		var tune := func(key: StringName) -> float: return chief.tune(key)
		check(slam_to_folders <= tune.call(&"chief/slam_windup") + tune.call(&"chief/link") + 0.2, "no pause after the slam: %.2f s" % slam_to_folders)
		check(folders_to_pinball <= tune.call(&"chief/folder_warn") + tune.call(&"chief/folder_gap") + 0.2, "no pause after the folders: %.2f s" % folders_to_pinball)
	return true


func test_his_reprimand_seizes_a_hero_who_stands() -> bool:
	var chief := _begin(5.5)
	var moves: RefCounted = chief.moves
	var hp := _player.health.hp
	check(await _until(func() -> bool: return int(moves.get(&"reprimands")) > 0, 4.0), "the hero a dash away: his reprimand")
	check(await _until(func() -> bool: return int(moves.get(&"caught")) > 0, 2.0), "73.4: the dash and the grab on a hero who stood")
	check(await _until(func() -> bool: return _player.health.hp < hp, 2.0), "thrown down: it hurts")
	return true


func test_his_hall_has_the_floor_free() -> bool:
	var hall := RoomTemplates.make(RoomTemplates.T3_CHIEF_ROOM)
	var half := hall.size * 0.5
	for index in hall.obstacles.size():
		if String(hall.obstacle_kind(index)) != "kit:office_table":
			continue
		var rect := hall.obstacles[index]
		check(rect.position.y <= -half.y + 0.5, "73.4: his table flush with the far wall: %s" % rect)
		check(hall.obstacle_break(index) != RoomLayout.BREAK_BEARING, "73.4: a table that breaks")
	check(OfficeRooms.furniture_breaks(hall), "the lead (73.4): his tables break in the fight")
	var floor_rect: Rect2 = OfficeRooms.PINBALL_FLOOR[OfficeRooms.MEETING_HALL]
	check(floor_rect.has_point(Vector2.ZERO), "the middle of his hall open for the pinball")
	check(floor_rect.size.x >= 20.0 and floor_rect.size.y >= 10.0, "wall to wall: %s" % floor_rect.size)
	return true
