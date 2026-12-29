## «Начальник отдела»: his pinball (3-7 bounces drawn), his dizzy window seen over his head, his chains drawn with no
## pause between moves, his aimed folders, «Стопка дел», his reprimand; his draws by the run's seed; his meeting hall's
## open floor.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CHIEF_SCENE := preload("res://enemies/chief.tscn")
const SOURCE := &"test_chief73"
const FOLDER := preload("res://enemies/chief_folder.gd")
## A man answers what he sees this much later (s).
const REACTION := 0.25

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	AttackTokens.clear()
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
	check_near(own[&"chief/bounces_min"], 3.0, "75.3: from 3 bounces a series")
	check_near(own[&"chief/bounces_max"], 7.0, "75.3: up to 7")
	check_near(own[&"chief/dizzy"], 1.2, "75.3: dizzy under 2 s")
	check_near(own[&"chief/hp"], 1500.0, "75.3: more health")
	check(own[&"chief/spin"] < 0.55, "75.3: a shorter aim than 73.4's 0.55: %.2f" % own[&"chief/spin"])
	check(own[&"chief/roll_speed"] > 22.0, "75.3: a faster roll than 73.4's 22")
	check(own[&"chief/ram_damage"] > Nomenklatura.TUNING_N[&"nomen/damage"] * Tiers.TUNING[&"t3/enemy_dmg"], "73.4: his ram hurts more than a Nomenklatura man's on tier 3")
	check(own[&"chief/folder_volleys"] * own[&"chief/folder_count"] > 14.0, "75.3: more folders than 73.4's 2 x 7")
	check(own[&"chief/folder_speed"] > 16.0, "75.3: faster folders")
	check_eq(ChiefOfDepartment.ATTACKS.size(), 4, "75.3: his four moves past the pinball: %s" % [ChiefOfDepartment.ATTACKS])
	check(ChiefOfDepartment.ATTACKS.has(ChiefOfDepartment.STACK), "75.3: «Стопка дел» new")
	return true


func test_his_pinball_bounces_then_his_window() -> bool:
	var chief := _begin(14.0)
	chief.plan_chain([ChiefOfDepartment.PINBALL] as Array[StringName])
	check(await _until(func() -> bool: return chief.state == Brute.State.CHARGE, 8.0), "his pinball comes")
	var fastest := 0.0
	while chief.state == Brute.State.CHARGE:
		fastest = maxf(fastest, Flat.of(chief.velocity).length())
		await physics_frames(1)
	check(fastest >= 24.0, "75.3: he flies (%.1f m/s)" % fastest)
	check(chief.bounces_done >= 1, "73.4: off the walls: %d bounces" % chief.bounces_done)
	check(chief.bounces_done <= 7, "75.3: no more than 7 a series: %d" % chief.bounces_done)
	await physics_frames(2)
	check(chief.is_open(), "73.4: his window after the series")
	check(chief.dizzy_shown(), "73.4: his dizziness over his head")
	await seconds(0.95)
	check(chief.is_open() and chief.dizzy_shown(), "the window lasts chief/dizzy 1.2 s")
	await seconds(0.5)
	check(not chief.is_open() and not chief.dizzy_shown(), "and is over after it")
	return true


## A series' bounces drawn each time, 3 to 7.
func test_his_series_drawn_3_to_7() -> bool:
	var chief := _begin(14.0)
	var drawn := {}
	for i in 60:
		chief.call(&"_enter", Brute.State.CHARGE)
		drawn[roundi(chief.tune(&"nomen/bounces"))] = true
	chief.call(&"_enter", Brute.State.IDLE)
	var counts: Array = drawn.keys()
	counts.sort()
	check(counts.front() >= 3 and counts.back() <= 7, "3-7: %s" % [counts])
	check(counts.size() >= 4, "drawn anew each time: %s" % [counts])
	return true


## His chains drawn - 2 to 4 of his moves in a random order, no move twice
## running, then his pinball; the steps follow with no rest between them.
func test_his_chains_are_drawn() -> bool:
	var chief := _begin(2.6)
	var begun: Array[float] = []
	var clock := 0.0
	var pinballs := 0
	var was := chief.state
	while pinballs < 5 and clock < 60.0:
		if chief.steps.size() > begun.size():
			begun.append(clock)
		if chief.state == Brute.State.CHARGE_WINDUP and was != Brute.State.CHARGE_WINDUP:
			pinballs += 1
		was = chief.state
		await physics_frames(1)
		clock += 1.0 / 60.0
	check(pinballs >= 4, "control: his chains came (%d pinballs in %.0f s)" % [pinballs, clock])
	var chain: Array[StringName] = []
	var chains: Array = []
	for step in chief.steps:
		if step == ChiefOfDepartment.PINBALL:
			chains.append(chain.duplicate())
			chain.clear()
		else:
			chain.append(step)
	var orders := {}
	var kinds := {}
	for one: Array in chains:
		check(one.size() >= 1 and one.size() <= 4, "a chain of 1-4 moves (2-4 drawn, a draw that cannot be passed over): %s" % [one])
		for i in one.size():
			kinds[one[i]] = true
			if i > 0:
				check(one[i] != one[i - 1], "no move twice running: %s" % [one])
		orders[str(one)] = true
	check(orders.size() >= 2, "75.3: not one order every time: %s" % [chains])
	check(kinds.size() >= 3, "75.3: his moves mixed: %s" % [kinds.keys()])
	# Within a chain (not across his pinball, its roll and his window): no rest.
	for i in range(1, mini(begun.size(), chief.steps.size())):
		if chief.steps[i - 1] != ChiefOfDepartment.PINBALL:
			check(begun[i] - begun[i - 1] <= 3.0, "no rest within a chain: %.2f s after %s" % [begun[i] - begun[i - 1], chief.steps[i - 1]])
	return true


func test_his_reprimand_seizes_a_hero_who_stands() -> bool:
	var chief := _begin(5.5)
	chief.plan_chain([ChiefOfDepartment.REPRIMAND] as Array[StringName])
	var moves: RefCounted = chief.moves
	var hp := _player.health.hp
	check(await _until(func() -> bool: return int(moves.get(&"reprimands")) > 0, 4.0), "the hero a dash away: his reprimand")
	check(await _until(func() -> bool: return int(moves.get(&"caught")) > 0, 2.0), "73.4: the dash and the grab on a hero who stood")
	check(await _until(func() -> bool: return _player.health.hp < hp, 2.0), "thrown down: it hurts")
	return true


## «Стопка дел» - stacks fall where the hero stands; one who stands is struck.
func test_his_stacks_strike_a_hero_who_stands() -> bool:
	var chief := _begin(6.0)
	chief.plan_chain([ChiefOfDepartment.STACK] as Array[StringName])
	var moves: RefCounted = chief.moves
	var hp := _player.health.hp
	check(await _until(func() -> bool: return int(moves.get(&"stacks")) >= roundi(chief.tune(&"chief/stack_count")), 3.0), "his stacks flung: %d" % int(moves.get(&"stacks")))
	check(await _until(func() -> bool: return int(moves.get(&"stacks_struck")) >= 2, 2.0), "they strike a hero who stands: %d" % int(moves.get(&"stacks_struck")))
	check(_player.health.hp < hp, "it hurts")
	return true


## The folders follow a hero who walks: his folders reach him on his way.
func test_his_folders_reach_a_hero_who_walks() -> bool:
	var chief := _begin(8.0)
	_player.control_enabled = true
	chief.plan_chain([ChiefOfDepartment.FOLDERS] as Array[StringName])
	var moves: RefCounted = chief.moves
	var hp := _player.health.hp
	Input.action_press(&"move_right")
	var fanned := await _until(func() -> bool: return int(moves.get(&"fans")) >= roundi(chief.tune(&"chief/folder_volleys")), 3.0)
	await seconds(0.8)
	Input.action_release(&"move_right")
	check(fanned, "control: his fans flung")
	check(_player.health.hp < hp, "75.3: a folder reaches him as he walks (%.0f lost)" % (hp - _player.health.hp))
	return true


## The next fan of his flung from now: its folders' mean way (their first tick), ZERO when none comes in `limit` s.
func _next_fan(limit: float) -> Vector3:
	var known := tree.get_nodes_in_group(FOLDER.FOLDER_GROUP)
	var waited := 0.0
	while waited < limit:
		await physics_frames(1)
		waited += 1.0 / 60.0
		var way := Vector3.ZERO
		for node in tree.get_nodes_in_group(FOLDER.FOLDER_GROUP):
			if not known.has(node):
				way += (node as Rivet).direction
		if way != Vector3.ZERO:
			return way.normalized()
	return Vector3.ZERO


## His fans leave a pause a hero can use: dashed from one, he has his dash back for the one after the next.
func test_a_dash_is_back_by_the_fan_after_the_next() -> bool:
	var chief := _begin(8.0)
	chief.plan_chain([ChiefOfDepartment.FOLDERS] as Array[StringName])
	check(await _next_fan(4.0) != Vector3.ZERO, "control: his first fan")
	var begun := Engine.get_physics_frames()
	var gaps: Array[float] = []
	for i in roundi(chief.tune(&"chief/folder_volleys")) - 1:
		check(await _next_fan(2.0) != Vector3.ZERO, "control: fan %d" % (i + 2))
		gaps.append((Engine.get_physics_frames() - begun) / 60.0)
	for gap in gaps:
		check_near(gap, chief.tune(&"chief/folder_gap") * (gaps.find(gap) + 1), "the fans at his pause", 0.05)
	var dash := float(Player.TUNING_DEFAULTS[&"player/dash_duration"]) + float(Player.TUNING_DEFAULTS[&"player/dash_cooldown"])
	check(gaps.size() >= 2 and gaps[1] >= dash, "fan 3 comes %.2f s after fan 1, a dash and its return take %.2f" % [gaps[1], dash])
	return true


## The lines freeze before the throw for longer than a man takes to answer: what he does from then on moves no folder.
func test_the_fan_flies_where_its_lines_froze() -> bool:
	var chief := _begin(8.0)
	_player.control_enabled = true
	chief.plan_chain([ChiefOfDepartment.FOLDERS] as Array[StringName])
	check(await _next_fan(4.0) != Vector3.ZERO, "control: his first fan")
	Input.action_press(&"move_right")
	# He turns back a reaction before the second throw: the lines stand by then.
	await seconds(chief.tune(&"chief/folder_gap") - REACTION - 0.01)
	var turned := _player.global_position
	Input.action_release(&"move_right")
	Input.action_press(&"move_left")
	var way := await _next_fan(2.0)
	Input.action_release(&"move_left")
	check(_player.global_position.x < turned.x - 0.3, "control: he went back %.1f m by the throw" % (turned.x - _player.global_position.x))
	# The fan's middle ahead of him as he ran right, not behind him as he runs left (its odd fan half a step aside).
	var from := Flat.of(chief.global_position)
	var aim := from + way * (Flat.of(turned).distance_to(from) / maxf(way.dot((Flat.of(turned) - from).normalized()), 0.1))
	check(aim.x > turned.x, "the fan goes ahead of where he turned: %.1f m from there" % (aim.x - turned.x))
	return true


func test_his_hall_has_the_floor_free() -> bool:
	var hall := RoomTemplates.make(RoomTemplates.T3_CHIEF_ROOM)
	var half := hall.size * 0.5
	for index in hall.obstacles.size():
		if String(hall.obstacle_kind(index)) != "kit:bureau_holo_table":
			continue
		var rect := hall.obstacles[index]
		check(rect.position.y <= -half.y + 0.5, "73.4: his table flush with the far wall: %s" % rect)
		check(hall.obstacle_break(index) != RoomLayout.BREAK_BEARING, "73.4: a table that breaks")
	check(OfficeRooms.furniture_breaks(hall), "the lead (73.4): his tables break in the fight")
	var floor_rect: Rect2 = OfficeRooms.PINBALL_FLOOR[OfficeRooms.MEETING_HALL]
	check(floor_rect.has_point(Vector2.ZERO), "the middle of his hall open for the pinball")
	check(floor_rect.size.x >= 20.0 and floor_rect.size.y >= 10.0, "wall to wall: %s" % floor_rect.size)
	return true


## His draws (chains, moves, bounces, lines) are the run's: the director gives him
## its seed (seed_with) - the same seed, the same draws. Seen by his fall's line.
func test_his_draws_by_the_seed() -> bool:
	var rows: Array = []
	for pass_index in 2:
		var row: Array[StringName] = []
		for value in 8:
			var chief := _begin(14.0) if pass_index == 0 and value == 0 else _another()
			chief.seed_with(7300 + value)
			var hit := HitInfo.make(chief.health.hp + 1.0, HitInfo.KIND_MELEE, _player)
			hit.true_damage = true
			chief.health.apply_hit(hit)
			row.append(chief.lines.back() if not chief.lines.is_empty() else &"")
		rows.append(row)
	check(not (rows[0] as Array).has(&""), "control: a line at each fall: %s" % [rows[0]])
	check_eq(rows[1], rows[0], "the same seeds, the same lines")
	var kinds := {}
	for key: StringName in rows[0]:
		kinds[key] = true
	check(kinds.size() >= 2, "the seed decides, not one line always: %s" % [rows[0]])
	return true


## One more chief in the room of _begin(), south of the hero.
func _another() -> ChiefOfDepartment:
	var chief := CHIEF_SCENE.instantiate() as ChiefOfDepartment
	chief.setup(_player, _arena.nav)
	chief.position = Vector3(0.0, 0.0, 6.0)
	_arena.add_child(chief)
	return chief
