## Task 110 (rules §7.4, the author: «убрать френдли файер у крипов — не один раз писал!!»;
## 22.12: «пусть не будет френдли файера вообще у врагов»): an enemy's blow hurts and
## pushes no enemy - the brute's slam spares every enemy in its circle, the hero in it
## is hit as ever. Numbers are the rules', not the code's.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
## A 20 x 20 m room: walls at x, z = ±10; the shaft x -1.5..1.5, z -10..-7.
const SHAFT := Rect2(-1.5, -10.0, 3.0, 3.0)
## Rules §7 and the Numbers.
const TELEGRAPH := 0.8
const CREEP_HP := 30.0
const SLAM_SOURCE := &"scene_brute"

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


## Task 110, 60.2: the slam spares every enemy in the circle - unhurt, not pushed;
## the hero in it is hit as ever.
func test_the_slam_spares_every_enemy_in_the_circle() -> bool:
	# The measures of this test are the scene's brute's (task 14, §8ж.4 grows it with its zones).
	Tuning.add_modifier(SLAM_SOURCE, &"brute/scale", Tuning.Op.SET, 1.0)
	_begin()
	var centre := Vector3(0.0, 0.0, 3.0)
	var creep := _enemy(CREEP_SCENE, centre + Vector3(2.0, 0.0, 0.0))
	var other_brute := _enemy(BRUTE_SCENE, centre + Vector3(1.8, 0.0, -1.8))
	var brute := _slamming_brute(centre, centre + Vector3(0.0, 0.0, 2.0))
	await physics_frames(4)
	check(brute.state == Brute.State.TELEGRAPH, "control: the brute winds up its slam")
	var creep_from := creep.global_position
	await seconds(TELEGRAPH + 0.4)
	check(_hits_on(creep).is_empty() and _hits_on(other_brute).is_empty(), "task 110: the enemies in the circle are untouched")
	check_near(creep.health.hp, CREEP_HP, "the creep's health whole", 0.001)
	check(Enemy.flat_distance(creep.global_position, creep_from) < 0.2, "and it is not pushed")
	check(_player.health.hp < _player.health.max_hp, "control: the player was hit")
	_end()
	return true


func cleanup() -> void:
	Tuning.remove_modifiers(SLAM_SOURCE)
	super.cleanup()
