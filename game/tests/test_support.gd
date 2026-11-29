## The support (rules, section 7): keeps away, heals the others, never attacks.
extends TestCase

const SUPPORT_SCENE := preload("res://enemies/support.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")

var _pulses: Array[int] = []


## Something to keep away from: no body, no Health, never dies.
func _target(at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	add_node(node)
	return node


func _enemy(scene: PackedScene, at: Vector3, target: Node3D = null) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(target, null)
	enemy.position = at
	add_node(enemy)
	return enemy


func _support(at: Vector3, target: Node3D = null) -> Support:
	var support := _enemy(SUPPORT_SCENE, at, target) as Support
	_pulses = []
	support.healed.connect(_on_healed)
	return support


func _on_healed(targets: Array[Enemy]) -> void:
	_pulses.append(targets.size())


func _wound(enemy: Enemy, amount: float) -> void:
	enemy.health.apply_hit(HitInfo.make(amount, HitInfo.KIND_MELEE))


func test_numbers_come_from_the_rules() -> bool:
	var support := _support(Vector3.ZERO)
	check_eq(support.role, &"support", "the role")
	check_eq(support.display_name, "Поддержка", "the name for the end screen")
	check_near(support.health.max_hp, 50.0, "50 hp")
	check(support.can_be_grabbed(), "it can be grabbed")
	check(not support.stops_thrown(), "and does not stop a thrown body")
	var expected: Dictionary[StringName, float] = {
		&"support/hp": 50.0, &"support/speed": 4.9, &"support/keep_min": 6.0, &"support/keep_max": 9.0,
		&"support/heal": 12.0, &"support/heal_interval": 3.0, &"support/heal_radius": 6.0,
	}
	for key: StringName in expected:
		check(Tuning.has_key(key), "`%s` is registered" % key)
		check_near(Tuning.default_of(key), expected[key], "default of `%s`" % key)
	return true


func test_heals_every_wounded_enemy_in_six_metres_every_three_seconds() -> bool:
	var support := _support(Vector3.ZERO)
	var near := _enemy(CREEP_SCENE, Vector3(5.0, 0.0, 0.0))
	var far := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -7.0))
	var whole := _enemy(CREEP_SCENE, Vector3(-3.0, 0.0, 0.0))
	await physics_frames(3)
	_wound(near, 20.0)
	_wound(far, 20.0)
	_wound(support, 20.0)
	await seconds(2.8)
	check_near(near.health.hp, 10.0, "nothing is healed before the three seconds are up")
	check_eq(_pulses.size(), 0, "no pulse yet")
	await seconds(0.4)
	check_near(near.health.hp, 22.0, "a wounded enemy 5 m away is healed by 12")
	check_near(far.health.hp, 10.0, "one 7 m away is out of reach")
	check_near(whole.health.hp, 30.0, "a whole one stays at its maximum")
	check_near(support.health.hp, 30.0, "the support does not heal itself")
	check_eq(_pulses, [1] as Array[int], "the pulse healed one enemy")
	check((support.get_node(^"HealRing") as Node3D).visible, "the ring is shown")
	check((support.get_node(^"HealBeams") as Node3D).visible, "and the beam to the healed one")
	check_near((support.get_node(^"HealRing") as Node3D).scale.x, 6.0, "the ring is as wide as the reach", 0.01)
	await seconds(1.0)
	check(not (support.get_node(^"HealRing") as Node3D).visible, "the ring fades")
	await seconds(2.1)
	check_near(near.health.hp, 30.0, "three seconds later the next pulse: 22 + 12, capped at the 30 of a creep")
	check_eq(_pulses.size(), 2, "two pulses in a little over six seconds")
	return true


func test_does_not_heal_an_enemy_in_the_players_hands() -> bool:
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = Vector3(0.0, 0.0, 3.0)
	add_node(player)
	player.set_aim_override(Vector3.FORWARD)
	var support := _support(Vector3(-4.0, 0.0, 0.0))
	var held := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, 1.5))
	var free := _enemy(CREEP_SCENE, Vector3(-2.0, 0.0, 2.0))
	await physics_frames(3)
	_wound(held, 20.0)
	_wound(free, 20.0)
	await seconds(2.0)
	var grab := player.weapon_mount.get_node(^"Grab") as Grab
	grab.try_grab()
	check(held.is_held(), "the creep is in the hands")
	await seconds(1.3)
	check_near(free.health.hp, 22.0, "control: the pulse came and healed the free one")
	check_near(held.health.hp, 10.0, "the held one is not healed")
	return true


func test_stunned_support_does_not_heal() -> bool:
	var support := _support(Vector3.ZERO)
	var creep := _enemy(CREEP_SCENE, Vector3(3.0, 0.0, 0.0))
	await physics_frames(3)
	_wound(creep, 20.0)
	await seconds(2.5)
	support.stun(1.0)
	await seconds(0.9)
	check_near(creep.health.hp, 10.0, "helpless, it heals nobody")
	await seconds(0.8)
	check_near(creep.health.hp, 22.0, "back on its feet, it does")
	return true


func test_keeps_between_six_and_nine_metres() -> bool:
	# Company far away, so the support has somebody to live for.
	_enemy(CREEP_SCENE, Vector3(40.0, 0.0, 40.0))
	var target := _target(Vector3.ZERO)
	var close := _support(Vector3(0.0, 0.0, -3.0), target)
	var far := _support(Vector3(30.0, 0.0, -14.0), _target(Vector3(30.0, 0.0, 0.0)))
	var fine := _support(Vector3(60.0, 0.0, -7.5), _target(Vector3(60.0, 0.0, 0.0)))
	await seconds(0.5)
	# Rules: speed 4.9 m/s.
	check_near(close.velocity.length(), 4.9, "it backs away at 4.9 m/s", 0.1)
	await seconds(1.5)
	var close_distance := close.distance_to_target()
	check(close_distance >= 6.0 and close_distance < 7.0, "3 m is too close: it backed away to 6 m, got %.2f" % close_distance)
	var far_distance := far.distance_to_target()
	check(far_distance <= 9.0 and far_distance > 8.0, "14 m is too far: it came up to 9 m, got %.2f" % far_distance)
	check_near(fine.distance_to_target(), 7.5, "7.5 m is where it wants to be: it stands", 0.05)
	check_near(close.velocity.length(), 0.0, "in the band it stands still", 0.01)
	return true


func test_alone_it_stops_backing_away() -> bool:
	var target := _target(Vector3.ZERO)
	var support := _support(Vector3(0.0, 0.0, -3.0), target)
	check(not support.has_company(), "no other enemy is alive")
	# Another support is no company: two of them left alone both stand.
	var twin := _enemy(SUPPORT_SCENE, Vector3(3.0, 0.0, -3.0), target) as Support
	await physics_frames(2)
	check(not support.has_company() and not twin.has_company(), "two supports are no company for each other")
	await seconds(1.0)
	check_near(support.distance_to_target(), 3.0, "alone, it stands where it is", 0.05)
	check_near(twin.velocity.length(), 0.0, "and so does the other support", 0.01)
	twin.queue_free()
	var creep := _enemy(CREEP_SCENE, Vector3(30.0, 0.0, 0.0))
	await physics_frames(2)
	check(support.has_company(), "another enemy appeared")
	await seconds(1.0)
	check(support.distance_to_target() > 5.5, "and the support backs away again, to %.2f m" % support.distance_to_target())
	creep.hurtbox.take_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
	await seconds(0.3)
	var stood_at := support.global_position
	target.position = Vector3(stood_at.x, 0.0, stood_at.z + 2.0)
	await seconds(1.0)
	check(support.global_position.is_equal_approx(stood_at), "with the creep dead it stands even 2 m from the hero")
	return true


func test_never_hurts_the_player() -> bool:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	_enemy(CREEP_SCENE, Vector3(40.0, 0.0, 40.0))
	var support := _support(Vector3(0.0, 0.0, -1.2), player)
	await seconds(1.0)
	check_near(player.health.hp, 100.0, "a support beside the player does no damage")
	check(support.distance_to_target() > 4.0, "it only gets away")
	return true


func test_enraged_it_walks_at_the_hero() -> bool:
	_enemy(CREEP_SCENE, Vector3(40.0, 0.0, 40.0))
	var target := _target(Vector3.ZERO)
	var support := _support(Vector3(0.0, 0.0, -8.0), target)
	await seconds(0.5)
	check_near(support.distance_to_target(), 8.0, "calm, it keeps its 8 m", 0.05)
	# Rules, section 6: for 5 s it stops keeping away and goes to the hero.
	support.enrage(5.0)
	await seconds(0.5)
	check_near(support.velocity.length(), 4.9 * 1.5, "at 4.9 x 1.5 m/s", 0.15)
	await seconds(0.5)
	check(support.distance_to_target() < 3.0, "after a second it is close, %.2f m" % support.distance_to_target())
	await seconds(4.3)
	check(not support.is_enraged(), "the rage is over")
	await seconds(1.0)
	check(support.distance_to_target() > 5.5, "and it backs away again, to %.2f m" % support.distance_to_target())
	return true
