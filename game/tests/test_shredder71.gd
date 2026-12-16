## Task 71 (rules §8ях.8; the author's `tasks/tier3.md`: «2 с затягивает к себе
## героя и бумаги вокруг, затем удар-«жевок» по тому, кто вплотную»; «рывок
## против тяги или бить сзади, пока затягивает»). The shredder: the pull draws
## the hero to him over 2 s, then the chew 28; out of his reach the pull is over,
## no chew; a hit from behind in the pull cuts it, one from the front does not;
## one shredder pulls at once.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const SHREDDER_SCENE := preload("res://enemies/shredder.tscn")
const SOURCE := &"test_shredder71"

var _arena: Arena
var _player: Player


func cleanup() -> void:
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
	_player.control_enabled = false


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


func test_the_numbers() -> bool:
	var numbers := {&"shredder/pull_sec": 2.0, &"shredder/hp": 90.0, &"shredder/reach": 5.0, &"shredder/chew_damage": 28.0}
	for key: StringName in numbers:
		check_near(Shredder.TUNING[key], float(numbers[key]), "§8ях.8 / the plan %s" % key)
	return true


func test_the_pull_draws_him_in_then_the_chew() -> bool:
	_begin(Vector3(0.0, 0.0, -4.0))
	var shredder := _shredder(Vector3.ZERO)
	check(await _until(func() -> bool: return shredder.is_pulling(), 2.0), "he pulls")
	var from := Enemy.flat_distance(_player.global_position, shredder.global_position)
	var hp := _player.health.hp
	await seconds(1.0)
	var now := Enemy.flat_distance(_player.global_position, shredder.global_position)
	check(from - now > 2.0, "drawn in: %.2f -> %.2f m" % [from, now])
	check(await _until(func() -> bool: return shredder.state == Shredder.State.CHEW_WINDUP, 1.5), "2 s, then the chew's windup")
	await seconds(0.6)
	check_near(hp - _player.health.hp, 28.0, "the chew 28", 0.01)
	return true


func test_out_of_his_reach_no_chew() -> bool:
	_begin(Vector3(0.0, 0.0, -4.0))
	var shredder := _shredder(Vector3.ZERO)
	check(await _until(func() -> bool: return shredder.is_pulling(), 2.0), "he pulls")
	var hp := _player.health.hp
	_player.teleport(Vector3(0.0, 0.0, -8.0))
	await physics_frames(2)
	check(not shredder.is_pulling(), "out of his reach: over")
	await seconds(1.0)
	check_near(hp - _player.health.hp, 0.0, "no chew", 0.01)
	return true


func test_a_hit_from_behind_cuts_from_the_front_not() -> bool:
	_begin(Vector3(0.0, 0.0, -4.0))
	var shredder := _shredder(Vector3.ZERO)
	check(await _until(func() -> bool: return shredder.is_pulling(), 2.0), "he pulls")
	shredder.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player))
	await physics_frames(1)
	check(shredder.is_pulling(), "from the front: the pull goes on")
	_player.teleport(Vector3(0.0, 0.0, 1.5))
	await physics_frames(1)
	shredder.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player))
	await physics_frames(1)
	check(not shredder.is_pulling() and shredder.is_stunned(), "from behind: cut, stunned")
	check_eq(shredder.cuts, 1, "counted")
	return true


func test_one_pulls_at_once() -> bool:
	_begin(Vector3(0.0, 0.0, -3.0))
	var one := _shredder(Vector3(-2.0, 0.0, 0.0))
	var two := _shredder(Vector3(2.0, 0.0, 0.0))
	var both := false
	var any := false
	for i in 120:
		await physics_frames(1)
		var a := one.state == Shredder.State.PULL or one.state == Shredder.State.PULL_WINDUP
		var b := two.state == Shredder.State.PULL or two.state == Shredder.State.PULL_WINDUP
		any = any or a or b
		both = both or (a and b)
	check(any, "control: one pulls")
	check(not both, "never two at once")
	return true
