## What other systems do to any enemy: stun, enrage, elite.
extends TestCase

const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const TARGET_HP := 100.0


func cleanup() -> void:
	Tuning.remove_modifiers(SLAM_SOURCE)
	Tuning.remove_modifiers(&"test_enemy_states")
	super.cleanup()


## Stand-in for the player: a solid body with Health and a Hurtbox on `player_hurtbox`.
class TargetStub:
	extends StaticBody3D

	var health: Health
	var hurtbox: Hurtbox

	func _init() -> void:
		collision_layer = Layers.PLAYER_BODY
		collision_mask = 0
		add_child(_capsule())
		health = Health.new()
		health.name = "Health"
		health.max_hp = TARGET_HP
		add_child(health)
		hurtbox = Hurtbox.new()
		hurtbox.name = "Hurtbox"
		hurtbox.health = health
		hurtbox.collision_layer = Layers.PLAYER_HURTBOX
		hurtbox.collision_mask = 0
		hurtbox.add_child(_capsule())
		add_child(hurtbox)

	func _capsule() -> CollisionShape3D:
		var shape := CapsuleShape3D.new()
		shape.radius = 0.4
		shape.height = 1.8
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position.y = 0.9
		return collider


func _target(at: Vector3) -> TargetStub:
	var stub := TargetStub.new()
	stub.position = at
	add_node(stub)
	return stub


func _spawn(scene: PackedScene, at: Vector3, target: Node3D, elite: bool = false) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(target, null)
	if elite:
		enemy.make_elite()
	enemy.position = at
	add_node(enemy)
	return enemy


func _wait_until(condition: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if condition.call():
			return true
		await physics_frames(1)
	return condition.call()


func test_stunned_enemy_does_not_move_or_attack() -> bool:
	var target := _target(Vector3(0.0, 0.0, -8.0))
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO, target) as Creep
	await seconds(0.2)
	check(creep.global_position.z < -0.5, "control: the creep runs at its target")
	check(not creep.is_stunned(), "not stunned at first")
	creep.stun(0.5)
	check(creep.is_stunned(), "stunned")
	await physics_frames(2)
	var stood_at := creep.global_position
	await seconds(0.4)
	check(creep.is_stunned(), "still stunned at 0.4 s")
	check(creep.global_position.is_equal_approx(stood_at), "it does not move")
	await seconds(0.2)
	check(not creep.is_stunned(), "the stun of 0.5 s is over")
	await seconds(0.3)
	check(creep.global_position.z < stood_at.z - 0.5, "and the creep runs on")
	return true


func test_stun_drops_an_attack_that_has_begun() -> bool:
	_slam_close()
	# A creep in its windup and a brute in its telegraph: modules stun both.
	var target := _target(Vector3(0.0, 0.0, -1.9))
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO, target) as Creep
	check(await _wait_until(func() -> bool: return creep.state == Creep.State.WINDUP, 10), "the creep winds up")
	creep.stun(0.3)
	check(not creep.telegraph.visible, "the creep's telegraph is gone")
	await seconds(0.25)
	check_near(target.health.hp, TARGET_HP, "the creep's blow never lands")
	creep.queue_free()

	target.global_position = Vector3(20.0, 0.0, -2.5)
	var brute := _spawn(BRUTE_SCENE, Vector3(20.0, 0.0, 0.0), target) as Brute
	check(await _wait_until(func() -> bool: return brute.state == Brute.State.TELEGRAPH, 10), "the brute telegraphs")
	# The stun comes 0.2 s before the slam would land (brute/telegraph, 0.8 s since D-038).
	var telegraph := Tuning.f(&"brute/telegraph", 0.0)
	check(telegraph > 0.3, "the default telegraph leaves room for this test")
	await seconds(telegraph - 0.2)
	brute.stun(1.0)
	check(brute.is_stunned(), "a brute is stunned like anybody else")
	check(not brute.telegraph.visible, "its circle is gone")
	await seconds(0.9)
	check_near(target.health.hp, TARGET_HP, "the slam that was 0.2 s away never lands")
	check(brute.is_stunned(), "the brute is helpless for the whole second")
	check(await _wait_until(func() -> bool: return brute.state == Brute.State.TELEGRAPH, 30), "then it starts the attack over")
	return true


func test_second_stun_keeps_the_longer_time() -> bool:
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO, null)
	await physics_frames(2)
	creep.stun(0.5)
	creep.stun(0.1)
	await seconds(0.3)
	check(creep.is_stunned(), "a shorter stun does not cut a longer one")
	creep.stun(0.5)
	await seconds(0.4)
	check(creep.is_stunned(), "a longer one takes over")
	await seconds(0.2)
	check(not creep.is_stunned(), "and ends on its own time")
	creep.stun(0.0)
	check(not creep.is_stunned(), "a stun of nothing is nothing")
	return true


func test_stunned_enemy_still_takes_hits_and_knockback() -> bool:
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO, null)
	await physics_frames(2)
	creep.stun(1.0)
	check(creep.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE, null, Vector3.RIGHT, 12.0)), "a hit lands")
	check_near(creep.health.hp, 20.0, "and takes its 10")
	await seconds(0.3)
	check(creep.global_position.x > 1.0, "the push moves the stunned body")
	return true


func test_spawning_enemy_is_not_stunned() -> bool:
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO, null)
	creep.spawn_in(0.7)
	creep.stun(2.0)
	check(not creep.is_stunned(), "under its spawn mark nothing touches an enemy")
	return true


func test_punch_staggers_a_creep_in_its_windup_only() -> bool:
	_slam_close()
	var target := _target(Vector3(0.0, 0.0, -1.9))
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO, target) as Creep
	check(await _wait_until(func() -> bool: return creep.state == Creep.State.WINDUP, 10), "winds up")
	creep.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE))
	check(creep.is_stunned(), "a punch in the windup stuns the creep")
	# Rules: stunned for 0.3 s.
	await seconds(0.25)
	check(creep.is_stunned(), "for 0.3 s: still at 0.25")
	await seconds(0.1)
	check(not creep.is_stunned(), "and over at 0.35")
	var runner := _spawn(CREEP_SCENE, Vector3(30.0, 0.0, 0.0), _target(Vector3(30.0, 0.0, -9.0))) as Creep
	await seconds(0.2)
	runner.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE))
	check(not runner.is_stunned(), "a punch at a running creep does not stun it")
	var brute := _spawn(BRUTE_SCENE, Vector3(60.0, 0.0, 0.0), _target(Vector3(60.0, 0.0, -2.5))) as Brute
	check(await _wait_until(func() -> bool: return brute.state == Brute.State.TELEGRAPH, 10), "the brute telegraphs")
	brute.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE))
	check(not brute.is_stunned(), "punches never stun a brute")
	check_eq(brute.state, Brute.State.TELEGRAPH, "its slam goes on")
	return true


func test_enrage_speeds_up_the_walk_for_its_time() -> bool:
	# The walk is measured: the brute walks from afar, no charge (D-040).
	Tuning.add_modifier(&"test_enemy_states", &"brute/charge_length", Tuning.Op.SET, 0.0)
	var target := _target(Vector3(0.0, 0.0, -60.0))
	var calm := _spawn(CREEP_SCENE, Vector3(-10.0, 0.0, 0.0), target)
	var angry := _spawn(CREEP_SCENE, Vector3(10.0, 0.0, 0.0), target)
	var brute := _spawn(BRUTE_SCENE, Vector3(30.0, 0.0, 0.0), target)
	check(not angry.is_enraged(), "calm at first")
	angry.enrage(5.0)
	brute.enrage(5.0)
	check(angry.is_enraged(), "enraged")
	await seconds(0.3)
	var calm_from := calm.global_position
	var angry_from := angry.global_position
	var brute_from := brute.global_position
	await seconds(1.0)
	# Rules: creep/speed (6.6 m/s since D-038) and brute/speed (6 since task 4), times 1.5 when a glitch enrages them.
	var creep_speed := Tuning.f(&"creep/speed", 0.0)
	var brute_speed := Tuning.f(&"brute/speed", 0.0)
	check_near(creep_speed, 6.6, "the creep's speed of the rules")
	check_near(brute_speed, 6.0, "the brute's (task 4: 0.9 of a creep's)")
	check_near(Enemy.flat_distance(calm.global_position, calm_from), creep_speed, "a calm creep runs creep/speed metres in a second", 0.3)
	check_near(Enemy.flat_distance(angry.global_position, angry_from), creep_speed * 1.5, "an enraged one half as far again", 0.45)
	check_near(Enemy.flat_distance(brute.global_position, brute_from), brute_speed * 1.5, "and an enraged brute", 0.4)
	await seconds(4.0)
	check(not angry.is_enraged(), "the rage of 5 s is over")
	angry_from = angry.global_position
	await seconds(1.0)
	check_near(Enemy.flat_distance(angry.global_position, angry_from), creep_speed, "and the creep runs at creep/speed again", 0.3)
	angry.enrage(1.0)
	angry.enrage(0.2)
	await seconds(0.5)
	check(angry.is_enraged(), "a second call keeps the longer time")
	return true


func test_enraged_enemies_rest_less_after_an_attack() -> bool:
	var target := _target(Vector3(0.0, 0.0, -1.9))
	var creep := _spawn(CREEP_SCENE, Vector3.ZERO, target) as Creep
	creep.enrage(5.0)
	check(await _wait_until(func() -> bool: return creep.state == Creep.State.RECOVERY, 60), "the first attack is done")
	# Rules: a creep stands creep/recovery (0.4 s since D-038) after its attack,
	# times 0.6 when enraged: 0.24 s.
	var rest := Tuning.f(&"creep/recovery", 0.0) * 0.6
	check_near(rest, 0.24, "an enraged creep rests 0.24 s")
	await seconds(rest - 0.06)
	check_eq(creep.state, Creep.State.RECOVERY, "still resting just before it")
	await seconds(0.12)
	check(creep.state != Creep.State.RECOVERY, "back in the fight right after, not at creep/recovery")
	check_near(creep.rest_scale(), 0.6, "glitch/enrage_recovery")
	check_near(creep.pace(), 1.5, "glitch/enrage_speed")
	check_near(Tuning.default_of(&"glitch/enrage_speed"), 1.5, "default of glitch/enrage_speed")
	check_near(Tuning.default_of(&"glitch/enrage_recovery"), 0.6, "default of glitch/enrage_recovery")
	return true


func test_elite_has_double_health_its_red_and_size() -> bool:
	var spawned: Array[Node3D] = []
	var captions: Array[String] = []
	var on_spawned := func(enemy: Node3D) -> void: spawned.append(enemy)
	var on_caption := func(text: String, kind: StringName) -> void: captions.append("%s/%s" % [text, kind])
	Events.elite_spawned.connect(on_spawned)
	Events.caption_requested.connect(on_caption)
	var plain := _spawn(CREEP_SCENE, Vector3(-4.0, 0.0, 0.0), null)
	check(not plain.is_elite, "an ordinary creep is no elite")
	check_eq(spawned.size(), 0, "and announces nothing")
	var elite := _spawn(CREEP_SCENE, Vector3(4.0, 0.0, 0.0), null, true)
	var brute := _spawn(BRUTE_SCENE, Vector3(12.0, 0.0, 0.0), null, true)
	Events.elite_spawned.disconnect(on_spawned)
	Events.caption_requested.disconnect(on_caption)
	check(elite.is_elite and brute.is_elite, "is_elite is set")
	# Rules §7 (D-043, task 6): health x2, 1.2 times bigger, its red glowing
	# brighter (no gold any more), announced with the word ELITE.
	check_near(elite.health.max_hp, 60.0, "an elite creep has 60 hp")
	check_near(elite.health.hp, 60.0, "and starts full")
	check_near(brute.health.max_hp, 240.0, "an elite brute has 240 hp")
	check_eq(elite.role, &"creep", "the role stays the role")
	check(elite.visual.scale.is_equal_approx(Vector3.ONE * 1.2), "1.2 times bigger, got %s" % elite.visual.scale)
	check(plain.visual.scale.is_equal_approx(Vector3.ONE), "an ordinary one keeps its size")
	var material := elite.flash_mesh.material_override as StandardMaterial3D
	var red := material
	check(material != null and material.emission.is_equal_approx(Palette.DANGER) and material.emission_energy_multiplier >= Enemy.ELITE_GLOW - 0.001, "the body glows red, brighter")
	check(elite.visual.get_node_or_null(^"Augmentation") != null, "with a glowing augmentation")
	check_eq(spawned, [elite, brute] as Array[Node3D], "Events.elite_spawned for each")
	check_eq(captions, ["ЭЛИТА/elite", "ЭЛИТА/elite"] as Array[String], "and the caption ELITE (kind elite)")
	elite.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE))
	await seconds(0.3)
	check(elite.flash_mesh.material_override == red, "after the hit flash the body is its red again")
	elite.spawn_in(0.2)
	await seconds(0.4)
	check(elite.visual.scale.is_equal_approx(Vector3.ONE * 1.2), "the spawn mark leaves the elite its size")
	return true


## The brute's slam round itself is off since task 4 (`brute/slam_close` 0):
## the tests of it switch it on for themselves.
const SLAM_SOURCE := &"legacy_slam"


func _slam_close() -> void:
	Tuning.add_modifier(SLAM_SOURCE, &"brute/slam_close", Tuning.Op.SET, 1.0)
