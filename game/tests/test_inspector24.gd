## Rules §8яв.1 (the author's task 24, D-075) with the critic's §8яв.3а: the
## inspector. It raises its stamp 0.5 s and stamps «БРАК» on the hero it sees
## (a cover saves him); the mark 5 s, renewed by a second stamp, never doubled;
## while it lasts an enemy's blow from within 8 m of him ×1.25 - not a hazard's,
## not one from farther; a blow of the hero's on the inspector takes it off;
## seen over his head (not in his tree) and at the health bar (a red frame,
## «+25 %»); it keeps 8-10 m and heals nobody.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const INSPECTOR_SCENE := preload("res://enemies/inspector.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_inspector24"

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _begin(hero: Vector3) -> void:
	_knob(&"player/hurt_invuln", 0.0)
	_knob(&"player/max_hp", 1000.0)
	var layout := RoomLayout.new()
	layout.id = &"inspector_room"
	layout.size = Vector2(26.0, 30.0)
	layout.player_spawn = Vector2(hero.x, hero.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)


func _inspector(at: Vector3) -> Inspector:
	var inspector := INSPECTOR_SCENE.instantiate() as Inspector
	inspector.setup(_player, _arena.nav)
	inspector.position = at
	add_node(inspector)
	return inspector


## A creep standing (no target) at `at`: a blow's source.
func _creep(at: Vector3) -> Enemy:
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, _arena.nav)
	creep.position = at
	add_node(creep)
	return creep


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += 1.0 / 60.0
	return condition.call()


## A blow of 10 on the hero from `source`; what it took.
func _blow(source: Node) -> float:
	var hp := _player.health.hp
	_player.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE, source))
	return hp - _player.health.hp


func test_the_numbers_are_the_rules() -> bool:
	var numbers := {
		&"inspector/period": 6.0, &"inspector/warn": 0.5, &"inspector/mark_sec": 5.0, &"inspector/near": 8.0,
		&"inspector/boost": 0.25, &"inspector/keep_min": 8.0, &"inspector/keep_max": 10.0, &"inspector/reach": 12.0,
	}
	for key: StringName in numbers:
		check_near(Inspector.TUNING_OWN[key], float(numbers[key]), "§8яв %s" % key)
	check_near(Inspector.TUNING_OWN[&"inspector/hp"], Support.TUNING[&"support/hp"], "§8яв.1 health as the healer's")
	return true


func test_it_stamps_him_after_its_0_5_s_windup_over_his_head() -> bool:
	_begin(Vector3(0.0, 0.0, 0.0))
	var inspector := _inspector(Vector3(0.0, 0.0, 9.0))
	check(await _until(func() -> bool: return inspector.is_stamping(), 5.0), "control: it raises its stamp")
	var raised := 0
	while inspector.is_stamping() and raised < 60:
		await physics_frames(1)
		raised += 1
	check(absf(raised / 60.0 - 0.5) < 0.06, "§8яв.3а its windup 0.5 s: %.2f" % (raised / 60.0))
	await physics_frames(1)
	var mark := Inspector.mark_of(_player)
	check(mark != null and inspector.stamps == 1, "§8яв.3а then the mark at once")
	if mark == null:
		return true
	check_eq(mark.text(), Strings.of(&"STAMP_DEFECT"), "§8яв.1 «БРАК»")
	check(mark.find_children("*", "Label3D", true, false).is_empty(), "§8яд.5б nothing over his head: «БРАК» at the health bar only")
	check(not _player.is_ancestor_of(mark), "§8яв.3а beside him, not in his tree: his teal his own")
	check_near(mark.left, 5.0, "§8яв.1 5 s", 0.1)
	return true


func test_a_cover_saves_him() -> bool:
	_begin(Vector3(0.0, 0.0, 0.0))
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20.0, 3.0, 0.5)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0.0, 1.5, 4.5)
	add_node(wall)
	var inspector := _inspector(Vector3(0.0, 0.0, 9.0))
	check(await _until(func() -> bool: return inspector.is_stamping(), 5.0), "control: it raises its stamp")
	await seconds(0.7)
	check(not Inspector.is_marked(_player), "§8яв.3а behind a cover no mark")
	return true


func test_plus_25_from_an_enemy_within_8_m_only() -> bool:
	_begin(Vector3(0.0, 0.0, 0.0))
	var near := _creep(Vector3(0.0, 0.0, 5.0))
	var far := _creep(Vector3(0.0, 0.0, -10.0))
	await physics_frames(2)
	check_near(_blow(near), 10.0, "control: unmarked 10", 0.01)
	Inspector.stamp(_player)
	await physics_frames(1)
	check_near(_blow(near), 12.5, "§8яв.1 within 8 m: +25 %", 0.01)
	check_near(_blow(far), 10.0, "§8яв.1 from 10 m: as it was", 0.01)
	check_near(_blow(null), 10.0, "§8яв.3а a hazard's: as it was", 0.01)
	return true


func test_a_second_stamp_renews_never_doubles() -> bool:
	_begin(Vector3(0.0, 0.0, 0.0))
	var near := _creep(Vector3(0.0, 0.0, 4.0))
	Inspector.stamp(_player)
	await seconds(3.0)
	Inspector.stamp(_player)
	await physics_frames(1)
	check_eq(get_tree_marks(), 1, "§8яв.1 one mark")
	check_near(Inspector.mark_of(_player).left, 5.0, "§8яв.1 renewed: 5 s again", 0.1)
	check_near(_blow(near), 12.5, "never doubled: +25 %", 0.01)
	return true


func get_tree_marks() -> int:
	return _player.get_tree().get_nodes_in_group(Inspector.Mark.GROUP).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion()).size()


func test_it_lasts_5_s_then_all_as_it_was() -> bool:
	_begin(Vector3(0.0, 0.0, 0.0))
	var near := _creep(Vector3(0.0, 0.0, 4.0))
	var before := _player.health.pre_hit
	Inspector.stamp(_player)
	await seconds(4.8)
	check(Inspector.is_marked(_player), "§8яв.1 still at 4.8 s")
	await seconds(0.4)
	check(not Inspector.is_marked(_player), "§8яв.1 gone at 5 s")
	check_near(_blow(near), 10.0, "as it was", 0.01)
	check(_player.health.pre_hit == before, "his health's say back as it was")
	return true


func test_a_blow_of_the_hero_s_on_it_takes_the_mark_off() -> bool:
	_begin(Vector3(0.0, 0.0, 0.0))
	var inspector := _inspector(Vector3(0.0, 0.0, 9.0))
	await physics_frames(2)
	Inspector.stamp(_player)
	await physics_frames(1)
	inspector.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player))
	await physics_frames(2)
	check(not Inspector.is_marked(_player), "§8яв.1 his blow takes it off")
	check_eq(inspector.marks_taken_off, 1, "counted")
	return true


func test_at_the_health_bar_a_red_frame_and_plus_25() -> bool:
	_begin(Vector3(0.0, 0.0, 0.0))
	var hud := GameHud.new()
	add_node(hud)
	await frames(1)
	check(not hud.is_defect_shown(), "control: none")
	var mark := Inspector.stamp(_player)
	await frames(2)
	check(hud.is_defect_shown(), "§8яв.3а a red frame at the health bar")
	check_eq(hud.defect_text(), "%s +25 %%" % Strings.of(&"STAMP_DEFECT"), "§8яв.3а with §8яд.5б «БРАК +25 %» by it")
	mark.take_off()
	await frames(2)
	check(not hud.is_defect_shown() and hud.defect_text() == "", "gone with the mark")
	return true


func test_it_keeps_8_to_10_m_and_heals_nobody() -> bool:
	_begin(Vector3(0.0, 0.0, 0.0))
	var hurt := _creep(Vector3(2.0, 0.0, 6.0))
	var inspector := _inspector(Vector3(0.0, 0.0, 3.0))
	await physics_frames(2)
	hurt.health.apply_hit(HitInfo.make(10.0, HitInfo.KIND_AREA))
	var hp := hurt.health.hp
	await seconds(2.5)
	var away := Enemy.flat(inspector.global_position).distance_to(Enemy.flat(_player.global_position))
	check(away > 7.0, "§8яв.1 it keeps 8-10 m: %.2f" % away)
	check_near(hurt.health.hp, hp, "§8яв.1 it heals nobody", 0.01)
	check(not inspector.has_aura(), "no aura (§8як.18: the tier-1 healer's)")
	return true
