## Task 71, S5 (rules §8ях.6; the author's `tasks/tier3.md`: «раскручивается и
## катится тараном, отскакивая от стен, как шар в пинболе, до трёх раз подряд;
## после третьего отскока кресло встаёт - он открыт»). The Nomenklatura man: a
## bounce off a wall turns the way by the law of reflection; after the third
## bounce it stands stunned and open (hits ×2); a ram run out on the open floor
## is the loader's skid, ×1; the hero is struck once a ram, the chair rolls on;
## up close the chair turns round; a wide body.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const NOMEN_SCENE := preload("res://enemies/nomenklatura.tscn")
const SOURCE := &"test_nomenklatura71"

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	AttackTokens.clear()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _begin(hero: Vector3, size: Vector2) -> void:
	_knob(&"player/hurt_invuln", 0.0)
	_knob(&"player/max_hp", 1000.0)
	# Its first ram at once (nomen/first 3 s walks it nearer than nomen/ram_from).
	_knob(&"nomen/first", 0.0)
	var layout := RoomLayout.new()
	layout.id = &"nomen_room"
	layout.size = size
	layout.player_spawn = Vector2(hero.x, hero.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)
	_player.control_enabled = false


func _nomen(at: Vector3) -> Nomenklatura:
	var nomen := NOMEN_SCENE.instantiate() as Nomenklatura
	nomen.setup(_player, _arena.nav)
	nomen.position = at
	add_node(nomen)
	return nomen


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += 1.0 / 60.0
	return condition.call()


## Waits for the spin to fix its aim, then steps the hero off the line to `away`.
func _aim_then_step(nomen: Nomenklatura, away: Vector3) -> void:
	check(await _until(func() -> bool: return nomen.state == Brute.State.CHARGE_WINDUP, 6.0), "control: it spins up")
	await _until(func() -> bool: return nomen.aimed() > 0.75, 1.5)
	_player.teleport(away)


func test_the_numbers() -> bool:
	var numbers := {
		&"nomen/hp": 160.0, &"nomen/bounces": 3.0, &"nomen/spin": 1.0, &"nomen/damage": 25.0,
		&"nomen/knock": 5.0, &"nomen/cooldown": 3.0, &"nomen/open": 2.5, &"nomen/open_taken": 2.0,
	}
	for key: StringName in numbers:
		check_near(Nomenklatura.TUNING_N[key], float(numbers[key]), "71 S5 %s" % key)
	_begin(Vector3(0.0, 0.0, -6.0), Vector2(20.0, 20.0))
	var nomen := _nomen(Vector3(0.0, 0.0, 4.0))
	await physics_frames(1)
	check_near(nomen.health.max_hp, 160.0, "its health")
	check(nomen.armor() == null, "no armour")
	check(nomen.body_radius >= EntryPoints.WIDE_FROM, "a wide body (§8яи: the wide ways): %.2f" % nomen.body_radius)
	return true


func test_reflection_is_the_angle_in() -> bool:
	var out := Nomenklatura.reflect(Vector3(-0.6, 0.0, -0.8), Vector3(1.0, 0.0, 0.0))
	check(out.is_equal_approx(Vector3(0.6, 0.0, -0.8)), "off a wall facing +x: %s" % out)
	_begin(Vector3(-6.0, 0.0, -2.0), Vector2(20.0, 20.0))
	var nomen := _nomen(Vector3(-2.0, 0.0, 0.0))
	await _aim_then_step(nomen, Vector3(6.0, 0.0, 8.0))
	var going_in := nomen.charge_direction()
	check(going_in.x < -0.5, "control: at the west wall: %s" % going_in)
	check(await _until(func() -> bool: return nomen.bounces_done >= 1, 4.0), "it bounces off the wall")
	var going_out := nomen.charge_direction()
	check_near(going_out.x, -going_in.x, "x turned back: %s from %s" % [going_out, going_in], 0.02)
	check_near(going_out.z, going_in.z, "z kept: the angle out the angle in", 0.02)
	return true


func test_three_bounces_then_it_stands_open_x2() -> bool:
	# A lane 6 m wide: the chair crosses it three times.
	_begin(Vector3(-2.4, 0.0, 6.0), Vector2(6.0, 40.0))
	var nomen := _nomen(Vector3(0.0, 0.0, 10.0))
	await _aim_then_step(nomen, Vector3(2.4, 0.0, 16.0))
	check(await _until(func() -> bool: return nomen.rams_opened > 0 or nomen.rams_stood > 0, 6.0), "the ram ends")
	check_eq(nomen.bounces_done, 3, "three bounces")
	check_eq(nomen.rams_opened, 1, "after the third the chair stands")
	check(nomen.is_stunned() and nomen.is_open(), "open")
	var hp := nomen.health.hp
	nomen.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE, _player))
	check_near(hp - nomen.health.hp, 20.0, "×2 on it", 0.01)
	return true


func test_run_out_on_the_open_floor_a_skid_x1() -> bool:
	_begin(Vector3(0.0, 0.0, 2.0), Vector2(30.0, 44.0))
	var nomen := _nomen(Vector3(0.0, 0.0, 8.0))
	await _aim_then_step(nomen, Vector3(8.0, 0.0, 2.0))
	check(await _until(func() -> bool: return nomen.rams_stood > 0 or nomen.rams_opened > 0, 4.0), "the ram ends")
	check_eq(nomen.bounces_done, 0, "no wall")
	check_eq(nomen.rams_stood, 1, "stood short")
	check(absf(nomen.global_position.z - (8.0 - 12.0)) < 1.0, "a leg nomen/leg_max 12 m: z %.2f" % nomen.global_position.z)
	check(nomen.is_stunned() and not nomen.is_open(), "the loader's skid: stunned, ×1")
	return true


func test_the_hero_struck_once_a_ram_it_rolls_on() -> bool:
	_begin(Vector3(-2.4, 0.0, 6.0), Vector2(6.0, 40.0))
	var nomen := _nomen(Vector3(0.0, 0.0, 10.0))
	check(await _until(func() -> bool: return nomen.state == Brute.State.CHARGE, 6.0), "control: it rolls")
	var hp := _player.health.hp
	check(await _until(func() -> bool: return nomen.rams_hit > 0, 3.0), "it runs into him")
	check(await _until(func() -> bool: return nomen.state != Brute.State.CHARGE, 6.0), "the ram ends")
	check(nomen.bounces_done >= 1, "it rolled on past him")
	check_near(hp - _player.health.hp, 25.0, "once a ram: 25", 0.01)
	return true


func test_up_close_the_chair_turns_round() -> bool:
	_begin(Vector3(0.0, 0.0, 1.5), Vector2(20.0, 20.0))
	var nomen := _nomen(Vector3(0.0, 0.0, 0.0))
	check(await _until(func() -> bool: return nomen.state == Brute.State.TELEGRAPH, 3.0), "close up: the turn round")
	var hp := _player.health.hp
	await seconds(0.8)
	check_near(hp - _player.health.hp, 15.0, "nomen/spin_damage 15", 0.01)
	return true
