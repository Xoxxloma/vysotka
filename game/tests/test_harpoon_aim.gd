## Rules §8яу.32: whom «Гарпун»'s hook takes - of those on its line the nearest to the aim's point, past whoever stands
## before him, whatever passives the drum holds; the mark under him while F may fire.
extends TestCase

const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const AIM_SHAPE := preload("res://drum/aim_shape.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const HARPOON := &"harpoon"
const BITE := 30.0
## The hook out to 13 m.
const BITTEN := 0.3

var _hero: HeroStub
var _rig: Stage.DrumRig


## The hero at the origin, his cursor `cursor` m ahead; `ids` beside the chamber.
func _stage(cursor: float, ids: Array[StringName] = []) -> void:
	_hero = HeroStub.new()
	add_node(_hero)
	_point_at(cursor)
	var holder := Node.new()
	add_node(holder)
	_rig = Stage.add_drum(holder, _hero)
	var drum: Array[StringName] = [HARPOON]
	LoopDrum.start(_rig.drum, 5, drum + ids)
	Events.drum_changed.emit()


func _point_at(cursor: float) -> void:
	_hero.aim_direction = Vector3.FORWARD
	_hero.aim_point = Vector3.FORWARD * cursor


func _creep(ahead: float, aside: float = 0.0) -> Enemy:
	return _stand(CREEP_SCENE, ahead, aside)


func _stand(scene: PackedScene, ahead: float, aside: float = 0.0) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = Vector3(aside, 0.0, -ahead)
	add_node(enemy)
	enemy.health.set_max_hp(1000.0)
	enemy.health.reset()
	return enemy


func _bitten(enemy: Enemy) -> bool:
	return enemy.health.max_hp - enemy.health.hp >= BITE


func _cast() -> void:
	await physics_frames(2)
	_rig.effects.cast(HARPOON)
	await seconds(BITTEN)


func test_the_one_under_the_cursor_behind_another() -> bool:
	await _each_under_the_cursor([])
	return true


func test_and_with_the_drag() -> bool:
	await _each_under_the_cursor([&"harpoon_drag"])
	return true


func _each_under_the_cursor(ids: Array[StringName]) -> void:
	const PLACES: Array[float] = [3.0, 7.0, 13.0]
	_stage(0.0, ids)
	var stood: Array[Enemy] = [_creep(PLACES[0]), _creep(PLACES[1]), _creep(PLACES[2])]
	for aimed in PLACES.size():
		for index in PLACES.size():
			stood[index].clear_knockback()
			stood[index].global_position = Vector3(0.0, 0.0, -PLACES[index])
			stood[index].health.reset()
		_point_at(PLACES[aimed])
		await physics_frames(2)
		_rig.effects.cast(HARPOON)
		var first := -1
		for frame in 30:
			await physics_frames(1)
			if first < 0:
				first = stood.find_custom(_bitten)
		check_eq(first, aimed, "the cursor %.0f m off: the one there is bitten" % PLACES[aimed])
		await seconds(1.5)


## He comes all the way through whoever stands dead before him, and is a body to them again.
func test_he_comes_through_the_one_before_him() -> bool:
	for before: PackedScene in [CREEP_SCENE, preload("res://enemies/brute.tscn")]:
		_stage(7.0)
		var near := _stand(before, 3.0)
		var aimed := _creep(7.0)
		await _cast()
		await seconds(0.7)
		check(aimed.global_position.length() < 2.2, "he is by the hero: %.1f m" % aimed.global_position.length())
		check(aimed.is_stunned(), "and stunned")
		check(aimed.get_collision_exceptions().is_empty(), "no body goes through another after it")
		for node: Node in [near, aimed, _hero, _rig.drum.get_parent()]:
			node.free()
	return true


func test_at_level_3_the_second_hook_takes_the_next_to_the_point() -> bool:
	_stage(9.0)
	while _rig.drum.drum.raise_level(HARPOON, 3):
		pass
	Events.drum_changed.emit()
	var stood: Array[Enemy] = [_creep(3.0), _creep(6.5), _creep(9.0)]
	await _cast()
	check_eq(stood.map(_bitten), [false, true, true], "the one before both stays")
	return true


func test_the_mark_is_under_him_while_f_may_fire() -> bool:
	_stage(7.0)
	_creep(3.0)
	var aimed := _creep(7.0)
	await physics_frames(3)
	var marks := (_rig.effects.get_node(AIM_SHAPE.MARKS_NAME) as AIM_SHAPE).marks()
	check_eq(marks.size(), 1, "one mark")
	if marks.size() == 1:
		var at: Vector3 = marks[0]["at"]
		check(at.distance_to(aimed.global_position) < 0.3, "under the one at the cursor")
	check(_rig.drum.fire(), "control: the shot")
	await seconds(1.0)
	check((_rig.effects.get_node(AIM_SHAPE.MARKS_NAME) as AIM_SHAPE).marks().is_empty(), "none while the drum recharges")
	return true


## The stick's point is the group its throw takes: the hook goes past one aside of it on the line.
func test_the_stick_takes_the_group_in_its_cone() -> bool:
	_stage(0.0)
	_hero.gamepad = true
	var group: Array[Enemy] = [_creep(12.0, 1.0), _creep(12.0, 2.0)]
	await _cast()
	check(group.any(_bitten), "12 m off, 7 degrees aside of the stick")
	return true
