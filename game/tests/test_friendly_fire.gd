## Task 110 (rules §7.4, the author: «убрать френдли файер у крипов — не один раз писал!!»):
## by default (`enemy/friendly_fire` 0) an enemy's blow hurts and pushes no enemy -
## the brute's slam even with `brute/friendly_fire` on. The knob at 1 is the old way
## (rules §7, D-038): 25 and a push of 8 m/s outward to every enemy in the circle,
## which may send them into a wall (§2.15) or down the shaft (§2.14) - the tests of
## that way turn both knobs on. Numbers are the rules', not the code's.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
## A 20 x 20 m room: walls at x, z = ±10; the shaft x -1.5..1.5, z -10..-7.
const SHAFT := Rect2(-1.5, -10.0, 3.0, 3.0)
const CREEP_RADIUS := 0.4
## Rules §7 and the Numbers.
const SLAM_DAMAGE := 25.0
const SLAM_PUSH := 8.0
const SLAM_RADIUS := 3.2
const TELEGRAPH := 0.8
## §8яш.1 (task 64.10): the wall's blow 30 + the m/s over 6 - 7.2 m/s into the wall here.
const WALL_SLAM := 31.2
const CREEP_HP := 30.0
const BRUTE_HP := 120.0

var _player: Player
var _arena: Arena
## Instance id -> the hits it took.
var _hits: Dictionary[int, Array] = {}
var _fell: Array[int] = []


func _begin(obstacles: Array[Rect2] = []) -> void:
	Tuning.remove_modifiers(&"test")
	var layout := RoomLayout.new()
	layout.id = &"friendly_fire_room"
	layout.size = Vector2(20.0, 20.0)
	layout.player_spawn = Vector2(0.0, 8.0)
	layout.shaft = SHAFT
	layout.obstacles = obstacles
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_hits = {}
	_fell = []
	Events.enemy_hit.connect(_on_hit)
	Events.enemy_fell.connect(_on_fell)


func _end() -> void:
	Events.enemy_hit.disconnect(_on_hit)
	Events.enemy_fell.disconnect(_on_fell)
	Tuning.remove_modifiers(&"test")


func _on_hit(enemy: Node3D, hit: HitInfo) -> void:
	var id := enemy.get_instance_id()
	if not _hits.has(id):
		_hits[id] = []
	_hits[id].append(hit)


func _on_fell(enemy: Node3D, _at: Vector3) -> void:
	_fell.append(enemy.get_instance_id())


func _hits_on(enemy: Node3D, tag: StringName = &"") -> Array[HitInfo]:
	var out: Array[HitInfo] = []
	for hit: HitInfo in _hits.get(enemy.get_instance_id(), []):
		if hit.tag == tag:
			out.append(hit)
	return out


func _spawn_player(at: Vector3) -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = at
	add_node(_player)


func _enemy(scene: PackedScene, at: Vector3, target: Node3D = null, elite: bool = false) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(target, null)
	enemy.position = at
	if elite:
		enemy.make_elite()
	add_node(enemy)
	return enemy


## A brute 2 m from the player: it slams at once, where it stands.
func _slamming_brute(at: Vector3, player_at: Vector3) -> Brute:
	_spawn_player(player_at)
	return _enemy(BRUTE_SCENE, at, _player) as Brute


## The old way (both knobs on, task 110): the slam hurts and pushes its own.
func test_with_the_knob_on_the_slam_hurts_and_pushes_every_enemy_in_the_circle() -> bool:
	_slam_close()
	_begin()
	var centre := Vector3(0.0, 0.0, 3.0)
	var east := _enemy(CREEP_SCENE, centre + Vector3(2.5, 0.0, 0.0))
	var west := _enemy(CREEP_SCENE, centre + Vector3(-2.5, 0.0, 0.0))
	var outside := _enemy(CREEP_SCENE, centre + Vector3(0.0, 0.0, -SLAM_RADIUS - 0.4))
	var other_brute := _enemy(BRUTE_SCENE, centre + Vector3(1.8, 0.0, -1.8))
	var brute := _slamming_brute(centre, centre + Vector3(0.0, 0.0, 2.0))
	await physics_frames(4)
	check(brute.state == Brute.State.TELEGRAPH, "control: the brute winds up its slam")
	var east_from := east.global_position
	await seconds(TELEGRAPH + 0.1)
	for victim: Enemy in [east, west, other_brute]:
		var hits := _hits_on(victim)
		check_eq(hits.size(), 1, "§7 %s in the circle is hit once" % victim.role)
		if hits.size() == 1:
			check_near(hits[0].amount, SLAM_DAMAGE, "§7 for 25", 0.001)
			check_eq(hits[0].kind, HitInfo.KIND_AREA, "a blow over an area")
			check(hits[0].source == brute, "the brute's")
			check_near(hits[0].knockback, SLAM_PUSH, "§7 pushed at 8 m/s", 0.001)
			var outward := (Enemy.flat(victim.global_position) - centre).normalized()
			check(hits[0].direction.dot(outward) > 0.95, "outward from the centre")
	check_near(east.health.hp, CREEP_HP - SLAM_DAMAGE, "25 off a creep")
	check_near(other_brute.health.hp, BRUTE_HP - SLAM_DAMAGE, "and off another brute")
	await seconds(0.4)
	# 8² / (2·30) = 1.07 m for a creep.
	check_near(Enemy.flat_distance(east.global_position, east_from), 1.07, "a creep flies about a metre", 0.15)
	check(_hits_on(outside).is_empty(), "an enemy outside the circle is untouched")
	check(_hits_on(brute).is_empty(), "the brute does not hit itself")
	_end()
	return true


## Task 110: by default the slam spares every enemy in the circle - unhurt, not
## pushed - with brute/friendly_fire on too; the hero in it is hit as ever.
func test_by_default_the_slam_spares_every_enemy_in_the_circle() -> bool:
	_slam_close()
	_begin()
	Tuning.remove_modifiers(FRIENDLY_SOURCE)
	var centre := Vector3(0.0, 0.0, 3.0)
	var creep := _enemy(CREEP_SCENE, centre + Vector3(2.0, 0.0, 0.0))
	var other_brute := _enemy(BRUTE_SCENE, centre + Vector3(1.8, 0.0, -1.8))
	_slamming_brute(centre, centre + Vector3(0.0, 0.0, 2.0))
	await physics_frames(2)
	var creep_from := creep.global_position
	await seconds(TELEGRAPH + 0.4)
	check(_hits_on(creep).is_empty() and _hits_on(other_brute).is_empty(), "task 110: the enemies in the circle are untouched")
	check_near(creep.health.hp, CREEP_HP, "the creep's health whole", 0.001)
	check(Enemy.flat_distance(creep.global_position, creep_from) < 0.2, "and it is not pushed")
	check(_player.health.hp < _player.health.max_hp, "control: the player was hit")
	_end()
	return true


## Task 60.2 (the author: «скорее всего френдли файер их можно убрать … а своих
## бьют»): by default (`brute/friendly_fire` 0) its slam spares its own; the hero
## in the circle is hit as ever.
func test_the_brute_s_slam_spares_its_own_by_default() -> bool:
	Tuning.add_modifier(SLAM_SOURCE, &"brute/slam_close", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SLAM_SOURCE, &"brute/scale", Tuning.Op.SET, 1.0)
	_begin()
	var centre := Vector3(0.0, 0.0, 3.0)
	var creep := _enemy(CREEP_SCENE, centre + Vector3(2.5, 0.0, 0.0))
	var brute := _slamming_brute(centre, centre + Vector3(0.0, 0.0, 2.0))
	await physics_frames(4)
	check(brute.state == Brute.State.TELEGRAPH, "control: the brute winds up its slam")
	await seconds(TELEGRAPH + 0.2)
	check(_hits_on(creep).is_empty(), "task 60.2: the creep in the circle is untouched")
	check(_player.health.hp < _player.health.max_hp, "control: the player was hit")
	_end()
	return true


func test_a_wall_or_an_obstacle_shields_an_enemy() -> bool:
	_slam_close()
	# A block 2 x 1 m between the brute and a creep 3 m away.
	_begin([Rect2(-1.0, -0.5, 2.0, 1.0)] as Array[Rect2])
	var centre := Vector3(0.0, 0.0, 2.0)
	var behind := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.0))
	var beside := _enemy(CREEP_SCENE, centre + Vector3(2.5, 0.0, 0.0))
	_slamming_brute(centre, centre + Vector3(0.0, 0.0, 2.0))
	await seconds(TELEGRAPH + 0.2)
	check(_hits_on(behind).is_empty(), "behind the block the creep is untouched")
	check_eq(_hits_on(beside).size(), 1, "control: the one in the open is hit")
	_end()
	return true


func test_the_slam_sends_its_own_down_the_shaft() -> bool:
	_slam_close()
	_begin()
	# A creep 0.15 m before the edge of the shaft, 2.85 m north of the brute:
	# 8 m/s is still 7.4 m/s at the edge, over the 6 that takes it down.
	var brute_at := Vector3(0.0, 0.0, -4.0)
	var falling := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, SHAFT.end.y + 0.15))
	var falling_id := falling.get_instance_id()
	_slamming_brute(brute_at, brute_at + Vector3(0.0, 0.0, 2.0))
	await seconds(TELEGRAPH + 0.3)
	check_eq(_fell, [falling_id] as Array[int], "§2.14 knocked over the edge by the slam, the creep falls")
	_end()
	return true


func test_the_slam_sends_its_own_into_a_wall() -> bool:
	_slam_close()
	_begin()
	# An elite creep 0.2 m from the east wall, 1.6 m east of the brute: 7.2 m/s into the wall.
	var brute_at := Vector3(7.8, 0.0, 5.0)
	var slammed := _enemy(CREEP_SCENE, Vector3(10.0 - CREEP_RADIUS - 0.2, 0.0, 5.0), null, true)
	var hp := slammed.health.hp
	var brute := _slamming_brute(brute_at, brute_at + Vector3(-1.2, 0.0, 1.6))
	await seconds(TELEGRAPH + 0.3)
	var walls := _hits_on(slammed, Enemy.WALL_TAG)
	check_eq(walls.size(), 1, "§2.15 knocked into the wall by the slam: the wall's blow")
	if walls.size() == 1:
		check(walls[0].source == brute and walls[0].kind == HitInfo.KIND_AREA, "blamed on the brute, not the player")
	check_near(slammed.health.hp, hp - SLAM_DAMAGE - WALL_SLAM, "25 and the wall's 31.2 (7.2 m/s into it)", 0.8)
	_end()
	return true


func test_enemies_in_takes_the_polygon_and_the_line_of_sight() -> bool:
	_begin([Rect2(-1.0, -0.5, 2.0, 1.0)] as Array[Rect2])
	Tuning.add_modifier(&"test", &"enemy/friendly_fire", Tuning.Op.SET, 1.0)
	var finder := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, 3.0))
	var inside := _enemy(CREEP_SCENE, Vector3(3.0, 0.0, 3.0))
	var outside := _enemy(CREEP_SCENE, Vector3(6.0, 0.0, 3.0))
	var hidden := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -1.5))
	var spawning := _enemy(CREEP_SCENE, Vector3(-3.0, 0.0, 3.0))
	spawning.spawn_in(5.0)
	await physics_frames(2)
	var strip := PackedVector3Array([Vector3(-4.0, 0.0, -3.0), Vector3(4.0, 0.0, -3.0), Vector3(4.0, 0.0, 4.0), Vector3(-4.0, 0.0, 4.0)])
	var found := finder.enemies_in(strip)
	check(found.has(inside) and found.has(hidden), "inside the polygon")
	check(not found.has(outside), "not outside it")
	check(not found.has(finder), "never the one who asks")
	check(not found.has(spawning), "nor one under its spawn mark")
	var seen := finder.enemies_in(strip, finder.global_position)
	check(seen.has(inside) and not seen.has(hidden), "with an origin: not behind a wall")
	Tuning.add_modifier(&"test", &"enemy/friendly_fire", Tuning.Op.SET, 0.0)
	check(finder.enemies_in(strip).is_empty(), "nobody while enemy/friendly_fire is 0 (task 110: the default)")
	_end()
	return true


## The brute's slam round itself is off since task 4 (`brute/slam_close` 0):
## the tests of it switch it on for themselves.
const SLAM_SOURCE := &"legacy_slam"
## Task 110: the old way's knob, on for the tests of it (_begin() keeps it).
const FRIENDLY_SOURCE := &"friendly_fire_on"


func _slam_close() -> void:
	Tuning.add_modifier(SLAM_SOURCE, &"brute/slam_close", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SLAM_SOURCE, &"brute/friendly_fire", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(FRIENDLY_SOURCE, &"enemy/friendly_fire", Tuning.Op.SET, 1.0)
	# The measures of these tests are the scene's brute's (task 14, §8ж.4 grows
	# it with its zones: test_brute_size).
	Tuning.add_modifier(SLAM_SOURCE, &"brute/scale", Tuning.Op.SET, 1.0)


func cleanup() -> void:
	Tuning.remove_modifiers(SLAM_SOURCE)
	Tuning.remove_modifiers(FRIENDLY_SOURCE)
	super.cleanup()
