## Task 71, S12 (rules §8ях.9; the author's `tasks/tier3.md`: «бегает вдвое
## быстрее героя и не останавливается: кружит, вбегает, бьёт портфелем со спины,
## уносится. Слабый - падает с одной серии»; «врезался в стену - на секунду
## упал»). The courier: his raids begin only behind the hero, strike him once,
## run on; a wall met in the run lays him down 1 s; a punch staggers him, a
## drum's shot stuns him; one series kills him.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const COURIER_SCENE := preload("res://enemies/courier.tscn")
const SOURCE := &"test_courier71"

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	AttackTokens.clear()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _begin(hero: Vector3, size: Vector2, aim: Vector3) -> void:
	_knob(&"player/max_hp", 100000.0)
	_knob(&"player/hurt_invuln", 0.0)
	var layout := RoomLayout.new()
	layout.id = &"courier_room"
	layout.size = size
	layout.player_spawn = Vector2(hero.x, hero.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)
	_player.control_enabled = false
	_player.set_aim_override(aim)


func _courier(at: Vector3) -> Courier:
	var courier := COURIER_SCENE.instantiate() as Courier
	courier.setup(_player, _arena.nav)
	courier.position = at
	_arena.add_child(courier)
	return courier


func test_the_numbers() -> bool:
	var numbers := {&"courier/hp": 30.0, &"courier/raid_speed": 13.0, &"courier/damage": 12.0, &"courier/wall_stun": 1.0, &"courier/back_deg": 110.0}
	for key: StringName in numbers:
		check_near(Courier.TUNING[key], float(numbers[key]), "71 S12 %s" % key)
	check(Courier.TUNING[&"courier/hp"] < 35.0, "one series of fists (35) kills him")
	return true


func test_he_raids_only_from_behind_strikes_once_runs_on() -> bool:
	# Task 77.2: courier/patience 1.5 s - he raids from any side after it; his wish for
	# the back seen with the patience long.
	_knob(&"courier/patience", 30.0)
	_begin(Vector3.ZERO, Vector2(30.0, 30.0), Vector3(0.0, 0.0, -1.0))
	# In front of him to begin with.
	var courier := _courier(Vector3(0.0, 0.0, -5.0))
	var hp := _player.health.hp
	var angles: Array[float] = []
	var was := courier.state
	var waited := 0.0
	while courier.raids < 2 and waited < 12.0:
		await physics_frames(1)
		waited += 1.0 / 60.0
		if courier.state == Courier.State.WARN and was != Courier.State.WARN:
			var offset := Enemy.flat(courier.global_position) - Enemy.flat(_player.global_position)
			angles.append(rad_to_deg(Vector3(0.0, 0.0, -1.0).angle_to(offset.normalized())))
		was = courier.state
	check(angles.size() >= 1, "he raids")
	for angle in angles:
		check(angle >= 110.0, "each raid from behind him: %.0f°" % angle)
	await seconds(1.0)
	check(courier.raids_hit >= 1, "his case finds the hero")
	check_near(hp - _player.health.hp, 12.0 * courier.raids_hit, "12 a raid, once each", 0.01)
	check(not courier.is_raiding() or courier.state == Courier.State.WARN, "he runs on and circles again")
	return true


func test_a_wall_in_his_run_lays_him_down_1_s() -> bool:
	_knob(&"courier/through", 14.0)
	_begin(Vector3(0.0, 0.0, 2.0), Vector2(20.0, 16.0), Vector3(0.0, 0.0, -1.0))
	var courier := _courier(Vector3(0.0, 0.0, 6.5))
	var waited := 0.0
	while courier.walls_met == 0 and waited < 8.0:
		await physics_frames(1)
		waited += 1.0 / 60.0
	check_eq(courier.walls_met, 1, "the wall at the end of his line")
	check(courier.is_stunned(), "down")
	await seconds(0.8)
	check(courier.is_stunned(), "about 1 s")
	await seconds(0.4)
	check(not courier.is_stunned(), "then up")
	return true


func test_a_punch_staggers_a_shot_stuns() -> bool:
	_begin(Vector3.ZERO, Vector2(30.0, 30.0), Vector3(0.0, 0.0, -1.0))
	var courier := _courier(Vector3(0.0, 0.0, 5.0))
	await physics_frames(2)
	courier.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, _player))
	check(courier.is_stunned(), "a punch: he staggers")
	await seconds(0.6)
	check(not courier.is_stunned(), "courier/stagger 0.5 s")
	courier.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_DRUM, _player))
	await seconds(0.8)
	check(courier.is_stunned(), "a drum's shot: courier/shot_stun 1 s")
	courier.hurtbox.take_hit(HitInfo.make(35.0, HitInfo.KIND_MELEE, _player))
	check(courier.health.is_dead(), "a series' 35 kills him")
	return true
