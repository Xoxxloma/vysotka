## Rules §8ян.3, task 33.2 (the author's playtest of build task-31d: «хилеры, которые
## статичные: если в течение n времени в их радиусе никого нет — они
## телепортируются ближе к драке»; the lead's numbers) - FusedRegroup: his aura
## empty `fused/regroup_sec` 4 s, he sinks into the floor and grows out by a wall
## or a machine where his aura holds an enemy, the spot nearest the hero but never
## nearer than `fused/regroup_hero_min` 5 m, once in `fused/regroup_every` 8 s;
## under way not hit, no aura; a flash as he goes and as he comes. TestCase pins
## it off (fused/regroup_sec 0): he stays.
## Task 33.6 (the critic, the lead): the run's log keeps each room's fused - where
## he stood, the second he died, his moves.
extends TestCase

const SOURCE := &"test_fused_regroup33"
const FUSED_SCENE := preload("res://enemies/fused.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
## The room 30 x 20: its walls' spots 1 m in (Workforce.WALL_OFF).
const HALF := Vector2(15.0, 10.0)

var _arena: Arena
var _player: Player
var _flashes: int = 0


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The room, the hero at `hero` (untouchable), the fused's close blow off, the
## creeps standing; each flash (a node added to the room's enemies' parent) counted.
func _room(hero: Vector3) -> void:
	_knob(&"fused/strike", 0.0)
	_knob(&"creep/speed", 0.0)
	var layout := RoomLayout.new()
	layout.id = &"regroup_room"
	layout.size = HALF * 2.0
	layout.player_spawn = Vector2(0.0, 9.0)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)
	await physics_frames(2)
	_player.health.invulnerable = true
	_flashes = 0
	_arena.child_entered_tree.connect(func(node: Node) -> void:
		if node.name == AuraLook.BURST_NAME or String(node.name).begins_with("@Node3D"):
			_flashes += 1)


func _enemy(scene: PackedScene, at: Vector3, target: Node3D) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(target, _arena.nav)
	enemy.position = at
	_arena.add_child(enemy)
	return enemy


func _on_a_wall(at: Vector3) -> bool:
	var inner := HALF - Vector2.ONE * Workforce.WALL_OFF
	return is_equal_approx(absf(at.x), inner.x) or is_equal_approx(absf(at.z), inner.y)


func test_alone_he_grows_out_nearer_the_fight() -> bool:
	_knob(&"fused/regroup_sec", 4.0)
	await _room(Vector3(10.0, 0.0, 4.0))
	var creep := _enemy(CREEP_SCENE, Vector3(12.0, 0.0, -8.0), null)
	var fused := _enemy(FUSED_SCENE, Vector3(-13.0, 0.0, -8.0), _player) as Fused
	var was := fused.global_position
	check(Enemy.flat_distance(was, creep.global_position) > fused.aura_radius(), "control: the creep out of his aura")
	await seconds(3.5)
	check_eq(fused.regroup.moves, 0, "33.2 his aura empty 3.5 s: he stays")
	await seconds(0.75)
	check(fused.regroup.moving(), "33.2 empty 4 s: he goes - under way at 4.25 s")
	check_eq(fused.regroup.moves, 0, "33.2 not counted till he grows out at the new spot")
	check(fused.visual.position.y < -0.1, "33.2 he sinks into the floor: %.2f" % fused.visual.position.y)
	check(fused.health.invulnerable, "33.2 under way he is not hit")
	check(not fused.has_aura(), "33.2 under way his aura is out")
	await seconds(1.0)
	check(not fused.regroup.moving(), "33.2 up again by 5.25 s")
	check_eq(fused.regroup.moves, 1, "33.2 one move counted")
	check_near(fused.visual.position.y, 0.0, "33.2 his look back on the floor", 0.01)
	check(not fused.health.invulnerable, "33.2 hit again once up")
	var now := fused.global_position
	check(now.distance_to(was) > 1.0, "33.2 he moved: %s -> %s" % [was.snappedf(0.1), now.snappedf(0.1)])
	check(_on_a_wall(now), "33.2 by a wall (the room has no machine): %s" % now.snappedf(0.1))
	check(Enemy.flat_distance(now, creep.global_position) <= fused.aura_radius(), "33.2 his aura holds the creep from there: %.1f m" % Enemy.flat_distance(now, creep.global_position))
	check(Enemy.flat_distance(now, _player.global_position) >= 5.0 - 0.01, "33.2 no nearer the hero than 5 m: %.1f" % Enemy.flat_distance(now, _player.global_position))
	check(Enemy.flat_distance(now, _player.global_position) < Enemy.flat_distance(was, _player.global_position), "33.2 nearer the hero than before")
	check(Enemy.flat_distance(now, creep.global_position) >= creep.body_radius + fused.body_radius, "33.2 not on the creep")
	check(_flashes >= 2, "33.2 a flash as he went and as he came: %d" % _flashes)
	await physics_frames(2)
	check(fused.aura_members.has(creep), "33.2 his aura holds the creep")
	return true


## Once in 8 s at most; never nearer the hero than 5 m (the creep at the hero's side).
func test_once_in_eight_seconds_and_five_metres_off_the_hero() -> bool:
	_knob(&"fused/regroup_sec", 4.0)
	await _room(Vector3(10.0, 0.0, 4.0))
	var creep := _enemy(CREEP_SCENE, Vector3(10.8, 0.0, 4.0), null)
	var fused := _enemy(FUSED_SCENE, Vector3(-13.0, 0.0, -8.0), _player) as Fused
	await seconds(5.25)
	check_eq(fused.regroup.moves, 1, "control: the first move")
	var first := fused.global_position
	check(Enemy.flat_distance(first, _player.global_position) >= 5.0 - 0.01, "33.2 5 m off the hero at least, the creep at his side: %.1f" % Enemy.flat_distance(first, _player.global_position))
	# Alone again at once: the creep gone far off.
	creep.global_position = Vector3(-12.0, 0.0, 8.0)
	await seconds(5.0)
	check_eq(fused.regroup.moves, 1, "33.2 alone again 5 s, 9.25 s in: no second move within 8 s of the first")
	await seconds(4.0)
	check_eq(fused.regroup.moves, 2, "33.2 the second move after 8 s")
	return true


func test_he_stays_with_no_one_to_heal_and_by_its_knob() -> bool:
	_knob(&"fused/regroup_sec", 4.0)
	await _room(Vector3(10.0, 0.0, 4.0))
	var fused := _enemy(FUSED_SCENE, Vector3(-13.0, 0.0, -8.0), _player) as Fused
	await seconds(6.0)
	check_eq(fused.regroup.moves, 0, "33.2 no enemy in the room: nowhere to go, he stays")
	return true


func test_pinned_off_he_stays() -> bool:
	await _room(Vector3(10.0, 0.0, 4.0))
	_enemy(CREEP_SCENE, Vector3(12.0, 0.0, -8.0), null)
	var fused := _enemy(FUSED_SCENE, Vector3(-13.0, 0.0, -8.0), _player) as Fused
	check_near(fused.tune(&"fused/regroup_sec"), 0.0, "control: TestCase pins it off")
	await seconds(6.0)
	check_eq(fused.regroup.moves, 0, "33.2 fused/regroup_sec 0: he stays")
	return true


## Task 33.6: the room's record - each fused where he stood (x, z), the second he
## died in, his moves; -1 for one alive.
func test_the_log_keeps_the_fused() -> bool:
	await _room(Vector3(10.0, 0.0, 4.0))
	var metrics := FightMetrics.new()
	metrics.attach(_player)
	metrics.begin_run()
	metrics.begin_room("2·5 t2_lathe_hall")
	var dies := _enemy(FUSED_SCENE, Vector3(3.0, 0.0, -4.0), _player) as Fused
	var lives := _enemy(FUSED_SCENE, Vector3(-6.0, 0.0, 5.0), _player) as Fused
	await physics_frames(1)
	metrics.tick(1.0, true)
	metrics.tick(1.5, true)
	dies.health.apply_hit(HitInfo.make(99999.0, HitInfo.KIND_MELEE, _player))
	metrics.tick(0.5, true)
	var record: Array = metrics.room_record().get("fused", [])
	metrics.detach()
	check_eq(record.size(), 2, "33.6 both in the room's record: %s" % [record])
	if record.size() == 2:
		check_eq(record[0]["at"], [3.0, -4.0], "33.6 where the first stood")
		check_near(float(record[0]["died_sec"]), 2.5, "33.6 the second he died in", 0.01)
		check_eq(record[1]["at"], [-6.0, 5.0], "33.6 where the second stood")
		check_near(float(record[1]["died_sec"]), -1.0, "33.6 alive: -1")
		check_eq(int(record[1]["moves"]), 0, "33.6 his moves (33.2)")
	check(is_instance_valid(lives), "control")
	return true
