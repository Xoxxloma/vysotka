## The drum presets' modules (rules §3а) cast on the game's drum (§8д.21: the presets are gone):
## the wave, the stun's cone, the chain, the arson's canister and afterburn, the casing,
## «Синтез»'s core.
extends TestCase

const WOUNDS := preload("res://drum/wounds.gd")
const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const DT := 1.0 / 60.0
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")

var _player: Player
var _controller: DrumController
var _effects: ModuleEffects
var _fired: Array[ShotResult] = []


func cleanup() -> void:
	if Events.drum_fired.is_connected(_on_fired):
		Events.drum_fired.disconnect(_on_fired)
	Tuning.remove_modifiers(&"test_drum_presets")
	super.cleanup()
	Tuning.set_value(&"drum/enabled", 1.0)


func _on_fired(result: ShotResult) -> void:
	_fired.append(result)


## The six modules these tests cast, each in the drum.
const SIX: Array[StringName] = [&"wave", &"lunge", &"stun", &"chain", &"arson", &"casing"]


## The hero at the origin aiming at -Z, the game's drum holding `ids` started and in a
## fight, its effects.
func _stage(ids: Array[StringName] = SIX) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	_controller = DrumController.new()
	add_node(_controller)
	_effects = ModuleEffects.new()
	add_node(_effects)
	_effects.setup(_controller, _player)
	LoopDrum.start(_controller, 7, ids)
	_fired = []
	if not Events.drum_fired.is_connected(_on_fired):
		Events.drum_fired.connect(_on_fired)


func _ready_now() -> void:
	if not _controller.is_ready():
		_controller.advance(_controller.cooldown_left() + 0.001)


func _enemy(scene: PackedScene, at: Vector3, hp: float = 1000.0) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = hp
	enemy.health.reset()
	return enemy


# --- the modules of the presets ---------------------------------------------------


func test_the_wave_of_the_steps() -> bool:
	_stage()
	var near := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -4.5))
	var far := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -5.5))
	var brute := _enemy(BRUTE_SCENE, Vector3(4.0, 0.0, 0.0))
	await physics_frames(2)
	_effects.cast(&"wave")
	check_near(near.health.max_hp - near.health.hp, 25.0, "radius 5, 25 damage")
	check_near(far.health.hp, far.health.max_hp, "5.5 m away: untouched")
	check_near(brute.health.max_hp - brute.health.hp, 25.0 * Tuning.f(&"module/wave/firm", 1.0), "the brute, whom it does not move, harder")
	check_near(brute.knockback_velocity().length(), 7.0, "and thrown at 7 m/s whatever its weight", 0.05)
	check_near(near.knockback_velocity().length(), 14.0, "a creep at 14 m/s", 0.05)
	return true


func test_the_stun_cone() -> bool:
	_stage()
	var ahead := _enemy(CREEP_SCENE, Vector3(1.0, 0.0, -5.0))
	var aside := _enemy(CREEP_SCENE, Vector3(5.0, 0.0, -1.0))
	var beyond := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -7.5))
	var brute := _enemy(BRUTE_SCENE, Vector3(-1.5, 0.0, -4.0))
	await physics_frames(2)
	brute.state = Brute.State.CHARGE_WINDUP
	_effects.cast(&"stun")
	check(ahead.is_stunned(), "in the cone of 90° and 7 m: stunned")
	check_near(ahead.health.max_hp - ahead.health.hp, 10.0, "10 damage")
	check(not aside.is_stunned() and not beyond.is_stunned(), "outside the cone or past 7 m: not")
	check(brute.is_stunned() and not brute.is_charging(), "the brute too, its charge dropped")
	await seconds(1.9)
	check(ahead.is_stunned(), "still at 1.9 s")
	await seconds(0.2)
	check(not ahead.is_stunned(), "2 s")
	return true


# --- the modules of the presets' drum (§8яу.1: no cursed one) -------------------


func test_the_chain_of_step_3() -> bool:
	_stage()
	var enemies: Array[Enemy] = []
	# An arc round him from 7.5 m on, 5.6 m and a little more apart: all in reach of a jump and of the current, two more
	# than it takes.
	for i in 7:
		enemies.append(_enemy(CREEP_SCENE, Vector3(0.0, 0.0, -7.5 - 0.05 * i).rotated(Vector3.UP, 0.75 * i)))
	await physics_frames(2)
	_effects.cast(&"chain")
	var struck := 0
	for enemy in enemies:
		if enemy.health.hp < enemy.health.max_hp:
			struck += 1
			check_near(enemy.health.max_hp - enemy.health.hp, 25.0, "25 each")
			check(enemy.is_stunned(), "stunned")
	check_eq(struck, 5, "five targets: the first within 8 m, jumps within 6 m")
	await seconds(0.9)
	check(enemies[0].is_stunned(), "stunned 1 s: still at 0.9 s")
	await seconds(0.2)
	check(not enemies[0].is_stunned(), "free after 1 s")
	return true


## Rules §8яб.4: the presets' arson is a canister thrown to the aim
## (5 m ahead: the override's), its pool 3.2 m across there; the canister's hit
## (§8яяг: 20) on the nearest to it, the walker; the fire's numbers
## of §3а - 3.25 every 0.25 s for 4 s, 6.5 a second for 3 s off it.
func test_the_arson_of_step_3_a_canister_s_pool_and_its_afterburn() -> bool:
	_stage()
	var near := _enemy(CREEP_SCENE, Vector3(1.2, 0.0, -5.5))
	var past := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -7.6))
	var walker := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -4.0))
	await physics_frames(2)
	_effects.cast(&"arson")
	check_near(near.health.hp, near.health.max_hp, "§8яб.4 the canister in the air: nothing yet")
	await seconds(0.55)
	check_near(near.health.max_hp - near.health.hp, 3.25, "§8яб.4 its pool at the aim, 3.2 m across: 1.3 m off its middle, burnt 3.25")
	check_near(past.health.hp, past.health.max_hp, "2.6 m off its middle: out of it")
	check_near(walker.health.max_hp - walker.health.hp, 20.0 + 3.25, "§8яяг 1 m off, the nearest: the canister's 20 and the burn")
	check(walker.is_weakened() and WOUNDS.on(walker).left(&"arson") > 0.0, "§8яяг.17 on fire: a wound like any other, he is weakened")
	# The walker steps out of the pool: it burns on, 6.5 a second for 3 s.
	walker.global_position = Vector3(6.0, 0.0, -4.0)
	await seconds(1.0)
	check_near(walker.health.max_hp - walker.health.hp, 20.0 + 3.25 + 6.5, "off the fire: 6.5 a second", 2.1)
	await seconds(2.5)
	check_near(walker.health.max_hp - walker.health.hp, 20.0 + 3.25 + 19.5, "for 3 s: 19.5 in all after the 23.25", 2.1)
	var walker_burnt := walker.health.max_hp - walker.health.hp
	await seconds(0.5)
	check_near(walker.health.max_hp - walker.health.hp, walker_burnt, "and it is over")
	check_near(near.health.max_hp - near.health.hp, 3.25 * 16.0, "the one that stayed: 3.25 every 0.25 s for 4 s", 4.1)
	await seconds(1.0)
	check(near.health.max_hp - near.health.hp > 3.25 * 16.0 + 3.25, "control: the one that stayed burns on once the pool is out")
	return true


func test_the_casing_of_step_3_takes_two_hits() -> bool:
	_stage()
	_effects.cast(&"casing")
	check_eq(_player.get_casing(), 2, "two hits (task 85.4, was 3)")
	return true


# --- the whole concept, the empty chambers ----------------------------------------


## Rules §8яб.2: the presets' heartburst is «Синтез»'s core - thrown
## to the aim, 1.5 s of its pull, then 60 within 5 m of it; its +10 at the shot
## (§8яу.3: overclocked always - the drum's shot adds it, a cast alone none).
func test_the_heartburst_of_the_concept() -> bool:
	_stage([&"wave", &"lunge", LoopDrum.EMPTY, &"stun", LoopDrum.EMPTY, &"heartburst"] as Array[StringName])
	var creep := _enemy(CREEP_SCENE, Vector3(0.0, 0.0, -6.0))
	await physics_frames(2)
	var cast_before := _controller.psychosis_accumulated()
	_effects.cast(&"heartburst")
	check_near(_controller.psychosis_accumulated(), cast_before, "a cast alone (no shot): no psychosis")
	check_near(creep.health.hp, creep.health.max_hp, "§8яб.2 the core first")
	await seconds(2.1)
	check_near(creep.health.max_hp - creep.health.hp, 60.0, "§8яб.2 its blast: 60 within 5 m of where it fell")
	# §8яу.3: overclocked always - its shot +10 psychosis.
	var added := -1.0
	for i in 300:
		_ready_now()
		var before := _controller.psychosis_accumulated()
		_controller.fire()
		var shot: ShotResult = _fired.back() if not _fired.is_empty() else ShotResult.new()
		if shot.outcome == Drum.OUT_MODULE and shot.module == &"heartburst":
			added = _controller.psychosis_accumulated() - before
			break
	check_near(added, 10.0, "§8яу.3 its shot +10 psychosis (overclocked always)")
	return true


## An enemy burning on that is killed and freed must not stop every afterburn (a freed
## instance in a typed variable breaks the function each frame): its entry goes, the
## others burn on.
func test_one_freed_while_burning_on_stops_no_other_afterburn() -> bool:
	_stage()
	var first := _enemy(CREEP_SCENE, Vector3(-0.5, 0.0, -5.0))
	var second := _enemy(CREEP_SCENE, Vector3(0.5, 0.0, -5.0))
	await physics_frames(2)
	_effects.cast(&"arson")
	# §8яб.4: its pool at the aim, 5 m ahead, as the canister lands.
	await seconds(0.55)
	first.global_position = Vector3(-6.0, 0.0, -5.0)
	second.global_position = Vector3(6.0, 0.0, -5.0)
	var first_hp := first.health.hp
	var second_hp := second.health.hp
	await seconds(0.5)
	check(first.health.hp < first_hp and second.health.hp < second_hp, "control: both burn on")
	first.free()
	var before := second.health.hp
	await seconds(1.0)
	check_near(before - second.health.hp, 6.5, "the other burns on: 6.5 a second", 2.1)
	return true
