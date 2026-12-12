## The healer (rules §8як.18, the author's rework of section 7 and D-039; the
## lead's: hp 35, a hit never stops the aura): an aura of 5 m - the enemies in it
## heal 4 % of their most a second (never the armour) and rage +25 % (their walk,
## their attacks' pauses), two auras as one; it keeps to the middle of the crowd,
## never runs; its death pops the aura - the rage off, those in it stand 0.5 s.
extends TestCase

const SUPPORT_SCENE := preload("res://enemies/support.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
const SHOOTER_SCENE := preload("res://enemies/shooter.tscn")

var _world: Node3D


## Rules §8д.21 (task 13): about the old presets (the grab, step 1) - pinned.
func pinned() -> Dictionary:
	# Task 32 (T1): its numbers are of a hero of 100 (the code's 120 now).
	return OLD_PRESETS.merged(OLD_HERO)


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
	check_near(support.health.max_hp, 35.0, "35 hp: one series of fists (the lead)")
	check(support.can_be_grabbed(), "it can be grabbed")
	check(support.has_aura(), "§8як.18 the healer has the aura")
	var expected: Dictionary[StringName, float] = {
		&"support/hp": 35.0, &"support/speed": 4.9, &"support/aura_radius": 5.0, &"support/aura_heal": 0.04,
		&"support/aura_rage": 0.25, &"support/aura_pulse": 1.2, &"support/death_stun": 0.5,
	}
	for key: StringName in expected:
		check(Tuning.has_key(key), "`%s` is registered" % key)
		check_near(Tuning.default_of(key), expected[key], "default of `%s`" % key)
	for gone: StringName in [&"support/beam_heal", &"support/beam_range", &"support/beam_cooldown"]:
		check(not Support.TUNING.has(gone), "§8як.18 the beam is gone: `%s`" % gone)
	return true


## 4 % of the most a second inside 5 m, nothing beyond, not itself.
func test_its_aura_heals_four_percent_a_second_within_five_metres() -> bool:
	_begin()
	var target := _target(Vector3(0.0, 0.0, 12.0))
	var near := _enemy(CREEP_SCENE, Vector3(3.0, 0.0, 0.0))
	var far := _enemy(CREEP_SCENE, Vector3(6.5, 0.0, 0.0))
	# No hero: it stands (with one it would walk to the crowd's middle, the far one in reach).
	var support := _support(Vector3.ZERO)
	await physics_frames(3)
	for enemy: Enemy in [near, far, support]:
		_wound(enemy, enemy.health.max_hp * 0.5)
	var before_near := near.health.hp
	var before_far := far.health.hp
	var before_self := support.health.hp
	await seconds(1.0)
	var gained := (near.health.hp - before_near) / near.health.max_hp
	check_near(gained, 0.04, "§8як.18 within 5 m: 4 %% of its most a second (%.3f)" % gained, 0.012)
	check(near.in_aura() and not far.in_aura(), "the near one in the aura, the one 6.5 m off not")
	check_near(far.health.hp, before_far, "beyond 5 m: none", 0.001)
	check_near(support.health.hp, before_self, "itself: none", 0.001)
	check(support.aura_members.has(near) and not support.aura_members.has(far), "its members: the near one")
	return true


## +25 % to the walk and the attacks' pace inside; off a moment after it leaves.
func test_in_its_aura_they_rage_a_quarter() -> bool:
	_begin()
	var target := _target(Vector3(0.0, 0.0, 20.0))
	var creep := _enemy(CREEP_SCENE, Vector3(2.0, 0.0, 0.0))
	_support(Vector3.ZERO, target)
	await physics_frames(3)
	check(creep.in_aura(), "control: in the aura")
	check_near(creep.pace(), 1.25, "§8як.18 its walk ×1.25", 0.001)
	check_near(creep.rest_scale(), 0.8, "its pauses after attacks ×1/1.25: attacks 1.25 times as often", 0.001)
	creep.clear_aura()
	check_near(creep.pace(), 1.0, "out of it: as ever", 0.001)
	return true


## Two auras on one enemy: as one.
func test_two_auras_do_not_stack() -> bool:
	_begin()
	var target := _target(Vector3(0.0, 0.0, 20.0))
	var creep := _enemy(CREEP_SCENE, Vector3.ZERO)
	_support(Vector3(2.0, 0.0, 0.0), target)
	_support(Vector3(-2.0, 0.0, 0.0), target)
	await physics_frames(3)
	_wound(creep, creep.health.max_hp * 0.5)
	var before := creep.health.hp
	await seconds(1.0)
	var gained := (creep.health.hp - before) / creep.health.max_hp
	check_near(gained, 0.04, "§8як.18 in two auras: 4 %% a second as in one (%.3f)" % gained, 0.012)
	check_near(creep.pace(), 1.25, "and its rage once: ×1.25", 0.001)
	return true


## The brute's armour is never mended.
func test_the_brute_s_armour_stays_broken() -> bool:
	_begin()
	var target := _target(Vector3(0.0, 0.0, 20.0))
	var brute := _enemy(BRUTE_SCENE, Vector3(2.5, 0.0, 0.0))
	_support(Vector3.ZERO, target)
	await physics_frames(3)
	var most := float(brute.health.get(&"max_armor"))
	if most <= 0.0:
		check(true, "the brute wears no armour here (nothing to mend)")
		return true
	brute.health.set(&"armor", most * 0.5)
	await seconds(1.0)
	check(brute.in_aura(), "control: the brute in the aura")
	check_near(float(brute.health.get(&"armor")), most * 0.5, "§8як.18 its armour as it was", 0.001)
	return true


## The lead: a hit does not stop the aura - nor stun it.
func test_a_hit_does_not_stop_the_aura() -> bool:
	_begin()
	var target := _target(Vector3(0.0, 0.0, 20.0))
	var creep := _enemy(CREEP_SCENE, Vector3(2.0, 0.0, 0.0))
	var support := _support(Vector3.ZERO, target)
	await physics_frames(3)
	_wound(support, 5.0)
	await physics_frames(3)
	check(not support.is_stunned(), "§8як.18 a hit stuns it not")
	check(creep.in_aura() and support.aura_count() == 1, "its aura on")
	return true


## The middle of the crowd: the mean of the others (not the supports); never runs.
func test_it_keeps_to_the_middle_of_the_crowd() -> bool:
	_begin()
	var target := _target(Vector3(0.0, 0.0, 6.0))
	for at: Vector3 in [Vector3(-3.0, 0.0, -4.0), Vector3(3.0, 0.0, -4.0), Vector3(0.0, 0.0, -1.0)]:
		var creep := _enemy(CREEP_SCENE, at, target)
		creep.set_physics_process(false)
	var support := _support(Vector3(6.0, 0.0, 2.0), target)
	await seconds(2.5)
	var middle := Vector3(0.0, 0.0, -3.0)
	check(Enemy.flat(support.global_position).distance_to(middle) < Support.ARRIVED + 0.3, "§8як.18 in the crowd's middle: %.2f m off it" % Enemy.flat(support.global_position).distance_to(middle))
	target.position = Vector3(0.0, 0.0, -1.5)
	var stood := support.global_position
	await seconds(1.0)
	check(Enemy.flat(support.global_position).distance_to(Enemy.flat(stood)) < 0.3, "the hero by it: it stays (never runs)")
	return true


## Its death pops the aura: the rage off at once, they stand 0.5 s.
func test_its_death_pops_the_aura_and_stuns_them_half_a_second() -> bool:
	_begin()
	var target := _target(Vector3(0.0, 0.0, 20.0))
	# It runs (a target far off): its look plays, its freeze holds a pose in motion.
	var away := _target(Vector3(2.0, 0.0, -40.0))
	var near := _enemy(CREEP_SCENE, Vector3(2.0, 0.0, 0.0), away)
	var far := _enemy(CREEP_SCENE, Vector3(8.0, 0.0, 0.0))
	var support := _support(Vector3.ZERO, target)
	var popped: Array = []
	support.aura_popped.connect(func(_at: Vector3, members: Array[Enemy]) -> void: popped.append(members.size()))
	await physics_frames(3)
	check(near.in_aura(), "control: in the aura")
	support.health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
	await physics_frames(1)
	check(not near.in_aura(), "§8як.18 the rage off at once")
	check(near.is_frozen() and not near.is_stunned(), "those in it freeze - never a stun's knocked-down look (the critic, the lead)")
	check(not far.is_frozen(), "the one out of it not")
	check_eq(popped, [1], "the aura popped once, with its one member")
	var looks := near.find_children("*", "CharacterVisual", true, false)
	if not looks.is_empty() and (looks[0] as CharacterVisual).has_model():
		await physics_frames(2)
		check(not (looks[0] as CharacterVisual).animation_player.is_playing(), "its pose held while frozen")
	await seconds(0.55)
	check(not near.is_frozen(), "for 0.5 s")
	if not looks.is_empty() and (looks[0] as CharacterVisual).has_model():
		await physics_frames(2)
		check((looks[0] as CharacterVisual).animation_player.is_playing(), "and on again after")
	return true


## §8яз (task 42, the author's run 253900: four healers left of a wave stood by
## their way in, the room unending till he walked there): alone, it comes up to
## the hero - CLOSE_UP off him, facing him - and stays there.
func test_alone_it_comes_up_to_the_hero() -> bool:
	_begin()
	var target := _target(Vector3.ZERO)
	var support := _support(Vector3(0.0, 0.0, -7.0), target)
	check(not support.has_company(), "no other enemy is alive")
	var twin := _support(Vector3(4.0, 0.0, -6.0), target)
	await physics_frames(2)
	check(not support.has_company() and not twin.has_company(), "two supports are no company for each other")
	await seconds(2.0)
	for healer: Support in [support, twin]:
		check(healer.distance_to_target() <= Support.CLOSE_UP + 0.2, "§8яз alone, it comes up to the hero within 2 s: %.2f m" % healer.distance_to_target())
		check(healer.distance_to_target() >= Support.CLOSE_UP - 0.6, "and stops short of him: %.2f m" % healer.distance_to_target())
		check(healer.facing.dot(healer.direction_to_target()) > 0.9, "facing him")
	var at := Enemy.flat(support.global_position)
	await seconds(1.0)
	check(Enemy.flat(support.global_position).distance_to(at) < 0.3, "there it stays")
	return true


func test_never_hurts_the_player() -> bool:
	_begin()
	var player := PLAYER_SCENE.instantiate() as Player
	_world.add_child(player)
	_enemy(CREEP_SCENE, Vector3(0.0, 0.0, -4.0))
	_support(Vector3(0.0, 0.0, -1.2), player)
	await seconds(1.5)
	check_near(player.health.hp, 100.0, "a healer beside the player does no damage")
	return true


