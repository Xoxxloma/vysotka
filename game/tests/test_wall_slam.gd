## The slam into a wall (rules §2.15, D-038): an enemy knocked into a wall or an
## obstacle faster than `enemy/wall_slam_speed` (times its knockback scale) takes
## `enemy/wall_slam_damage` and `enemy/wall_slam_stun`, once a push; a thrown
## enemy takes only its own landing. Numbers are the rules', not the code's.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
## A 20 x 20 m room: the inner faces of its walls at x = ±10 and z = ±10. The
## shaft in the middle of the far wall: x -1.5..1.5, z -10..-7. A 2 x 2 m
## obstacle in the west half: x -7..-5, z -1..1.
const SHAFT := Rect2(-1.5, -10.0, 3.0, 3.0)
const OBSTACLE := Rect2(-7.0, -1.0, 2.0, 2.0)
const CREEP_RADIUS := 0.4
const BRUTE_RADIUS := 0.65
## Rules §2.15 and the Numbers.
const SLAM_SPEED := 6.0
const SLAM_DAMAGE := 15.0
const SLAM_STUN := 0.6
const BRUTE_PUSH_SCALE := 0.25
const CREEP_HP := 30.0
const BRUTE_HP := 120.0
const THROW_DAMAGE := 25.0

var _arena: Arena
var _player: Player
var _slams: Array[HitInfo] = []
var _slammed: Array[Node3D] = []


## Rules §8д.21 (task 13): about the old presets (the grab, step 1) - pinned.
func pinned() -> Dictionary:
	return OLD_PRESETS


func _begin() -> void:
	Tuning.remove_modifiers(&"test")
	var layout := RoomLayout.new()
	layout.id = &"wall_slam_room"
	layout.size = Vector2(20.0, 20.0)
	layout.player_spawn = Vector2(0.0, 8.0)
	layout.shaft = SHAFT
	layout.obstacles = [OBSTACLE] as Array[Rect2]
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3(8.0, 0.0, 8.0)
	add_node(_player)
	_slams = []
	_slammed = []
	Events.wall_slammed.connect(_on_slammed)


func _end() -> void:
	Events.wall_slammed.disconnect(_on_slammed)
	Tuning.remove_modifiers(&"test")


func _on_slammed(enemy: Node3D, hit: HitInfo) -> void:
	_slammed.append(enemy)
	_slams.append(hit)


func _enemy(scene: PackedScene, at: Vector3, elite: bool = false) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	if elite:
		enemy.make_elite()
	add_node(enemy)
	return enemy


## A punch of 1 from the player that pushes along `direction` at `speed`.
func _punch(enemy: Enemy, direction: Vector3, speed: float, kind: StringName = HitInfo.KIND_MELEE, source: Node = null) -> void:
	enemy.hurtbox.take_hit(HitInfo.make(1.0, kind, source if source != null else _player, direction.normalized(), speed))


func test_the_numbers_are_the_rules() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3.ZERO)
	await physics_frames(1)
	check_near(creep.tune(&"enemy/wall_slam_speed"), SLAM_SPEED, "enemy/wall_slam_speed")
	check_near(creep.tune(&"enemy/wall_slam_damage"), SLAM_DAMAGE, "enemy/wall_slam_damage")
	check_near(creep.tune(&"enemy/wall_slam_stun"), SLAM_STUN, "enemy/wall_slam_stun")
	_end()
	return true


func test_a_finisher_into_a_wall_slams_once() -> bool:
	_begin()
	# 1.2 m of floor to the far wall: the finisher's 12 m/s is still 8.5 m/s at the wall.
	var creep := _enemy(CREEP_SCENE, Vector3(5.0, 0.0, -10.0 + CREEP_RADIUS + 1.2))
	await physics_frames(3)
	_punch(creep, Vector3.FORWARD, 12.0)
	await seconds(0.3)
	check_eq(_slams.size(), 1, "one slam")
	check_near(creep.health.hp, CREEP_HP - 1.0 - SLAM_DAMAGE, "the punch and the wall's 15")
	check(creep.is_stunned(), "stunned by the wall")
	if _slams.size() == 1:
		check(_slammed[0] == creep, "the event names the enemy")
		check_eq(_slams[0].tag, Enemy.WALL_TAG, "the blow is the wall's")
		check_eq(_slams[0].kind, HitInfo.KIND_MELEE, "of the kind of the push")
		check(_slams[0].source == _player, "and of its source: the player")
	await seconds(SLAM_STUN - 0.3 - 0.1)
	check(creep.is_stunned(), "stunned for 0.6 s")
	await seconds(0.2)
	check(not creep.is_stunned(), "and no longer")
	check_eq(_slams.size(), 1, "pressed against the wall, it is not slammed again")
	_end()
	return true


func test_too_slow_or_too_far_there_is_no_slam() -> bool:
	_begin()
	# 5 m/s against a wall 2 cm away: under the 6 m/s.
	var slow := _enemy(CREEP_SCENE, Vector3(10.0 - CREEP_RADIUS - 0.02, 0.0, 3.0))
	# The finisher from 3.5 m: the push fades before the wall (12² / 2·30 = 2.4 m).
	var far := _enemy(CREEP_SCENE, Vector3(-10.0 + CREEP_RADIUS + 3.5, 0.0, 6.0))
	# Just over the threshold, 2 cm from the wall.
	var fast := _enemy(CREEP_SCENE, Vector3(3.0, 0.0, 10.0 - CREEP_RADIUS - 0.02))
	await physics_frames(3)
	_punch(slow, Vector3.RIGHT, 5.0)
	_punch(far, Vector3.LEFT, 12.0)
	_punch(fast, Vector3.BACK, 6.5)
	await seconds(0.5)
	check_near(slow.health.hp, CREEP_HP - 1.0, "5 m/s into a wall: only the punch")
	check_near(far.health.hp, CREEP_HP - 1.0, "a push that dies before the wall: only the punch")
	check_near(fast.health.hp, CREEP_HP - 1.0 - SLAM_DAMAGE, "6.5 m/s into a wall: the slam")
	check_eq(_slammed, [fast] as Array[Node3D], "only the fast one is slammed")
	_end()
	return true


func test_a_push_that_grazes_the_wall_slides_along_it() -> bool:
	_begin()
	# 12 m/s, but only 4 m/s of it into the wall: the rest slides along it.
	var grazing := _enemy(CREEP_SCENE, Vector3(10.0 - CREEP_RADIUS - 0.02, 0.0, 6.0))
	# 12 m/s with 8 m/s of it into the wall.
	var steep := _enemy(CREEP_SCENE, Vector3(-10.0 + CREEP_RADIUS + 0.02, 0.0, 6.0))
	await physics_frames(3)
	_punch(grazing, Vector3(4.0, 0.0, -sqrt(144.0 - 16.0)), 12.0)
	_punch(steep, Vector3(-8.0, 0.0, -sqrt(144.0 - 64.0)), 12.0)
	await seconds(0.5)
	check_near(grazing.health.hp, CREEP_HP - 1.0, "4 m/s into the wall: no slam")
	check(grazing.global_position.z < 4.5, "it slid along the wall")
	check_near(steep.health.hp, CREEP_HP - 1.0 - SLAM_DAMAGE, "8 m/s into the wall: the slam")
	_end()
	return true


func test_one_slam_a_push_even_into_a_corner() -> bool:
	_begin()
	# An elite (60 hp) 0.3 m from both walls of the north-east corner.
	var creep := _enemy(CREEP_SCENE, Vector3(10.0 - CREEP_RADIUS - 0.3, 0.0, -10.0 + CREEP_RADIUS + 0.3), true)
	await physics_frames(3)
	var hp := creep.health.hp
	_punch(creep, Vector3(1.0, 0.0, -1.0), 12.0)
	await seconds(0.4)
	check_eq(_slams.size(), 1, "into the corner, two walls: one slam")
	check_near(creep.health.hp, hp - 1.0 - SLAM_DAMAGE, "15 once")
	await seconds(0.4)
	# A new push is a new slam.
	_punch(creep, Vector3.RIGHT, 12.0)
	await seconds(0.3)
	check_eq(_slams.size(), 2, "the next push slams it again")
	check_near(creep.health.hp, hp - 2.0 - 2.0 * SLAM_DAMAGE, "15 more")
	_end()
	return true


func test_the_brute_slams_at_a_quarter_of_the_speed() -> bool:
	_begin()
	var hit := _enemy(BRUTE_SCENE, Vector3(10.0 - BRUTE_RADIUS - 0.02, 0.0, 3.0))
	var held := _enemy(BRUTE_SCENE, Vector3(-10.0 + BRUTE_RADIUS + 0.02, 0.0, 3.0))
	await physics_frames(3)
	check_near(hit.tune(&"brute/knockback_scale"), BRUTE_PUSH_SCALE, "the brute is pushed four times weaker")
	# 8 m/s x 0.25 = 2 m/s: over 6 x 0.25 = 1.5. 4 m/s x 0.25 = 1 m/s: under.
	_punch(hit, Vector3.RIGHT, 8.0)
	_punch(held, Vector3.LEFT, 4.0)
	await seconds(0.3)
	check_near(hit.health.hp, BRUTE_HP - 1.0 - SLAM_DAMAGE, "2 m/s into a wall slams a brute")
	check_near(held.health.hp, BRUTE_HP - 1.0, "1 m/s does not")
	check_eq(_slammed, [hit] as Array[Node3D], "the event for the brute: its stance counts it")
	_end()
	return true


func test_a_thrown_enemy_takes_only_its_landing() -> bool:
	_begin()
	var creep := _enemy(CREEP_SCENE, Vector3(-3.0, 0.0, -7.0))
	await physics_frames(3)
	creep.throw_along(Vector3.FORWARD)
	await seconds(0.6)
	check_near(creep.health.hp, CREEP_HP - THROW_DAMAGE, "flown into the wall: its 25 and nothing more")
	check(_slams.is_empty(), "no slam")
	_end()
	return true


func test_an_obstacle_is_a_wall_the_shaft_and_bodies_are_not() -> bool:
	_begin()
	# East of the obstacle, 1 m off its face, pushed west.
	var creep := _enemy(CREEP_SCENE, Vector3(OBSTACLE.end.x + CREEP_RADIUS + 1.0, 0.0, 0.0))
	# A brute 2 cm before the edge of the shaft, pushed into it at 3 m/s: a wall
	# would slam it (1.5 m/s), the edge does not.
	var brute := _enemy(BRUTE_SCENE, Vector3(0.0, 0.0, SHAFT.end.y + BRUTE_RADIUS + 0.02))
	# A creep pushed into a standing brute.
	var wall_of_meat := _enemy(BRUTE_SCENE, Vector3(5.0, 0.0, 3.0))
	var into_brute := _enemy(CREEP_SCENE, Vector3(5.0 - BRUTE_RADIUS - CREEP_RADIUS - 0.3, 0.0, 3.0))
	await physics_frames(3)
	_punch(creep, Vector3.LEFT, 12.0)
	_punch(brute, Vector3.FORWARD, 12.0)
	_punch(into_brute, Vector3.RIGHT, 12.0)
	await seconds(0.4)
	check_near(creep.health.hp, CREEP_HP - 1.0 - SLAM_DAMAGE, "an obstacle is a wall")
	check_near(brute.health.hp, BRUTE_HP - 1.0, "the edge of the shaft is no wall")
	check(not _arena.shaft_at(brute.global_position), "and it holds the brute")
	check_near(into_brute.health.hp, CREEP_HP - 1.0, "a body is no wall")
	check_near(wall_of_meat.health.hp, BRUTE_HP, "nor is it hurt")
	check_eq(_slammed, [creep] as Array[Node3D], "one slam: the obstacle's")
	_end()
	return true


func test_the_slam_is_the_damage_of_whoever_pushed() -> bool:
	_begin()
	Tuning.add_modifier(&"test", &"player/damage_scale", Tuning.Op.MUL, 2.0)
	var pushed_by_player := _enemy(CREEP_SCENE, Vector3(10.0 - CREEP_RADIUS - 0.5, 0.0, 0.0), true)
	var pushed_by_brute := _enemy(CREEP_SCENE, Vector3(-10.0 + CREEP_RADIUS + 0.5, 0.0, 6.0), true)
	var brute := _enemy(BRUTE_SCENE, Vector3(0.0, 0.0, 6.0))
	await physics_frames(3)
	var hp := pushed_by_player.health.hp
	_punch(pushed_by_player, Vector3.RIGHT, 12.0)
	_punch(pushed_by_brute, Vector3.LEFT, 12.0, HitInfo.KIND_AREA, brute)
	await seconds(0.3)
	# The push itself is a plain 1 here; the wall's blow is made by the game.
	check_near(pushed_by_player.health.hp, hp - 1.0 - 2.0 * SLAM_DAMAGE, "sent by the player: scaled like every blow of theirs")
	check_near(pushed_by_brute.health.hp, hp - 1.0 - SLAM_DAMAGE, "sent by an enemy: plain 15")
	check_eq(_slams.size(), 2, "two slams")
	for index in _slams.size():
		if _slammed[index] == pushed_by_brute:
			check_eq(_slams[index].kind, HitInfo.KIND_AREA, "of the kind of the brute's blow")
			check(_slams[index].source == brute, "blamed on the brute")
	_end()
	return true
