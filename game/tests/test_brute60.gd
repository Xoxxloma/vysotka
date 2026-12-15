## Task 60.1-60.2 (the author on build task-59: «громилы на первом уровне нерабочие,
## разгон очень долгий а вторая атака - они часто стоят уперевшись в стену … плюс
## скорее всего френдли файер их можно убрать»; «будто бы громилы на втором уровне куда
## более удачные»): the brute of tier 1 moves and attacks as the loader (rules §8яв,
## §8як.15) on its own knobs - its numbers the loader's; its charge's aim follows the
## hero 0.7 s of its 1 s windup, then stands; no charge where its body would meet a
## corner its eye-line passes (it wound up there and ran a metre into it); 1.5 s
## between attacks; the charge again 2.5 s after the last run ended; nearer than 2.5 m
## it grabs as far as the lift reaches. Its piston spares its own (`brute/friendly_fire`
## 0); the loader's thrust hurts them as before.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const LOADER_SCENE := preload("res://enemies/loader.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_brute60"
const FRAME := 1.0 / 60.0

var _arena: Arena
var _player: Player


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _begin(hero: Vector3, obstacles: Array[Rect2] = []) -> void:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"drum/preset", Tuning.Op.SET, 1.0)
	var layout := RoomLayout.new()
	layout.id = &"brute60_room"
	layout.size = Vector2(24.0, 30.0)
	layout.player_spawn = Vector2(hero.x, hero.z)
	layout.obstacles = obstacles
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)


func _enemy(scene: PackedScene, at: Vector3, target: Node3D) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(target, _arena.nav if target != null else null)
	enemy.position = at
	add_node(enemy)
	return enemy


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += FRAME
	return condition.call()


func test_its_numbers_are_the_loader_s() -> bool:
	var same := {
		&"brute/piston_range_min": &"loader/thrust_from", &"brute/piston_range_max": &"loader/ram_from",
		&"brute/piston_windup": &"loader/thrust_windup", &"brute/piston_width": &"loader/thrust_width",
		&"brute/piston_length": &"loader/thrust_length", &"brute/piston_damage": &"loader/thrust_damage",
		&"brute/piston_knockback": &"loader/thrust_knockback", &"brute/piston_stuck": &"loader/thrust_recovery",
		&"brute/charge_min_range": &"loader/ram_from", &"brute/charge_max": &"loader/ram_max",
		&"brute/charge_cooldown": &"loader/cooldown", &"brute/charge_windup": &"loader/aim",
		&"brute/charge_aim_track": &"loader/aim_track", &"brute/charge_speed": &"loader/ram_speed",
		&"brute/charge_length": &"loader/ram_length", &"brute/rest": &"loader/rest",
		&"brute/grab_windup": &"loader/lift_windup", &"brute/grab_hold": &"loader/lift_hold",
	}
	for key: StringName in same:
		check_near(float(Brute.TUNING.get(key, -1.0)), Loader.TUNING_OWN[same[key]], "task 60.1: %s as %s" % [key, same[key]])
	check_near(float(Brute.TUNING.get(&"brute/friendly_fire", -1.0)), 0.0, "task 60.2: its blows spare its own")
	# What is the brute's own stays: its walk, the grab's share of his health, the charge's blow.
	check_near(float(Brute.TUNING.get(&"brute/speed", -1.0)), 6.0, "its walk (task 4)")
	check_near(float(Brute.TUNING.get(&"brute/grab_damage_frac", -1.0)), 0.25, "its grab a quarter of his health (task 4)")
	check_near(float(Brute.TUNING.get(&"brute/charge_damage", -1.0)), 20.0, "its charge's blow (D-040)")
	return true


## §8яв.1 as the loader's: the path turns after him the first 0.7 s, then stands.
func test_the_charge_s_aim_follows_him_then_stands() -> bool:
	_begin(Vector3(0.0, 0.0, -1.0))
	var brute := _enemy(BRUTE_SCENE, Vector3(0.0, 0.0, 8.0), _player) as Brute
	check(await _until(func() -> bool: return brute.state == Brute.State.CHARGE_WINDUP, 1.0), "control: it winds up its charge at 9 m")
	var first := brute.charge_direction()
	_player.teleport(Vector3(3.0, 0.0, -1.0))
	await physics_frames(3)
	var followed := brute.charge_direction()
	check(followed.x > 0.2 and followed.angle_to(first) > deg_to_rad(10.0), "task 60.1: early in the windup the path follows him: %s" % followed)
	check(await _until(func() -> bool: return brute.charge_left() < 0.25, 1.0), "control: past 0.7 s of the windup")
	var stood := brute.charge_direction()
	_player.teleport(Vector3(-4.0, 0.0, -1.0))
	await physics_frames(3)
	check(brute.state == Brute.State.CHARGE_WINDUP or brute.state == Brute.State.CHARGE, "control: still its charge")
	check(brute.charge_direction().angle_to(stood) < deg_to_rad(1.0), "then it stands: %s" % brute.charge_direction())
	return true


## The bug of build task-59 (seed 4 of .logs/game-developer/t60's probe, corridor_l):
## the hero across an inner corner the eye-line clears by less than the brute's body -
## it wound up its charge at the corner, ran 0.8 m into it and stood stunned there.
## Red on e4c0937d's brute.gd (_may_charge: charge_line_clear, the eye-line only).
func test_no_charge_where_its_body_would_meet_a_corner() -> bool:
	# A block whose corner stands 0.4 m beside the line from the brute to the hero.
	_begin(Vector3(0.0, 0.0, -1.0), [Rect2(0.4, 2.0, 4.0, 2.0)] as Array[Rect2])
	Tuning.add_modifier(SOURCE, &"brute/speed", Tuning.Op.SET, 0.0)
	var brute := _enemy(BRUTE_SCENE, Vector3(0.0, 0.0, 8.0), _player) as Brute
	await physics_frames(2)
	check(brute.charge_line_clear(_player.global_position), "control: its eye-line clears the corner")
	check(not await _until(func() -> bool: return brute.is_charging(), 1.5), "task 60.1: no charge into the corner")
	return true


func test_the_charge_where_its_body_passes() -> bool:
	_begin(Vector3(0.0, 0.0, -1.0), [Rect2(1.2, 2.0, 4.0, 2.0)] as Array[Rect2])
	Tuning.add_modifier(SOURCE, &"brute/speed", Tuning.Op.SET, 0.0)
	var brute := _enemy(BRUTE_SCENE, Vector3(0.0, 0.0, 8.0), _player) as Brute
	check(await _until(func() -> bool: return brute.state == Brute.State.CHARGE_WINDUP, 1.0), "control: 1.2 m off the line its body passes - it charges")
	return true


## Further than loader/ram_max 11 m: no charge, it walks closer.
func test_no_charge_from_further_than_11_m() -> bool:
	_begin(Vector3(0.0, 0.0, -6.0))
	Tuning.add_modifier(SOURCE, &"brute/speed", Tuning.Op.SET, 0.0)
	var brute := _enemy(BRUTE_SCENE, Vector3(0.0, 0.0, 6.0), _player) as Brute
	check(not await _until(func() -> bool: return brute.is_charging(), 1.0), "task 60.1: 12 m - no charge")
	return true


## 14 m/s for 10 m; its next charge 2.5 s after the run ended (§8як.15's ram).
func test_the_run_and_its_cooldown_from_the_end() -> bool:
	_begin(Vector3(0.0, 0.0, -1.0))
	var brute := _enemy(BRUTE_SCENE, Vector3(0.0, 0.0, 8.0), _player) as Brute
	check(await _until(func() -> bool: return brute.state == Brute.State.CHARGE, 1.5), "control: it runs")
	var from := Enemy.flat(brute.global_position)
	await physics_frames(6)
	check_near(Enemy.flat(brute.velocity).length(), 14.0, "task 60.1: 14 m/s", 0.3)
	check(await _until(func() -> bool: return brute.state != Brute.State.CHARGE, 1.5), "control: its run over")
	check_near(Enemy.flat_distance(brute.global_position, from), 10.0, "10 m on the open floor", 0.5)
	check_near(brute.charge_cooldown_left(), 2.5, "its next 2.5 s from the run's end", 0.05)
	return true


## §8як.15: between its attacks 1.5 s (loader/rest) - after the piston's rebar.
func test_a_rest_between_its_attacks() -> bool:
	_begin(Vector3(0.0, 0.0, -4.0))
	Tuning.add_modifier(SOURCE, &"brute/charge_length", Tuning.Op.SET, 0.0)
	var brute := _enemy(BRUTE_SCENE, Vector3.ZERO, _player) as Brute
	check(await _until(func() -> bool: return brute.state == Brute.State.JAMMED, 1.5), "control: the piston struck")
	check(await _until(func() -> bool: return brute.state != Brute.State.JAMMED, 1.5), "control: free")
	var waited := 0.0
	while brute.state != Brute.State.PISTON and waited < 3.0:
		await physics_frames(1)
		waited += FRAME
		_player.teleport(Vector3(0.0, 0.0, Enemy.flat(brute.global_position).z - 4.0))
	check_near(waited, 1.5, "task 60.1: the next piston after 1.5 s", 0.1)
	return true


## Nearer than 2.5 m it turns to him and grabs - as far as the loader's lift reaches.
func test_at_2_3_m_it_grabs_him() -> bool:
	_begin(Vector3(2.3, 0.0, 0.0))
	var brute := _enemy(BRUTE_SCENE, Vector3.ZERO, _player) as Brute
	check(await _until(func() -> bool: return brute.state == Brute.State.GRAB_WINDUP, 0.3), "task 60.1: at once the grab, not the piston")
	check(brute.facing.x > 0.95, "turned to him at its side: %s" % brute.facing)
	check(await _until(func() -> bool: return brute.state == Brute.State.GRAB_HOLD, 1.0), "caught at 2.3 m")
	return true


## Task 60.2: a creep on the piston's strip is untouched; the hero beyond it is hit.
func test_its_piston_spares_its_own() -> bool:
	_begin(Vector3(0.0, 0.0, -4.5))
	Tuning.add_modifier(SOURCE, &"brute/charge_length", Tuning.Op.SET, 0.0)
	var creep := _enemy(CREEP_SCENE, Vector3(0.4, 0.0, -2.5), null)
	var hp := _player.health.hp
	var brute := _enemy(BRUTE_SCENE, Vector3.ZERO, _player) as Brute
	check(await _until(func() -> bool: return brute.state == Brute.State.JAMMED, 1.5), "control: the piston struck")
	check(brute.in_piston_strip(creep.global_position), "control: the creep on its strip")
	check_near(creep.health.hp, creep.health.max_hp, "task 60.2: its own untouched", 0.01)
	check(_player.health.hp < hp, "control: the hero was hit")
	return true


## brute/friendly_fire 1 brings §7.4 back for the brute.
func test_with_the_knob_on_its_own_are_hit() -> bool:
	_begin(Vector3(0.0, 0.0, -4.5))
	Tuning.add_modifier(SOURCE, &"brute/friendly_fire", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"brute/charge_length", Tuning.Op.SET, 0.0)
	var creep := _enemy(CREEP_SCENE, Vector3(0.3, 0.0, -2.5), null)
	var brute := _enemy(BRUTE_SCENE, Vector3.ZERO, _player) as Brute
	check(await _until(func() -> bool: return brute.state == Brute.State.JAMMED, 1.5), "control: the piston struck")
	check(creep.health.hp < creep.health.max_hp, "brute/friendly_fire 1: its own on the strip hit")
	return true


## Task 60.2: the loader's thrust (§8як.15) hurts its own as before.
func test_the_loader_s_thrust_still_hits_its_own() -> bool:
	_begin(Vector3(0.0, 0.0, -4.5))
	var creep := _enemy(CREEP_SCENE, Vector3(0.3, 0.0, -2.5), null)
	var loader := _enemy(LOADER_SCENE, Vector3.ZERO, _player) as Loader
	check(await _until(func() -> bool: return loader.state == Brute.State.JAMMED, 1.5), "control: the thrust struck")
	check(creep.health.hp < creep.health.max_hp, "the loader's own on its strip hit, as ever")
	return true
