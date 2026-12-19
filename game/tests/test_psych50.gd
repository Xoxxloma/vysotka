## Rules §8яу.17-21 (task 50, slice 2): the fourth style (`psych`, the player's «Любитель
## хрома»; «Ловкач» is «Проныра» - the author's names). Its marks; its cards by their
## rows at the psychosis over the floor 0 and 30 (upgrade/power 1.5), «Резонанс» ×1.3,
## «Нейроблок» never past −60 %; «Замыкание» not more often than its seconds;
## «Перепрошивка»; «Белый шум» 15 on screen, +10 a shot; «Инжектор», «Обратная связь»;
## the engineer's three; «Шунт» fires in a breakdown at half the charge.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const PHANTOM_SCENE := preload("res://enemies/phantom_creep.tscn")
const SOURCE := &"test_psych50"

var _player: Player
var _controller: DrumController
var _effects: ModuleEffects
var _psych: Node


func cleanup() -> void:
	Upgrades.clear()
	MetaPerks.clear()
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	DrumController.numbers_of = -99
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _stage() -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", float(DrumPresets.LOOP))
	DrumController.numbers_of = -99
	for row: Array in [[&"run/rewards", 1.0], [&"run/structure", 1.0], [&"psychosis/start_accumulated", 0.0], [&"psychosis/gain_scale", 1.0],
			[&"drum/cooldown", 0.01], [&"psychosis/floor_mode", 1.0], [&"psychosis/base_normal", 0.0], [&"psychosis/base_handmade", 0.0],
			[&"upgrade/power", 1.5], [&"psychosis/bonus_max", 0.0]]:
		_knob(row[0], row[1])
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	_effects = rig.effects
	_psych = holder.get_node(^"PsychEffects")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_controller.setup(rng)
	_controller.combat_active = true


func _creep(at: Vector3) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = 1000.0
	enemy.health.reset()
	return enemy


func test_the_fourth_style_and_its_marks() -> bool:
	check(Styles.ORDER.has(Styles.PSYCH), "§8яу.17 the fourth style")
	check_eq(Styles.NAMES[Styles.PSYCH], "Любитель хрома", "the author's name (task 50, «Имена стилей»)")
	check_eq(Styles.NAMES[Styles.AGILE], "Проныра", "«Ловкач» is «Проныра» for the player")
	for id: StringName in [&"nobrakes", &"n7", &"overload", &"sweep", &"comedown", &"haze", &"numb", &"on_demand",
			&"heartburst", &"white_noise", &"neverov_break", &"vent", &"whisper", &"konspekt"]:
		check_eq(Styles.style_of(id), Styles.PSYCH, "§8яу.17 `%s` the fourth style's" % id)
	check_eq(StyleCards.rung_of(Styles.PSYCH), &"resonance", "§8яу.18 its rung «Резонанс»")
	var pairs := {}
	for id in StyleCards.crossings():
		var both: Array = StyleCards.pair(id)
		if both.has(Styles.PSYCH):
			pairs[id] = both
	check_eq(pairs.size(), 6, "§8яу.20 six crossings with it: %s" % [pairs])
	check(MetaPerks.POOL_BOUGHT.values().has(&"white_noise"), "§8яу.19 «Белый шум» bought from the engineer")
	check(ModuleDb.always_overclocked(&"white_noise"), "and overclocked always")
	return true


func test_the_cards_at_0_and_30_over_the_floor() -> bool:
	_stage()
	Upgrades.apply({&"nobrakes": 1, &"n7": 1, &"sweep": 1, &"numb": 1})
	await physics_frames(2)
	check_eq(_psych.call(&"numbers"), PackedFloat64Array([0.0, 1.0, 1.0, 1.0, 0.0, 0.0, 0.0]), "§8яу.18 at the floor: nothing")
	_controller.add_psychosis(30.0)
	check_near(_controller.psychosis_over_floor(), 30.0, "control: 30 over the floor")
	await physics_frames(2)
	var at_30: PackedFloat64Array = _psych.call(&"numbers")
	check_near(at_30[0], 30.0 / 4.0 * 0.03, "«Без тормозов»: the fists +3 % for 4 units", 0.001)
	check_near(at_30[1], 1.0, "81.3 «Препарат Н-7»: no tempo of its own any more", 0.001)
	check_near(at_30[6], 0.6, "81.3 «Препарат Н-7»: a blow on a dazed one +2 % a unit - +60 % at 30, its cap", 0.001)
	check_near(Tuning.f(&"crit/held_bonus", 0.0), 0.6, "81.3 laid on Crit's knob", 0.001)
	check_near(at_30[2], 1.3, "«Амплитуда»: reach and arc +1 % a unit", 0.001)
	check_near(Tuning.f(PlayerDamage.KNOCKBACK_KEY, 1.0), 1.3, "81.3 «Амплитуда»: the push by the same factor", 0.001)
	check_near(at_30[3], 1.0 - 30.0 / 4.0 * 0.03, "«Нейроблок»: −3 % for 4 units", 0.001)
	check_near(Tuning.f(&"fists/damage_scale", 1.0), 1.0 + 0.225, "§8яу.18 laid on the fists' knob", 0.001)
	check_near(Tuning.f(&"fists/range", 2.2), 2.2 * 1.3, "and the reach", 0.01)
	Upgrades.apply({&"nobrakes": 1, &"numb": 1, &"resonance": 1})
	await physics_frames(2)
	check_near((_psych.call(&"numbers") as PackedFloat64Array)[0], 30.0 * 1.3 / 4.0 * 0.03, "§8яу.18 «Резонанс»: ×1.3", 0.001)
	_controller.add_psychosis(55.0)
	await physics_frames(2)
	check_near((_psych.call(&"numbers") as PackedFloat64Array)[3], 0.4, "«Нейроблок» never past −60 %", 0.001)
	return true


func test_the_short_circuit_once_in_its_seconds() -> bool:
	_stage()
	Upgrades.apply({&"on_demand": 1})
	# Task 67: the card lays its seconds at its level (SET) - the test's after it.
	_knob(&"on_demand/every", 0.5)
	var creep := _creep(Vector3(0.0, 0.0, -4.0))
	await physics_frames(2)
	var loop := PsychosisLoop.of(tree)
	check(loop != null, "control: the loop's psychosis")
	loop.breakdown_started.emit()
	check_near(creep.health.max_hp - creep.health.hp, 100.0, "§8яу.18 «Замыкание»: a breakdown strikes every enemy on screen for 100")
	await seconds(0.2)
	loop.breakdown_started.emit()
	check_near(creep.health.max_hp - creep.health.hp, 100.0, "§8яу.18 not again within its seconds")
	await seconds(0.45)
	loop.breakdown_started.emit()
	check_near(creep.health.max_hp - creep.health.hp, 200.0, "again past them")
	return true


func test_the_reflash_overclocks_under_the_hammer() -> bool:
	_stage()
	var drum := _controller.drum
	_controller.install(1, &"chain")
	_controller.install(2, &"stun")
	drum.hammer = 1
	check_eq(Upgrades.PSYCH_CARDS.overload(drum), 1, "§8яу.18 «Перепрошивка»: the one under the hammer")
	check(drum.is_overclocked_chamber(1), "overclocked")
	check_eq(Upgrades.PSYCH_CARDS.overload(drum), 2, "already overclocked: the nearest plain on the hammer's way")
	drum.hammer = 3
	check_eq(Upgrades.PSYCH_CARDS.overload(drum), 0, "an empty one: on round the drum (the wave in 1st)")
	# §8яу.4а (task 64.5): a passive one under the hammer is passed over - the next firing plain one.
	_controller.install(3, &"kinetic")
	_controller.install(4, &"lunge")
	drum.hammer = 3
	check_eq(Upgrades.PSYCH_CARDS.overload_target(drum), 4, "§8яу.4а a passive one under the hammer: the next firing one")
	check_eq(Upgrades.PSYCH_CARDS.overload(drum), 4, "§8яу.4а «Перепрошивка» overclocks it")
	check(not drum.is_overclocked(&"kinetic"), "§8яу.4а the passive one plain")
	_controller.install(5, &"thorns")
	drum.hammer = 3
	check_eq(Upgrades.PSYCH_CARDS.overload_target(drum), -1, "§8яу.4а no firing plain one left: none (the card says «перепрошивать нечего»)")
	check_eq(Upgrades.PSYCH_CARDS.overload(drum), -1, "nothing overclocked")
	return true


func test_white_noise_strikes_the_screen_and_costs_10() -> bool:
	_stage()
	var near := _creep(Vector3(0.0, 0.0, -3.0))
	var far := _creep(Vector3(6.0, 0.0, -9.0))
	_controller.install(1, &"white_noise")
	await physics_frames(2)
	_controller.drum.hammer = 1
	_controller.set(&"_cooldown_left", 0.0)
	var before := _controller.psychosis_accumulated()
	check(_controller.drum.is_overclocked_chamber(1), "§8яу.19 overclocked always")
	var shot := _controller.loop_shot()
	check_eq(shot.get("module"), &"white_noise", "control: «Белый шум» fired")
	check_near(_controller.psychosis_accumulated() - before, 10.0, "its +10")
	for creep: Enemy in [near, far]:
		check_near(creep.health.max_hp - creep.health.hp, 15.0, "§8яу.19 15 to each on screen")
	return true


func test_the_injector_and_the_feedback() -> bool:
	_stage()
	_controller.install(1, &"vent")
	await physics_frames(2)
	check_near(PsychosisLoop.tuned(&"psychosis/ampoule_sec"), 0.0, "§8яу.19 «Инжектор»: the prick does not stop him")
	check_near(PsychosisLoop.tuned(&"psychosis/ampoule_floor"), 3.0, "the floor +3, not +5")
	_controller.exchange(1, &"whisper")
	await physics_frames(2)
	check_near(PsychosisLoop.tuned(&"psychosis/ampoule_floor"), 5.0, "out of the drum: as ever")
	var phantom := PHANTOM_SCENE.instantiate() as Enemy
	phantom.setup(null, null)
	phantom.position = Vector3(0.0, 0.0, -3.0)
	add_node(phantom)
	await physics_frames(2)
	var before := _controller.psychosis_accumulated()
	phantom.health.apply_hit(HitInfo.make(9999.0, HitInfo.KIND_MELEE, _player))
	await physics_frames(1)
	check_near(_controller.psychosis_accumulated() - before, 3.0, "§8яу.19 «Обратная связь»: a phantom he killed, +3")
	return true


func test_the_engineer_s_three() -> bool:
	check_eq(MetaPerks.line(&"booster", 1), "урон кулаков +1 % за 3 единицы психоза выше кобальта", "§8яу.21 «Усилитель» 1")
	check_eq(MetaPerks.line(&"booster", 2), "урон кулаков +0,5 % за 3 единицы психоза выше кобальта", "«Усилитель» 2")
	check_eq(MetaPerks.line(&"clock", 1), "скорость атаки +1 % за 5 единиц психоза выше кобальта", "«Тактовая частота»")
	check_eq(MetaPerks.line(&"unfold", 1), "на психозе 40 и выше третий удар серии — дугой 180°", "«Развёртка»")
	check_eq([MetaPerks.price_of(&"booster", 1), MetaPerks.price_of(&"clock", 3), MetaPerks.price_of(&"unfold", 1), MetaPerks.price_of(&"mod_white_noise", 1)], [50, 215, 165, 150], "their prices")
	return true


func test_the_shunt_fires_in_a_breakdown() -> bool:
	_stage()
	_controller.add_psychosis(100.0)
	await physics_frames(2)
	check(PsychosisLoop.breaking(tree), "control: a breakdown")
	check(_controller.is_silenced(), "§8яу.9 the drum silent in it")
	_knob(&"drum/overheat", 1.0)
	check(not _controller.is_silenced(), "§8яу.20 «Шунт»: it fires")
	_controller.set(&"_cooldown_left", 2.0)
	_controller.advance(1.0)
	check_near(_controller.cooldown_left(), 1.5, "and charges at half the pace")
	return true
