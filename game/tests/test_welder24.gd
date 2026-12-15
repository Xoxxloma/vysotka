## Rules §8яв.1 (the author's task 24, D-075) with the critic's §8яв.3а: the
## welder. Its first beam 2 s after it comes; a red line 0.6 s, then the beam
## 2 s - 16 a second (task 51; 20 before) to the hero in it, turning at him no faster than 45° a
## second, 7 m or to the first cover; it runs through enemies hurting none; a
## blow of the hero's breaks it (it stands 1 s); it keeps 4-6.5 m and backs off
## nearer than 3 m. §8ял.2 (task 31): 2 s between beams (test_welder31 its look).
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const WELDER_SCENE := preload("res://enemies/welder.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_welder24"

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _begin(hero: Vector3, size: Vector2 = Vector2(24.0, 30.0)) -> void:
	_knob(&"player/hurt_invuln", 0.0)
	_knob(&"player/max_hp", 1000.0)
	var layout := RoomLayout.new()
	layout.id = &"welder_room"
	layout.size = size
	layout.player_spawn = Vector2(hero.x, hero.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)


func _welder(at: Vector3) -> Welder:
	var welder := WELDER_SCENE.instantiate() as Welder
	welder.setup(_player, _arena.nav)
	welder.position = at
	add_node(welder)
	return welder


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += 1.0 / 60.0
	return condition.call()


## A wall (the world's body) `size` at `at`: a cover.
func _cover(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at + Vector3(0.0, size.y * 0.5, 0.0)
	add_node(body)
	return body


func test_the_numbers_are_the_rules() -> bool:
	var numbers := {
		&"welder/warn": 0.6, &"welder/beam_sec": 2.0, &"welder/turn": 45.0, &"welder/reach": 7.0,
		&"welder/damage": 16.0, &"welder/recover": 1.0, &"welder/keep_min": 4.0, &"welder/keep_max": 6.5,
		&"welder/flee": 3.0, &"welder/first": 2.0, &"welder/cooldown": 2.0,
	}
	for key: StringName in numbers:
		check_near(Welder.TUNING_OWN[key], float(numbers[key]), "§8яв %s" % key)
	check_near(Welder.TUNING_OWN[&"welder/hp"], Shooter.TUNING[&"shooter/hp"], "§8яв.1 health as the shooter's")
	return true


func test_its_first_beam_2_s_after_it_comes_its_line_0_6_s_before() -> bool:
	_begin(Vector3(0.0, 0.0, 0.0))
	var welder := _welder(Vector3(0.0, 0.0, 5.0))
	var warned_at := -1.0
	var beamed_at := -1.0
	var frames_gone := 0
	while frames_gone < 240 and beamed_at < 0.0:
		await physics_frames(1)
		frames_gone += 1
		if warned_at < 0.0 and welder.is_warning():
			warned_at = frames_gone / 60.0
		if welder.is_beaming():
			beamed_at = frames_gone / 60.0
	check(beamed_at > 1.8 and beamed_at < 2.4, "§8яв.3а the first beam 2 s after it comes: %.2f" % beamed_at)
	check(warned_at > 0.0 and absf(beamed_at - warned_at - 0.6) < 0.06, "§8яв.1 its red line 0.6 s before: %.2f" % (beamed_at - warned_at))
	return true


func test_16_a_second_to_the_hero_in_it() -> bool:
	_begin(Vector3(0.0, 0.0, 0.0))
	var welder := _welder(Vector3(0.0, 0.0, 5.0))
	check(await _until(func() -> bool: return welder.is_beaming(), 4.0), "control: its beam")
	var hp := _player.health.hp
	await seconds(1.0)
	check_near(hp - _player.health.hp, 16.0, "§8яв.1 (task 51) 16 a second", 2.0)
	check(await _until(func() -> bool: return not welder.is_beaming(), 1.5), "§8яв.1 2 s of it")
	return true


func test_it_turns_at_him_no_faster_than_45_a_second() -> bool:
	_begin(Vector3(0.0, 0.0, 0.0))
	var welder := _welder(Vector3(0.0, 0.0, 5.0))
	check(await _until(func() -> bool: return welder.is_beaming(), 4.0), "control: its beam")
	var was := welder.aim_direction()
	_player.teleport(Vector3(5.0, 0.0, 5.0))
	await seconds(0.5)
	var turned := rad_to_deg(was.angle_to(welder.aim_direction()))
	check(turned > 18.0 and turned < 27.0, "§8яв.1 45° a second: %.1f° in 0.5 s" % turned)
	return true


func test_a_blow_of_the_hero_s_breaks_it_it_stands_1_s() -> bool:
	_begin(Vector3(0.0, 0.0, 0.0))
	var welder := _welder(Vector3(0.0, 0.0, 5.0))
	check(await _until(func() -> bool: return welder.is_beaming(), 4.0), "control: its beam")
	welder.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player))
	await physics_frames(1)
	check(not welder.is_beaming() and welder.beams_broken == 1, "§8яв.1 a blow breaks it")
	var at := Enemy.flat(welder.global_position)
	var hp := _player.health.hp
	await seconds(0.8)
	check(welder.stand_left() > 0.0 and Enemy.flat(welder.global_position).distance_to(at) < 0.05, "§8яв.3а it stands 1 s")
	check_near(_player.health.hp, hp, "no harm since", 0.01)
	return true


func test_cover_cuts_it() -> bool:
	_begin(Vector3(0.0, 0.0, 0.0))
	var welder := _welder(Vector3(0.0, 0.0, 6.0))
	check(await _until(func() -> bool: return welder.is_beaming(), 4.0), "control: its beam")
	_cover(Vector3(0.0, 0.0, 3.0), Vector3(3.0, 2.0, 0.5))
	await physics_frames(3)
	check(welder.beam_end().z > 2.5, "§8яв.3а the cover cuts it: its end %s" % welder.beam_end())
	var hp := _player.health.hp
	await seconds(0.5)
	check_near(_player.health.hp, hp, "§8яв.3а the hero behind the cover unhurt", 0.01)
	return true


func test_it_runs_through_enemies_hurting_none() -> bool:
	_knob(&"creep/hp", 500.0)
	_begin(Vector3(0.0, 0.0, 0.0))
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, _arena.nav)
	creep.position = Vector3(0.0, 0.0, 2.5)
	add_node(creep)
	var welder := _welder(Vector3(0.0, 0.0, 5.5))
	check(await _until(func() -> bool: return welder.is_beaming(), 4.0), "control: its beam")
	creep.global_position = Vector3(0.0, 0.0, 2.5)
	var creep_hp := creep.health.hp
	var hp := _player.health.hp
	await seconds(0.6)
	check_near(creep.health.hp, creep_hp, "§8яв.3а the enemy in it unhurt", 0.01)
	check(_player.health.hp < hp, "§8яв.3а and on through it to the hero")
	return true


func test_it_keeps_4_to_6_5_m_and_backs_off_under_3() -> bool:
	_begin(Vector3(0.0, 0.0, 0.0))
	# §8яз: a creep far off is its company - the room's last keeps no distance.
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, null)
	creep.position = Vector3(-10.0, 0.0, 13.0)
	add_node(creep)
	var welder := _welder(Vector3(0.0, 0.0, 2.0))
	await seconds(1.5)
	var near := Enemy.flat(welder.global_position).distance_to(Enemy.flat(_player.global_position))
	check(near > 3.2, "§8яв.3а nearer than 3 m it backs off: %.2f" % near)
	_player.teleport(Vector3(0.0, 0.0, -10.0))
	check(await _until(func() -> bool: return Enemy.flat(welder.global_position).distance_to(Enemy.flat(_player.global_position)) <= 6.7, 10.0), "§8яв.3а from far it comes within 6.5 m (after its beam and its 2 s)")
	return true
