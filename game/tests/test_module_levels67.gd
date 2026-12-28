## Module levels: a drum's augment stands at its chamber's level, 1..3, no higher than the tier lets it; its damage and
## table numbers grow with the level, all a shot's factors capped by module/damage_max; level 3's extras.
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


## The hero at the origin aiming at -Z; the rewards' drum («Импульс» in chamber 1) with
## `ids` put into chambers 2, 3 ...; in a fight.
func _stage(ids: Array[StringName]) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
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


func test_a_level_is_the_chamber_s() -> bool:
	_stage([&"wave_wide", &"stun"])
	var drum := _controller.drum
	check_eq(drum.level_of(&"wave"), 1, "67.3б a module put in - level 1")
	check_eq(drum.level_of(&"chain"), 0, "one it lacks - none")
	check(drum.raise_level(&"wave", 3) and drum.raise_level(&"wave", 3), "up twice")
	check_eq(drum.level_of(&"wave"), 3, "level 3")
	check(not drum.raise_level(&"wave", 3), "no higher than 3 (its top)")
	check(not drum.raise_level(&"wave_wide", 1), "no higher than the ceiling given")
	check(drum.raise_level(&"wave_wide", 3), "a passive one grows too")
	var from := drum.module_ids().find(&"wave")
	check_eq(drum.level_at(0), 3, "control: «Импульс» in chamber 1 at 3")
	check(from >= 0 and drum.swap_chambers(0, 4), "control: the chambers reordered")
	check_eq(drum.level_at(4), 3, "67.3б «Перестановка» moves the level with the module")
	drum.exchange(4, &"chain")
	check_eq(drum.level_of(&"wave"), 0, "given up")
	check_eq(drum.level_of(&"chain"), 3, "§8яяг.5 the new one at the level of its place")
	drum.exchange(1, Drum.EMPTY)
	check_eq(drum.level_at(1), 2, "§8яяг.5 an empty place keeps its level")
	drum.install(1, &"casing")
	check_eq(drum.level_of(&"casing"), 2, "§8яяг.5 whatever is put there stands at it")
	_controller.setup(RandomNumberGenerator.new())
	check(drum.module_ids().all(func(id: StringName) -> bool: return drum.level_of(id) == 1), "a new run's drum - all level 1")
	return true


func test_a_trophy_has_no_level() -> bool:
	_stage([])
	var trophy := ModuleDb.trophies_of_tier(1, false)[0]
	check(_controller.drum.take_trophy(trophy) >= 0, "control: a trophy in its slot")
	check(not _controller.drum.raise_level(trophy, 3), "67.3б a trophy never goes up")
	check(not LEVELS.can_raise(_controller.drum, trophy), "never comes as «ур. 2»")
	return true


## §8яяг.5, 10: a tier opens the levels - what fires stands at the new one at once, a passive waits for a choice.
func test_a_tier_opens_the_levels() -> bool:
	_stage([&"wave_wide"])
	var drum := _controller.drum
	check(not LEVELS.can_raise(drum, &"wave_wide"), "tier 1: nothing grows")
	check(drum.open_levels(Tiers.def(2).drum_level), "tier 2: the chamber has grown")
	check_eq([drum.level_of(&"wave"), drum.level_of(&"wave_wide")], [2, 1], "the one that fires at 2, the passive where it was")
	check(LEVELS.can_raise(drum, &"wave_wide") and not LEVELS.can_raise(drum, &"wave"), "the passive may come a level up, the chamber never")
	check_eq([LEVELS.offered_level(drum, &"wave_wide"), LEVELS.offered_level(drum, &"stun")], [2, 1], "a held one at the next level, a new one at 1")
	check(drum.raise_level(&"wave_wide", drum.level_cap) and not LEVELS.can_raise(drum, &"wave_wide"), "at the tier's ceiling: no more")
	drum.open_levels(Tiers.def(3).drum_level)
	check_eq([drum.level_of(&"wave"), drum.level_of(&"wave_wide")], [3, 2], "tier 3: the chamber at 3")
	check(not drum.open_levels(Tiers.def(4).drum_level), "tier 4: no higher than 3")
	return true


## Rules: level 2 ×1.25, level 3 ×1.5 of «Импульс»'s 25 (preset's).
func test_the_damage_of_a_level() -> bool:
	_stage([])
	var base := _value(&"module/wave/damage")
	var creep := _creep(Vector3(0.0, 0.0, -1.5))
	await physics_frames(2)
	check_near(_wave_on(creep), base, "67.3б level 1: its own %.0f" % base, 0.01)
	_raise(&"wave", 2)
	check_near(_wave_on(creep), base * 1.25, "67.3б level 2: ×1.25", 0.01)
	_raise(&"wave", 3)
	check_near(_wave_on(creep), base * 1.5, "67.3б level 3: ×1.5", 0.01)
	return true


## Level 3 (×1.5), overclocked (×1.5), «Накал»+«Калибровка» ×2 - 4.5,
## cut to module/damage_max ×3; ×2.25 under it stays.
func test_all_the_factors_no_more_than_x3() -> bool:
	_stage([])
	var base := _value(&"module/wave/damage")
	_raise(&"wave", 3)
	check(_controller.drum.overclock(&"wave"), "control: overclocked")
	var creep := _creep(Vector3(0.0, 0.0, -1.5))
	await physics_frames(2)
	check_near(_wave_on(creep), base * 1.5 * 1.5, "control: level 3 overclocked ×2.25, under the limit", 0.01)
	Tuning.add_modifier(SOURCE, &"module/damage_scale", Tuning.Op.SET, 2.0)
	check_near(_wave_on(creep), base * 3.0, "67.3б ×4.5 cut to module/damage_max ×3", 0.01)
	check_near(LEVELS.tuned(&"module/damage_max"), 3.0, "its knob 3")
	return true


## The table's numbers at levels 2 and 3, back to level 1's when the module goes.
func test_the_numbers_that_grow() -> bool:
	_stage([&"stun", &"nozzle", &"slowtime"])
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
	_raise(&"nozzle", 3)
	check_near(_augments.tune(&"aug/nozzle/boost"), 0.3, "67.3б «Сопло» level 3: +30 %")
	check_near(_augments.tune(&"aug/nozzle/sec"), 3.0, "3 s")
	_controller.drum.exchange(1, &"chain")
	_controller.drum.exchange(3, &"rail")
	Events.drum_changed.emit()
	check_near(_value(&"module/stun/cone_deg"), 90.0, "the module gone - its number back")
	check_near(_value(&"slowtime/sec"), 1.0, "«Четвёртое измерение» gone - 1 s again")
	check_near(_augments.tune(&"aug/nozzle/sec"), 3.0, "control: «Сопло» still held at 3")
	return true


## Level 3's new thing: «Импульс»'s hit stuns 0.5 s; level 2's none.
func test_level_3_wave_stuns() -> bool:
	_stage([])
	var creep := _creep(Vector3(0.0, 0.0, -1.5))
	await physics_frames(2)
	_raise(&"wave", 2)
	_wave_on(creep)
	check(not creep.is_stunned(), "67.3б level 2: no stun")
	await seconds(0.6)
	_raise(&"wave", 3)
	_wave_on(creep)
	check(creep.is_stunned(), "67.3б level 3: its hit stuns")
	await seconds(0.6)
	check(not creep.is_stunned(), "0.5 s")
	return true


## «Стриж» (its level 1 the lane's numbers): level 3 - a hit of its lane or its blast (a «lunge»
## blow) stuns 0.5 s.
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
