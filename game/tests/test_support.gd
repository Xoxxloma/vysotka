## The healer (rules, section 7, D-039): a beam on the most wounded ally (a brute
## first), broken by any hit; it stands behind its own, 6-9 m from the hero.
extends TestCase

const SUPPORT_SCENE := preload("res://enemies/support.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
const SHOOTER_SCENE := preload("res://enemies/shooter.tscn")

var _world: Node3D


## Rules §8д.21 (task 13): about the old presets (the grab, step 1) - pinned.
func pinned() -> Dictionary:
	return OLD_PRESETS


func _begin() -> void:
	_world = Node3D.new()
	add_node(_world)


## Something to keep away from: no body, no Health, never dies.
func _target(at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	_world.add_child(node)
	return node


func _enemy(scene: PackedScene, at: Vector3, target: Node3D = null) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(target, null)
	enemy.position = at
	_world.add_child(enemy)
	return enemy


func _support(at: Vector3, target: Node3D = null) -> Support:
	return _enemy(SUPPORT_SCENE, at, target) as Support


func _wound(enemy: Enemy, amount: float) -> void:
	enemy.health.apply_hit(HitInfo.make(amount, HitInfo.KIND_MELEE))


func _wall(at: Vector3, size: Vector3) -> void:
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	wall.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	wall.add_child(collider)
	wall.position = at
	_world.add_child(wall)


func test_numbers_come_from_the_rules() -> bool:
	_begin()
	var support := _support(Vector3.ZERO)
	await physics_frames(1)
	check_eq(support.role, &"support", "the role")
	check_eq(support.display_name, "Хилер", "the name: the healer")
	check_near(support.health.max_hp, 35.0, "35 hp: it is weak")
	check(support.can_be_grabbed(), "it can be grabbed")
	var expected: Dictionary[StringName, float] = {
		&"support/hp": 35.0, &"support/speed": 4.9, &"support/keep_min": 6.0, &"support/keep_max": 9.0,
		&"support/beam_heal": 10.0, &"support/beam_range": 8.0, &"support/beam_cooldown": 1.5,
		&"support/interrupt_stun": 0.5,
	}
	for key: StringName in expected:
		check(Tuning.has_key(key), "`%s` is registered" % key)
		check_near(Tuning.default_of(key), expected[key], "default of `%s`" % key)
	for gone: StringName in [&"support/heal", &"support/heal_interval", &"support/heal_radius"]:
		check(not Support.TUNING.has(gone), "the aura is gone: `%s`" % gone)
	return true


func test_the_beam_heals_the_most_wounded_ten_a_second() -> bool:
	_begin()
	var support := _support(Vector3.ZERO)
	var hurt := _enemy(CREEP_SCENE, Vector3(5.0, 0.0, 0.0))
	var scratched := _enemy(CREEP_SCENE, Vector3(-4.0, 0.0, 0.0))
	var far := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -8.5))
	await physics_frames(3)
	_wound(hurt, 20.0)
	_wound(scratched, 5.0)
	_wound(far, 25.0)
	await physics_frames(2)
	check(support.beam_target == hurt, "on the most wounded within 8 m (the one 8.5 m away is out of reach)")
	var beam := support.get_node(^"HealBeam") as MeshInstance3D
	await frames(1)
	check(beam.visible, "a visible line from the healer to it")
	var before := hurt.health.hp
	await seconds(1.0)
	check_near(hurt.health.hp - before, 10.0, "10 a second while it holds", 0.4)
	check_near(scratched.health.hp, 25.0, "one beam: the other waits")
	check_near(far.health.hp, 5.0, "the one out of reach is not healed")
	check(support.healed_total > 9.0, "the healing is counted: %.1f" % support.healed_total)
	return true


func test_a_brute_first_then_the_next_when_whole() -> bool:
	_begin()
	var support := _support(Vector3.ZERO)
	var creep := _enemy(CREEP_SCENE, Vector3(4.0, 0.0, 0.0))
	var brute := _enemy(BRUTE_SCENE, Vector3(-4.0, 0.0, 0.0))
	await physics_frames(3)
	_wound(creep, 25.0)
	_wound(brute, 3.0)
	await physics_frames(2)
	check(support.beam_target == brute, "the brute first, though the creep is worse off")
	await seconds(0.5)
	check_near(brute.health.hp, brute.health.max_hp, "the brute is whole again")
	await physics_frames(2)
	check(support.beam_target == creep, "the beam goes to the next wounded one")
	_wound(brute, 5.0)
	await physics_frames(2)
	check(support.beam_target == brute, "a wounded brute takes the beam back")
	return true


func test_not_through_walls_not_itself_not_the_one_held() -> bool:
	_begin()
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = Vector3(0.0, 0.0, 3.0)
	_world.add_child(player)
	player.set_aim_override(Vector3.FORWARD)
	var support := _support(Vector3(-5.0, 0.0, 0.0))
	var behind := _enemy(CREEP_SCENE, Vector3(-5.0, 0.0, -5.0))
	_wall(Vector3(-5.0, 1.5, -2.5), Vector3(4.0, 3.0, 0.4))
	var held := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, 1.5))
	await physics_frames(3)
	_wound(support, 10.0)
	_wound(behind, 20.0)
	# The hit on the healer holds its beam back 1.5 s: past that, the walls and itself decide.
	await seconds(1.6)
	check(support.beam_target == null, "a wall in between and itself wounded: no beam")
	check_near(support.health.hp, 25.0, "it does not heal itself")
	_wound(held, 20.0)
	await physics_frames(2)
	check(support.beam_target == held, "control: the creep in reach takes the beam")
	var grab := player.weapon_mount.get_node(^"Grab") as Grab
	check(grab.try_grab(), "the hero grabs it")
	await physics_frames(2)
	check(support.beam_target == null, "the one in the hero's hands is not healed")
	var hp := held.health.hp
	await seconds(0.5)
	check_near(held.health.hp, hp, "not a bit")
	return true


func test_in_the_hands_it_heals_nobody() -> bool:
	_begin()
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = Vector3(0.0, 0.0, 1.5)
	_world.add_child(player)
	player.set_aim_override(Vector3.FORWARD)
	var support := _support(Vector3.ZERO)
	var creep := _enemy(CREEP_SCENE, Vector3(-4.0, 0.0, -2.0))
	await physics_frames(3)
	_wound(creep, 25.0)
	await physics_frames(2)
	check(support.is_beaming(), "control: the beam is on")
	var grab := player.weapon_mount.get_node(^"Grab") as Grab
	check(grab.try_grab(), "the hero grabs the healer")
	await physics_frames(2)
	check(support.is_held(), "control: in the hands")
	check(not support.is_beaming(), "in the hands it heals nobody")
	var hp := creep.health.hp
	await seconds(0.5)
	check_near(creep.health.hp, hp, "not a bit")
	return true


func test_a_hit_breaks_the_beam_and_stuns() -> bool:
	_begin()
	var support := _support(Vector3.ZERO)
	var creep := _enemy(CREEP_SCENE, Vector3(4.0, 0.0, 0.0))
	await physics_frames(3)
	_wound(creep, 25.0)
	await physics_frames(2)
	check(support.is_beaming(), "control: the beam is on")
	var broken: Array[bool] = []
	support.beam_ended.connect(func(_target: Enemy, was_broken: bool) -> void: broken.append(was_broken))
	support.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE))
	check(not support.is_beaming(), "any hit breaks the beam")
	check_eq(broken, [true] as Array[bool], "and says it was broken")
	check(support.is_stunned(), "and stuns the healer")
	var hp := creep.health.hp
	await seconds(0.45)
	check(support.is_stunned(), "for 0.5 s: still at 0.45")
	await seconds(0.1)
	check(not support.is_stunned(), "over at 0.55")
	check(not support.is_beaming(), "no new beam before 1.5 s")
	await seconds(0.85)
	check(not support.is_beaming(), "none at 1.4 s either")
	check_near(creep.health.hp, hp, "nothing healed meanwhile")
	await seconds(0.15)
	check(support.is_beaming(), "a new beam at 1.5 s")
	return true


func test_it_stands_behind_the_brute_six_to_nine_metres_from_the_hero() -> bool:
	_begin()
	var hero := _target(Vector3.ZERO)
	var brute := _enemy(BRUTE_SCENE, Vector3(0.0, 0.0, -5.0))
	_enemy(CREEP_SCENE, Vector3(-4.0, 0.0, -3.0))
	var support := _support(Vector3(6.0, 0.0, -2.0), hero)
	await physics_frames(3)
	check(support.shield_of() == brute, "the brute is its shield, not the creep")
	await seconds(3.0)
	var at := Enemy.flat(support.global_position)
	var from_hero := at.length()
	check(from_hero >= 5.9 and from_hero <= 9.1, "6-9 m from the hero: %.2f" % from_hero)
	var to_brute := Enemy.flat(brute.global_position).normalized()
	check(at.normalized().dot(to_brute) > 0.95, "the brute between it and the hero: %s behind %s" % [at, brute.global_position])
	check(from_hero > Enemy.flat(brute.global_position).length(), "and further than the brute")
	check_near(support.velocity.length(), 0.0, "there it stands", 0.05)
	return true


func test_with_no_brute_it_hides_behind_a_creep() -> bool:
	_begin()
	var hero := _target(Vector3.ZERO)
	var creep := _enemy(CREEP_SCENE, Vector3(4.0, 0.0, 0.0))
	var support := _support(Vector3(-3.0, 0.0, 3.0), hero)
	# A shooter nearer to it is no shield: the rules name the brute, else creeps.
	_enemy(SHOOTER_SCENE, Vector3(-3.0, 0.0, 5.0))
	await physics_frames(3)
	check(support.shield_of() == creep, "a creep is its shield, not the shooter beside it")
	await seconds(3.0)
	var at := Enemy.flat(support.global_position)
	check(at.normalized().dot(Vector3.RIGHT) > 0.95, "on the far side of the creep: %s" % at)
	check(at.length() >= 5.9 and at.length() <= 9.1, "6-9 m from the hero: %.2f" % at.length())
	return true


func test_alone_it_stops_backing_away() -> bool:
	_begin()
	var target := _target(Vector3.ZERO)
	var support := _support(Vector3(0.0, 0.0, -3.0), target)
	check(not support.has_company(), "no other enemy is alive")
	# Another support is no company: two of them left alone both stand.
	var twin := _support(Vector3(3.0, 0.0, -3.0), target)
	await physics_frames(2)
	check(not support.has_company() and not twin.has_company(), "two supports are no company for each other")
	await seconds(1.0)
	check_near(support.distance_to_target(), 3.0, "alone, it stands where it is", 0.05)
	check_near(twin.velocity.length(), 0.0, "and so does the other support", 0.01)
	twin.queue_free()
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -10.0))
	await physics_frames(2)
	check(support.has_company(), "another enemy appeared")
	await seconds(1.5)
	check(support.distance_to_target() > 5.5, "and the support backs away again, to %.2f m" % support.distance_to_target())
	creep.hurtbox.take_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
	await seconds(0.3)
	var stood_at := support.global_position
	target.position = Vector3(stood_at.x, 0.0, stood_at.z + 2.0)
	await seconds(1.0)
	check(support.global_position.is_equal_approx(stood_at), "with the creep dead it stands even 2 m from the hero")
	return true


func test_never_hurts_the_player() -> bool:
	_begin()
	var player := PLAYER_SCENE.instantiate() as Player
	_world.add_child(player)
	_enemy(CREEP_SCENE, Vector3(0.0, 0.0, -4.0))
	var support := _support(Vector3(0.0, 0.0, -1.2), player)
	await seconds(1.5)
	check_near(player.health.hp, 100.0, "a healer beside the player does no damage")
	check(support.distance_to_target() > 4.0, "it only gets away")
	return true


func test_enraged_it_walks_at_the_hero() -> bool:
	_begin()
	var target := _target(Vector3.ZERO)
	_enemy(CREEP_SCENE, Vector3(0.0, 0.0, -6.0))
	var support := _support(Vector3(0.0, 0.0, -8.0), target)
	await seconds(0.5)
	check_near(support.distance_to_target(), 8.0, "calm, it keeps behind the creep at 8 m", 0.3)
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
