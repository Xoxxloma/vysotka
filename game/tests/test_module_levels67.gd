## Task 67.3б (the critic's 67.1, .logs/critic/t67/levels.csv; the author: modules grow by
## levels - the answer to 65.11): a drum's augment has a level 1..3, the module's own (a
## reorder moves it along, it goes with the module); a held one comes into an augments'
## choice again as «ур. N+1» below its ceiling, never overclocked, never in the
## storekeeper's exchange; an active module's damage ×1.25 at level 2, ×1.5 at 3, all
## the factors of a shot no more than module/damage_max ×3; the numbers of the table
## grow with the level and go back with it; level 3's new things - «Импульс» stuns,
## «Панцирь» throws its striker. A boss's trophy has none. The rewards' drum (preset 3)
## with ModuleEffects and Augments as Stage.add_drum lays them.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const LEVELS := preload("res://drum/module_levels.gd")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const SOURCE := &"test_module_levels67"
const HP := 1000.0

var _player: Player
var _controller: DrumController
var _effects: ModuleEffects
var _augments: Augments


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(LEVELS.SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)


## The hero at the origin aiming at -Z; the rewards' drum («Импульс» in chamber 1) with
## `ids` put into chambers 2, 3 ...; in a fight.
func _stage(ids: Array[StringName]) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 3.0)
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/structure", Tuning.Op.SET, 1.0)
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
	rng.seed = 6703
	_controller.setup(rng)
	_controller.combat_active = true
	for i in ids.size():
		_controller.install(i + 1, ids[i])


## The knob `key` now - read with its system's default (never a test's guess: the first
## read registers the default for the whole process).
func _value(key: StringName) -> float:
	return Tuning.f(key, LEVELS.default_of(key))


func _creep(at: Vector3, hp: float = HP) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = hp
	enemy.health.reset()
	return enemy


## `id` of the drum raised to `level` (the choice's way: one up at a time), its numbers laid.
func _raise(id: StringName, level: int) -> void:
	while _controller.drum.level_of(id) < level:
		check(_controller.drum.raise_level(id, LEVELS.TOP), "control: «%s» up to %d" % [id, _controller.drum.level_of(id) + 1])
	Events.drum_changed.emit()


## «Импульс» (chamber 1) fired at `creep`: the damage it took.
func _wave_on(creep: Enemy) -> float:
	var before := creep.health.hp
	_controller.drum.hammer = 0
	_controller.advance(_controller.cooldown_left() + 0.01)
	check(_controller.fire(), "control: the wave fired")
	return before - creep.health.hp


func test_a_level_is_the_module_s() -> bool:
	_stage([&"kinetic", &"stun"])
	var drum := _controller.drum
	check_eq(drum.level_of(&"wave"), 1, "67.3б a module put in - level 1")
	check_eq(drum.level_of(&"chain"), 0, "one it lacks - none")
	check(drum.raise_level(&"wave", 3) and drum.raise_level(&"wave", 3), "up twice")
	check_eq(drum.level_of(&"wave"), 3, "level 3")
	check(not drum.raise_level(&"wave", 3), "no higher than 3 (its top)")
	check(not drum.raise_level(&"kinetic", 1), "no higher than the ceiling given")
	check(drum.raise_level(&"kinetic", 3), "a passive one grows too")
	var from := drum.module_ids().find(&"wave")
	check_eq(drum.level_at(0), 3, "control: «Импульс» in chamber 1 at 3")
	check(from >= 0 and drum.swap_chambers(0, 4), "control: the chambers reordered")
	check_eq(drum.level_at(4), 3, "67.3б the level goes with the module, not its chamber")
	drum.exchange(4, &"chain")
	check_eq(drum.level_of(&"wave"), 0, "given up - its level gone with it")
	check_eq(drum.level_of(&"chain"), 1, "the new one level 1")
	_controller.setup(RandomNumberGenerator.new())
	check(drum.module_ids().all(func(id: StringName) -> bool: return drum.level_of(id) == 1), "a new run's drum - all level 1")
	return true


func test_a_trophy_has_no_level() -> bool:
	_stage([])
	var trophy := ModuleDb.trophies_of_tier(1)[0]
	check(_controller.drum.take_trophy(trophy) >= 0, "control: a trophy in its slot")
	check(not _controller.drum.raise_level(trophy, 3), "67.3б a trophy never goes up")
	check(not LEVELS.can_raise(_controller.drum, trophy), "never comes as «ур. 2»")
	return true


## A choice of three drawn many times: a held one comes as its next level only below its
## ceiling, never overclocked; with `raises` off (the storekeeper) never.
func test_a_held_one_comes_as_the_next_level() -> bool:
	_stage([&"kinetic"])
	var drum := _controller.drum
	var held_seen := 0
	var hot_held := 0
	for seed in 300:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		var hot: Array[StringName] = []
		var ids := Augments.draw_offer(drum, rng, 3, [], &"", 1, 1.0, hot)
		check(ids.any(func(id: StringName) -> bool: return not ModuleDb.is_passive(id) and not drum.module_ids().has(id)), "67.3б the active place a new one while there are (seed %d)" % seed)
		for id in ids:
			if drum.module_ids().has(id):
				held_seen += 1
				if hot.has(id):
					hot_held += 1
		rng.seed = seed
		var plain := Augments.draw_offer(drum, rng, 3, [], &"", 1, 0.0, [] as Array[StringName], &"", false)
		check(not plain.any(func(id: StringName) -> bool: return drum.module_ids().has(id)), "67.3б the storekeeper's draw: no held one (seed %d)" % seed)
	check(held_seen > 0, "67.3б a held one comes into the choice («ур. N+1»): %d of 300" % held_seen)
	check_eq(hot_held, 0, "67.3б a level's card never overclocked")
	_raise(&"wave", 3)
	_raise(&"kinetic", 3)
	for seed in 200:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		var ids := Augments.draw_offer(drum, rng, 3)
		check(not ids.has(&"wave") and not ids.has(&"kinetic"), "67.3б at its ceiling - never offered (seed %d)" % seed)
	check_eq(LEVELS.offered_level(drum, &"chain"), 1, "a new one comes at level 1")
	return true


## Rules: level 2 ×1.25, level 3 ×1.5 of «Импульс»'s 25 (preset's).
func test_the_damage_of_a_level() -> bool:
	_stage([])
	var base := _value(&"module/wave/damage")
	var creep := _creep(Vector3(0.0, 0.0, -1.5))
	await physics_frames(2)
	check_near(await _wave_on(creep), base, "67.3б level 1: its own %.0f" % base, 0.01)
	_raise(&"wave", 2)
	check_near(await _wave_on(creep), base * 1.25, "67.3б level 2: ×1.25", 0.01)
	_raise(&"wave", 3)
	check_near(await _wave_on(creep), base * 1.5, "67.3б level 3: ×1.5", 0.01)
	return true


## The critic's F3: level 3 (×1.5), overclocked (×1.5), «Накал»+«Калибровка» ×2 - 4.5,
## cut to module/damage_max ×3; ×2.25 under it stays.
func test_all_the_factors_no_more_than_x3() -> bool:
	_stage([])
	var base := _value(&"module/wave/damage")
	_raise(&"wave", 3)
	check(_controller.drum.overclock(&"wave"), "control: overclocked")
	var creep := _creep(Vector3(0.0, 0.0, -1.5))
	await physics_frames(2)
	check_near(await _wave_on(creep), base * 1.5 * 1.5, "control: level 3 overclocked ×2.25, under the limit", 0.01)
	Tuning.add_modifier(SOURCE, &"module/damage_scale", Tuning.Op.SET, 2.0)
	check_near(await _wave_on(creep), base * 3.0, "67.3б ×4.5 cut to module/damage_max ×3", 0.01)
	check_near(LEVELS.tuned(&"module/damage_max"), 3.0, "its knob 3")
	return true


## The table's numbers at levels 2 and 3, back to level 1's when the module goes.
func test_the_numbers_that_grow() -> bool:
	_stage([&"stun", &"kinetic", &"slowtime"])
	check_near(_value(&"module/stun/cone_deg"), 90.0, "control: «Помеха» level 1 90°")
	check_near(_value(&"slowtime/sec"), 1.0, "67.3б, 70.2 «Четвёртое измерение» level 1 1 s")
	check_near(_value(&"slowtime/slow"), 0.8, "level 1 80 %")
	_raise(&"stun", 2)
	check_near(_value(&"module/stun/cone_deg"), 110.0, "67.3б «Помеха» level 2 110°")
	check_near(_value(&"module/stun/range"), 8.0, "8 m")
	check_near(_value(&"module/stun/seconds"), 2.5, "2.5 s")
	_raise(&"stun", 3)
	check_near(_value(&"module/stun/cone_deg"), 130.0, "level 3 130°, 9 m, 3 s")
	check_near(_value(&"module/stun/seconds"), 3.0, "level 3 3 s")
	_raise(&"slowtime", 3)
	check_near(_value(&"slowtime/sec"), 1.5, "67.3б, 70.2 level 3 - 1.5 s")
	check_near(_value(&"slowtime/slow"), 0.95, "at 95 %")
	_raise(&"kinetic", 3)
	check_near(_augments.tune(&"aug/kinetic/damage"), 20.0, "67.3б «Кинетик» level 3: 20")
	check_near(_augments.tune(&"aug/kinetic/radius"), 3.5, "3.5 m")
	_controller.drum.exchange(1, &"chain")
	_controller.drum.exchange(3, &"rail")
	Events.drum_changed.emit()
	check_near(_value(&"module/stun/cone_deg"), 90.0, "the module gone - its number back")
	check_near(_value(&"slowtime/sec"), 1.0, "«Четвёртое измерение» gone - 1 s again")
	check_near(_augments.tune(&"aug/kinetic/damage"), 20.0, "control: «Кинетик» still held at 3")
	return true


## Level 3's new thing: «Импульс»'s hit stuns 0.5 s; level 2's none.
func test_level_3_wave_stuns() -> bool:
	_stage([])
	var creep := _creep(Vector3(0.0, 0.0, -1.5))
	await physics_frames(2)
	_raise(&"wave", 2)
	await _wave_on(creep)
	check(not creep.is_stunned(), "67.3б level 2: no stun")
	await seconds(0.6)
	_raise(&"wave", 3)
	await _wave_on(creep)
	check(creep.is_stunned(), "67.3б level 3: its hit stuns")
	await seconds(0.6)
	check(not creep.is_stunned(), "0.5 s")
	return true


## «Стриж» (65.10's lane, the lead: its level 1 the lane's numbers): level 3 - a hit of
## its lane or its blast (a «lunge» blow) stuns 0.5 s.
func test_level_3_lunge_stuns() -> bool:
	_stage([&"lunge"])
	var creep := _creep(Vector3(0.0, 0.0, -1.5))
	await physics_frames(2)
	_effects.strike(creep, 5.0, AHEAD, 0.0, &"lunge")
	check(not creep.is_stunned(), "67.3б level 1: no stun")
	_raise(&"lunge", 3)
	_effects.strike(creep, 5.0, AHEAD, 0.0, &"lunge")
	check(creep.is_stunned(), "67.3б level 3: its blow stuns")
	return true


## Level 3's new thing: «Панцирь»'s absorbed blow throws its striker 10 m/s.
func test_level_3_casing_throws_its_striker() -> bool:
	_stage([&"casing"])
	var creep := _creep(Vector3(0.0, 0.0, -1.2))
	await physics_frames(2)
	_player.set_casing(2)
	_player.health.apply_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE, creep, AHEAD * -1.0, 0.0))
	check_near(creep.knockback_velocity().length(), 0.0, "67.3б level 1: the striker stays", 0.01)
	_raise(&"casing", 3)
	await seconds(0.7)
	_player.health.apply_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE, creep, AHEAD * -1.0, 0.0))
	check(creep.knockback_velocity().length() > 3.0, "67.3б level 3: the striker thrown off: %.2f m/s" % creep.knockback_velocity().length())
	check(creep.knockback_velocity().normalized().dot(AHEAD) > 0.5, "away from the hero")
	return true
