## Task 77.1 (docs/tasks/77_playtest_task76.md, the author on task-76b: «шредеры
## вообще сломаны - они не наносят урон ВООБЩЕ»; his log: 123 blows of his on
## shredders in 5 rooms, 2 chews). A hero who fought him pushed him back with his
## series in the chew's windup, out of his own arc, and the chew whiffed. Planted
## from the pull's windup to the chew, he chews the hero who fights him; outside it
## he is pushed as ever.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const SHREDDER_SCENE := preload("res://enemies/shredder.tscn")
const DEPARTMENT_SCENE := preload("res://enemies/department.tscn")
const SOURCE := &"test_shredder77"
## The chew (rules §8ях.11а).
const CHEW := 28.0

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Input.action_release(&"punch")
	Tuning.remove_modifiers(SOURCE)
	AttackTokens.clear()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _begin(hero: Vector3) -> void:
	_knob(&"player/max_hp", 100000.0)
	_knob(&"player/hurt_invuln", 0.0)
	_knob(&"shredder/first", 0.0)
	var layout := RoomLayout.new()
	layout.id = &"shredder_room"
	layout.size = Vector2(24.0, 24.0)
	layout.player_spawn = Vector2(hero.x, hero.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)


func _shredder(at: Vector3) -> Shredder:
	var shredder := SHREDDER_SCENE.instantiate() as Shredder
	shredder.setup(_player, _arena.nav)
	shredder.position = at
	_arena.add_child(shredder)
	return shredder


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += 1.0 / 60.0
	return condition.call()


## The bug, red on 4d8f2821 (a fist's push in the chew's windup threw him 2.4 m
## back - shredder.gd took any push in every state): planted, he stays and chews.
func test_a_push_in_his_chew_s_windup_moves_him_not() -> bool:
	_begin(Vector3(0.0, 0.0, -4.0))
	_player.control_enabled = false
	var shredder := _shredder(Vector3.ZERO)
	check(await _until(func() -> bool: return shredder.state == Shredder.State.CHEW_WINDUP, 4.0), "control: the pull, then the chew's windup")
	var at := shredder.global_position
	var hp := _player.health.hp
	var away := Enemy.flat(shredder.global_position - _player.global_position).normalized()
	# A finisher's push from the front (12 m/s): 2.4 m on a body free to go.
	shredder.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, away, 12.0))
	await physics_frames(10)
	check(Enemy.flat_distance(shredder.global_position, at) < 0.05, "planted: not pushed (%.2f m)" % Enemy.flat_distance(shredder.global_position, at))
	await seconds(0.6)
	check_eq(shredder.chews_hit, 1, "the chew lands")
	check_near(hp - _player.health.hp, CHEW, "the chew 28", 0.01)
	return true


func test_out_of_his_pull_a_push_moves_him_as_ever() -> bool:
	_knob(&"shredder/first", 30.0)
	_begin(Vector3(0.0, 0.0, -8.0))
	_player.control_enabled = false
	var shredder := _shredder(Vector3.ZERO)
	await physics_frames(5)
	check(not shredder.is_planted(), "control: he walks")
	var at := shredder.global_position
	shredder.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player, Vector3(1.0, 0.0, 0.0), 12.0))
	await physics_frames(20)
	check(Enemy.flat_distance(shredder.global_position, at) > 1.0, "pushed: %.2f m" % Enemy.flat_distance(shredder.global_position, at))
	return true


## As the author fights: hammering his fists on him, six clerks of «Отдел» round him
## (task 94: singles, creeps that keep the melee tokens going - his chew comes
## anyway). On 4d8f2821: two chews begun in 20 s, none landed.
func test_the_hero_who_fights_him_takes_his_chews() -> bool:
	_knob(&"shredder/hp", 100000.0)
	_knob(&"dept/hp", 100000.0)
	_begin(Vector3(0.0, 0.0, -4.0))
	var shredder := _shredder(Vector3.ZERO)
	for i in 6:
		var clerk := DEPARTMENT_SCENE.instantiate() as Department
		clerk.setup(_player, _arena.nav)
		var angle := PI + float(i) * 0.7
		clerk.position = _player.position + Vector3(cos(angle), 0.0, sin(angle)) * 3.0
		_arena.add_child(clerk)
	var windups := 0
	var was := shredder.state
	for i in 60 * 16:
		if i % 2 == 0:
			Input.action_press(&"punch")
		else:
			Input.action_release(&"punch")
		_player.set_aim_override(Enemy.flat(shredder.global_position - _player.global_position))
		await physics_frames(1)
		if shredder.state != was:
			windups += 1 if shredder.state == Shredder.State.CHEW_WINDUP else 0
			was = shredder.state
	Input.action_release(&"punch")
	await seconds(0.6)
	check(windups >= 1, "control: he began his chew: %d" % windups)
	check_eq(shredder.chews_hit, windups, "every chew begun lands on the hero who fights him")
	return true
