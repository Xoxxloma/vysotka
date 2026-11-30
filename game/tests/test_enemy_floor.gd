## Q-12: two bodies with one centre were parted by the physics along their axis,
## straight up, and flew on alive and out of sight (77 m in 1 s): the author's
## invisible enemies, whatever put two at one point (a way in, a throw, a push).
## Now every enemy's body stays on the floor, and bodies at one point part
## across it, each the way its id points.
extends TestCase

const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")
const SOURCE := &"test_enemy_floor"
## A body counts as on the floor this close to it.
const ON_FLOOR := 0.001

var _arena: Arena


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	AttackTokens.clear()
	super.cleanup()


## The grey room (24 x 14) and the hero 4 m from the point the enemies share.
func _room() -> Player:
	_arena = Arena.new()
	add_node(_arena)
	var hero := PLAYER_SCENE.instantiate() as Player
	add_node(hero)
	hero.global_position = Vector3(-2.0, 0.0, 2.0)
	return hero


func _at_one_point(scenes: Array[PackedScene], at: Vector3, hero: Node3D) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for scene in scenes:
		var enemy := scene.instantiate() as Enemy
		enemy.setup(hero, _arena.nav)
		enemy.position = at
		add_node(enemy)
		out.append(enemy)
	return out


## Every one on the floor and inside the room, no two still at one point.
func _check_parted(enemies: Array[Enemy], label: String) -> void:
	var room := _arena.nav.bounds()
	for enemy in enemies:
		if not is_instance_valid(enemy):
			continue
		check(absf(enemy.global_position.y) < ON_FLOOR, "%s: %s on the floor: y %.3f" % [label, enemy.name, enemy.global_position.y])
		check(room.grow(0.01).has_point(Vector2(enemy.global_position.x, enemy.global_position.z)),
			"%s: %s inside the room: %s" % [label, enemy.name, enemy.global_position])
	for a in enemies.size():
		for b in range(a + 1, enemies.size()):
			var apart := Enemy.flat_distance(enemies[a].global_position, enemies[b].global_position)
			check(apart > 0.3, "%s: %s and %s parted across the floor: %.2f m" % [label, enemies[a].name, enemies[b].name, apart])


func test_two_creeps_at_one_point_part_across_the_floor() -> bool:
	var hero := _room()
	var pair := _at_one_point([CREEP_SCENE, CREEP_SCENE] as Array[PackedScene], Vector3(2.0, 0.0, 2.0), hero)
	await seconds(1.0)
	_check_parted(pair, "two creeps")
	return true


func test_five_creeps_at_one_point_part_across_the_floor() -> bool:
	var hero := _room()
	var five := _at_one_point([CREEP_SCENE, CREEP_SCENE, CREEP_SCENE, CREEP_SCENE, CREEP_SCENE] as Array[PackedScene], Vector3(2.0, 0.0, 2.0), hero)
	await seconds(1.0)
	_check_parted(five, "five creeps")
	return true


## Bodies of two sizes, and a brute that never steps aside on its own.
func test_a_creep_and_a_brute_at_one_point_part_across_the_floor() -> bool:
	var hero := _room()
	var two := _at_one_point([BRUTE_SCENE, CREEP_SCENE] as Array[PackedScene], Vector3(6.0, 0.0, -2.0), hero)
	await seconds(1.0)
	_check_parted(two, "a brute and a creep")
	return true


## With the enemies' own spacing off (enemy/separation_speed 0) only the physics
## parts them: across the floor, not up.
func test_with_no_separation_the_physics_parts_them_across_the_floor() -> bool:
	Tuning.add_modifier(SOURCE, &"enemy/separation_speed", Tuning.Op.SET, 0.0)
	var hero := _room()
	var pair := _at_one_point([CREEP_SCENE, CREEP_SCENE] as Array[PackedScene], Vector3(2.0, 0.0, 2.0), hero)
	await seconds(1.0)
	_check_parted(pair, "no separation")
	return true


## Five at one point with no spacing of their own: each steps off its own way.
func test_five_with_no_separation_each_step_off_their_own_way() -> bool:
	Tuning.add_modifier(SOURCE, &"enemy/separation_speed", Tuning.Op.SET, 0.0)
	var hero := _room()
	var five := _at_one_point([CREEP_SCENE, CREEP_SCENE, CREEP_SCENE, CREEP_SCENE, CREEP_SCENE] as Array[PackedScene], Vector3(2.0, 0.0, 2.0), hero)
	await seconds(1.0)
	_check_parted(five, "five, no separation")
	return true


## Thrown into another one's very spot: both stay on the floor.
func test_a_creep_thrown_onto_another_stays_on_the_floor() -> bool:
	var hero := _room()
	var pair := _at_one_point([CREEP_SCENE, CREEP_SCENE] as Array[PackedScene], Vector3(2.0, 0.0, 2.0), hero)
	pair[1].position = Vector3(0.0, 0.0, 2.0)
	await physics_frames(2)
	pair[1].throw_along(Vector3.RIGHT)
	await seconds(1.0)
	for creep in pair:
		if is_instance_valid(creep):
			check(absf(creep.global_position.y) < ON_FLOOR, "%s on the floor: y %.3f" % [creep.name, creep.global_position.y])
	return true


## A body lifted off the floor by anything is put back on it: walking, coming
## in by a way, in a throw's flight.
func test_a_body_off_the_floor_is_put_back() -> bool:
	var hero := _room()
	var creeps := _at_one_point([CREEP_SCENE, CREEP_SCENE, CREEP_SCENE] as Array[PackedScene], Vector3(4.0, 0.0, 0.0), hero)
	creeps[1].global_position = Vector3(-6.0, 0.0, -4.0)
	creeps[2].global_position = Vector3(6.0, 0.0, 4.0)
	await physics_frames(2)
	creeps[1].enter_from({"at": Vector3(-6.0, 0.0, -6.5), "inward": Vector3(0.0, 0.0, 1.0), "kind": &"door"}, 0.7)
	creeps[2].throw_along(Vector3.LEFT)
	await physics_frames(2)
	check(creeps[1].is_entering() and creeps[2].is_thrown(), "control: one comes in, one flies")
	for creep in creeps:
		creep.global_position.y = 3.0
	await physics_frames(2)
	for index in creeps.size():
		check(absf(creeps[index].global_position.y) < ON_FLOOR, "%s back on the floor: y %.3f" % [["walking", "coming in", "thrown"][index], creeps[index].global_position.y])
	return true


## Two let in by one way at the same moment: enter_from keeps the spread the
## spawner gave across the way (not into the wall), and neither leaves the floor.
func test_two_let_in_by_one_way_keep_their_spread_and_the_floor() -> bool:
	var hero := _room()
	var entry := {"at": Vector3(0.0, 0.0, -6.5), "inward": Vector3(0.0, 0.0, 1.0), "wall": &"north", "kind": &"door"}
	var pair := _at_one_point([CREEP_SCENE, CREEP_SCENE] as Array[PackedScene], Vector3(0.0, 0.0, -6.5), hero)
	pair[1].global_position = Vector3(0.6, 0.0, -6.9)
	pair[0].enter_from(entry, 0.7)
	pair[1].enter_from(entry, 0.7)
	check(pair[0].global_position.is_equal_approx(Vector3(0.0, 0.0, -6.5)), "the first stands at the way")
	check(pair[1].global_position.is_equal_approx(Vector3(0.6, 0.0, -6.5)), "the second keeps its 0.6 m across the way, none of the 0.4 m into the wall: %s" % pair[1].global_position)
	var far := _at_one_point([CREEP_SCENE] as Array[PackedScene], Vector3(8.0, 0.0, 4.0), hero)[0]
	far.enter_from(entry, 0.7)
	check(far.global_position.is_equal_approx(Vector3(0.0, 0.0, -6.5)), "one placed far off is put at the way")
	var same := _at_one_point([CREEP_SCENE, CREEP_SCENE] as Array[PackedScene], Vector3(-3.0, 0.0, -6.5), hero)
	var side_entry := {"at": Vector3(-3.0, 0.0, -6.5), "inward": Vector3(0.0, 0.0, 1.0), "wall": &"north", "kind": &"vent"}
	same[0].enter_from(side_entry, 0.7)
	same[1].enter_from(side_entry, 0.7)
	await seconds(1.0)
	_check_parted(same, "two at one way at once")
	return true
