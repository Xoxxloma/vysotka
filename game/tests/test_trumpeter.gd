## The trumpeter (84.1, the plan's §2.2 numbers): a warning of 0.8 s, then a cone of 8 m x 40°;
## the hero in it takes 16 once a blast and a push, an enemy in it nothing (no friendly fire);
## an elite blasts twice; his place at a wall has a hazard on his cone's line (tier4.md §1).
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const TRUMPETER_SCENE := preload("res://enemies/trumpeter.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_trumpeter"

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	AttackTokens.clear()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A room `size` with `barrels` on its floor, the hero standing at `hero`.
func _begin(size: Vector2, hero: Vector3, barrels: PackedVector2Array = PackedVector2Array()) -> void:
	# He blasts on his first tick, not trumpet/first after he came: the tests wait less.
	_knob(&"trumpet/first", 0.0)
	var layout := RoomLayout.new()
	layout.id = &"trumpet_room"
	layout.size = size
	layout.player_spawn = Vector2(hero.x, hero.z)
	layout.barrels = barrels
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)
	_player.control_enabled = false


func _trumpeter(at: Vector3, elite: bool = false) -> Trumpeter:
	var trumpeter := TRUMPETER_SCENE.instantiate() as Trumpeter
	if elite:
		trumpeter.make_elite()
	trumpeter.setup(_player, _arena.nav)
	trumpeter.position = at
	_arena.add_child(trumpeter)
	return trumpeter


## A creep standing still (no target) at `at`.
func _creep(at: Vector3) -> Enemy:
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, null)
	creep.position = at
	add_node(creep)
	return creep


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += 1.0 / 60.0
	return condition.call()


## The warning 0.8 s with the cone on the floor, then one blast: the hero 16, once.
func test_the_warning_then_the_hero_takes_16_once_a_blast() -> bool:
	_begin(Vector2(30.0, 30.0), Vector3(0.0, 0.0, -6.0))
	var trumpeter := _trumpeter(Vector3.ZERO)
	check(await _until(func() -> bool: return trumpeter.is_warning(), 0.5), "the hero 6 m away in his line: the warning")
	var hp := _player.health.hp
	var began := 0.0
	while trumpeter.is_warning() and began < 2.0:
		check(trumpeter.telegraph.visible, "the cone on the floor while it warns")
		await physics_frames(1)
		began += 1.0 / 60.0
	check_near(began, 0.8, "the warning 0.8 s", 0.05)
	check_eq(trumpeter.blasts, 1, "then the blast")
	await seconds(0.5)
	check_near(hp - _player.health.hp, 16.0, "the hero took 16 once", 0.01)
	check_eq(trumpeter.hero_hits, 1, "one hit")
	return true


## No friendly fire: an enemy in the cone, between him and the hero, is neither moved nor hurt;
## the hero is pushed away from him.
func test_an_enemy_in_the_cone_is_not_moved_nor_hurt() -> bool:
	_begin(Vector2(30.0, 30.0), Vector3(0.0, 0.0, -7.0))
	var creep := _creep(Vector3(0.0, 0.0, -3.0))
	await physics_frames(2)
	var hp := creep.health.hp
	var trumpeter := _trumpeter(Vector3.ZERO)
	var from := creep.global_position
	var hero_from := _player.global_position
	check(await _until(func() -> bool: return trumpeter.blasts > 0, 1.5), "he blasts")
	await seconds(1.0)
	check_eq(trumpeter.hero_hits, 1, "control: the hero in the cone hit")
	check(_player.global_position.z < hero_from.z - 0.5, "the hero pushed away from him")
	check_near(Enemy.flat_distance(creep.global_position, from), 0.0, "the enemy not moved", 0.05)
	check_near(creep.health.hp, hp, "the enemy not hurt", 0.01)
	return true


## An elite blasts twice in a row, the hero hit by each.
func test_an_elite_blasts_twice() -> bool:
	_begin(Vector2(30.0, 30.0), Vector3(0.0, 0.0, -6.0))
	# The second blast comes 1.2 s after the first: no hurt i-frames between them to hide it.
	_knob(&"player/hurt_invuln", 0.0)
	var trumpeter := _trumpeter(Vector3.ZERO, true)
	var hp := _player.health.hp
	check(await _until(func() -> bool: return trumpeter.blasts >= 2, 3.0), "two blasts")
	await seconds(0.3)
	check_eq(trumpeter.blasts, 2, "two in a row, then the cooldown")
	var scale := Tuning.f(&"elite/damage_scale", Enemy.BASE_TUNING[&"elite/damage_scale"])
	check_near(hp - _player.health.hp, 2.0 * 16.0 * scale, "16 an elite's each", 0.01)
	return true


## His place: at a wall, the hero 6-10 m from it, a hazard (a barrel) on his cone's line 6-10 m
## ahead. No wall is 6-10 m ahead of any place in this room, and the place nearest his start
## has the barrel out of its reach: he walks past it for the barrel.
func test_he_stands_at_a_wall_with_a_hazard_on_his_line() -> bool:
	var barrel := Vector2(-3.0, -4.0)
	_begin(Vector2(20.0, 12.0), Vector3(0.0, 0.0, -1.0), PackedVector2Array([barrel]))
	# No blast while he walks: the place is what is looked at.
	_knob(&"trumpet/first", 100.0)
	# Not the last of the room (Enemy.is_last_in_room: the last comes on at the hero).
	_creep(Vector3(-8.0, 0.0, -4.5))
	var trumpeter := _trumpeter(Vector3(6.0, 0.0, 4.5))
	check(await _until(func() -> bool:
		return trumpeter.spot() != Vector3.INF and Enemy.flat_distance(trumpeter.global_position, trumpeter.spot()) < 0.5, 6.0), "he walks to his place")
	var at := Vector2(trumpeter.global_position.x, trumpeter.global_position.z)
	var half := _arena.layout.size * 0.5
	var to_wall := minf(half.x - absf(at.x), half.y - absf(at.y))
	check(to_wall < 1.5, "at a wall: %.2f m from it" % to_wall)
	var hero := Vector2(_player.global_position.x, _player.global_position.z)
	var aim := hero - at
	check(aim.length() >= 6.0 - 0.3 and aim.length() <= 10.0 + 0.3, "the hero 6-10 m away: %.2f" % aim.length())
	var to_barrel := barrel - at
	# Its body's near side counts (a square of 0.8 m round its point: 0.6 m to its corner).
	check(to_barrel.length() >= 6.0 - 0.6 and to_barrel.length() <= 10.0 + 0.6, "the barrel 6-10 m ahead: %.2f" % to_barrel.length())
	check(rad_to_deg(absf(aim.angle_to(to_barrel))) <= 20.0 + 3.0, "the barrel in his cone: %.1f°" % rad_to_deg(absf(aim.angle_to(to_barrel))))
	return true
