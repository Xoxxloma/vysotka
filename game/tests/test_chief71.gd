## Task 71, S8 (the author, journal 69: «мини-босс, который будет что-нибудь
## говорить, и драка с ним в середине уровня»; the plan of task 71, S8; the
## critic's timings for the lines). «Начальник отдела»: in tier 3's plan one
## room, ELITE, right before the middle rest, no decree; a big Nomenklatura man,
## 1500 health (task 75.3: 3-7 bounces a series, test_chief73); he stands his opening; from 60 % his line, then
## 1.5 s later two of «Отдел» (`chief/call_count` 2, task 94), no new call while one of his clerks lives;
## his fall's line outlives him.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CHIEF_SCENE := preload("res://enemies/chief.tscn")
const NOMEN_SCENE := preload("res://enemies/nomenklatura.tscn")
const SOURCE := &"test_chief71"

var _arena: Arena
var _player: Player
var _slammed: Array[Node3D] = []


func cleanup() -> void:
	if Events.wall_slammed.is_connected(_on_slammed):
		Events.wall_slammed.disconnect(_on_slammed)
	Tuning.remove_modifiers(SOURCE)
	AttackTokens.clear()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _begin() -> void:
	_knob(&"player/max_hp", 100000.0)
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


func _chief() -> ChiefOfDepartment:
	var chief := CHIEF_SCENE.instantiate() as ChiefOfDepartment
	chief.setup(_player, _arena.nav)
	chief.position = Vector3(0.0, 0.0, 6.0)
	_arena.add_child(chief)
	return chief


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += 1.0 / 60.0
	return condition.call()


func _clerks() -> int:
	var count := 0
	for node in tree.get_nodes_in_group(Groups.ENEMIES):
		var clerk := node as Department
		if clerk != null and not clerk.health.is_dead():
			count += 1
	return count


func _hurt_to(chief: ChiefOfDepartment, share: float) -> void:
	var amount := chief.health.hp - chief.health.max_hp * share
	chief.health.apply_hit(HitInfo.make(amount, HitInfo.KIND_MELEE, _player))


func test_one_chief_room_before_the_middle_rest() -> bool:
	_knob(&"run/tiers", 3.0)
	_knob(&"run/roof", 1.0)
	for run_seed in [11, 202, 3003, 40004, 500005]:
		var plan := TierPlan.build(run_seed, 3)
		ChiefRoom.mark(plan)
		var found: Array[int] = []
		for index in plan.rooms.size():
			if ChiefRoom.is_chief(plan.rooms[index]):
				found.append(index)
		check_eq(found.size(), 1, "seed %d: one chief's room" % run_seed)
		if found.size() != 1:
			continue
		var at := found[0]
		check_eq(plan.rooms[at]["type"], TierPlan.ELITE, "an elite room")
		check_eq(plan.rooms[at]["decree"], &"", "no decree in it")
		var next := at + 1
		while next < plan.rooms.size() and not TierPlan.FIGHTING.has(plan.rooms[next]["type"]) and plan.rooms[next]["type"] != TierPlan.REST:
			next += 1
		check(next < plan.rooms.size() and plan.rooms[next]["type"] == TierPlan.REST, "seed %d: the middle rest after it" % run_seed)
		var other := TierPlan.build(run_seed, 2)
		ChiefRoom.mark(other)
		for room in other.rooms:
			check(not ChiefRoom.is_chief(room), "none on tier 2")
	return true


## Task 75.1 (the author: «кажется короче предыдущего уровня за счет ультра
## бесполезного мини-босса»): tier 3's ordinary fighting rooms as many as tier 2's -
## the chief's room one more; task 78.8 a skirmish more besides (t3/skirmishes 2).
func test_tier_3_as_long_as_tier_2_past_the_chief() -> bool:
	_knob(&"run/tiers", 3.0)
	_knob(&"run/roof", 1.0)
	for run_seed in [11, 202, 3003, 40004, 500005]:
		var ordinary := [0, 0]
		for at in 2:
			var plan := TierPlan.build(run_seed, 2 + at)
			for room in plan.rooms:
				if (TierPlan.FIGHTING.has(room["type"]) or room["type"] == TierPlan.EVENT) and not ChiefRoom.is_chief(room):
					ordinary[at] += 1
		# Task 78.8: tier 3 a skirmish more (t3/skirmishes 2 against t2/skirmishes 1).
		var more := roundi(Tiers.tuned(&"t3/skirmishes") - Tiers.tuned(&"t2/skirmishes"))
		check_eq(more, 1, "78.8: tier 3 one skirmish more than tier 2")
		check_eq(ordinary[1], ordinary[0] + more, "seed %d: tier 3's ordinary rooms (fights and the event) as tier 2's and one skirmish more" % run_seed)
	return true


func test_his_numbers() -> bool:
	check_near(ChiefOfDepartment.TUNING_C[&"chief/hp"], 1500.0, "75.3: 1500 health")
	# Task 75.3: his series 3-7 bounces (test_chief73).
	check_near(ChiefOfDepartment.TUNING_C[&"chief/bounces_max"], 7.0, "up to 7 bounces")
	check_near(ChiefOfDepartment.TUNING_C[&"chief/call_from"], 0.6, "his calls from 60 %")
	_begin()
	var chief := _chief()
	await physics_frames(1)
	check_near(chief.health.max_hp, 1500.0, "his health")
	check_near(chief.tune(&"nomen/bounces"), 7.0, "his chair bounces up to 7 times")
	check_near(chief.body_size, 1.35, "a big one")
	check(not chief.is_elite, "his numbers his own")
	return true


func _on_slammed(enemy: Node3D, _hit: HitInfo) -> void:
	_slammed.append(enemy)


## The critic's bot (t71): strikes drove him into the walls - 40-45 a blow and a 1 s stun each,
## a stun-lock, his calls never came. A wall's blow is none of his, as the bosses' (§8яш.1);
## a Nomenklatura man's still is.
func test_no_wall_blow_for_him() -> bool:
	_begin()
	Events.wall_slammed.connect(_on_slammed)
	var chief := _chief()
	var nomen := NOMEN_SCENE.instantiate() as Nomenklatura
	nomen.setup(_player, _arena.nav)
	_arena.add_child(nomen)
	await physics_frames(2)
	chief.global_position = Vector3(12.0 - chief.body_radius - 0.02, 0.0, 4.0)
	nomen.global_position = Vector3(-12.0 + nomen.body_radius + 0.02, 0.0, 4.0)
	await physics_frames(1)
	var hp := chief.health.hp
	chief.strike_push(Vector3.RIGHT * 30.0, _player)
	nomen.strike_push(Vector3.LEFT * 30.0, _player)
	await physics_frames(20)
	check(_slammed.has(nomen), "control: the Nomenklatura man struck into the wall takes its blow")
	check(not _slammed.has(chief), "no wall's blow for the chief")
	check_near(chief.health.hp, hp, "his health as it was", 0.01)
	return true


func test_he_stands_his_opening() -> bool:
	_begin()
	var chief := _chief()
	await physics_frames(3)
	check(chief.line_text() != "", "he speaks as he comes")
	check(String(chief.lines[0]).begins_with("CHIEF_INTRO_"), "his opening: %s" % [chief.lines])
	var at := chief.global_position
	await seconds(3.0)
	check(Enemy.flat_distance(at, chief.global_position) < 0.05 and chief.state != Brute.State.CHARGE_WINDUP, "he stands chief/intro_sec 3.5 s")
	return true


func test_from_60_his_line_then_a_three_none_while_one_lives() -> bool:
	_knob(&"chief/intro_sec", 0.0)
	_begin()
	var chief := _chief()
	await physics_frames(3)
	_hurt_to(chief, 0.7)
	await seconds(2.0)
	check_eq(chief.calls, 0, "no call above 60 %")
	_hurt_to(chief, 0.59)
	await physics_frames(2)
	check(chief.lines.has(&"CHIEF_PHASE60_1"), "his line at 60 %")
	check_eq(chief.calls, 0, "the call not at once")
	await seconds(1.6)
	check_eq(chief.calls, 1, "chief/call_after 1.5 s later: a call")
	check_eq(_clerks(), 2, "94: chief/call_count 2 of «Отдел»")
	# His rams may take them down (then a new three after chief/call_sec is his
	# rule): held alive here, the clock runs out while they live.
	for node in tree.get_nodes_in_group(Groups.ENEMIES):
		var clerk := node as Department
		if clerk != null:
			clerk.health.max_hp = 1.0e6
			clerk.health.hp = 1.0e6
	await seconds(13.0)
	check_eq(chief.calls, 1, "no new three while his clerks live")
	for node in tree.get_nodes_in_group(Groups.ENEMIES):
		var clerk := node as Department
		if clerk != null:
			clerk.health.apply_hit(HitInfo.make(2.0e6, HitInfo.KIND_MELEE))
	check(await _until(func() -> bool: return chief.calls == 2, 2.0), "they are dead: the next three")
	return true


## Q-41: the blow that takes him to 60 % stuns him - his line, then his three
## chief/call_after 1.5 s later all the same (the line read before they come);
## his chief/call_sec 12 s runs through his stuns too.
func test_his_call_keeps_its_time_while_he_is_stunned() -> bool:
	_knob(&"chief/intro_sec", 0.0)
	_begin()
	var chief := _chief()
	await physics_frames(3)
	_hurt_to(chief, 0.59)
	chief.stun(3.0)
	await physics_frames(2)
	check(chief.lines.has(&"CHIEF_PHASE60_1"), "his line at 60 %")
	await seconds(1.3)
	check_eq(chief.calls, 0, "not before chief/call_after")
	await seconds(0.4)
	check_eq(chief.calls, 1, "stunned, the call 1.5 s after his line")
	for node in tree.get_nodes_in_group(Groups.ENEMIES):
		var clerk := node as Department
		if clerk != null:
			clerk.health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
	chief.stun(20.0)
	await seconds(10.0)
	check_eq(chief.calls, 1, "none before chief/call_sec")
	check(await _until(func() -> bool: return chief.calls == 2, 2.5), "stunned, the next three chief/call_sec 12 s after the last call")
	return true


func test_his_fall_line_outlives_him() -> bool:
	_knob(&"chief/intro_sec", 0.0)
	_begin()
	var chief := _chief()
	await physics_frames(3)
	chief.health.apply_hit(HitInfo.make(5000.0, HitInfo.KIND_MELEE, _player))
	await physics_frames(3)
	check(not is_instance_valid(chief) or chief.is_queued_for_deletion(), "he fell")
	var line: Label3D = null
	for node in _arena.get_children():
		if node is Label3D and (node as Label3D).visible:
			line = node
	check(line != null and line.text != "", "his fall's line stays")
	await seconds(3.3)
	check(line == null or not is_instance_valid(line), "chief/fall_sec 3 s")
	return true


## His room's place: open floor (OfficeForce.OPEN_FLOOR), never a corridor (70.1:
## his body 1.08 m) - the meeting hall when there is one.
func test_his_room_a_wide_place() -> bool:
	var places := ChiefRoom.places()
	check(not places.is_empty(), "a place for him")
	for id in places:
		check(not String(id).contains("corridor"), "%s: no corridor" % id)
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			check(OfficeForce.open_floor(layout), "%s: open floor %s" % [id, layout.size])
	if RoomTemplates.is_fight_id(ChiefRoom.MEETING_HALL):
		check_eq(places, [ChiefRoom.MEETING_HALL] as Array[StringName], "the meeting hall his")
	return true
