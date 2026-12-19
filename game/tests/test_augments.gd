## The passive augments of task 8 (rules §8б.11-12), part one: «Кинетик»,
## «Сопло Кораблева», «Эффект Неверова», «Пятилетка», «Чапаев», «Утилизатор» - at
## their level 1 (task 67.3б, levels.csv: «Сопло» +20 %, «Чапаев» 20); «Заслон» and
## «Встречный» remade by task 67.2 (test_dead_cards67). The drum of the
## rewards (preset 3, `run/rewards` 1) with ModuleEffects and Augments as
## Stage.add_drum lays them; time moved with advance() where it can be.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const SOURCE := &"test_augments"

var _player: Player
var _controller: DrumController
var _effects: ModuleEffects
var _augments: Augments


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	for source: StringName in [Augments.NOZZLE_SOURCE, Augments.BREAK_SOURCE]:
		Tuning.remove_modifiers(source)
	Tuning.set_value(&"drum/preset", 1.0)


## The hero at the origin aiming at -Z; the rewards' drum with `ids` put into
## chambers 2, 3 ...; in a fight.
func _stage(ids: Array[StringName]) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 3.0)
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/structure", Tuning.Op.SET, 1.0)
	# The numbers as the rules write them: no psychosis bonus on damage.
	Tuning.add_modifier(SOURCE, &"psychosis/bonus_max", Tuning.Op.SET, 0.0)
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
	_controller.drum.hammer = 0
	_controller.advance(_controller.cooldown_left() + 0.01)
	check(_controller.fire(), "the wave fired")


func test_kinetic_a_wave_where_the_dash_starts() -> bool:
	_stage([&"kinetic"])
	check(_augments.has(&"kinetic"), "control: in the drum")
	var near := _creep(Vector3(1.5, 0.0, 0.0))
	var far := _creep(Vector3(4.0, 0.0, 0.0))
	await physics_frames(2)
	var start := _player.global_position
	Events.player_dashed.emit()
	check_near(1000.0 - near.health.hp, 10.0, "§8б.11 a wave of 10 within 2.5 m of the start", 0.01)
	check_near(far.health.hp, 1000.0, "not beyond 2.5 m")
	var push := near.knockback_velocity()
	check(push.length() > 5.0 and push.normalized().dot((near.global_position - start).normalized()) > 0.9, "pushed away from the start: %s" % push)
	return true


func test_without_kinetic_a_dash_is_a_dash() -> bool:
	_stage([&"chain"])
	var near := _creep(Vector3(1.5, 0.0, 0.0))
	await physics_frames(2)
	Events.player_dashed.emit()
	check_near(near.health.hp, 1000.0, "without «Кинетик»: no wave")
	return true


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


## Rules §8яу.19 (task 50): after an overclocked chamber's shot (a plain one's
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
	for i in 3:
		_augments.call(&"_on_swing_resolved", 1, 0)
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


## Task 81.3 (design «Общие механики»; the fists' stacks gone): an enemy the hero sent
## into a wall or another enemy cuts the drum's recharge 0.5 s (1 s at level 3), no more
## than 1.5 s for one deed of his (a shot, a punch, the strong strike, a dash begin one);
## a slam not of his push - nothing; the shot gives the fists nothing.
func test_the_five_year_plan_slams_cut_the_drum_within_a_deed() -> bool:
	_stage([&"five_year"])
	# The drum's floor of step 1 (4 s ÷ the power) off: the seconds the card's alone.
	Tuning.add_modifier(SOURCE, &"reward/drum_cooldown_min", Tuning.Op.SET, 0.0)
	var scale := Tuning.f(Augments.FISTS_DAMAGE, 1.0)
	_shoot_wave()
	check_near(Tuning.f(Augments.FISTS_DAMAGE, 1.0), scale, "81.3 a shot adds the fists nothing", 0.0001)
	var creep := _creep(Vector3(3.0, 0.0, 0.0))
	var slam := func(source: Node) -> void:
		Events.wall_slammed.emit(creep, HitInfo.make(30.0, HitInfo.KIND_MELEE, source, Vector3.RIGHT, 0.0, Enemy.WALL_TAG))
	var left := _controller.cooldown_left()
	slam.call(_player)
	check_near(left - _controller.cooldown_left(), 0.5, "81.3 a slam of his push: −0.5 s", 0.001)
	for i in 3:
		slam.call(_player)
	check_near(left - _controller.cooldown_left(), 1.5, "81.3 one deed: 1.5 s at most", 0.001)
	left = _controller.cooldown_left()
	slam.call(null)
	check_near(_controller.cooldown_left(), left, "a slam of nobody's push - nothing", 0.001)
	Events.player_swung.emit()
	slam.call(_player)
	check_near(left - _controller.cooldown_left(), 0.5, "a punch - a new deed: −0.5 s again", 0.001)
	while _controller.drum.level_of(&"five_year") < 3:
		_controller.drum.raise_level(&"five_year", 3)
	Events.drum_changed.emit()
	Events.strike_struck.emit(false)
	left = _controller.cooldown_left()
	slam.call(_player)
	check_near(left - _controller.cooldown_left(), 1.0, "81.3 level 3: −1 s a slam", 0.001)
	return true


func test_chapaev_a_flung_enemy_knocks_down_whom_it_hits_once() -> bool:
	_stage([&"chapaev"])
	# §8яш.1 (task 64.10): a body flown into another hits both on its own (tags bump /
	# bumped) - «Чапаев»'s blows counted apart, by its tag.
	var chapaev: Dictionary = {}
	var on_hit := func(enemy: Node3D, hit: HitInfo) -> void:
		if hit.tag == &"chapaev":
			chapaev[enemy] = float(chapaev.get(enemy, 0.0)) + hit.amount
	Events.enemy_hit.connect(on_hit)
	var flyer := _creep(Vector3(3.0, 0.0, 0.0))
	var victim := _creep(Vector3(4.2, 0.0, 0.0))
	var brute := (preload("res://enemies/brute.tscn").instantiate() as Enemy)
	brute.setup(null, null)
	brute.position = Vector3(3.0, 0.0, 2.6)
	add_node(brute)
	brute.health.max_hp = 1000.0
	brute.health.reset()
	await physics_frames(2)
	# The hero's push of 12 m/s along +X, into the victim.
	flyer.hurtbox.take_hit(PlayerDamage.hit(1.0, HitInfo.KIND_MELEE, _player, Vector3.RIGHT, 12.0))
	for i in 30:
		await physics_frames(1)
	check_near(float(chapaev.get(victim, 0.0)), 20.0, "67.3б level 1: 20 to the one it ran into, once", 0.5)
	check(victim.is_stunned() or victim.knockback_velocity().length() > 0.0, "knocked down and pushed")
	# A slower push of someone else's does nothing of «Чапаев»'s.
	var calm := _creep(Vector3(-3.0, 0.0, 0.0))
	var beside := _creep(Vector3(-4.2, 0.0, 0.0))
	await physics_frames(2)
	calm.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_AREA, brute, Vector3.LEFT, 12.0))
	for i in 30:
		await physics_frames(1)
	check(not chapaev.has(beside), "§8б.11 not the hero's push: nothing of «Чапаев»'s")
	# Into the brute: hurt (no knock-down of «Чапаев»'s; the body's blow stuns it 1 s, §8яш.1).
	var second := _creep(Vector3(3.0, 0.0, 4.0))
	await physics_frames(2)
	second.hurtbox.take_hit(PlayerDamage.hit(1.0, HitInfo.KIND_MELEE, _player, Vector3.BACK * -1.0, 12.0))
	for i in 30:
		await physics_frames(1)
	check(float(chapaev.get(brute, 0.0)) > 0.0, "§8б.11 the brute is hurt")
	Events.enemy_hit.disconnect(on_hit)
	return true


func test_utilizer_heals_5_for_a_kill_by_the_danger_the_hero_sent_to() -> bool:
	_stage([&"utilizer"])
	var health := _player.get_node(^"Health") as Health
	health.apply_hit(HitInfo.make(50.0, HitInfo.KIND_MELEE, null, Vector3.FORWARD, 0.0))
	await seconds(0.7)
	var hp := health.hp
	var creep := _creep(Vector3(3.0, 0.0, 0.0))
	for tag: StringName in [Enemy.SHAFT_TAG, EnvTarget.TAGS[EnvTarget.KIND_PIPE], EnvTarget.TAGS[EnvTarget.KIND_EDGE], EnvTarget.TAGS[EnvTarget.KIND_HATCH]]:
		var before := health.hp
		Events.enemy_died.emit(creep, HitInfo.make(999.0, HitInfo.KIND_THROW, _player, Vector3.ZERO, 0.0, tag))
		check_near(health.hp - before, 5.0, "§8б.11 the danger `%s`: +5" % tag)
	var after := health.hp
	Events.enemy_died.emit(creep, HitInfo.make(999.0, HitInfo.KIND_MELEE, _player, Vector3.ZERO, 0.0))
	check_near(health.hp, after, "a fist's kill: nothing")
	Events.enemy_died.emit(creep, HitInfo.make(999.0, HitInfo.KIND_AREA, null, Vector3.ZERO, 0.0, Enemy.SHAFT_TAG))
	check_near(health.hp, after, "not sent by the hero: nothing")
	check(hp < health.max_hp, "control: he was hurt")
	return true
