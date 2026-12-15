## The brute of task 4 (tasks/04_spaces.md, «Громила»): it walks at 0.9 of a
## creep's speed; up close in front it grabs the hero - a windup of 0.7 s with a
## small red zone, a dash gets away, a punch does not stop it, a stun does -
## lifts him for 0.5 s and throws him down for a quarter of his health; behind
## and at its side it does not strike; its charge runs down its own; the
## piston's rebar sticks in the floor for 1 s. Numbers are the task's. Task 60
## (rules §7, «Громила задания 4», the loader's numbers): its grab reaches the
## loader's lift (2.5 m), the rebar sticks 0.8 s, its charge passes its own unhurt.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_brute_task4"

var _arena: Arena
var _player: Player
var _shakes: Array[float] = []


func _begin(hero: Vector3, size: Vector2 = Vector2(24.0, 30.0)) -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	var layout := RoomLayout.new()
	layout.id = &"brute_room"
	layout.size = size
	layout.player_spawn = Vector2(hero.x, hero.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)
	_shakes = []
	Events.camera_shake_requested.connect(_on_shake)


func _end() -> void:
	Events.camera_shake_requested.disconnect(_on_shake)
	Tuning.remove_modifiers(SOURCE)
	for action: StringName in [&"move_up", &"move_down", &"dash"]:
		Input.action_release(action)


func _on_shake(strength: float) -> void:
	_shakes.append(strength)


func _brute(at: Vector3) -> Brute:
	var brute := BRUTE_SCENE.instantiate() as Brute
	brute.setup(_player, _arena.nav)
	brute.position = at
	add_node(brute)
	return brute


func _wait(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += 1.0 / 60.0
	return condition.call()


func test_the_numbers_are_the_task_s() -> bool:
	var numbers := {
		&"brute/speed": 6.0, &"brute/grab_windup": 0.7, &"brute/grab_hold": 0.5,
		&"brute/grab_damage_frac": 0.25, &"brute/slam_close": 0.0,
	}
	for key: StringName in numbers:
		check_near(Brute.TUNING[key], float(numbers[key]), "%s (task 4)" % key)
	check(Brute.TUNING[&"brute/speed"] >= 0.8 * Creep.TUNING[&"creep/speed"] and Brute.TUNING[&"brute/speed"] <= Creep.TUNING[&"creep/speed"], "task 4: 0.8-1.0 of a creep's walk")
	check_near(Brute.GRAB_CONE_DEG, 60.0, "in 60° in front of it")
	# Task 60.1: the loader's lift (2.5 m, its body grown 1.2) and its thrust's rest.
	check_near(Brute.TUNING[&"brute/grab_range"] * Brute.TUNING[&"brute/scale"], Loader.TUNING_OWN[&"loader/lift_length"], "task 60: its reach the lift's", 0.05)
	check_near(Brute.TUNING[&"brute/piston_stuck"], Loader.TUNING_OWN[&"loader/thrust_recovery"], "task 60: stuck as the thrust's rest")
	return true


func test_it_walks_almost_as_a_creep() -> bool:
	_begin(Vector3(0.0, 0.0, -12.0))
	Tuning.add_modifier(SOURCE, &"brute/charge_length", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"brute/piston_range_max", Tuning.Op.SET, 0.0)
	var brute := _brute(Vector3(0.0, 0.0, 10.0))
	await physics_frames(5)
	var from := brute.global_position
	await seconds(1.0)
	check_near(Enemy.flat_distance(brute.global_position, from), 6.0, "task 4: 6 m in a second", 0.4)
	_end()
	return true


func test_up_close_in_front_it_grabs_lifts_and_throws_him_down_for_a_quarter() -> bool:
	_begin(Vector3(0.0, 0.0, -1.3))
	var brute := _brute(Vector3.ZERO)
	var hp := _player.health.hp
	check(await _wait(func() -> bool: return brute.state == Brute.State.GRAB_WINDUP, 0.5), "task 4: up close in front, it winds up the grab")
	check(brute.telegraph.visible, "a red zone before its hands")
	var zone := brute.grab_outline()
	var reach := 0.0
	for point in zone:
		reach = maxf(reach, Enemy.flat_distance(point, brute.global_position))
	check(reach < 2.7, "a small one, as the loader's lift (task 60): %.2f m" % reach)
	var left := brute.grab_left()
	check(left > 0.6 and left <= 0.7, "the windup of 0.7 s: %.2f to go" % left)
	await seconds(0.5)
	check_near(_player.health.hp, hp, "nothing in the windup", 0.01)
	check(await _wait(func() -> bool: return brute.state == Brute.State.GRAB_HOLD, 0.4), "caught")
	check(_player.is_seized() and _player.is_stunned(), "he is held, no control")
	# §8г.22: lifted by grab_slam's hands, not along a line: the highest of the hold.
	var highest := 0.0
	var frames := 0
	while brute.state == Brute.State.GRAB_HOLD and frames < 60:
		highest = maxf(highest, _player.global_position.y)
		await physics_frames(1)
		frames += 1
	check(highest > 0.6, "lifted: %.2f m" % highest)
	check(await _wait(func() -> bool: return brute.state == Brute.State.RECOVERY, 0.5), "then down")
	check(not _player.is_seized(), "let go")
	check_near(_player.global_position.y, 0.0, "on the floor", 0.01)
	check_near(hp - _player.health.hp, _player.health.max_hp * 0.25, "task 4: a quarter of his health", 0.01)
	check(not _shakes.is_empty(), "the floor shakes")
	_end()
	return true


func test_a_dash_in_the_windup_gets_away() -> bool:
	_begin(Vector3(0.0, 0.0, -1.3))
	var brute := _brute(Vector3.ZERO)
	var hp := _player.health.hp
	check(await _wait(func() -> bool: return brute.state == Brute.State.GRAB_WINDUP, 0.5), "control: the windup")
	await seconds(0.2)
	Input.action_press(&"move_up")
	Input.action_press(&"dash")
	await physics_frames(3)
	Input.action_release(&"dash")
	check(await _wait(func() -> bool: return brute.state != Brute.State.GRAB_WINDUP, 0.8), "the windup ends")
	Input.action_release(&"move_up")
	check(brute.state != Brute.State.GRAB_HOLD and not _player.is_seized(), "task 4: a dash in the windup gets away")
	check_near(_player.health.hp, hp, "unhurt", 0.01)
	_end()
	return true


func test_a_punch_does_not_stop_the_windup_a_stun_does() -> bool:
	_begin(Vector3(0.0, 0.0, -1.3))
	var brute := _brute(Vector3.ZERO)
	check(await _wait(func() -> bool: return brute.state == Brute.State.GRAB_WINDUP, 0.5), "control: the windup")
	brute.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE, _player, Vector3.BACK, 5.0))
	await physics_frames(2)
	check_eq(brute.state, Brute.State.GRAB_WINDUP, "task 4: a punch does not stop it")
	brute.stun(1.0)
	await physics_frames(2)
	check(not brute.is_grabbing(), "a stun does")
	await seconds(0.8)
	check(not _player.is_seized(), "and nobody is caught")
	_end()
	return true


func test_a_stun_in_the_hold_lets_him_go_unhurt() -> bool:
	_begin(Vector3(0.0, 0.0, -1.3))
	var brute := _brute(Vector3.ZERO)
	var hp := _player.health.hp
	check(await _wait(func() -> bool: return brute.state == Brute.State.GRAB_HOLD, 1.2), "control: caught")
	await seconds(0.15)
	brute.break_attack()
	await physics_frames(2)
	check(not _player.is_seized(), "break_attack() (the module «Оглушение»): he is let go")
	check_near(_player.global_position.y, 0.0, "on the floor", 0.01)
	check_near(_player.health.hp, hp, "unhurt", 0.01)
	_end()
	return true


## Task 31 (game-developer-3's find): its target taken from it mid-hold - it goes
## idle and lets him go on the floor, not left hanging in its hands.
func test_its_target_lost_in_the_hold_lets_him_down() -> bool:
	_begin(Vector3(0.0, 0.0, -1.3))
	var brute := _brute(Vector3.ZERO)
	var hp := _player.health.hp
	check(await _wait(func() -> bool: return brute.state == Brute.State.GRAB_HOLD, 1.2), "control: caught")
	await seconds(0.2)
	check(_player.global_position.y > 0.1, "control: lifted off the floor")
	brute.target = null
	await physics_frames(2)
	check(brute.state == Brute.State.IDLE, "no target: idle")
	check(brute.held() == null, "holding no one")
	check(not _player.is_seized(), "he is let go")
	check_near(_player.global_position.y, 0.0, "on the floor", 0.01)
	check_near(_player.health.hp, hp, "unhurt", 0.01)
	await seconds(0.6)
	check_near(_player.global_position.y, 0.0, "and stays on it", 0.05)
	_end()
	return true


func test_behind_it_and_at_its_side_it_does_not_strike() -> bool:
	_begin(Vector3(0.0, 0.0, -1.3))
	var brute := _brute(Vector3.ZERO)
	var hp := _player.health.hp
	check(await _wait(func() -> bool: return brute.state == Brute.State.GRAB_WINDUP, 0.5), "control: the windup")
	# He steps round behind it: its hands close on air.
	_player.teleport(Vector3(0.0, 0.0, 1.4))
	check(await _wait(func() -> bool: return brute.state != Brute.State.GRAB_WINDUP, 1.0), "the windup ends")
	check(not _player.is_seized(), "task 4: behind it he is safe")
	check_near(_player.health.hp, hp, "unhurt", 0.01)
	var slams := 0
	for i in 90:
		await physics_frames(1)
		if brute.state == Brute.State.TELEGRAPH:
			slams += 1
	check_eq(slams, 0, "no slam round itself (brute/slam_close 0)")
	_end()
	return true


## Task 60.2 (the author: «они мне вообще урона не наносят а своих бьют»): its
## charge passes its own unhurt (D-040's «своих тоже» gone with brute/friendly_fire 0).
func test_its_charge_passes_its_own_unhurt() -> bool:
	_begin(Vector3(0.0, 0.0, -1.0))
	var brute := _brute(Vector3(0.0, 0.0, 9.0))
	var creep := CREEP_SCENE.instantiate() as Creep
	creep.setup(null, null)
	creep.position = Vector3(0.0, 0.0, 4.0)
	add_node(creep)
	check(await _wait(func() -> bool: return brute.state == Brute.State.CHARGE, 2.0), "control: the charge")
	check(await _wait(func() -> bool: return brute.global_position.z < 3.0 or brute.state != Brute.State.CHARGE, 1.5), "control: past the creep")
	await physics_frames(5)
	check_near(creep.health.hp, creep.health.max_hp, "task 60.2: its own unhurt", 0.01)
	check(not creep.is_stunned(), "and not knocked down")
	_end()
	return true


## The lead's table of set 3 (autonomous run 1): [creeps, brutes, shooters, healers] a wave.
const SET3: Array[Array] = [
	[
		[[6, 0, 0, 0], [8, 0, 0, 0], [10, 0, 0, 0]],
		[[8, 0, 0, 0], [6, 1, 0, 0], [7, 0, 2, 0]],
		[[10, 0, 0, 0], [7, 1, 2, 0], [8, 1, 0, 0]],
	],
	[
		[[10, 0, 0, 0], [7, 1, 0, 1], [8, 0, 2, 0]],
		[[12, 0, 0, 0], [8, 1, 2, 0], [9, 1, 0, 1]],
		[[12, 0, 0, 0], [8, 1, 0, 1], [8, 1, 2, 0]],
	],
]


func test_set_3_is_the_default_and_brings_the_brute_from_the_second_wave() -> bool:
	Tuning.remove_modifiers(SOURCE)
	check_eq(LevelTable.waves_set(), LevelTable.SET_TASK4, "task 4: set 3 by default")
	for level: int in [1, 2]:
		for index in range(1, 4):
			var waves: Array = LevelTable.room(level, index, true, 0)["waves"]
			var label := "%d·%d" % [level, index]
			check_eq(waves.size(), 3, "%s: three waves" % label)
			var brutes := 0
			for w in mini(waves.size(), 3):
				var count := {LevelTable.CREEP: 0, LevelTable.BRUTE: 0, LevelTable.SHOOTER: 0, LevelTable.SUPPORT: 0}
				for enemy: Dictionary in waves[w]:
					count[enemy["role"]] = int(count.get(enemy["role"], 0)) + 1
				var want: Array = SET3[level - 1][index - 1][w]
				check_eq([count[LevelTable.CREEP], count[LevelTable.BRUTE], count[LevelTable.SHOOTER], count[LevelTable.SUPPORT]], want, "%s wave %d: the lead's table" % [label, w + 1])
				if w == 0:
					check_eq(count[LevelTable.BRUTE], 0, "%s: no brute in the first wave" % label)
				brutes += count[LevelTable.BRUTE]
			if index > 1 or level > 1:
				check(brutes >= 1 and brutes <= 2, "%s: 1-2 brutes a room: %d" % [label, brutes])
	return true


## Task 60.1: 0.8 s, the loader's thrust's rest (task 4: 1 s).
func test_the_piston_s_rebar_sticks_in_the_floor_for_0_8_s() -> bool:
	_begin(Vector3(0.0, 0.0, -5.0))
	Tuning.add_modifier(SOURCE, &"brute/charge_length", Tuning.Op.SET, 0.0)
	var brute := _brute(Vector3.ZERO)
	check(await _wait(func() -> bool: return brute.state == Brute.State.JAMMED, 2.0), "control: the piston struck")
	await seconds(0.7)
	check_eq(brute.state, Brute.State.JAMMED, "task 60: stuck at 0.7 s")
	await seconds(0.2)
	check(brute.state != Brute.State.JAMMED, "free after 0.8 s")
	_end()
	return true
