## Rules §8б.11-12: the passive augments at level 1 - «Сопло Кораблева», «Эффект Неверова» - on the rewards' drum
## (preset 3) as Stage.add_drum lays it; «Заслон» and «Встречный» in test_dead_cards67.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const SOURCE := &"test_augments"
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")

var _player: Player
var _controller: DrumController
var _effects: ModuleEffects
var _augments: Augments


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	for source: StringName in [Augments.NOZZLE_SOURCE, Augments.BREAK_SOURCE]:
		Tuning.remove_modifiers(source)


## The hero at the origin aiming at -Z; the rewards' drum with `ids` put into
## chambers 2, 3 ...; in a fight.
func _stage(ids: Array[StringName]) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	# The numbers as the rules write them: no psychosis bonus on damage.
	Tuning.add_modifier(SOURCE, &"drum/cooldown", Tuning.Op.SET, 6.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	_effects = rig.effects
	_augments = rig.augments
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_controller.setup(rng)
	_controller.combat_active = true
	for i in ids.size():
		_controller.install(i + 1, ids[i])


func _creep(at: Vector3, hp: float = 1000.0) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = hp
	enemy.health.reset()
	return enemy


func _shoot_wave() -> void:
	# The wave sits in chamber 1: the drum is turned back to it and fired.
	_controller.drum.hammer = Drum.OWN
	_controller.advance(_controller.cooldown_left() + 0.01)
	check(_controller.fire(), "the wave fired")


func test_the_nozzle_for_2_s_after_a_dash_and_a_new_dash_renews_it() -> bool:
	_stage([&"nozzle"])
	var speed := Tuning.f(&"player/speed", 0.0)
	var interval := Tuning.f(&"fists/interval", 0.0)
	Events.player_dashed.emit()
	check_near(Tuning.f(&"player/speed", 0.0), speed * 1.2, "67.3б level 1: the run +20 %")
	check_near(Tuning.f(&"fists/interval", 0.0), interval / 1.2, "level 1: the series +20 %")
	_augments.advance(1.5)
	Events.player_dashed.emit()
	check_near(Tuning.f(&"player/speed", 0.0), speed * 1.2, "a new dash: not added")
	_augments.advance(1.9)
	check_near(Tuning.f(&"player/speed", 0.0), speed * 1.2, "renewed: 2 s from the new dash")
	_augments.advance(0.2)
	check_near(Tuning.f(&"player/speed", 0.0), speed, "§8б.11 over after 2 s")
	check_near(Tuning.f(&"fists/interval", 0.0), interval, "the series too")
	return true


## Rules §8яу.19: after an overclocked chamber's shot (a plain one's
## nothing) the next three swings hurt twice; not armed again within 15 s.
func test_neverov_s_break_three_swings_twice_as_hard_after_an_overclocked_shot() -> bool:
	_stage([&"neverov_break", &"chain"])
	var scale := Tuning.f(Augments.FISTS_DAMAGE, 1.0)
	_controller.drum.hammer = 2
	_controller.advance(_controller.cooldown_left() + 0.01)
	_controller.fire()
	check_eq(_augments.break_left(), 0, "§8яу.19 a plain shot: nothing")
	_controller.drum.overclock(&"chain")
	_controller.drum.hammer = 2
	_controller.advance(_controller.cooldown_left() + 0.01)
	_controller.fire()
	check_near(Tuning.f(Augments.FISTS_DAMAGE, 1.0), scale * 2.0, "§8яу.19 double damage after an overclocked shot")
	check_eq(_augments.break_left(), 3, "for 3 swings")
	_augments.advance(60.0)
	check_eq(_augments.break_left(), 3, "§8б.11 no time limit")
	# Real swings at a creep in reach, put back before each: a series of three
	# (two punches and the finisher) double, the fourth swing - a punch - not.
	var creep := _creep(Vector3(0.0, 0.0, -1.2))
	await physics_frames(2)
	var fists := _player.get_node(^"WeaponMount/Fists") as Fists
	var punch := fists.tune(&"fists/damage")
	var finisher := fists.tune(&"fists/finisher_damage")
	var dealt: Array[float] = []
	for i in 4:
		creep.global_position = Vector3(0.0, 0.0, -1.2)
		creep.clear_knockback()
		await physics_frames(1)
		var hp := creep.health.hp
		await _swing(fists)
		dealt.append(hp - creep.health.hp)
	check_near(dealt[0], punch * 2.0, "§8б.11 the first swing double: %s" % [dealt], 0.01)
	check_near(dealt[1], punch * 2.0, "the second double", 0.01)
	check_near(dealt[2], finisher * 2.0, "the third (the finisher) double", 0.01)
	check_near(dealt[3], punch, "§8б.11 the fourth as it is", 0.01)
	check_eq(_augments.break_left(), 0, "spent")
	# §8яу.19: armed at most once in 15 s (the 60 s above long past: the next arms it).
	_controller.drum.hammer = 2
	_controller.advance(_controller.cooldown_left() + 0.01)
	_controller.fire()
	check_eq(_augments.break_left(), 3, "§8яу.19 armed again after 15 s")
	# Three swings resolved (misses: the drum charges nothing): the break counts swings, not hits.
	for i in 3:
		fists.swing_resolved.emit(0, 0)
	check_eq(_augments.break_left(), 0, "control: its blows spent")
	_augments.advance(14.0)
	_controller.drum.hammer = 2
	_controller.advance(_controller.cooldown_left() + 0.01)
	_controller.fire()
	check_eq(_augments.break_left(), 0, "§8яу.19 not armed within 15 s")
	_augments.advance(1.1)
	_controller.drum.hammer = 2
	_controller.advance(_controller.cooldown_left() + 0.01)
	_controller.fire()
	check_eq(_augments.break_left(), 3, "§8яу.19 armed past 15 s")
	check_near(Augments.TUNING[&"aug/neverov_break/cooldown"], 15.0, "§8яу.19 its knob 15 s")
	return true


## One swing of the fists, waited till it lands and the fists are ready again.
func _swing(fists: Fists) -> void:
	var waited := 0
	while not fists.is_ready_to_swing() and waited < 120:
		await physics_frames(1)
		waited += 1
	fists.try_swing()
	var resolved := [false]
	var mark := func(_hits: int, _kills: int) -> void: resolved[0] = true
	fists.swing_resolved.connect(mark)
	waited = 0
	while not resolved[0] and waited < 120:
		await physics_frames(1)
		waited += 1
	fists.swing_resolved.disconnect(mark)
