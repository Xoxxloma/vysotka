## Rules §8яв.1, §8яв.3а, §8ял.3: the inspector stamps «БРАК» on the hero it sees (a cover saves him),
## renewed, never doubled; enemy blows from near him harder, not a hazard's; his blow on it clears the
## mark; seen at the health bar and over his head; it heals nobody. The stamp's flight: test_inspector31.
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
		&"inspector/period": 4.0, &"inspector/warn": 0.5, &"inspector/mark_sec": 5.0, &"inspector/near": 8.0,
		&"inspector/boost": 0.25, &"inspector/keep_min": 5.0, &"inspector/keep_max": 6.0, &"inspector/reach": 12.0,
		&"inspector/seal_flight": 0.3,
	}
	for key: StringName in numbers:
		check_near(Inspector.TUNING_OWN[key], float(numbers[key]), "§8яв %s" % key)
	check_near(Inspector.TUNING_OWN[&"inspector/hp"], Support.TUNING[&"support/hp"], "§8яв.1 health as the healer's")
	return true


func test_it_stamps_him_after_its_0_5_s_windup_over_his_head() -> bool:
	_begin(Vector3(0.0, 0.0, 0.0))
	var inspector := _inspector(Vector3(0.0, 0.0, 5.5))
	check(await _until(func() -> bool: return inspector.is_stamping(), 5.0), "control: it raises its stamp")
	var raised := 0
	while inspector.is_stamping() and raised < 60:
		await physics_frames(1)
		raised += 1
	check(absf(raised / 60.0 - 0.5) < 0.06, "§8яв.3а its windup 0.5 s: %.2f" % (raised / 60.0))
	await physics_frames(1)
	check(inspector.is_seal_flying() and not Inspector.is_marked(_player), "§8ял.3 then its seal flies")
	await seconds(0.32)
	var mark := Inspector.mark_of(_player)
	check(mark != null and inspector.stamps == 1, "§8ял.3 the mark as the seal lands (0.3 s)")
	if mark == null:
		return true
	check_eq(mark.text(), Strings.of(&"STAMP_DEFECT"), "§8яв.1 «БРАК»")
	var word := mark.get_node_or_null(NodePath(Inspector.Mark.WORD_NAME)) as Label3D
	check(word != null and word.text == mark.text(), "§8ял.3 «БРАК» over his head")
	check(word != null and word.position.y > Drum.MARK_HEIGHT + ChamberMark.ICON_HEIGHT, "§8ял.3 above the chamber's mark")
	check(not _player.is_ancestor_of(mark), "§8яв.3а beside him, not in his tree: his teal his own")
	check_near(mark.left, 5.0, "§8яв.1 5 s", 0.1)
	return true


## A cover between them as it raises its stamp (§8ял.3: blind, it raises none).
func test_a_cover_saves_him() -> bool:
	_begin(Vector3(0.0, 0.0, 0.0))
	var inspector := _inspector(Vector3(0.0, 0.0, 5.5))
	check(await _until(func() -> bool: return inspector.is_stamping(), 5.0), "control: it raises its stamp")
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20.0, 3.0, 0.5)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0.0, 1.5, 2.5)
	add_node(wall)
	await seconds(0.9)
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


## §8ял.3: the mark never makes a boss's blow harder - every boss's body (the
## Trio, the Brigade and its workers, the Host, the Kadrovik, the roof's core), from within 8 m as a creep's.
func test_the_mark_never_boosts_a_boss() -> bool:
	_begin(Vector3(0.0, 0.0, 0.0))
	var bodies: Dictionary[String, Array] = {
		"the Kadrovik": Kadrovik.TRAITS, "the Host": Host.TRAITS, "the roof's core": HouseCore.TRAITS,
		"a Brigade's worker": BrigadeWorker.TRAITS,
	}
	for script: GDScript in [Boss, Brigade]:
		var body := script.new() as Actor
		bodies[script.get_global_name()] = body.traits.duplicate()
		body.free()
	var control := _creep(Vector3(0.0, 0.0, 4.0))
	var bosses: Dictionary[String, Enemy] = {}
	for who: String in bodies:
		var boss := _creep(Vector3(0.0, 0.0, 4.0))
		boss.traits.assign(bodies[who])
		check(boss.has_trait(Traits.BOSS_BODY), "control: %s a boss's body" % who)
		bosses[who] = boss
	await physics_frames(2)
	Inspector.stamp(_player)
	await physics_frames(1)
	check_near(_blow(control), 12.5, "control: a creep's blow +25 %", 0.01)
	for who: String in bosses:
		check_near(_blow(bosses[who]), 10.0, "§8ял.3 %s's blow as it was" % who, 0.01)
		check(not Inspector.boosted(bosses[who]), "§8ял.3 %s never pulses red" % who)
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


func test_it_keeps_5_to_6_m_and_heals_nobody() -> bool:
	_begin(Vector3(0.0, 0.0, 0.0))
	var hurt := _creep(Vector3(2.0, 0.0, 6.0))
	var inspector := _inspector(Vector3(0.0, 0.0, 3.0))
	await physics_frames(2)
	hurt.health.apply_hit(HitInfo.make(10.0, HitInfo.KIND_AREA))
	var hp := hurt.health.hp
	await seconds(2.5)
	var away := Flat.of(inspector.global_position).distance_to(Flat.of(_player.global_position))
	check(away > 4.8 and away < 6.5, "§8ял.3 it keeps 5-6 m: %.2f" % away)
	check_near(hurt.health.hp, hp, "§8яв.1 it heals nobody", 0.01)
	check(not inspector.has_aura(), "no aura (§8як.18: the tier-1 healer's)")
	return true
