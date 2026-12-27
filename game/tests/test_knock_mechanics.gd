## Rules §8яа.8, §8яа.8а: no grab - tier 2's «thrown» mechanics work by the strong strike's knock
## («Отброшен»: flying from Strike.TAG faster than a wall's blow); the fused takes its blow times
## fused/throw_scale, the press holds it under its outline, a Brigade's worker is stunned by none.
extends TestCase

const SOURCE := &"test_knock_mechanics"
const PLAYER_SCENE := preload("res://player/player.tscn")
const FUSED_SCENE := preload("res://enemies/fused.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")

var _arena: Arena


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _floor() -> Arena:
	_arena = Arena.new()
	add_node(_arena)
	_arena.build(Arena.default_layout())
	return _arena


func _creep(at: Vector3, target: Node3D = null) -> Enemy:
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(target, _arena.nav if _arena != null else null)
	creep.position = at
	add_node(creep)
	creep.health.max_hp = 1000.0
	creep.health.reset()
	return creep


func _strike(enemy: Enemy, direction: Vector3, speed: float = 16.0, tag: StringName = Strike.TAG, source: Node = null) -> void:
	enemy.health.apply_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, source, direction.normalized(), speed, tag))


func test_knocked_by_the_strong_strike_only() -> bool:
	_floor()
	var creep := _creep(Vector3(0.0, 0.0, 0.0))
	await physics_frames(2)
	_strike(creep, Vector3.RIGHT)
	check(creep.is_knocked(), "§8яа.8а the strong strike (16 m/s): knocked")
	creep.clear_knockback()
	_strike(creep, Vector3.RIGHT, 12.0, &"")
	check(not creep.is_knocked(), "§8яа.8а a push of 12 m/s not the strong strike's: no")
	creep.clear_knockback()
	creep.apply_knockback(Vector3.RIGHT * 16.0)
	check(not creep.is_knocked(), "a shove (no strike): no")
	creep.clear_knockback()
	_strike(creep, Vector3.RIGHT)
	for i in 120:
		await physics_frames(1)
		if creep.knockback_velocity().length() < creep.tune(&"enemy/wall_slam_speed"):
			break
	check(not creep.is_knocked(), "slowed under a wall's blow: no more")
	return true


func test_a_knocked_body_hits_the_fused_twice() -> bool:
	_floor()
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.teleport(Vector3(0.0, 0.0, 8.0))
	var fused := FUSED_SCENE.instantiate() as Fused
	fused.setup(player, _arena.nav)
	fused.position = Vector3.ZERO
	add_node(fused)
	fused.health.max_hp = 1000.0
	fused.health.reset()
	var creep := _creep(Vector3(-2.5, 0.0, 0.0))
	await physics_frames(3)
	var hp := fused.health.hp
	_strike(creep, Vector3.RIGHT, 16.0, Strike.TAG, player)
	for i in 60:
		await physics_frames(1)
		if fused.health.hp < hp:
			break
	# §8яш.1: the wall's blow by the speed - 30 to 45 - x2.
	var least := creep.tune(&"enemy/wall_slam_damage") * fused.tune(&"fused/throw_scale")
	var most := creep.tune(&"enemy/wall_slam_max") * fused.tune(&"fused/throw_scale")
	check(hp - fused.health.hp > 0.0, "§8яа.8 a knocked body hits the fused")
	check(hp - fused.health.hp >= least * 0.5 and hp - fused.health.hp <= most * 1.5, "the wall's blow x2 (the hero's damage scale may round it): %.1f" % (hp - fused.health.hp))
	var once := fused.health.hp
	await physics_frames(20)
	check_near(fused.health.hp, once, "once a flight", 0.01)
	# A series' blow: nothing.
	var other := _creep(Vector3(-2.5, 0.0, 1.5))
	await physics_frames(2)
	var before := fused.health.hp
	_strike(other, Vector3(1.0, 0.0, -0.6), 12.0, &"")
	await physics_frames(40)
	check_near(fused.health.hp, before, "§8яа.8а a series' knock: no blow", 0.01)
	return true


func test_a_knocked_body_stuns_no_brigade_worker() -> bool:
	_floor()
	var hero := Node3D.new()
	add_node(hero)
	hero.position = Vector3(8.0, 0.0, 6.0)
	var brigade := (load(Brigade.SCENE) as PackedScene).instantiate() as Brigade
	brigade.target = hero
	add_node(brigade)
	await physics_frames(3)
	var worker := brigade.workers[0]
	var creep := _creep(worker.global_position + Vector3(-2.0, 0.0, 0.0))
	await physics_frames(2)
	_strike(creep, Flat.of(worker.global_position - creep.global_position))
	var stunned := false
	var nearest := INF
	for i in 40:
		await physics_frames(1)
		stunned = stunned or worker.is_stunned()
		nearest = minf(nearest, Flat.distance(creep.global_position, worker.global_position) - creep.body_radius - worker.body_radius)
	check(nearest < 0.3, "control: the body reached it: %.2f m off" % nearest)
	check(not stunned, "§8у.5 a body knocked into a worker does not stun it")
	return true
