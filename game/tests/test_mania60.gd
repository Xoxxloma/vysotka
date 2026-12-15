## Task 60.8 (the author: «думаю что у вечного двигателя должно быть что то типа урон
## всем кто попал под рывок + время восстановления рывка -50%»; rules §8яу.20): the
## crossing «Вечный двигатель» - at psychosis `mania/from` 60 and over his dash strikes
## every enemy his body passes through for `mania/dash_damage` 15 (the hero's damage,
## no push), once a dash; his dash comes back ×`mania/recharge_scale` 0.5. At 59 none
## of it. The charge given back once in 3 s (`mania/every`) is gone.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const PSYCH := preload("res://run/psych_effects.gd")
const SOURCE := &"test_mania60"

var _player: Player
var _controller: DrumController
var _psych: Node
var _hits: Array[HitInfo] = []


func cleanup() -> void:
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	DrumController.numbers_of = -99
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The hero with the drum of the loop and the card, psychosis `psychosis` (no floor).
func _stage(psychosis: float) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", float(DrumPresets.LOOP))
	DrumController.numbers_of = -99
	for row: Array in [[&"run/rewards", 1.0], [&"run/structure", 1.0], [&"psychosis/start_accumulated", 0.0], [&"psychosis/gain_scale", 1.0],
			[&"psychosis/floor_mode", 1.0], [&"psychosis/base_normal", 0.0], [&"psychosis/base_handmade", 0.0], [&"psychosis/bonus_max", 0.0],
			[&"upgrade/power", 1.0], [&"player/dash_charges", 1.0]]:
		_knob(row[0], row[1])
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	_psych = holder.get_node(^"PsychEffects")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_controller.setup(rng)
	_controller.combat_active = true
	Upgrades.apply({&"mania": 1})
	_controller.add_psychosis(psychosis, false)
	_hits.clear()


func _creep(at: Vector3) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = 1000.0
	enemy.health.reset()
	enemy.health.damaged.connect(func(hit: HitInfo) -> void: _hits.append(hit))
	return enemy


## A dash east from where he stands; true when it began.
func _dash() -> bool:
	var began := _player.dash_toward(Vector3.RIGHT)
	var frames := 0
	while _player.is_dashing() and frames < 60:
		await physics_frames(1)
		frames += 1
	await physics_frames(2)
	return began


func _mania_hits() -> Array[HitInfo]:
	var out: Array[HitInfo] = []
	for hit in _hits:
		if hit.tag == PSYCH.MANIA_TAG:
			out.append(hit)
	return out


func test_the_knobs() -> bool:
	check_near(PSYCH.TUNING[&"mania/from"], 60.0, "§8яу.41 from 60")
	check_near(float(PSYCH.TUNING.get(&"mania/dash_damage", -1.0)), 15.0, "task 60.8: 15 to each passed through")
	check_near(float(PSYCH.TUNING.get(&"mania/recharge_scale", -1.0)), 0.5, "task 60.8: the recharge −50 %")
	check(not PSYCH.TUNING.has(&"mania/every"), "task 60.8: the charge given back once in 3 s - gone")
	return true


func test_at_60_the_dash_strikes_each_passed_through_once() -> bool:
	_stage(60.0)
	await physics_frames(2)
	check(_controller.psychosis_total() >= 60.0, "control: psychosis %.1f" % _controller.psychosis_total())
	var near := _creep(Vector3(1.2, 0.0, 0.0))
	var far := _creep(Vector3(2.6, 0.0, 0.3))
	var aside := _creep(Vector3(0.0, 0.0, 6.0))
	check(await _dash(), "control: he dashed")
	var hits := _mania_hits()
	check_eq(hits.size(), 2, "task 60.8: the two on his way struck, once each")
	for hit in hits:
		check_near(hit.amount, 15.0 * PlayerDamage.scale(), "15 (the hero's damage)", 0.01)
		check_near(hit.knockback, 0.0, "no push")
	check(not near.is_stunned() and not far.is_stunned(), "no stun")
	check_near(aside.health.hp, aside.health.max_hp, "the one aside untouched", 0.01)
	# A second dash back through the near one: struck again, once.
	_hits.clear()
	_player.teleport(Vector3(-1.0, 0.0, 0.0))
	await physics_frames(70)
	check(await _dash(), "control: the second dash")
	check_eq(_mania_hits().size(), 2, "a new dash, a new blow to each")
	return true


func test_at_59_nothing() -> bool:
	_stage(59.0)
	await physics_frames(2)
	check(_controller.psychosis_total() < 60.0, "control: psychosis %.1f" % _controller.psychosis_total())
	_creep(Vector3(1.2, 0.0, 0.0))
	check(await _dash(), "control: he dashed")
	check(_mania_hits().is_empty(), "task 60.8: under 60 no blow")
	check_near(Tuning.f(&"player/dash_cooldown", Player.TUNING_DEFAULTS[&"player/dash_cooldown"]), Player.TUNING_DEFAULTS[&"player/dash_cooldown"], "and the recharge as ever")
	return true


## Seconds from a dash's end to its charge back, at `psychosis`.
func _recharge_time(psychosis: float) -> float:
	_stage(psychosis)
	await physics_frames(2)
	check(await _dash(), "control: he dashed at %.0f" % psychosis)
	var waited := 2.0 / 60.0
	while _player.get_dash_charges() < 1 and waited < 3.0:
		await physics_frames(1)
		waited += 1.0 / 60.0
	return waited


func test_at_59_the_dash_recharges_as_ever() -> bool:
	check_near(await _recharge_time(59.0), Player.TUNING_DEFAULTS[&"player/dash_cooldown"], "control: at 59 in player/dash_cooldown", 0.06)
	return true


func test_at_60_the_dash_recharges_twice_as_fast() -> bool:
	check_near(await _recharge_time(60.0), Player.TUNING_DEFAULTS[&"player/dash_cooldown"] * 0.5, "task 60.8: at 60 in half of it", 0.06)
	return true
